#!/usr/bin/env python3
"""Records the story's voices: one clip for every line, in its speaker's voice.

An old storyteller reads the narration (the cutscenes, the carvings'
memories) in one warm, unhurried voice; everyone in the story speaks in a
voice of their own (CAST): Barnaby, Hilde, Pip and Otto, the five villagers,
the giants, and the Old Squall. Every voice is Kokoro-82M (hexgrad/Kokoro-82M,
Apache-2.0), run locally: blends of its stock synthetic speakers (no real
person's voice is cloned), each at its own pace, its melody moved inside the
model, a body size (bigger folk are rendered quicker, then slowed, which
lowers the throat as well as the note), its pauses opened up and a touch of
EQ. Each line becomes assets/voice/<key>.ogg, where key is the first 12 hex
digits of md5("SPEAKER|text" as UTF-8), or of the text alone for the
storyteller, so the game finds a clip from who is speaking and what they say
(Narrator.key_of).

Setup, once (outside the repo; the venv is several GB with CUDA torch):

    uv venv --python 3.12 ~/.cache/lumberjack-voice/venv
    VIRTUAL_ENV=~/.cache/lumberjack-voice/venv uv pip install \\
        kokoro==0.9.4 "misaki[en]==0.9.4" torch pyloudnorm scipy \\
        https://github.com/explosion/spacy-models/releases/download/en_core_web_sm-3.8.0/en_core_web_sm-3.8.0-py3-none-any.whl

Narrator.speak() follows Kokoro 0.9.4's own inference step by step, so keep
that version pinned. It also needs ffmpeg built with libvorbis. Kokoro's
weights (about 330 MB) download from Hugging Face on the first run. A GPU is
used when torch sees one; the CPU works too, only slower.

Export the lines from the game, then render:

    cd path/to/lumberjack
    LINES_EXPORT=/tmp/spoken.json godot --headless --path . res://tools/check_lines.tscn
    ~/.cache/lumberjack-voice/venv/bin/python tools/narrate.py /tmp/spoken.json
    ~/.cache/lumberjack-voice/venv/bin/python tools/narrate.py --dry-run   # spoken forms only
    ~/.cache/lumberjack-voice/venv/bin/python tools/narrate.py --force     # after changing VOICE

Only lines whose clip is missing, or whose spoken form changed, are rendered.
Clips for lines that are no longer in the export are deleted.

tools/narration.json lists every line as {key, text, spoken, seconds}, where
`spoken` is exactly what the voice was given. To change how a line is read,
add it to SPOKEN below (or a name to PHONEMES) and run again: the line is
re-rendered on its own. Kokoro takes inline phonemes as [word](/fəˈnɛtɪks/),
in misaki's alphabet (Q is the British "oh" of "go", A the "ay" of "day").
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass

import numpy as np
import pyloudnorm
from scipy import ndimage, signal

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
DEFAULT_EXPORT = "/tmp/spoken.json"
DEFAULT_OUT = os.path.join(ROOT, "assets", "voice")
TABLE = os.path.join(ROOT, "tools", "narration.json")

SR = 24000             # Kokoro's own rate; the clips ship at it
TARGET_LUFS = -18.0
PEAK_DBTP = -2.0       # limiter ceiling; leaves room for the Vorbis encoder to stay under -1.5
MAX_PEAK_DBTP = -1.5
VORBIS_QUALITY = 3
LEAD_S = 0.06          # silence kept before the first word
TAIL_S = 0.20          # and after the last
FADE_S = 0.005


@dataclass(frozen=True)
class Voice:
    blend: tuple[tuple[str, float], ...]  # Kokoro speakers and their weights
    lang: str = "b"                       # "b" British English G2P, "a" American
    speed: float = 0.88
    pitch: float = -1.5                   # semitones, applied to the model's own pitch curve
    warmth_db: float = 2.0                # low shelf at 160 Hz
    high_cut: float = 9500.0              # soft (12 dB/octave) top end, Hz; 0 to skip
    size: float = 1.0                     # body: >1 rendered faster then slowed by this much (a bigger throat)
    fx: str = ""                          # "storm": a howl of wind and echo round the voice


# An old British storyteller: George's grain and accent, Michael's warmth, and a
# quarter of Santa for the years, sung 2.5 semitones lower by the model itself.
# Picked over seven other blends and settings by Whisper intelligibility, a
# UTMOS naturalness score, pitch and pace (about 125 Hz and 2.5 words a second).
VOICE = Voice(blend=(("bm_george", 0.5), ("am_michael", 0.25), ("am_santa", 0.25)), pitch=-2.5)

# Everyone else, by the name the game shows over their lines. Kept apart from the
# storyteller (none of them leans on his George and Santa) and from each other by
# blend, accent, pace, pitch and size.
CAST: dict[str, Voice] = {
    "": VOICE,
    # The crew. Barnaby warm and gravelly, Hilde clipped and clear, Pip high and
    # quick, Otto deep, slow and soft.
    "BARNABY": Voice(blend=(("bm_lewis", 0.55), ("am_onyx", 0.45)), speed=0.95, pitch=-0.5, warmth_db=2.5),
    "HILDE": Voice(blend=(("bf_emma", 0.7), ("bf_isabella", 0.3)), speed=1.0, pitch=-0.5, warmth_db=1.0),
    "PIP": Voice(blend=(("am_puck", 0.6), ("am_liam", 0.4)), lang="a", speed=1.06, pitch=3.5, warmth_db=0.0, size=0.94),
    "OTTO": Voice(blend=(("bm_daniel", 0.5), ("am_echo", 0.5)), speed=0.84, pitch=-3.0, warmth_db=3.0),
    # The storm village.
    "ELDER": Voice(blend=(("bm_fable", 0.6), ("bm_daniel", 0.4)), speed=0.86, pitch=-2.0, warmth_db=2.0),
    "MAUDE": Voice(blend=(("bf_isabella", 0.6), ("bf_lily", 0.4)), speed=0.92, pitch=-1.0, warmth_db=1.5),
    "BRAM": Voice(blend=(("am_adam", 0.6), ("bm_lewis", 0.4)), lang="a", speed=0.95, pitch=-1.0, warmth_db=2.0),
    "FENN": Voice(blend=(("bm_fable", 0.7), ("am_eric", 0.3)), speed=0.97, pitch=0.0, warmth_db=1.5),
    "NELL": Voice(blend=(("bf_alice", 0.6), ("af_nicole", 0.4)), speed=1.04, pitch=0.5, warmth_db=1.0),
    # The giants: big throats, slow and booming.
    "GUNNAR": Voice(blend=(("am_fenrir", 0.6), ("am_adam", 0.4)), lang="a", speed=0.92, pitch=-5.0, warmth_db=4.0, size=1.18),
    "CHIEF HALLDOR": Voice(blend=(("bm_fable", 0.5), ("am_onyx", 0.5)), speed=0.88, pitch=-5.5, warmth_db=5.0, size=1.26),
    "GIANT": Voice(blend=(("am_adam", 1.0),), lang="a", speed=0.9, pitch=-5.0, warmth_db=4.0, size=1.2),
    # The storm itself: wind in a chimney the size of a mountain.
    "THE OLD SQUALL": Voice(blend=(("am_echo", 0.5), ("am_fenrir", 0.5)), lang="a", speed=0.86, pitch=-7.0,
                            warmth_db=3.0, size=1.32, fx="storm"),
}


def voice_for(speaker: str) -> Voice:
    if speaker in CAST:
        return CAST[speaker]
    return CAST["GIANT"] if "GIANT" in speaker else CAST["BARNABY"]

# How long the voice rests on a punctuation mark inside a line, in seconds of silence.
# Left alone, Kokoro hurries through them (about 0.05 s at a comma, 0.1 s between
# sentences); a storyteller lets them breathe. Asking the model itself for longer
# marks only draws out the sound before them ("Twoooo, then"), so each line is read
# at its natural pace and the silence is cut in afterwards, at the quietest point of
# the mark. The line stays one utterance, so the intonation flows across its marks.
PAUSES = {",": 0.20, ":": 0.30, ";": 0.30, "—": 0.30, ".": 0.42, "!": 0.40, "?": 0.44, "…": 0.55}
FRAME = 600  # samples per Kokoro duration step (25 ms at 24 kHz)
# Kokoro holds the last sound of an exclaimed line for up to 0.4 s and closes it with
# a breathy release that reads as one more syllable ("Run!" comes out "runs").
# Capped at 0.25 s, the line still lingers on its last word, without the release.
LAST_SOUND_FRAMES = 10

# Names in sentence case, and the words whose reading is pinned (any case, and 's).
NAMES = ("Barnaby", "Hilde", "Pip", "Otto", "Moss", "Halldor", "Gunnar", "Stormcrag",
         "Maude", "Nell", "Bram", "Fenn", "Smudge", "Chief", "Elder")
PHONEMES = {
    "Hilde": "hˈɪldə",      # HIL-duh
    "Halldor": "hˈɔːldɔː",  # HALL-dor
    "Gunnar": "ɡˈʌnɑː",     # GUN-ar
    "Otto": "ˈɒtQ",         # OT-oh
    "ragged": "ɹˈæɡɪd",     # the British "a" came out as "rogged"
    "woodpile": "wˈʊdpˌIl", # WOOD-pile; without the second stress it slurs to "woodpull"
}

# Whole-line readings, keyed by the game text, for lines the rules don't read well.
SPOKEN: dict[str, str] = {
    "HAAA HA HA HA!": "Hahaha!",                       # spaced out, each "ha" reads as "hard"
    "WHEEEEEEEE!": "[Wheeee](/wiː/)!",                # stressed, it grows a second syllable
    "OOF!": "Oof…",                                    # "Oof!" grows an L: "Loof!", "Aloof!"
    "HOO HOO!": "Hoohoo!",                             # apart, the first reads as "To who?"
    "LEAN INTO THE WIND!": "Lean in to the wind!",     # "into" ran on: "laying into"
}


# --------------------------------------------------------------------------
# Text.
# --------------------------------------------------------------------------
def key_of(text: str, speaker: str = "") -> str:
    return hashlib.md5((text if speaker == "" else speaker + "|" + text).encode("utf-8")).hexdigest()[:12]


def normalise(text: str) -> str:
    """Game text (all capitals) to what the voice reads: sentence case, names, pauses."""
    if text in SPOKEN:
        return SPOKEN[text]
    s = re.sub(r"\.{3,}", "…", text.strip()).lower()
    s = s.lstrip("… ")  # a line that opens on "..." just starts a beat late
    s = re.sub(r"(^|[.!?]\s+)([a-z])", lambda m: m.group(1) + m.group(2).upper(), s)
    s = re.sub(r"\bi\b(?=$|[\s,.!?…:']|'[a-z])", "I", s)
    s = re.sub(r"\bold squall\b", "Old Squall", s)
    s = re.sub(r"\bsquall\b(?!s)", "Squall", s)
    for name in NAMES:
        s = re.sub(rf"\b{name.lower()}\b", name, s)
    for name, ps in PHONEMES.items():
        s = re.sub(rf"\b{name}('s)?\b", lambda m: f"[{m.group(0)}](/{ps}{'z' if m.group(1) else ''}/)", s, flags=re.I)
    return s


def pause_marks(tokens: list[str]) -> list[tuple[int, int, float]]:
    """(first, last, seconds) for each run of punctuation tokens inside the line ("…?"
    is one rest, as long as its longest mark). The line's closing marks get none:
    their silence is trimmed anyway."""
    end = len(tokens)
    while end and (tokens[end - 1] in PAUSES or tokens[end - 1] == " "):
        end -= 1
    marks, i = [], 0
    while i < end:
        if tokens[i] in PAUSES:
            j = i
            while j < end and tokens[j] in PAUSES:
                j += 1
            marks.append((i, j - 1, max(PAUSES[t] for t in tokens[i:j])))
            i = j
        else:
            i += 1
    return marks


# --------------------------------------------------------------------------
# Audio.
# --------------------------------------------------------------------------
def active_span(x: np.ndarray, floor_db: float = -42.0) -> tuple[int, int]:
    """First and last sample of speech: 20 ms frames above floor_db relative to the loudest."""
    hop, win = SR // 200, SR // 50
    if len(x) < win:
        return 0, len(x)
    frames = np.lib.stride_tricks.sliding_window_view(x, win)[::hop]
    rms = np.sqrt(np.mean(frames ** 2, axis=1) + 1e-12)
    on = np.nonzero(20 * np.log10(rms / rms.max()) > floor_db)[0]
    return int(on[0] * hop), int(min(len(x), on[-1] * hop + win))


def fade(x: np.ndarray) -> np.ndarray:
    """5 ms in and out, so a cut never clicks."""
    n = min(int(FADE_S * SR), len(x) // 2)
    x = x.copy()
    x[:n] *= np.linspace(0.0, 1.0, n)
    x[len(x) - n:] *= np.linspace(1.0, 0.0, n)
    return x


def open_pauses(x: np.ndarray, tokens: list[str], dur: np.ndarray) -> np.ndarray:
    """Cuts PAUSES worth of silence into the line at each punctuation mark. dur holds
    the frames per token, with the model's padding token at each end. The cut goes at
    the quietest 2.5 ms step between the mark's first frame and the next word, less
    whatever silence is already there."""
    starts = np.concatenate([[0], np.cumsum(dur)]) * FRAME
    hop, win = SR // 400, SR // 100
    rms = np.sqrt(ndimage.uniform_filter1d(x ** 2, win)[::hop] + 1e-12)
    quiet = rms < rms.max() * 10 ** (-40 / 20)
    cuts = []
    for first, last, seconds in pause_marks(tokens):
        if last + 1 < len(tokens) and tokens[last + 1] == " ":
            last += 1
        a = max(0, starts[first + 1] - FRAME) // hop
        b = min(len(x), starts[last + 2] + FRAME) // hop
        if b <= a:
            continue
        p = a + int(np.argmin(rms[a:b]))
        lo, hi = p, p
        while lo > 0 and quiet[lo - 1]:
            lo -= 1
        while hi < len(quiet) - 1 and quiet[hi + 1]:
            hi += 1
        have = (hi - lo) * hop / SR if quiet[p] else 0.0
        cuts.append((p * hop, max(0.0, seconds - have)))
    edge = int(0.006 * SR)
    for at, seconds in sorted(cuts, reverse=True):
        x = x.copy()
        x[max(0, at - edge): at] *= np.linspace(1.0, 0.0, at - max(0, at - edge))
        x[at: at + edge] *= np.linspace(0.0, 1.0, len(x[at: at + edge]))
        x = np.concatenate([x[:at], np.zeros(int(seconds * SR)), x[at:]])
    return x


def biquad(x: np.ndarray, kind: str, f: float, gain_db: float = 0.0, q: float = 0.707) -> np.ndarray:
    """RBJ cookbook low shelf or low pass."""
    w = 2 * np.pi * f / SR
    cw, alpha, a = np.cos(w), np.sin(w) / (2 * q), 10 ** (gain_db / 40)
    if kind == "lowpass":
        b = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2]
        d = [1 + alpha, -2 * cw, 1 - alpha]
    else:  # lowshelf
        sq = 2 * np.sqrt(a) * alpha
        b = [a * ((a + 1) - (a - 1) * cw + sq), 2 * a * ((a - 1) - (a + 1) * cw), a * ((a + 1) - (a - 1) * cw - sq)]
        d = [(a + 1) + (a - 1) * cw + sq, -2 * ((a - 1) + (a + 1) * cw), (a + 1) + (a - 1) * cw - sq]
    return signal.lfilter(b, d, x)


def true_peak_db(x: np.ndarray) -> float:
    return 20 * np.log10(np.max(np.abs(signal.resample_poly(x, 4, 1))) + 1e-12)


def limit(x: np.ndarray, ceiling_db: float) -> np.ndarray:
    """Lookahead peak limiter on 4x-oversampled peaks; transparent when nothing pokes out."""
    ceiling = 10 ** (ceiling_db / 20)
    over = np.abs(signal.resample_poly(x, 4, 1))[: len(x) * 4]
    peaks = np.pad(over, (0, len(x) * 4 - len(over))).reshape(-1, 4).max(axis=1)
    need = np.minimum(1.0, ceiling / np.maximum(peaks, 1e-12))
    if need.min() >= 1.0:
        return x
    w = int(0.004 * SR)  # 4 ms each side
    gain = ndimage.minimum_filter1d(need, 2 * w + 1)
    gain = ndimage.uniform_filter1d(gain, w + 1)
    return x * gain


def master(x: np.ndarray) -> np.ndarray:
    """Trims to 60 ms before and 200 ms after the speech, fades, sets loudness and peak."""
    a, b = active_span(x)
    lead, tail = int(LEAD_S * SR), int(TAIL_S * SR)
    n = lead + (b - a) + tail
    x = np.concatenate([np.zeros(max(0, lead - a)), x[max(0, a - lead): b + tail]])
    x = fade(np.pad(x, (0, max(0, n - len(x))))[:n])
    meter = pyloudnorm.Meter(SR)
    for _ in range(4):
        x = limit(x * 10 ** ((TARGET_LUFS - meter.integrated_loudness(x)) / 20), PEAK_DBTP)
        if abs(meter.integrated_loudness(x) - TARGET_LUFS) < 0.1:
            break
    return x


def encode(x: np.ndarray, path: str) -> None:
    """Writes mono Vorbis, re-limiting if the encoder pushes a peak past MAX_PEAK_DBTP."""
    ceiling = PEAK_DBTP
    while True:
        data = np.clip(x, -1.0, 1.0).astype("<f4").tobytes()
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
             "-c:a", "libvorbis", "-q:a", str(VORBIS_QUALITY), "-map_metadata", "-1",
             "-fflags", "+bitexact", "-flags:a", "+bitexact", path],
            input=data, check=True)
        if true_peak_db(decode(path)) <= MAX_PEAK_DBTP or ceiling < -6:
            return
        ceiling -= 0.5
        x = limit(x, ceiling)


def decode(path: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<f4").astype(np.float64)


def storm(x: np.ndarray) -> np.ndarray:
    """The Old Squall: its words come out of a howl. Wind under them, swelling
    with the voice, and the voice thrown back off the mountain twice."""
    rng = np.random.default_rng(7)
    env = ndimage.uniform_filter1d(np.abs(x), SR // 20)
    env /= env.max() + 1e-9
    wind = signal.lfilter(*signal.butter(2, [180 / (SR / 2), 900 / (SR / 2)], "band"), rng.standard_normal(len(x)))
    wind *= 0.05 + 0.25 * env
    out = x + wind * np.abs(x).max() * 0.35
    pad = int(0.5 * SR)
    out = np.concatenate([out, np.zeros(pad)])
    for delay, gain in ((0.11, 0.32), (0.23, 0.18), (0.37, 0.09)):
        d = int(delay * SR)
        echo = biquad(np.concatenate([np.zeros(d), x]), "lowpass", 1800.0)[: len(out)]
        out[: len(echo)] += echo * gain
    return out


# --------------------------------------------------------------------------
# The voice.
# --------------------------------------------------------------------------
class Narrator:
    REPO = "hexgrad/Kokoro-82M"

    def __init__(self, voice: Voice = VOICE, device: str | None = None):
        import torch
        from kokoro import KModel, KPipeline

        self.torch = torch
        self.KPipeline = KPipeline
        device = device or ("cuda" if torch.cuda.is_available() else "cpu")
        self.model = KModel(repo_id=self.REPO).to(device).eval()
        self.pipes: dict = {}
        self.use(voice)

    def use(self, voice: Voice) -> None:
        if voice.lang not in self.pipes:
            self.pipes[voice.lang] = self.KPipeline(lang_code=voice.lang, repo_id=self.REPO, model=False)
        self.g2p = self.pipes[voice.lang]
        packs = [self.g2p.load_single_voice(name) * w for name, w in voice.blend]
        self.voice, self.pack = voice, (sum(packs) / sum(w for _, w in voice.blend)).float()

    def phonemes(self, spoken: str) -> str:
        return " ".join(r.phonemes for r in self.g2p(spoken, split_pattern=None) if r.phonemes)

    def speak(self, ps: str) -> np.ndarray:
        """Kokoro's own inference (KModel.forward_with_tokens), with the pitch reshaped
        before the vocoder and the pauses opened up after it."""
        torch, m = self.torch, self.model
        tokens = [p for p in ps if p in m.vocab][: m.context_length - 2]
        ids = torch.LongTensor([[0, *(m.vocab[p] for p in tokens), 0]]).to(m.device)
        ref = self.pack[len(tokens) - 1].to(m.device)
        style = ref[:, 128:]
        n = torch.full((1,), ids.shape[-1], device=m.device, dtype=torch.long)
        mask = torch.zeros_like(ids, dtype=torch.bool)
        with torch.no_grad():
            d_en = m.bert_encoder(m.bert(ids, attention_mask=(~mask).int())).transpose(-1, -2)
            d = m.predictor.text_encoder(d_en, style, n, mask)
            h, _ = m.predictor.lstm(d)
            frames = torch.sigmoid(m.predictor.duration_proj(h)).sum(axis=-1) / (self.voice.speed * self.voice.size)
            dur = torch.round(frames).clamp(min=1).long().squeeze()
            last = len(tokens)  # the line's last sound, before its closing marks (ids are padded by one)
            while last and (tokens[last - 1] in PAUSES or tokens[last - 1] == " "):
                last -= 1
            dur[last] = dur[last].clamp(max=LAST_SOUND_FRAMES)
            idx = torch.repeat_interleave(torch.arange(ids.shape[1], device=m.device), dur)
            aln = torch.zeros((ids.shape[1], idx.shape[0]), device=m.device)
            aln[idx, torch.arange(idx.shape[0])] = 1
            aln = aln.unsqueeze(0)
            f0, energy = m.predictor.F0Ntrain(d.transpose(-1, -2) @ aln, style)
            f0 = self.shape_pitch(f0)
            audio = m.decoder(m.text_encoder(ids, n, mask) @ aln, f0, energy, ref[:, :128])
        x = audio.squeeze().cpu().numpy().astype(np.float64)
        return open_pauses(x, tokens, dur.cpu().numpy())

    def shape_pitch(self, f0):
        """Lowers the predicted melody before the vocoder sings it. The vocoder keeps the
        voice's own throat, so this ages it cleanly where a pitch shifter would smear it."""
        # (A big body is slowed down afterwards, which lowers the note too: sing
        # it that much higher here, so `pitch` is the note that is heard.)
        return f0 * 2.0 ** (self.voice.pitch / 12.0) * self.voice.size

    def read(self, spoken: str, seed: int = 0) -> np.ndarray:
        """Speaks one line, then ages and warms it."""
        self.torch.manual_seed(seed)
        x = self.speak(self.phonemes(spoken))
        v = self.voice
        if v.size != 1.0:
            # Played back slower (or quicker): the whole throat grows (or shrinks).
            up, down = int(round(v.size * 100)), 100
            x = signal.resample_poly(x, up, down)
        if v.fx == "storm":
            x = storm(x)
        if v.warmth_db:
            x = biquad(x, "lowshelf", 160.0, v.warmth_db)
        if v.high_cut:
            x = biquad(x, "lowpass", v.high_cut)
        return x


# --------------------------------------------------------------------------
def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("export", nargs="?", default=DEFAULT_EXPORT, help="the JSON check_lines.tscn writes")
    parser.add_argument("--out", default=DEFAULT_OUT)
    parser.add_argument("--force", action="store_true", help="render every line again")
    parser.add_argument("--dry-run", action="store_true", help="print the spoken forms and stop")
    parser.add_argument("--device", help="cuda or cpu (default: cuda when available)")
    args = parser.parse_args()

    with open(args.export, encoding="utf-8") as f:
        lines = json.load(f)
    for line in lines:
        line.setdefault("speaker", "")
        if key_of(line["text"], line["speaker"]) != line["key"]:
            sys.exit(f"key mismatch for {line['text']!r}: {line['key']} != {key_of(line['text'], line['speaker'])}")
    spoken = {l["key"]: normalise(l["text"]) for l in lines}
    voices = {l["key"]: repr(voice_for(l["speaker"])) for l in lines}
    if args.dry_run:
        for l in lines:
            print(f"{l['key']}  {l['speaker'] or 'STORYTELLER':14} {spoken[l['key']]}")
        return

    previous = {}
    if os.path.exists(TABLE):
        with open(TABLE, encoding="utf-8") as f:
            previous = {r["key"]: r for r in json.load(f)}
    os.makedirs(args.out, exist_ok=True)

    def clip(key: str) -> str:
        return os.path.join(args.out, key + ".ogg")

    def stale(l: dict) -> bool:
        was = previous.get(l["key"], {})
        # (A storyteller's clip from before the cast has no voice noted: it is his.)
        return was.get("spoken") != spoken[l["key"]] or was.get("voice", voices[l["key"]] if l["speaker"] == "" else None) != voices[l["key"]]

    todo = [l for l in lines if args.force or not os.path.exists(clip(l["key"])) or stale(l)]
    todo.sort(key=lambda l: l["speaker"])
    print(f"{len(lines)} lines, {len(todo)} to render")

    seconds = {k: r["seconds"] for k, r in previous.items()}
    if todo:
        narrator = Narrator(device=args.device)
        for i, l in enumerate(todo, 1):
            key = l["key"]
            v = voice_for(l["speaker"])
            if narrator.voice != v:
                narrator.use(v)
            x = master(narrator.read(spoken[key], seed=int(key, 16) % 2**31))
            encode(x, clip(key))
            seconds[key] = round(len(x) / SR, 2)
            print(f"[{i}/{len(todo)}] {key} {l['speaker'] or 'STORYTELLER':14} {seconds[key]:5.2f}s  {spoken[key]}")

    keep = {l["key"] for l in lines}
    for name in sorted(os.listdir(args.out)):
        m = re.fullmatch(r"([0-9a-f]{12})\.ogg(\.import)?", name)
        if m and m.group(1) not in keep:
            os.remove(os.path.join(args.out, name))
            print(f"removed {name}")

    table = [{"key": l["key"], "speaker": l["speaker"], "text": l["text"], "spoken": spoken[l["key"]],
              "voice": voices[l["key"]], "seconds": seconds[l["key"]]}
             for l in sorted(lines, key=lambda l: l["key"])]
    with open(TABLE, "w", encoding="utf-8") as f:
        json.dump(table, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print(f"wrote {TABLE}")


if __name__ == "__main__":
    sys.exit(main())
