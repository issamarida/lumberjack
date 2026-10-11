#!/usr/bin/env python3
"""Composes the Homeward Bough soundtrack: a slow, swung lo-fi chiptune loop.

Everything is synthesised from scratch with NES-flavoured voices (pulse waves,
a 4-bit triangle bass, LFSR-style noise drums), then run through a little
"cassette" chain: tape wobble, warm low-pass, soft saturation, vinyl crackle.

The loop is rendered once, offline, so the game spends zero CPU on music.

    python3 tools/compose_music.py            # writes assets/music/canopy_lofi.ogg
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 32000
BPM = 76.0
BEAT = 60.0 / BPM
BAR_BEATS = 4
SWING = 0.085          # how late the off-beat eighths land (fraction of a beat)
TAIL_BARS = 2          # rendered past the loop end, then wrapped onto the start

rng = np.random.default_rng(1977)

# --------------------------------------------------------------------------
# Harmony: two eight-bar progressions in F major. (arp voicing, bass root)
# --------------------------------------------------------------------------
CHORDS = {
    "Fmaj7": ([65, 69, 72, 76], 41),
    "Em7": ([64, 67, 71, 74], 40),
    "Dm7": ([62, 65, 69, 72], 38),
    "Cmaj7": ([60, 64, 67, 71], 36),
    "Bbmaj7": ([58, 62, 65, 69], 46),
    "Am7": ([57, 60, 64, 67], 45),
    "Gm7": ([55, 58, 62, 65], 43),
    "C7sus": ([60, 65, 67, 70], 36),
    "C7": ([60, 64, 67, 70], 36),
}
PROG_A = ["Fmaj7", "Em7", "Dm7", "Cmaj7", "Bbmaj7", "Am7", "Gm7", "C7sus"]
PROG_B = ["Dm7", "Bbmaj7", "Fmaj7", "Cmaj7", "Dm7", "Bbmaj7", "Gm7", "C7"]

# Melodies: per bar, a list of (beat, length, midi).
MELODY_A = [
    [(1.0, 0.5, 69), (1.5, 0.5, 72), (2.0, 1.5, 76), (3.5, 0.5, 74)],
    [(0.0, 1.0, 76), (1.0, 0.5, 74), (1.5, 0.5, 71), (2.0, 1.5, 67)],
    [(0.0, 0.5, 65), (0.5, 0.5, 69), (1.0, 1.0, 72), (2.0, 0.5, 74), (2.5, 0.5, 72), (3.0, 1.0, 69)],
    [(0.0, 2.5, 67), (3.0, 0.5, 64), (3.5, 0.5, 67)],
    [(0.0, 0.5, 69), (0.5, 0.5, 70), (1.0, 1.0, 74), (2.0, 1.0, 77), (3.0, 0.5, 76), (3.5, 0.5, 74)],
    [(0.0, 1.5, 72), (1.5, 0.5, 69), (2.0, 0.5, 67), (2.5, 1.5, 64)],
    [(0.0, 0.5, 74), (0.5, 0.5, 77), (1.0, 0.5, 74), (1.5, 0.5, 70), (2.0, 1.0, 69), (3.0, 1.0, 67)],
    [(0.0, 0.5, 67), (0.5, 0.5, 69), (1.0, 2.5, 72)],
]
MELODY_B = [
    [(0.0, 3.0, 69), (3.0, 1.0, 72)],
    [(0.0, 2.0, 74), (2.0, 1.0, 77), (3.0, 1.0, 76)],
    [(0.0, 3.0, 72), (3.0, 1.0, 69)],
    [(0.0, 4.0, 67)],
    [(0.0, 1.5, 77), (1.5, 0.5, 76), (2.0, 2.0, 74)],
    [(0.0, 1.0, 74), (1.0, 1.0, 72), (2.0, 2.0, 69)],
    [(0.0, 1.0, 70), (1.0, 1.0, 69), (2.0, 1.0, 67), (3.0, 1.0, 65)],
    [(0.0, 1.0, 64), (1.0, 1.0, 67), (2.0, 1.0, 70), (3.0, 1.0, 72)],
]

# Song form: (progression, melody, flags). Four sections, 32 bars, loops forever.
SECTIONS = [
    (PROG_A, None, {"drums_from": 4, "pad": True}),
    (PROG_A, MELODY_A, {"drums_from": 0, "pad": False}),
    (PROG_B, MELODY_B, {"drums_from": 0, "pad": True, "soft_hats": True}),
    (PROG_A, MELODY_A, {"drums_from": 0, "pad": True, "lead_up": True}),
]
LOOP_BARS = sum(len(s[0]) for s in SECTIONS)


def midi_hz(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69.0) / 12.0)


def swing(beat: float) -> float:
    """Maps a straight beat position onto a lazily swung one."""
    whole = np.floor(beat)
    f = beat - whole
    s = SWING
    if f < 0.5:
        f2 = f * (0.5 + s) / 0.5
    else:
        f2 = 0.5 + s + (f - 0.5) * (0.5 - s) / 0.5
    return (whole + f2) * BEAT


def tape(t: np.ndarray) -> np.ndarray:
    """Slow, slightly uneven tape-speed wobble applied to every pitched voice."""
    return 1.0 + 0.0028 * np.sin(2 * np.pi * 0.33 * t) + 0.0011 * np.sin(2 * np.pi * 1.7 * t + 1.3)


def envelope(n: int, attack: float, release: float, decay: float = 0.0, sustain: float = 1.0) -> np.ndarray:
    t = np.arange(n) / SR
    dur = n / SR
    env = np.ones(n)
    if attack > 0:
        env *= np.clip(t / attack, 0.0, 1.0)
    if decay > 0:
        env *= sustain + (1.0 - sustain) * np.exp(-np.maximum(t - attack, 0.0) / decay)
    if release > 0:
        env *= np.clip((dur - t) / release, 0.0, 1.0)
    return env


def oscillate(kind: str, freq: float, start: float, dur: float, duty: float = 0.5, vibrato: float = 0.0) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = start + np.arange(n) / SR
    f = freq * tape(t)
    if vibrato > 0:
        ramp = np.clip((t - start - 0.18) / 0.25, 0.0, 1.0)
        f = f * (1.0 + vibrato * ramp * np.sin(2 * np.pi * 5.2 * t))
    phase = np.cumsum(f) / SR
    p = phase % 1.0
    if kind == "pulse":
        return np.where(p < duty, 1.0, -1.0)
    if kind == "tri":  # NES-style 4-bit stepped triangle
        tri = 4.0 * np.abs(p - 0.5) - 1.0
        return np.round(tri * 7.5) / 7.5
    if kind == "sine":
        return np.sin(2 * np.pi * phase)
    raise ValueError(kind)


def lfsr_noise(n: int, hold: int) -> np.ndarray:
    """Sample-and-hold noise: crunchy like an 8-bit noise channel."""
    steps = rng.choice([-1.0, 1.0], size=n // hold + 2)
    return np.repeat(steps, hold)[:n]


def lowpass(x: np.ndarray, cutoff: float, taps: int = 63) -> np.ndarray:
    fc = cutoff / SR
    k = np.arange(taps) - (taps - 1) / 2
    h = np.sinc(2 * fc * k) * np.blackman(taps)
    h /= h.sum()
    return np.convolve(x, h, mode="same")


class Track:
    def __init__(self, length: int):
        self.buf = np.zeros(length)

    def add(self, start_s: float, signal: np.ndarray, gain: float) -> None:
        i = int(start_s * SR)
        j = min(len(self.buf), i + len(signal))
        if j > i:
            self.buf[i:j] += signal[: j - i] * gain


def main() -> None:
    out_dir = os.path.join(os.path.dirname(__file__), "..", "assets", "music")
    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.abspath(os.path.join(out_dir, "canopy_lofi.ogg"))

    loop_s = LOOP_BARS * BAR_BEATS * BEAT
    total = int((loop_s + TAIL_BARS * BAR_BEATS * BEAT) * SR)
    arp, bass, pad, lead, drums = (Track(total) for _ in range(5))

    bar = 0
    for prog, melody, flags in SECTIONS:
        for i, name in enumerate(prog):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS
            lift = 12 if flags.get("lead_up") and i % 2 == 1 else 0

            # Arpeggio: soft 25% pulse, lazy eighths.
            pattern = [0, 2, 1, 3, 2, 1, 3, 2] if i % 2 == 0 else [0, 1, 2, 3, 1, 2, 3, 1]
            for k, idx in enumerate(pattern):
                st = swing(b0 + k * 0.5)
                tone = oscillate("pulse", midi_hz(notes[idx] + lift), st, 0.42 * BEAT, duty=0.25)
                arp.add(st, tone * envelope(len(tone), 0.004, 0.06, decay=0.16, sustain=0.35), 0.11 if k % 2 == 0 else 0.08)

            # Bass: stepped triangle, a little walk.
            for beat, length, step in [(0.0, 1.25, 0), (1.5, 0.45, 7), (2.5, 0.9, 0), (3.5, 0.45, 12)]:
                st = swing(b0 + beat)
                tone = oscillate("tri", midi_hz(root + step), st, length * BEAT)
                bass.add(st, tone * envelope(len(tone), 0.004, 0.04), 0.42)

            # Pad: two detuned pulses, very slow attack, buried under a low-pass.
            if flags.get("pad"):
                st = swing(b0)
                for m in notes[:3]:
                    for duty, det in ((0.125, 0.0), (0.5, 0.07)):
                        tone = oscillate("pulse", midi_hz(m - 12 + det), st, BAR_BEATS * BEAT, duty=duty)
                        pad.add(st, tone * envelope(len(tone), 0.45, 0.6), 0.03)

            # Lead melody.
            if melody:
                for beat, length, m in melody[i]:
                    st = swing(b0 + beat)
                    dur = length * BEAT * 0.92
                    up = 12 if flags.get("lead_up") else 0
                    tone = oscillate("pulse", midi_hz(m + up), st, dur, duty=0.125 if up else 0.5, vibrato=0.006)
                    lead.add(st, tone * envelope(len(tone), 0.01, 0.09, decay=0.5, sustain=0.6), 0.11 if up else 0.13)
                    if up:  # warm lower harmony when the melody climbs
                        harm = oscillate("pulse", midi_hz(m - 3), st, dur, duty=0.5, vibrato=0.004)
                        lead.add(st, harm * envelope(len(harm), 0.02, 0.09, decay=0.5, sustain=0.6), 0.06)

            # Drums: boom-bap, but sleepy.
            if i >= flags.get("drums_from", 0):
                for beat in (0.0, 2.5) + ((3.75,) if i % 4 == 3 else ()):
                    n = int(0.28 * SR)
                    t = np.arange(n) / SR
                    f = 48.0 + 95.0 * np.exp(-t * 32.0)
                    kick = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 10.0)
                    drums.add(swing(b0 + beat), kick, 0.55)
                for beat in (1.0, 3.0):
                    n = int(0.2 * SR)
                    t = np.arange(n) / SR
                    body = np.sin(2 * np.pi * 185.0 * t) * np.exp(-t * 28.0)
                    snare = lowpass(lfsr_noise(n, 3), 3800, 31) * np.exp(-t * 17.0)
                    drums.add(swing(b0 + beat), body * 0.6 + snare, 0.2)
                hat_gain = 0.035 if flags.get("soft_hats") else 0.055
                for k in range(8):
                    n = int(0.045 * SR)
                    t = np.arange(n) / SR
                    noise = lfsr_noise(n, 1)
                    hat = (noise - lowpass(noise, 6000, 31)) * np.exp(-t * 70.0)
                    drums.add(swing(b0 + k * 0.5), hat, hat_gain * (1.0 if k % 2 == 0 else 0.6))
            elif flags.get("drums_from", 0) > 0:
                # Intro bars: just a whisper of hats.
                for k in range(0, 8, 2):
                    n = int(0.04 * SR)
                    t = np.arange(n) / SR
                    noise = lfsr_noise(n, 1)
                    drums.add(swing(b0 + k * 0.5 + 0.5), (noise - lowpass(noise, 6000, 31)) * np.exp(-t * 80.0), 0.025)
            bar += 1

    # Per-bus colour.
    arp_bus = lowpass(arp.buf, 2200)
    pad_bus = lowpass(pad.buf, 1100)
    lead_bus = lowpass(lead.buf, 3400)
    echo = int(0.75 * BEAT * SR)  # dotted-eighth-ish echo on the lead
    lead_wet = lead_bus.copy()
    lead_wet[echo:] += lead_bus[:-echo] * 0.32
    lead_wet[2 * echo:] += lead_bus[: -2 * echo] * 0.12
    room = pad_bus + arp_bus
    for delay, gain in ((0.031, 0.25), (0.053, 0.18), (0.079, 0.12), (0.113, 0.08)):
        d = int(delay * SR)
        room[d:] += (pad_bus + arp_bus)[:-d] * gain

    mix = room + lowpass(bass.buf, 1800) + lead_wet + lowpass(drums.buf, 7000)

    # Vinyl: crackle and a breath of hiss.
    crackle = np.zeros(total)
    for pos in rng.integers(0, total - 4, size=int(total / SR * 7)):
        amp = rng.uniform(0.01, 0.06) * rng.choice([-1, 1])
        crackle[pos: pos + 3] += amp * np.array([1.0, -0.6, 0.25])
    mix += lowpass(crackle, 5000, 15) + lowpass(rng.normal(0, 0.004, total), 2500, 31)

    # Wrap the tail over the head so the loop is seamless.
    loop_n = int(loop_s * SR)
    looped = mix[:loop_n].copy()
    tail = mix[loop_n:]
    looped[: len(tail)] += tail

    # Cassette master: warm low-pass, gentle saturation, 10-bit grit.
    looped = lowpass(looped, 6500)
    looped = np.tanh(1.3 * looped) / np.tanh(1.3)
    looped /= np.max(np.abs(looped)) / 0.84
    looped = np.round(looped * 512.0) / 512.0

    pcm = (looped * 32767).astype("<i2")
    with tempfile.TemporaryDirectory() as tmp:
        wav_path = os.path.join(tmp, "loop.wav")
        with wave.open(wav_path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "3", out_path],
            check=True,
        )
    print(f"wrote {out_path}  ({loop_s:.1f}s loop, {os.path.getsize(out_path) // 1024} KiB)")


if __name__ == "__main__":
    sys.exit(main())
