#!/usr/bin/env python3
"""Composes the Lumber Journey soundtrack: one lo-fi chiptune loop per level.

Everything is synthesised from scratch with NES-flavoured voices (pulse waves,
a 4-bit triangle bass, LFSR-style noise drums), then run through a little
"cassette" chain: tape wobble, warm low-pass, soft saturation, vinyl crackle.

Every loop grows from one theme, the canopy tune in F major (its two
progressions and two melodies below). Each level re-arranges it: the storm
sings it a diatonic third lower, which turns F major into D minor; the village
plays it as folk triads; the waterfall climbs it in octaves; the dream drifts
it through echoes; the frost pass rings it on a music box under the northern
lights, then the avalanche sleds its head downhill at twice the speed; the
squall, the boss, gallops through the storm's D minor; and the finale brings
it home with everything at once.

The two boss fights are adaptive: their loops are rendered as stems (STEMS)
the game fades in and out as the fight goes. The Old Squall's storm gains its
theme, then a fury for the gale and a howl for the tempest, and whenever its
eye opens the home theme's sparkle breaks through; Chief Halldor's challenge
runs straight on from the giants' own loop and adds war drums, then horns,
wave by wave.

The loops are rendered once, offline, so the game spends zero CPU on music.
Names and tempos must match Audio.TRACKS in scripts/autoload/audio.gd.

    python3 tools/compose_music.py               # every campaign loop
    python3 tools/compose_music.py dream frost   # just these
    python3 tools/compose_music.py canopy        # the original theme
    python3 tools/compose_music.py all --out /tmp/music

`all` leaves canopy_lofi.ogg alone: it shipped first, and the other loops are
mastered to its loudness. Rendering it by name reproduces the same audio.
"""

from __future__ import annotations

import argparse
import functools
import os
import subprocess
import sys
import tempfile
import wave
from typing import Callable, NamedTuple

import numpy as np

SR = 32000             # sample rate; render() sets it per loop (dream runs at 48 kHz)
BAR_BEATS = 4
TAIL_BARS = 2          # rendered past the loop end, then wrapped onto the start
TARGET_RMS_DB = -10.65 # loudness of canopy_lofi.ogg; the campaign loops are mastered to it
MAX_DRIVE = 2.4        # most saturation the master may use to get there

rng = np.random.default_rng(1977)  # reseeded per loop, so each one renders the same way alone
# Rendering a boss fight's stems (see STEMS): the loops then add the layers that
# only the fight plays (the Squall's eye bells and howl, the moot's war drums
# and horns), and mixdown() keeps every bus apart.
EXTRA_LAYERS = False
BUS_OUT: dict[str, np.ndarray] = {}

# --------------------------------------------------------------------------
# The theme. (arp voicing, bass root) for every chord any loop uses.
# --------------------------------------------------------------------------
CHORDS = {
    # The canopy's own chords.
    "Fmaj7": ([65, 69, 72, 76], 41),
    "Em7": ([64, 67, 71, 74], 40),
    "Dm7": ([62, 65, 69, 72], 38),
    "Cmaj7": ([60, 64, 67, 71], 36),
    "Bbmaj7": ([58, 62, 65, 69], 46),
    "Am7": ([57, 60, 64, 67], 45),
    "Gm7": ([55, 58, 62, 65], 43),
    "C7sus": ([60, 65, 67, 70], 36),
    "C7": ([60, 64, 67, 70], 36),
    # Plain triads: the village's folk band and the giants' oom-pah.
    "F": ([65, 69, 72, 77], 41),
    "Dm": ([62, 65, 69, 74], 38),
    "C": ([60, 64, 67, 72], 36),
    "Bb": ([58, 62, 65, 70], 46),
    "Am": ([57, 60, 64, 69], 45),
    "Gm": ([55, 58, 62, 67], 43),
    "F/A": ([57, 60, 65, 69], 45),
    "F/C": ([60, 65, 69, 72], 48),
    "Bdim7": ([59, 62, 65, 68], 47),
    # D minor: the storm.
    "A7": ([57, 61, 64, 67], 45),
    "Em7b5": ([64, 67, 70, 74], 40),
    # Colours: the falls' open chords, the dream's and the frost's.
    "Fadd9": ([65, 67, 69, 72], 41),
    "Bbadd9": ([58, 60, 62, 65], 46),
    "Csus": ([60, 65, 67, 72], 36),
    "Dm9": ([62, 65, 69, 76], 38),
    "Dbmaj7": ([61, 65, 68, 72], 37),
    "Bbm6": ([58, 61, 65, 67], 46),
    "Bbmaj7/F": ([58, 62, 65, 69], 41),  # Bbmaj7 over a held F: the frost's wide-open night
}
PROG_A = ["Fmaj7", "Em7", "Dm7", "Cmaj7", "Bbmaj7", "Am7", "Gm7", "C7sus"]
PROG_B = ["Dm7", "Bbmaj7", "Fmaj7", "Cmaj7", "Dm7", "Bbmaj7", "Gm7", "C7"]
TRIADS_A = ["F", "Em7", "Dm", "C", "Bb", "Am", "Gm", "C7"]  # PROG_A as plain chords (Em7 keeps the tune's B)
TRIADS_B = ["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "C7"]   # PROG_B likewise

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
# The counter-melody under MELODY_A: each chord's seventh, falling a step a bar.
# The frost's campfire hums it; the finale gives it a horn.
COUNTER_A = [
    [(0.0, 2.0, 64), (2.0, 1.0, 60), (3.0, 1.0, 62)],
    [(0.0, 2.0, 62), (2.0, 1.0, 59), (3.0, 1.0, 60)],
    [(0.0, 2.0, 60), (2.0, 1.0, 57), (3.0, 1.0, 59)],
    [(0.0, 2.0, 59), (2.0, 2.0, 55)],
    [(0.0, 2.0, 57), (2.0, 1.0, 53), (3.0, 1.0, 55)],
    [(0.0, 2.0, 55), (2.0, 1.0, 52), (3.0, 1.0, 53)],
    [(0.0, 2.0, 53), (2.0, 1.0, 50), (3.0, 1.0, 52)],
    [(0.0, 2.0, 53), (2.0, 2.0, 52)],
]

F_MAJOR = (0, 2, 4, 5, 7, 9, 10)    # pitch classes of F major, which are also D natural minor
F_LYDIAN = (0, 2, 4, 5, 7, 9, 11)   # F major with the B natural the theme's Em7 bar borrows
D_HARMONIC = (1, 2, 4, 5, 7, 9, 10) # D minor with its C# leading tone, for the A7 bars


@functools.lru_cache(maxsize=None)
def _ladder(scale: tuple[int, ...]) -> tuple[int, ...]:
    return tuple(n for n in range(128) if n % 12 in scale)


def diatonic(m: int, steps: int, scale: tuple[int, ...] = F_MAJOR) -> int:
    """Moves a MIDI note `steps` degrees along `scale` (notes off the scale snap down first)."""
    ladder = _ladder(scale)
    i = max(k for k, n in enumerate(ladder) if n <= m)
    return ladder[i + steps]


def shifted(tune: list, steps: int, scale: tuple[int, ...] = F_MAJOR) -> list:
    """A whole melody moved along the scale: -2 is the harmony a third below."""
    return [[(b, l, diatonic(m, steps, scale)) for b, l, m in bar] for bar in tune]


# Harmony lines a third under the tunes, for the loops that sing in two parts.
# The Em7 bar takes its thirds from F lydian (B, not Bb), and bar 5 of the B
# tune ends on A rather than rubbing a Bb against the Dm chord.
HARMONY_A = shifted(MELODY_A[:1], -2) + shifted(MELODY_A[1:2], -2, F_LYDIAN) + shifted(MELODY_A[2:], -2)
HARMONY_B = shifted(MELODY_B[:4], -2) + [[(0.0, 1.5, 74), (1.5, 0.5, 72), (2.0, 2.0, 69)]] + shifted(MELODY_B[5:], -2)


# --------------------------------------------------------------------------
# Voices.
# --------------------------------------------------------------------------
HOLD = (0.004, 0.04, 0.0, 1.0)     # (attack, release, decay, sustain): plain organ-like note
PLUCK = (0.004, 0.06, 0.16, 0.35)  # the canopy arp
LEAD = (0.01, 0.09, 0.5, 0.6)      # the canopy lead
SWELL = (0.45, 0.6, 0.0, 1.0)      # the canopy pad
STAB = (0.003, 0.04, 0.07, 0.15)   # strums, grace notes
BELL = (0.002, 0.08, 0.35, 0.0)    # music box, harp, stars: a strike that rings away
TINE = (0.002, 0.1, 0.7, 0.0)      # the frost's music box: a strike that rings twice as long


def midi_hz(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69.0) / 12.0)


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


def shape(kind: str, phase: np.ndarray, duty: float = 0.5) -> np.ndarray:
    """Turns a running phase (in cycles) into one of the chip voices."""
    p = phase % 1.0
    if kind == "pulse":
        return np.where(p < duty, 1.0, -1.0)
    if kind == "tri":  # NES-style 4-bit stepped triangle
        tri = 4.0 * np.abs(p - 0.5) - 1.0
        return np.round(tri * 7.5) / 7.5
    if kind == "sine":
        return np.sin(2 * np.pi * phase)
    raise ValueError(kind)


def oscillate(kind: str, freq: float, start: float, dur: float, duty: float = 0.5, vibrato: float = 0.0) -> np.ndarray:
    n = max(1, int(dur * SR))
    t = start + np.arange(n) / SR
    f = freq * tape(t)
    if vibrato > 0:
        ramp = np.clip((t - start - 0.18) / 0.25, 0.0, 1.0)
        f = f * (1.0 + vibrato * ramp * np.sin(2 * np.pi * 5.2 * t))
    return shape(kind, np.cumsum(f) / SR, duty)


def sweep(f0: float, f1: float, dur: float, glide: float = 0.0, kind: str = "sine", duty: float = 0.5) -> np.ndarray:
    """A pitch glide from f0 to f1 Hz over `glide` seconds (default: all of it). Chirps, drips, whistles."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f0 * (f1 / f0) ** np.clip(t / (glide or dur), 0.0, 1.0)
    return shape(kind, np.cumsum(f) / SR, duty)


def lfsr_noise(n: int, hold: int) -> np.ndarray:
    """Sample-and-hold noise: crunchy like an 8-bit noise channel."""
    steps = rng.choice([-1.0, 1.0], size=n // hold + 2)
    return np.repeat(steps, hold)[:n]


def colored_noise(n: int, lo: float, hi: float) -> np.ndarray:
    """Noise band-limited to lo..hi Hz, shaped in the FFT domain, so it also loops over n samples."""
    spec = np.fft.rfft(rng.normal(0.0, 1.0, n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    spec *= np.clip((f - 0.7 * lo) / (0.3 * lo), 0.0, 1.0) * np.clip((1.3 * hi - f) / (0.3 * hi), 0.0, 1.0)
    x = np.fft.irfft(spec, n)
    return x / (np.std(x) + 1e-12)


def lowpass(x: np.ndarray, cutoff: float, taps: int = 63, wrap: bool = False) -> np.ndarray:
    """Windowed-sinc FIR low-pass. With `wrap`, a finished loop's two ends filter into each other."""
    fc = cutoff / SR
    k = np.arange(taps) - (taps - 1) / 2
    h = np.sinc(2 * fc * k) * np.blackman(taps)
    h /= h.sum()
    if wrap:
        edge = taps // 2
        return np.convolve(np.concatenate([x[-edge:], x, x[:edge]]), h, mode="valid")
    return np.convolve(x, h, mode="same")


# --------------------------------------------------------------------------
# Drums and noises. Each call makes a fresh hit (the noise differs every time).
# --------------------------------------------------------------------------
def kick(dur: float = 0.28, low: float = 48.0, sweep_hz: float = 95.0, bend: float = 32.0, decay: float = 10.0) -> np.ndarray:
    """A sine kick whose pitch drops from low + sweep_hz down to low."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = low + sweep_hz * np.exp(-t * bend)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay)


def snare(dur: float = 0.2, tone: float = 185.0, snap: float = 3800.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * tone * t) * np.exp(-t * 28.0)
    rattle = lowpass(lfsr_noise(n, 3), snap, 31) * np.exp(-t * 17.0)
    return body * 0.6 + rattle


def hat(dur: float = 0.045, decay: float = 70.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = lfsr_noise(n, 1)
    return (noise - lowpass(noise, 6000, 31)) * np.exp(-t * decay)


def crash(dur: float = 1.8) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = lfsr_noise(n, 1)
    return (noise - lowpass(noise, 4500, 31)) * np.exp(-t * 2.6)


def tom(hz: float, dur: float = 0.4) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz * (1.0 + 0.6 * np.exp(-t * 22.0))
    skin = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 8.0)
    return skin + 0.15 * lowpass(lfsr_noise(n, 2), 3000, 31) * np.exp(-t * 40.0)


def clap(dur: float = 0.25) -> np.ndarray:
    """Three quick slaps and a short tail, like a hall full of hands."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = lfsr_noise(n, 2)
    band = lowpass(noise, 2800, 31) - lowpass(noise, 900, 31)
    env = sum(np.where(t >= d, np.exp(-(t - d) * 110.0), 0.0) for d in (0.0, 0.011, 0.022))
    return band * (0.5 * env + np.where(t >= 0.022, np.exp(-(t - 0.022) * 14.0), 0.0))


def brush(dur: float = 0.3) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = lfsr_noise(n, 2)
    return (lowpass(noise, 4200, 31) - lowpass(noise, 700, 31)) * np.clip(t / 0.012, 0.0, 1.0) * np.exp(-t * 13.0)


def shaker(dur: float = 0.07) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = lfsr_noise(n, 1)
    return (noise - lowpass(noise, 5000, 31)) * np.clip(t / 0.008, 0.0, 1.0) * np.exp(-t * 55.0)


def block(hz: float = 1300.0, dur: float = 0.07) -> np.ndarray:
    """A woodblock tock."""
    t = np.arange(int(dur * SR)) / SR
    return np.sin(2 * np.pi * hz * t) * np.exp(-t * 60.0) + 0.3 * np.sin(2 * np.pi * 2.76 * hz * t) * np.exp(-t * 90.0)


def thunder(dur: float = 3.2) -> np.ndarray:
    """Distant thunder: a dull crack, then a low rumble that rolls in and out."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    crack = lowpass(lfsr_noise(n, 2), 2400, 31) * np.exp(-t * 28.0)
    rumble = colored_noise(n, 25.0, 240.0) * (1.0 - np.exp(-t * 9.0)) * np.exp(-t * 1.3)
    rumble *= 0.7 + 0.3 * np.sin(2 * np.pi * 2.3 * t + rng.uniform(0.0, 6.28))
    return 0.3 * crack + 0.3 * rumble + 0.6 * kick(dur, low=34.0, sweep_hz=40.0, bend=5.0, decay=2.2)


def stomp() -> np.ndarray:
    """A giant's footstep: a deep, slow kick with a dusty thud on top."""
    k = kick(0.6, low=38.0, sweep_hz=110.0, bend=16.0, decay=7.5)
    t = np.arange(len(k)) / SR
    return k + 0.12 * colored_noise(len(k), 60.0, 700.0) * np.exp(-t * 26.0)


def whoosh(dur: float = 0.5) -> np.ndarray:
    """An enormous axe flying past."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = colored_noise(n, 250.0, 2500.0) * np.sin(np.pi * t / dur) ** 3
    return x / np.max(np.abs(x))


def gale(dur: float) -> np.ndarray:
    """A gale getting up: wind that swells and brightens, then stops dead on the downbeat."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    rise = t / dur
    x = colored_noise(n, 150.0, 1000.0) * (1.0 - rise) + colored_noise(n, 1000.0, 7000.0) * rise
    x *= rise ** 2 * np.clip((dur - t) / 0.008, 0.0, 1.0)
    return x / np.max(np.abs(x))


def drip(hz: float) -> np.ndarray:
    """A water drop: a quick upward bloop."""
    s = sweep(hz, hz * 1.9, 0.12, glide=0.035)
    return s * np.exp(-np.arange(len(s)) / SR * 30.0)


def chirp(hz: float) -> np.ndarray:
    """A little bird: three quick upward chirps."""
    parts = []
    for k in range(3):
        s = sweep(hz * (1.0 + 0.04 * k), hz * 1.45, 0.05, kind="pulse", duty=0.25)
        parts += [s * envelope(len(s), 0.004, 0.02), np.zeros(int(0.035 * SR))]
    return np.concatenate(parts)


def crunch(dur: float = 0.16) -> np.ndarray:
    """A boot in fresh snow: noise chopped into sparse grains, so it crunches rather than hisses."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    grains = lfsr_noise(n, 2) * np.repeat(rng.random(n // 40 + 1) ** 4, 40)[:n]
    return (lowpass(grains, 3200, 31) - lowpass(grains, 600, 31)) * np.clip(t / 0.015, 0.0, 1.0) * np.exp(-t * 18.0)


def jingle(dur: float = 0.22) -> np.ndarray:
    """Sleigh bells shaken once: four tiny bells, never quite in tune, over a rattle."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    bells = sum(np.sin(2 * np.pi * hz * t) for hz in rng.uniform(2400.0, 4200.0, 4)) / 4
    shake = sum(np.where(t >= d, np.exp(-(t - d) * 45.0), 0.0) for d in (0.0, 0.016, 0.035))
    return 0.8 * bells * shake + 0.5 * shaker(dur)


def gust(dur: float) -> np.ndarray:
    """A gust off the snowfields: a rush that swells and dies away, brightening as it peaks."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    swell = np.sin(np.pi * t / dur) ** 2
    x = colored_noise(n, 140.0, 1100.0) * swell + 0.4 * colored_noise(n, 1800.0, 6000.0) * swell ** 3
    return x / np.max(np.abs(x))


def pop() -> np.ndarray:
    """A log popping in a campfire."""
    n = int(0.025 * SR)
    t = np.arange(n) / SR
    return lowpass(lfsr_noise(n, 1), 3000, 15) * np.exp(-t * 180.0)


# --------------------------------------------------------------------------
# Composing on a grid.
# --------------------------------------------------------------------------
class Track:
    def __init__(self, length: int):
        self.buf = np.zeros(length)

    def add(self, i: int, signal: np.ndarray, gain: float) -> None:
        j = min(len(self.buf), i + len(signal))
        if j > i:
            self.buf[i:j] += signal[: j - i] * gain


class Song:
    """A loop being composed: its tempo grid, named mixing buses and a seamless ambience bed."""

    def __init__(self, bpm: float, bars: int, swing: float = 0.0):
        self.beat = 60.0 / bpm
        self.swing = swing     # how late the off-beat eighths land (fraction of a beat)
        self.loop_s = bars * BAR_BEATS * self.beat
        self.loop_n = round(self.loop_s * SR)
        self.total = int((self.loop_s + TAIL_BARS * BAR_BEATS * self.beat) * SR)
        self.buses: dict[str, Track] = {}
        self.bed = np.zeros(self.loop_n)  # added after the wrap, so whatever goes here must loop itself

    def at(self, beat: float) -> float:
        """Maps a straight beat position onto seconds, lazily swung if the loop swings."""
        whole = np.floor(beat)
        f = beat - whole
        s = self.swing
        if f < 0.5:
            f2 = f * (0.5 + s) / 0.5
        else:
            f2 = 0.5 + s + (f - 0.5) * (0.5 - s) / 0.5
        return (whole + f2) * self.beat

    def index(self, beat: float) -> int:
        """The sample a beat lands on. Straight grids round, so a beat that is a whole number of
        samples lands exactly on it; swung ones truncate, as the canopy always has."""
        s = self.at(beat) * SR
        return int(s) if self.swing else round(s)

    def bus(self, name: str) -> Track:
        if name not in self.buses:
            self.buses[name] = Track(self.total)
        return self.buses[name]

    def buf(self, name: str) -> np.ndarray:
        return self.bus(name).buf

    def hit(self, bus: str, beat: float, signal: np.ndarray, gain: float) -> None:
        """Drops a ready-made sound (a drum, a chirp) onto the grid."""
        self.bus(bus).add(self.index(beat), signal, gain)

    def note(self, bus: str, beat: float, beats: float, midi: float, gain: float, kind: str = "pulse",
             duty: float = 0.5, vibrato: float = 0.0, env: tuple = HOLD, gate: float = 1.0) -> None:
        """Plays one pitched note `beats` long; `gate` shortens it (0.6 is staccato)."""
        tone = oscillate(kind, midi_hz(midi), self.at(beat), beats * self.beat * gate, duty=duty, vibrato=vibrato)
        self.bus(bus).add(self.index(beat), tone * envelope(len(tone), *env), gain)


def chord_tone(notes: list, idx: int) -> int:
    """Index into a voicing that keeps climbing an octave per lap (a doubled top octave is skipped)."""
    lap = notes[:-1] if notes[-1] == notes[0] + 12 else notes
    return lap[idx % len(lap)] + 12 * (idx // len(lap))


def sing(song: Song, bus: str, b0: float, bar: list, gain: float, shift: int = 0, duty: float = 0.5,
         kind: str = "pulse", vibrato: float = 0.006, gate: float = 0.92, env: tuple = LEAD, grace: bool = False) -> None:
    """Plays one bar of a melody table; `grace` flicks up into each long note, folk-style."""
    for beat, length, m in bar:
        if grace and length >= 1.5:
            song.note(bus, b0 + beat, 0.12, diatonic(m, -1) + shift, gain * 0.7, kind=kind, duty=duty, env=STAB)
            beat, length = beat + 0.12, length - 0.12
        song.note(bus, b0 + beat, length, m + shift, gain, kind=kind, duty=duty, vibrato=vibrato, env=env, gate=gate)


def arpeggiate(song: Song, bus: str, b0: float, notes: list, pattern, step: float, gain: float, duty: float = 0.25,
               kind: str = "pulse", shift: int = 0, length: float = 0.0, env: tuple = PLUCK, accent: float = 0.72) -> None:
    """Runs through `pattern` (indices into the voicing, see chord_tone), one note every `step` beats."""
    for k, idx in enumerate(pattern):
        song.note(bus, b0 + k * step, length or step * 0.84, chord_tone(notes, idx) + shift,
                  gain if k % 2 == 0 else gain * accent, kind=kind, duty=duty, env=env)


def pad_chord(song: Song, bus: str, b0: float, notes: list, gain: float, count: int = 3, shift: int = -12,
              beats: float = BAR_BEATS, voices: tuple = ((0.125, 0.0), (0.5, 0.07)), env: tuple = SWELL) -> None:
    """Holds the chord on detuned pulses, like the canopy's pad."""
    for m in notes[:count]:
        for duty, det in voices:
            song.note(bus, b0, beats, m + shift + det, gain, duty=duty, env=env)


def strum(song: Song, bus: str, beat: float, notes: list, beats: float, gain: float, duty: float = 0.25,
          spread: float = 0.012) -> None:
    """A quick strum across the chord, `spread` seconds between strings."""
    for k, m in enumerate(notes):
        song.note(bus, beat + k * spread / song.beat, beats, m, gain, duty=duty, env=STAB)


def groove(song: Song, b0: float, pattern: dict, kit: dict, bus: str = "drums") -> None:
    """One bar of drums from step strings: a character per sixteenth, 'x' hit, 'o' ghost, '.' rest."""
    for voice, steps in pattern.items():
        sound, gain = kit[voice]
        for k, c in enumerate(steps):
            if c != ".":
                song.hit(bus, b0 + k * 0.25, sound(), gain if c == "x" else gain * 0.45)


def fifth_of(root: int) -> int:
    """The bass's other note in an oom-pah or boom-chick: the fifth, kept low."""
    return root + 7 if root + 7 <= 47 else root - 5


# --------------------------------------------------------------------------
# Mixing and the cassette master.
# --------------------------------------------------------------------------
def echo(x: np.ndarray, delay: int, gains: tuple) -> np.ndarray:
    """Repeats `x` every `delay` samples, one gain per repeat."""
    out = x.copy()
    for k, g in enumerate(gains, 1):
        out[k * delay:] += x[: -k * delay] * g
    return out


def room(x: np.ndarray) -> np.ndarray:
    """A few early reflections: a small wooden room."""
    out = x.copy()
    for delay, gain in ((0.031, 0.25), (0.053, 0.18), (0.079, 0.12), (0.113, 0.08)):
        d = int(delay * SR)
        out[d:] += x[:-d] * gain
    return out


def reverb(x: np.ndarray, seconds: float, cutoff: float = 2800.0) -> np.ndarray:
    """A diffuse tail: x convolved (through the FFT) with decaying, darkened noise."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = lowpass(rng.normal(0.0, 1.0, n), cutoff, 31) * np.exp(-6.9 * t / seconds)
    ir[: int(0.012 * SR)] = 0.0  # a short pre-delay keeps the attacks dry
    ir /= np.sqrt(np.sum(ir ** 2))
    size = 1 << int(np.ceil(np.log2(len(x) + n)))
    return np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[: len(x)]


def mixdown(song: Song, buses: dict, reverb_s: float = 0.0, wet: float = 0.5) -> np.ndarray:
    """Sums the buses. Per bus: "cut" low-pass, "squash" soft-clip (rounds off drum peaks so the
    master needn't push the whole mix as hard), "echo" (beats, gains), "room", "verb" send level."""
    dry = np.zeros(song.total)
    roomy = np.zeros(song.total)
    send = np.zeros(song.total)
    for name, fx in buses.items():
        x = lowpass(song.buf(name), fx.get("cut", 6000))
        if "squash" in fx:
            x = np.tanh(fx["squash"] * x) / fx["squash"]
        if "echo" in fx:
            beats, gains = fx["echo"]
            x = echo(x, round(beats * song.beat * SR), gains)
        if fx.get("room"):
            roomy += x
        else:
            dry += x
        send += x * fx.get("verb", 0.0)
        if EXTRA_LAYERS:
            own = room(x) if fx.get("room") else x
            if reverb_s and fx.get("verb", 0.0):
                own = own + wet * reverb(x * fx["verb"], reverb_s)
            BUS_OUT[name] = own
    mix = dry + room(roomy)
    if reverb_s:
        mix += wet * reverb(send, reverb_s)
    return mix


def vinyl(total: int) -> np.ndarray:
    """Crackle and a breath of hiss."""
    crackle = np.zeros(total)
    for pos in rng.integers(0, total - 4, size=int(total / SR * 7)):
        amp = rng.uniform(0.01, 0.06) * rng.choice([-1, 1])
        crackle[pos: pos + 3] += amp * np.array([1.0, -0.6, 0.25])
    return lowpass(crackle, 5000, 15) + lowpass(rng.normal(0, 0.004, total), 2500, 31)


def wrap(mix: np.ndarray, loop_n: int) -> np.ndarray:
    """Folds the rendered tail back over the head so the loop is seamless."""
    looped = mix[:loop_n].copy()
    tail = mix[loop_n:]
    looped[: len(tail)] += tail
    return looped


def rms_db(x: np.ndarray) -> float:
    return float(20.0 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12))


def saturate(x: np.ndarray, drive: float) -> np.ndarray:
    y = np.tanh(drive * x) / np.tanh(drive)
    return y / (np.max(np.abs(y)) / 0.84)


def cassette(x: np.ndarray, target_db: float | None = None, wrap_ends: bool = True) -> tuple[np.ndarray, float]:
    """Cassette master: warm low-pass, gentle saturation, 10-bit grit.

    With a target, the drive into the saturator is searched until the loop's RMS
    lands on it, so the levels match when the game crossfades between them. The
    drive tops out at MAX_DRIVE (canopy runs at about 1.8): a punchy loop that
    can't get there stays a touch quieter rather than getting crushed.
    """
    x = lowpass(x, 6500, wrap=wrap_ends)
    drive = 1.3
    if target_db is not None:
        x = x / np.max(np.abs(x))
        lo, hi = 0.6, MAX_DRIVE
        for _ in range(24):
            drive = float(np.sqrt(lo * hi))
            if rms_db(saturate(x, drive)) < target_db:
                lo = drive
            else:
                hi = drive
    return np.round(saturate(x, drive) * 512.0) / 512.0, drive


# --------------------------------------------------------------------------
# Title and Level 1: the canopy theme, slow and swung.
# --------------------------------------------------------------------------
def canopy(song: Song) -> np.ndarray:
    """The theme itself. Kept note for note, so re-rendering reproduces canopy_lofi.ogg."""
    sections = [  # (progression, melody, flags): four sections, 32 bars
        (PROG_A, None, {"drums_from": 4, "pad": True}),
        (PROG_A, MELODY_A, {"drums_from": 0, "pad": False}),
        (PROG_B, MELODY_B, {"drums_from": 0, "pad": True, "soft_hats": True}),
        (PROG_A, MELODY_A, {"drums_from": 0, "pad": True, "lead_up": True}),
    ]
    bar = 0
    for prog, tune, flags in sections:
        for i, name in enumerate(prog):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS
            lift = 12 if flags.get("lead_up") and i % 2 == 1 else 0

            # Arpeggio: soft 25% pulse, lazy eighths.
            pattern = [0, 2, 1, 3, 2, 1, 3, 2] if i % 2 == 0 else [0, 1, 2, 3, 1, 2, 3, 1]
            for k, idx in enumerate(pattern):
                song.note("arp", b0 + k * 0.5, 0.42, notes[idx] + lift, 0.11 if k % 2 == 0 else 0.08, duty=0.25, env=PLUCK)

            # Bass: stepped triangle, a little walk.
            for beat, length, step in [(0.0, 1.25, 0), (1.5, 0.45, 7), (2.5, 0.9, 0), (3.5, 0.45, 12)]:
                song.note("bass", b0 + beat, length, root + step, 0.42, kind="tri", env=HOLD)

            # Pad: two detuned pulses, very slow attack, buried under a low-pass.
            if flags.get("pad"):
                pad_chord(song, "pad", b0, notes, 0.03)

            # Lead melody.
            if tune:
                up = 12 if flags.get("lead_up") else 0
                for beat, length, m in tune[i]:
                    song.note("lead", b0 + beat, length, m + up, 0.11 if up else 0.13,
                              duty=0.125 if up else 0.5, vibrato=0.006, env=LEAD, gate=0.92)
                    if up:  # warm lower harmony when the melody climbs
                        song.note("lead", b0 + beat, length, m - 3, 0.06, vibrato=0.004, env=(0.02, 0.09, 0.5, 0.6), gate=0.92)

            # Drums: boom-bap, but sleepy.
            if i >= flags.get("drums_from", 0):
                for beat in (0.0, 2.5) + ((3.75,) if i % 4 == 3 else ()):
                    song.hit("drums", b0 + beat, kick(), 0.55)
                for beat in (1.0, 3.0):
                    song.hit("drums", b0 + beat, snare(), 0.2)
                hat_gain = 0.035 if flags.get("soft_hats") else 0.055
                for k in range(8):
                    song.hit("drums", b0 + k * 0.5, hat(), hat_gain * (1.0 if k % 2 == 0 else 0.6))
            elif flags.get("drums_from", 0) > 0:
                # Intro bars: just a whisper of hats.
                for k in range(0, 8, 2):
                    song.hit("drums", b0 + k * 0.5 + 0.5, hat(0.04, 80.0), 0.025)
            bar += 1

    lead = echo(lowpass(song.buf("lead"), 3400), int(0.75 * song.beat * SR), (0.32, 0.12))  # dotted-eighth-ish
    reflections = room(lowpass(song.buf("pad"), 1100) + lowpass(song.buf("arp"), 2200))
    return reflections + lowpass(song.buf("bass"), 1800) + lead + lowpass(song.buf("drums"), 7000)


# --------------------------------------------------------------------------
# Level 2, storm: the theme a diatonic third lower, which turns F major into
# D minor. The bass falls D C Bb A G F E A, the canopy's own line, relocated.
# --------------------------------------------------------------------------
STORM_A = ["Dm7", "C7", "Bbmaj7", "Am7", "Gm7", "Fmaj7", "Em7b5", "A7"]
STORM_B = ["Bbmaj7", "Gm7", "Dm7", "Am7", "Bbmaj7", "Gm7", "Em7b5", "A7"]
STORM_RUN = ["Dm", "C", "Bb", "A7"]  # the chase: one falling cadence, over and over
STORM_MELODY_A = shifted(MELODY_A, -2)
STORM_MELODY_B = shifted(MELODY_B, -2)[:7] + [[(0.0, 1.0, 61), (1.0, 1.0, 64), (2.0, 1.0, 67), (3.0, 1.0, 69)]]
STORM_HARMONY = shifted(STORM_MELODY_A[:7], -2) + shifted(STORM_MELODY_A[7:], -2, D_HARMONIC)
STORM_CHASE = [  # the theme's opening figure (up, up, step down), sequenced down the cadence
    [(0.0, 0.5, 65), (0.5, 0.5, 69), (1.0, 1.5, 72), (2.5, 0.5, 70), (3.0, 1.0, 69)],
    [(0.0, 0.5, 64), (0.5, 0.5, 67), (1.0, 1.5, 70), (2.5, 0.5, 69), (3.0, 1.0, 67)],
    [(0.0, 0.5, 62), (0.5, 0.5, 65), (1.0, 1.5, 69), (2.5, 0.5, 67), (3.0, 1.0, 65)],
    [(0.0, 0.5, 61), (0.5, 0.5, 64), (1.0, 1.5, 67), (2.5, 0.5, 69), (3.0, 1.0, 73)],
]
STORM_BEATS = {
    "pulse": {"kick": "x.......x.......", "open": "..x...x...x...x."},
    "rock": {"kick": "x.....x.x.....x.", "snare": "....x.......x...", "hat": "xoxoxoxoxoxoxoxo"},
    "half": {"kick": "x.........x.....", "snare": "........x.......", "hat": "x.x.x.x.x.x.x.x."},
    "four": {"kick": "x...x...x...x...", "snare": "....x.......x...", "hat": "xoxoxoxoxoxoxoxo", "open": "..x...x...x...x."},
    "fill": {"kick": "x.......x.......", "snare": "....x...xoxoxxxx", "hat": "x.x.x.x........."},
}
STORM_THUNDER = {  # (part, bar) -> beat of a thunder hit
    ("gather", 0): 0.0, ("gather", 2): 2.5, ("verse", 0): 0.0, ("chorus", 0): 0.0, ("chorus", 4): 1.0,
    ("chase", 0): 0.0, ("chase", 8): 0.0, ("climax", 0): 0.0, ("climax", 4): 2.0,
}


def storm(song: Song) -> np.ndarray:
    """Level 2: a night run through a smashed forest in the rain, ending in a chase."""
    form = [  # 40 bars
        ("gather", STORM_RUN, None),
        ("verse", STORM_A, STORM_MELODY_A),
        ("chorus", STORM_B, STORM_MELODY_B),
        ("chase", STORM_RUN * 3, None),
        ("climax", STORM_A, STORM_MELODY_A),
    ]
    kit = {
        "kick": (lambda: kick(0.24, low=52.0, sweep_hz=120.0, bend=30.0, decay=12.0), 0.5),
        "snare": (lambda: snare(0.22, tone=200.0, snap=4200.0), 0.26),
        "hat": (hat, 0.045),
        "open": (lambda: hat(0.14, 22.0), 0.04),
    }
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS
            hushed = part == "gather" and i < 2

            # Bass: driving eighths that kick up the octave.
            if hushed:
                song.note("bass", b0, 4, root, 0.4, kind="tri", env=(0.004, 0.3, 0.0, 1.0))
            else:
                for k, step in enumerate((0, 0, 12, 0, 0, 0, 12, 0)):
                    song.note("bass", b0 + k * 0.5, 0.5, root + step, 0.4, kind="tri", gate=0.8)

            # Arp: tense sixteenths on a thin 12.5% pulse.
            pattern = (0, 2, 1, 2) * 4 if part == "chase" else (0, 1, 2, 1, 3, 2, 1, 2) * 2
            arpeggiate(song, "arp", b0, notes, pattern, 0.25, 0.045 if part == "gather" else 0.065, duty=0.125)

            # Strings: a dark pad under the tunes.
            if part in ("verse", "chorus", "climax"):
                pad_chord(song, "pad", b0, notes, 0.025)

            # Tunes.
            if part == "verse":
                sing(song, "lead", b0, tune[i], 0.12)
            elif part == "chorus":
                sing(song, "lead", b0, tune[i], 0.12)
                sing(song, "lead", b0, tune[i], 0.05, shift=12, duty=0.25)
            elif part == "chase" and i >= 4:
                run = STORM_CHASE[i % 4]
                if i < 8:
                    sing(song, "lead", b0, run, 0.12)
                else:
                    sing(song, "lead", b0, run, 0.1, shift=12, duty=0.25)
                    sing(song, "lead", b0, run, 0.07)
            elif part == "climax":
                sing(song, "lead", b0, tune[i], 0.11, shift=12, duty=0.125)
                sing(song, "lead", b0, STORM_HARMONY[i], 0.06, shift=12)

            # Drums, thunder, cymbals.
            beat = {"gather": "rock", "verse": "rock", "chorus": "half", "chase": "four", "climax": "rock"}[part]
            if hushed:
                beat = "pulse"
            elif i == len(chords) - 1:
                beat = "fill"
            groove(song, b0, STORM_BEATS[beat], kit)
            if (part, i) in STORM_THUNDER:
                song.hit("fx", b0 + STORM_THUNDER[(part, i)], thunder(), 0.55)
            if (part, i) in (("chorus", 0), ("chase", 8), ("climax", 0)):
                song.hit("drums", b0, crash(), 0.06)
            bar += 1

    # Rain: steady hiss with slow gusts (whole cycles per loop, so it wraps cleanly).
    n = song.loop_n
    gust = 0.75 + 0.25 * np.sin(2 * np.pi * 3 * np.arange(n) / n)
    song.bed += colored_noise(n, 1800.0, 8000.0) * gust * 0.012

    return mixdown(song, {
        "arp": {"cut": 2600, "room": True},
        "pad": {"cut": 1000, "room": True},
        "lead": {"cut": 3400, "echo": (0.75, (0.25, 0.1))},
        "bass": {"cut": 1800},
        "drums": {"cut": 7000, "squash": 1.5},
        "fx": {"cut": 3000},
    })


# --------------------------------------------------------------------------
# Level 3, village: the theme as a folk tune. Its opening dawn also resolves
# the storm's chase (the level crossfades into it at bar 1).
# --------------------------------------------------------------------------
VILLAGE_DAWN = ["F", "Bb", "F", "C"]
VILLAGE_TAG = ["Bb", "F/A", "Gm", "C7"]
VILLAGE_TAG_MELODY = [
    [(0.0, 1.5, 74), (1.5, 0.5, 72), (2.0, 2.0, 70)],
    [(0.0, 1.5, 72), (1.5, 0.5, 70), (2.0, 2.0, 69)],
    MELODY_B[6],
    MELODY_B[7],
]
VILLAGE_BEATS = {
    "dawn": {"shaker": "x.o.x.o.x.o.x.o."},
    "walk": {"kick": "x.......x.......", "brush": "....x.......x...", "shaker": "x.o.x.o.x.o.x.o."},
    "reel": {"kick": "x.......x.....x.", "brush": "....x.......x...", "shaker": "xoxoxoxoxoxoxoxo", "block": "..x...x...x...x."},
}
VILLAGE_BIRDS = [(0, 1.5, 2900.0), (1, 3.0, 3400.0), (2, 0.5, 3100.0), (2, 2.75, 3700.0), (3, 1.25, 3000.0),
                 (24, 2.5, 3300.0), (27, 0.75, 3600.0)]  # (bar, beat, pitch)


def village(song: Song) -> np.ndarray:
    """Level 3: a storm-wrecked village drying out in the sun. Warm, folksy, hopeful."""
    form = [  # 32 bars
        ("dawn", VILLAGE_DAWN, None),
        ("verse", TRIADS_A, MELODY_A),
        ("duet", TRIADS_B, MELODY_B),
        ("reel", TRIADS_A, MELODY_A),
        ("tag", VILLAGE_TAG, VILLAGE_TAG_MELODY),
    ]
    kit = {
        "kick": (lambda: kick(0.22, low=55.0, sweep_hz=70.0, bend=30.0, decay=14.0), 0.42),
        "brush": (brush, 0.13),
        "shaker": (shaker, 0.035),
        "block": (lambda: block(1250.0), 0.045),
    }
    harmony = {"duet": HARMONY_B, "reel": HARMONY_A, "tag": shifted(VILLAGE_TAG_MELODY, -2)}
    roots = [CHORDS[name][1] for _, chords, _ in form for name in chords]
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            nxt = roots[(bar + 1) % len(roots)]
            b0 = bar * BAR_BEATS

            if part == "dawn":
                # Sunrise: a slow swell, a long low F and a harp rolling up the chord.
                pad_chord(song, "pad", b0, notes, 0.03, env=(0.9, 0.8, 0.0, 1.0))
                song.note("bass", b0, 4, root, 0.32, kind="tri", env=(0.05, 0.6, 0.0, 1.0))
                arpeggiate(song, "harp", b0, notes, range(8), 0.5, 0.075, kind="tri", length=1.2, env=BELL, accent=0.85)
                if i >= 2:
                    groove(song, b0, VILLAGE_BEATS["dawn"], kit)
            else:
                # Boom-chick: bass on 1 and 3 (root, then fifth), strummed chords on 2 and 4.
                song.note("bass", b0, 1, root, 0.42, kind="tri", gate=0.85)
                song.note("bass", b0 + 2, 1, fifth_of(root), 0.38, kind="tri", gate=0.85)
                if abs(nxt - root) >= 3:  # step into the next chord
                    song.note("bass", b0 + 3.5, 0.5, diatonic(nxt, -1 if nxt > root else 1), 0.3, kind="tri", gate=0.85)
                for beat in (1.0, 3.0):
                    strum(song, "strum", b0 + beat, notes[:3], 0.35, 0.052)
                for beat in (1.5, 3.5):
                    strum(song, "strum", b0 + beat, notes[1:3], 0.2, 0.03)

                # Whistle on the tune; a fiddle a third below once the band warms up.
                sing(song, "lead", b0, tune[i], 0.105, vibrato=0.008, grace=True)
                if part in harmony:
                    sing(song, "fiddle", b0, harmony[part][i], 0.065, duty=0.25, vibrato=0.012)
                if part in ("duet", "reel"):  # picked guitar below the tune
                    arpeggiate(song, "pick", b0, notes, (0, 3, 1, 3, 0, 2, 1, 3), 0.5, 0.058, shift=-12)
                groove(song, b0, VILLAGE_BEATS["reel" if part == "reel" else "walk"], kit)
            bar += 1

    for b, beat, hz in VILLAGE_BIRDS:
        song.hit("birds", b * BAR_BEATS + beat, chirp(hz), 0.035)

    return mixdown(song, {
        "harp": {"cut": 2400, "room": True},
        "pad": {"cut": 1100, "room": True},
        "strum": {"cut": 2200, "room": True},
        "pick": {"cut": 2600, "room": True},
        "fiddle": {"cut": 2600, "room": True},
        "lead": {"cut": 3000, "echo": (0.75, (0.2, 0.08))},
        "bass": {"cut": 1600},
        "drums": {"cut": 6500},
        "birds": {"cut": 6000, "echo": (0.5, (0.2,))},
    })


# --------------------------------------------------------------------------
# Level 4, falls: the theme climbing beside a waterfall at bright midday.
# --------------------------------------------------------------------------
FALLS_RISE = ["Fadd9", "Bbadd9", "Fadd9", "Csus"]
FALLS_A = ["Fadd9"] + PROG_A[1:]
FALLS_TAG = ["Bbadd9", "Csus", "Bbadd9", "C"]
FALLS_FANFARE = [  # a horn call off the summit that lands back on the opening F
    [(0.0, 1.0, 74), (1.0, 1.0, 72), (2.0, 2.0, 77)],
    [(0.0, 4.0, 79)],
    [(0.0, 1.0, 74), (1.0, 1.0, 77), (2.0, 2.0, 81)],
    [(0.0, 2.0, 79), (2.0, 1.0, 76), (3.0, 1.0, 72)],
]
FALLS_BEATS = {
    "drive": {"kick": "x.......x.x.....", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x."},
    "big": {"kick": "x.....x.x.......", "snare": "....x.......x...", "hat": "xoxoxoxoxoxoxoxo"},
}
FALLS_SPRAY = [j + k for j in range(4) for k in range(4)]  # each beat a run that starts one chord tone higher
FALLS_TOMS = (196.0, 165.0, 131.0, 98.0)


def falls(song: Song) -> np.ndarray:
    """Level 4: a vertical climb up a huge waterfall to a view of home. Bright, wide, rising."""
    form = [  # 32 bars
        ("rise", FALLS_RISE, None),
        ("climb", FALLS_A, MELODY_A),
        ("horns", PROG_B, MELODY_B),
        ("summit", FALLS_A, MELODY_A),
        ("tag", FALLS_TAG, FALLS_FANFARE),
    ]
    kit = {
        "kick": (lambda: kick(0.3, low=50.0, sweep_hz=100.0), 0.46),
        "snare": (snare, 0.2),
        "hat": (hat, 0.05),
    }
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS
            last = i == len(chords) - 1

            arpeggiate(song, "arp", b0, notes, FALLS_SPRAY, 0.25, 0.05 if part == "rise" else 0.062, duty=0.125)

            # Bass: a held F under the opening, then bright octave eighths.
            if part == "rise":
                song.note("bass", b0, 4, 41, 0.36, kind="tri", env=(0.02, 0.4, 0.0, 1.0))
            else:
                for k in range(8):
                    song.note("bass", b0 + k * 0.5, 0.5, root + (12 if k % 2 else 0), 0.38, kind="tri", gate=0.75)

            # Horn section: brassy held chords.
            if part != "rise" or i >= 2:
                pad_chord(song, "horn", b0, notes, 0.028, voices=((0.25, 0.0), (0.5, 0.06)), env=(0.2, 0.5, 0.0, 1.0))

            # Tunes: the theme, doubled at the octave; then low horns; then the summit, up high in thirds.
            if part == "climb":
                sing(song, "lead", b0, tune[i], 0.12)
                sing(song, "lead", b0, tune[i], 0.045, shift=12, duty=0.125)
            elif part == "horns":
                sing(song, "lead", b0, tune[i], 0.12)
                sing(song, "lead", b0, tune[i], 0.08, shift=-12, duty=0.25)
            elif part == "summit":
                sing(song, "lead", b0, tune[i], 0.11, shift=12, duty=0.125)
                sing(song, "lead", b0, HARMONY_A[i], 0.06, shift=12, duty=0.25)
                sing(song, "lead", b0, tune[i], 0.07)
            elif part == "tag":
                sing(song, "lead", b0, tune[i], 0.11, duty=0.25)
                sing(song, "lead", b0, tune[i], 0.07, shift=-12)

            # Drums: timpani under the opening, then a steady climb with tom fills.
            if part == "rise":
                if last:  # a timpani roll swelling into the theme
                    for k in range(16):
                        song.hit("drums", b0 + k * 0.25, tom(87.0, 0.3), 0.12 + 0.3 * k / 15)
                else:
                    song.hit("drums", b0, tom(87.0, 0.9), 0.45)
            else:
                groove(song, b0, FALLS_BEATS["big" if part == "summit" else "drive"], kit)
                if i == 0 or (part == "summit" and i % 2 == 0):
                    song.hit("drums", b0, crash(), 0.07)
                if last:
                    for k in range(8):
                        song.hit("drums", b0 + 2 + k * 0.25, tom(FALLS_TOMS[k // 2]), 0.32)
            bar += 1

    for b, beat, hz in [(1, 2.0, 2500.0), (2, 3.5, 2800.0), (24, 1.0, 3000.0), (26, 2.5, 2700.0)]:
        song.hit("birds", b * BAR_BEATS + beat, chirp(hz), 0.03)

    # The waterfall: a broad, slow-breathing rush.
    n = song.loop_n
    breath = 0.85 + 0.15 * np.sin(2 * np.pi * 5 * np.arange(n) / n)
    song.bed += colored_noise(n, 250.0, 6000.0) * breath * 0.010

    return mixdown(song, {
        "arp": {"cut": 3200, "room": True},
        "horn": {"cut": 1600, "room": True},
        "lead": {"cut": 3600, "echo": (0.75, (0.28, 0.12))},
        "bass": {"cut": 1800},
        "drums": {"cut": 7000},
        "birds": {"cut": 6000, "echo": (0.5, (0.25, 0.1))},
    })


# --------------------------------------------------------------------------
# Level 5, dream: the theme drifting through echoes over a dead-steady pulse.
# Platforms there appear and vanish on the beat, so the grid is sacred: no
# swing, 32 bars, beat 1 of bar 1 on sample 0, and at 48 kHz every beat is
# exactly 32000 samples, so the wrap lands back on the grid.
# --------------------------------------------------------------------------
DREAM_A = ["Fmaj7", "Em7", "Dm9", "Cmaj7", "Bbmaj7", "Am7", "Gm7", "C7sus"]
DREAM_B = ["Dm9", "Bbmaj7", "Fmaj7", "Dbmaj7", "Dm9", "Bbmaj7", "Bbm6", "C7"]  # two borrowed, purple chords
DREAM_MELODY_B = MELODY_B[:6] + [[(0.0, 1.0, 70), (1.0, 1.0, 68), (2.0, 1.0, 67), (3.0, 1.0, 65)]] + MELODY_B[7:]
DREAM_BEATS = {"float": {"clap": "....x.......x...", "hat": "..x...x...x...x."}}
DREAM_STARS = (84, 86, 89, 91, 93, 96)  # F major pentatonic, way up high
DREAM_PLUCK = (0, 2, 1, 2)              # which chord tone the music box plays on each beat


def dream(song: Song) -> np.ndarray:
    """Level 5: a shimmering purple mushroom trip, with a beat to jump to."""
    form = [  # 32 bars
        ("drift", DREAM_A, None),
        ("theme", DREAM_A, MELODY_A),
        ("deep", DREAM_B, DREAM_MELODY_B),
        ("glass", DREAM_A, MELODY_A),
    ]
    kit = {"clap": (clap, 0.3), "hat": (lambda: hat(0.03, 90.0), 0.05)}
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS

            # The pulse: a soft kick and a music-box pluck on every beat, the one a touch stronger.
            for beat in range(BAR_BEATS):
                thump = kick(0.24, low=46.0, sweep_hz=90.0, bend=36.0, decay=13.0)
                song.hit("kick", b0 + beat, thump, 0.62 if beat == 0 else 0.5)
                song.note("pluck", b0 + beat, 0.5, chord_tone(notes, DREAM_PLUCK[beat]) + 12,
                          0.085 if beat == 0 else 0.07, duty=0.125, env=BELL)

            # Bass on 1 and 3 only, so nothing low lands between the beats.
            song.note("bass", b0, 2, root, 0.3, kind="tri", env=(0.01, 0.2, 0.0, 1.0))
            song.note("bass", b0 + 2, 2, root + 12, 0.22, kind="tri", env=(0.01, 0.2, 0.0, 1.0))

            # Pad: three detuned copies of the chord, slow and wide.
            pad_chord(song, "pad", b0, notes, 0.016, count=4, voices=((0.125, -0.09), (0.5, 0.0), (0.25, 0.09)),
                      env=(0.8, 1.0, 0.0, 1.0))

            # Shimmer: sixteenths an octave up, up and down the chord.
            if part != "drift" or i >= 4:
                arpeggiate(song, "shimmer", b0, notes, (0, 1, 2, 3, 4, 3, 2, 1) * 2, 0.25, 0.04, duty=0.125, shift=12, env=BELL)

            # Tunes: a soft flute; at the end the same tune again up high on glass.
            if tune:
                sing(song, "lead", b0, tune[i], 0.12 if part != "glass" else 0.07, vibrato=0.01)
            if part == "glass":
                sing(song, "glass", b0, tune[i], 0.09, shift=12, duty=0.125, vibrato=0.008)
            if part in ("deep", "glass"):
                groove(song, b0, DREAM_BEATS["float"], kit)

            # Stars twinkling on the sixteenth grid.
            for _ in range(1 if part in ("drift", "theme") else 3):
                song.note("stars", b0 + 0.25 * int(rng.integers(0, 16)), 0.5, int(rng.choice(DREAM_STARS)), 0.03,
                          kind="sine", env=BELL)
            bar += 1

    return mixdown(song, {
        "kick": {"cut": 5000},  # dry and crisp: this is the beat players jump to
        "pluck": {"cut": 3200, "echo": (0.5, (0.25, 0.1)), "verb": 0.3},
        "bass": {"cut": 1400},
        "pad": {"cut": 1300, "verb": 0.6},
        "shimmer": {"cut": 3600, "echo": (0.75, (0.45, 0.25, 0.12)), "verb": 0.5},
        "lead": {"cut": 2200, "echo": (0.75, (0.4, 0.24, 0.14, 0.08)), "verb": 0.5},
        "glass": {"cut": 4200, "echo": (0.75, (0.45, 0.28, 0.16, 0.09)), "verb": 0.6},
        "drums": {"cut": 6000, "verb": 0.4},
        "stars": {"cut": 5000, "echo": (0.5, (0.4, 0.2)), "verb": 0.8},
    }, reverb_s=2.6, wet=0.6)


# --------------------------------------------------------------------------
# Level 6, giants: the theme as an oom-pah march that stomps ever louder.
# --------------------------------------------------------------------------
GIANT_STOMP = ["F", "F", "C7", "C7"]
GIANT_BUILD = ["Bb", "Bdim7", "F/C", "C7"]
GIANT_TRILL = [[(k * 0.25, 0.25, pair[k % 2]) for k in range(16)] for pair in ((77, 79), (77, 80), (81, 82), (82, 84))]
GIANT_BEATS = {
    "tiptoe": {"tick": "x...x...x...x...", "tock": "..x...x...x...x."},
    "march": {"snare": "....x..o....x.o."},
    "boss": {"snare": "x.o.x.o.x.o.x.oo"},
    "roll": {"snare": "x.x.x.x.xoxoxxxx"},
}
GIANT_AXES = {("duet", 3): 2.0, ("duet", 7): 2.0, ("boss", 1): 2.5, ("boss", 3): 2.5, ("boss", 5): 2.5,
              ("boss", 7): 2.5, ("build", 1): 1.0}  # (part, bar) -> beat an axe flies past


MOOT_WAR = "x..x..x.x...x.x."  # the giants' war drums: a boom on every x


def moot_layers(song: Song, b0: float, notes: list, root: int, bar: int, tune) -> None:
    """Chief Halldor's challenge, over one bar of the giants' loop. "war": drums
    the size of barrels, booming under the oom-pah, with a roll down into every
    fourth bar. "horn": the moot horn calling a fifth over the root every other
    bar, and blowing the tune itself two octaves under the piccolo."""
    for k, ch in enumerate(MOOT_WAR):
        if ch == "x":
            song.hit("war", b0 + k * 0.25, tom(55.0 if k % 8 == 0 else 73.0, 0.5), 0.5 if k == 0 else 0.34)
            if k in (0, 8):
                song.hit("war", b0 + k * 0.25, kick(0.3, low=40.0, sweep_hz=80.0, bend=28.0, decay=8.0), 0.45)
    if bar % 4 == 3:
        for k in range(8):
            song.hit("war", b0 + 2 + k * 0.25, tom((98.0, 82.0, 73.0, 55.0)[k // 2], 0.3), 0.2 + 0.03 * k)
    if bar % 2 == 0:
        for off, length, m in ((0.0, 1.5, root + 12), (1.5, 0.5, fifth_of(root) + 12), (2.0, 2.0, root + 24)):
            song.note("horn", b0 + off, length, m, 0.06, duty=0.25, vibrato=0.008, env=(0.07, 0.15, 0.0, 1.0))
            song.note("horn", b0 + off, length, m - 12, 0.05, kind="tri", env=(0.07, 0.15, 0.0, 1.0))
    elif tune:
        sing(song, "horn", b0, tune, 0.07, shift=-12, duty=0.25, gate=0.9, vibrato=0.008)


def giants(song: Song) -> np.ndarray:
    """Level 6: friendly giants hurling enormous axes. Big, stompy, a little comic."""
    form = [  # 32 bars
        ("tiptoe", GIANT_STOMP, None),
        ("march", TRIADS_A, MELODY_A),
        ("duet", TRIADS_A, MELODY_A),
        ("boss", TRIADS_B, MELODY_B),
        ("build", GIANT_BUILD, GIANT_TRILL),
    ]
    kit = {
        "snare": (lambda: snare(0.18, tone=210.0, snap=4500.0), 0.2),
        "tick": (lambda: block(1500.0), 0.06),
        "tock": (lambda: block(1050.0), 0.06),
    }
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS
            last = i == len(chords) - 1

            # Footsteps: on 1 and 3 at first, every beat once the giants get going.
            steady = part in ("tiptoe", "march") or (part == "duet" and i < 4)
            for beat in ((0, 2) if steady else (0, 1, 2, 3)):
                song.hit("stomp", b0 + beat, stomp(), 0.45 if beat % 2 == 0 else 0.3)

            # Oom-pah: a tuba on 1 and 3, a short brassy "pah" on 2 and 4. The boss fight walks in eighths.
            if part == "boss":
                for k, step in enumerate((0, 12, 7, 12, 0, 12, 7, 12)):
                    song.note("bass", b0 + k * 0.5, 0.5, root + step, 0.36, kind="tri", gate=0.6)
            else:
                song.note("bass", b0, 1, root, 0.4, kind="tri", gate=0.55)
                song.note("bass", b0 + 2, 1, fifth_of(root), 0.36, kind="tri", gate=0.55)
            for beat in (1, 3):
                strum(song, "pah", b0 + beat, notes[:3], 0.3, 0.06, spread=0.0)
            if not steady:  # the whole brass band joins as the giants get going
                pad_chord(song, "brass", b0, notes, 0.022, voices=((0.25, 0.0), (0.5, 0.06)), env=(0.15, 0.4, 0.0, 1.0))

            # Tunes: a big bassoon of a giant, then a tiny piccolo of a lumberjack answering.
            if part == "march":
                sing(song, "bassoon", b0, tune[i], 0.14, shift=-12, duty=0.25, gate=0.6, vibrato=0.0)
            elif part == "duet":
                sing(song, "piccolo", b0, tune[i], 0.06, shift=12, duty=0.125, gate=0.8, vibrato=0.01, grace=True)
                sing(song, "bassoon", b0, tune[i], 0.12, shift=-12, duty=0.25, gate=0.6, vibrato=0.0)
            elif part == "boss":
                sing(song, "bassoon", b0, tune[i], 0.12, shift=-12, duty=0.25, gate=0.75, vibrato=0.0)
                sing(song, "lead", b0, tune[i], 0.11)
                sing(song, "piccolo", b0, tune[i], 0.05, shift=12, duty=0.125, vibrato=0.01)
            elif part == "build":
                sing(song, "piccolo", b0, tune[i], 0.045, duty=0.125, gate=0.9, vibrato=0.0, env=STAB)

            # Drums and gags.
            if part == "tiptoe":
                groove(song, b0, GIANT_BEATS["tiptoe"], kit)
                if last:  # a giant tests his springy knees
                    song.hit("fx", b0 + 3, sweep(220.0, 70.0, 0.3, kind="tri") * envelope(int(0.3 * SR), 0.005, 0.05), 0.25)
            elif part == "build":
                for k in range(16):  # a snare roll that swells into the top
                    song.hit("drums", b0 + k * 0.25, snare(0.12, tone=210.0, snap=4500.0), 0.06 + 0.04 * i + 0.04 * k / 15)
                if last:  # slide whistle!
                    whistle = sweep(midi_hz(72), midi_hz(96), 1.0 * song.beat)
                    song.hit("fx", b0 + 2.5, whistle * envelope(len(whistle), 0.02, 0.08), 0.09)
            else:
                groove(song, b0, GIANT_BEATS["roll" if last else ("boss" if part == "boss" else "march")], kit)
            if (part, i) in GIANT_AXES:
                song.hit("fx", b0 + GIANT_AXES[(part, i)], whoosh(), 0.22)
            if i == 0 and part in ("duet", "boss"):
                song.hit("drums", b0, crash(), 0.06)
            if EXTRA_LAYERS:
                moot_layers(song, b0, notes, root, bar, tune[i] if tune else None)
            bar += 1

    return mixdown(song, {
        "war": {"cut": 3400, "squash": 2.2},
        "horn": {"cut": 2200, "room": True},
        "stomp": {"cut": 3000, "squash": 2.5},
        "bass": {"cut": 1500},
        "pah": {"cut": 2200, "room": True},
        "brass": {"cut": 1600, "room": True},
        "bassoon": {"cut": 2000, "room": True},
        "piccolo": {"cut": 4500, "echo": (0.75, (0.18,))},
        "lead": {"cut": 3200, "echo": (0.75, (0.2, 0.08))},
        "drums": {"cut": 7000, "squash": 2.0},
        "fx": {"cut": 4500, "squash": 2.0},
    })


# --------------------------------------------------------------------------
# Level 7, frost: the crew racing the first snow of winter over a high pass
# at night, under the northern lights Barnaby watches from his porch. The
# theme rings on a music box, as if home were calling from very far off; a
# campfire joins halfway with a warm, low counter-line. The pass runs at 80
# BPM and the avalanche at its end at exactly twice that (a beat is 24000 and
# 12000 samples), so the game can cut from one to the other on the beat.
# --------------------------------------------------------------------------
FROST_NIGHT = ["Fmaj7", "Bbmaj7/F", "Fmaj7", "Bbmaj7/F", "Dm9", "Bbmaj7", "Gm7", "C7sus"]
FROST_B = ["Dm9"] + PROG_B[1:4] + ["Dm9"] + PROG_B[5:]
FROST_SNOW = ((5, 3, 4, 2, 3, 1, 2, 0), (4, 2, 3, 1, 5, 3, 2, 1))  # the arp's eighths, drifting down the chord like flakes
FROST_STEPS = (0, 0, 12, 0, 0, 0, 7, 0)  # the bass's steps above the root, one per eighth: boots in the snow
FROST_GLASS = (0.04, 0.15, 0.6, 0.7)     # a glassy flute that breathes in
FROST_WARM = (0.03, 0.12, 0.6, 0.7)      # the campfire's square, soft at the front
FROST_BEATS = {
    "steps": {"crunch": "x...x...x...x..."},
    "far": {"kick": "x.........x.....", "crunch": "x...x...x...x...", "hand": "..............o."},
    "aurora": {"kick": "x.........x.....", "brush": "........x.......", "crunch": "x...x...x...x...", "hand": "......o.......o."},
    "lights": {"kick": "x.........x.....", "brush": "....x.......x...", "crunch": "x...x...x...x...", "hand": "..o...o...o..o.o"},
    "fire": {"kick": "x...............", "crunch": "x...x...x...x...", "hand": "...x..o....x..o."},
    "crest": {"kick": "x.........x.....", "brush": "....x.......x...", "crunch": "x...x...x...x...", "hand": "......o.......o.",
              "jingle": "..x...x...x...x."},
    "hush": {"kick": "x...............", "crunch": "x...x..........."},  # the loop's last bar, letting the wind in
}
FROST_DRUMS = {"night": "steps", "far": "far", "aurora": "aurora", "lights": "lights", "fire": "fire",
               "hearth": "aurora", "crest": "crest", "homeward": "crest"}
FROST_GUSTS = [(4, 3, 0.15), (10, 2, 0.1), (15, 3, 0.12), (22, 2, 0.1), (28, 4, 0.15), (36, 2, 0.1),
               (42, 3, 0.12), (49, 2, 0.1), (54, 3, 0.12), (62, 4, 0.17)]  # (bar, bars, gain): the last blows over the seam


def tine(song: Song, bus: str, beat: float, length: float, m: float, gain: float) -> None:
    """A music-box tine: a sine with a glassy 12.5% pulse on top, left to ring a beat past the note."""
    song.note(bus, beat, length + 1.0, m, gain, kind="sine", env=TINE)
    song.note(bus, beat, length + 1.0, m, gain * 0.3, duty=0.125, env=BELL)


def frost(song: Song) -> np.ndarray:
    """Level 7: racing the first snow over a high pass at night, under the aurora. Hushed and wide, never still."""
    form = [  # 64 bars: the night settles, then A B A; then the campfire half, A B A B
        ("night", FROST_NIGHT, None),
        ("far", PROG_A, MELODY_A),
        ("aurora", FROST_B, MELODY_B),
        ("lights", PROG_A, MELODY_A),
        ("fire", PROG_A, MELODY_A),
        ("hearth", FROST_B, MELODY_B),
        ("crest", PROG_A, MELODY_A),
        ("homeward", FROST_B, MELODY_B),
    ]
    kit = {
        "kick": (lambda: kick(0.3, low=46.0, sweep_hz=55.0, bend=26.0, decay=9.0), 0.45),  # muffled, as if under snow
        "brush": (brush, 0.1),
        "hand": (lambda: tom(233.0, 0.22), 0.08),
        "crunch": (crunch, 0.07),
        "jingle": (jingle, 0.03),
    }
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS
            settling = part == "night" and i < 4

            # The aurora: wide pads that bloom across the bar line, and a veil of the chord's third and
            # seventh up high on two sines that beat slowly against each other. Both glow and dim below.
            pad_chord(song, "pad", b0, notes, 0.013, count=4, beats=BAR_BEATS + 1.5,
                      voices=((0.125, -0.08), (0.5, 0.0), (0.25, 0.08)), env=(1.4, 1.6, 0.0, 1.0))
            for m in notes[1::2]:
                for det in (-0.03, 0.03):
                    song.note("veil", b0, BAR_BEATS + 1.5, m + 12 + det, 0.017, kind="sine", env=(1.8, 1.8, 0.0, 1.0))

            # Bass: a long low F while the night settles, then a soft eighth pulse, like boots in the snow.
            if settling:
                if i % 2 == 0:
                    song.note("bass", b0, 2 * BAR_BEATS, root, 0.3, kind="tri", env=(0.4, 1.2, 0.0, 1.0))
            else:
                for k, step in enumerate(FROST_STEPS):
                    song.note("bass", b0 + k * 0.5, 0.5, root + step, 0.32 if k % 2 == 0 else 0.22, kind="tri",
                              env=(0.006, 0.05, 0.2, 0.5), gate=0.75)

            # Snow: a soft triangle drifting down the chord. Quarters while the night settles,
            # sixteenths while the lights are brightest, eighths the rest of the way.
            if settling:
                pattern, step = FROST_SNOW[i % 2][::2], 1.0
            elif part in ("lights", "crest"):
                pattern, step = FROST_SNOW[0] + FROST_SNOW[1], 0.25
            else:
                pattern, step = FROST_SNOW[i % 2], 0.5
            arpeggiate(song, "arp", b0, notes, pattern, step, 0.06, kind="tri", length=step * 1.5, env=BELL, accent=0.75)

            # Tunes.
            if part == "night":  # home, calling from far off: the theme's first notes, echoing over the pass
                if i in (1, 3, 5):
                    for beat, length, m in MELODY_A[0]:
                        tine(song, "call", b0 + beat, length, m + 12, 0.08)
            elif part in ("far", "fire"):  # the music box alone; then softer, over the campfire
                for beat, length, m in tune[i]:
                    tine(song, "box", b0 + beat, length, m + 12, 0.13 if part == "far" else 0.12)
            elif part in ("aurora", "homeward"):  # the B tune on a glass flute; the music box catches its long notes
                sing(song, "glass", b0, tune[i], 0.085, shift=12, duty=0.125, vibrato=0.008, env=FROST_GLASS)
                for beat, length, m in tune[i]:
                    if length >= 2.0:
                        tine(song, "box", b0 + beat + 1.0, 1.0, m + 24, 0.045)
            elif part == "hearth":  # the campfire sings the B tune, the music box a sixth above it
                sing(song, "warm", b0, tune[i], 0.11, vibrato=0.008, env=FROST_WARM)
                for beat, length, m in HARMONY_B[i]:
                    tine(song, "box", b0 + beat, length, m + 12, 0.07)
            else:  # lights, crest: the music box in thirds, a glass flute holding the long notes
                for beat, length, m in tune[i]:
                    tine(song, "box", b0 + beat, length, m + 12, 0.12)
                for beat, length, m in HARMONY_A[i]:
                    tine(song, "box", b0 + beat, length, m + 12, 0.06)
                sing(song, "glass", b0, tune[i], 0.045, shift=12, duty=0.125, vibrato=0.008, env=FROST_GLASS)

            # The campfire: a warm, low square on the counter-line, then under the last B tune in tenths.
            if part in ("fire", "crest"):
                sing(song, "warm", b0, COUNTER_A[i], 0.08, vibrato=0.008, env=FROST_WARM)
            elif part == "homeward":
                sing(song, "warm", b0, HARMONY_B[i], 0.065, vibrato=0.008, env=FROST_WARM)
            if part in ("fire", "hearth"):  # and the logs popping while the crew warms up
                for _ in range(2):
                    song.hit("fire", b0 + 0.25 * int(rng.integers(0, 16)), pop(), float(rng.uniform(0.05, 0.12)))

            # Drums: just boots at first, then a muffled kick, brushes, a hand drum and, near the top, sleigh bells.
            if not settling:
                beat = "hush" if part == "homeward" and i == len(chords) - 1 else FROST_DRUMS[part]
                groove(song, b0, FROST_BEATS[beat], kit)
            if i == 0 and part in ("lights", "crest"):
                song.hit("drums", b0, crash(), 0.035)
            bar += 1

    # Wind: gusts that rise and fall every few bars. The last one swells over the seam into the night.
    for b, bars, gain in FROST_GUSTS:
        song.hit("wind", b * BAR_BEATS, gust(bars * BAR_BEATS * song.beat), gain)

    # The curtains: the pads' upper half and the veil brighten and dim in slow, uneven swells
    # (whole cycles per loop, so they wrap with it). A long filter, so the split is clean.
    t = np.arange(song.total) / song.loop_n
    glow = np.clip(0.5 + 0.32 * np.sin(2 * np.pi * 8 * t) + 0.18 * np.sin(2 * np.pi * 13 * t + 1.3), 0.0, 1.0)
    pad = song.buf("pad")
    low = lowpass(pad, 700.0, 255)
    song.bus("pad").buf = low + (pad - low) * (0.35 + 1.1 * glow)
    song.bus("veil").buf *= 0.2 + 1.2 * glow

    # Snow falling on snow: the faintest hiss, breathing slowly.
    n = song.loop_n
    song.bed += colored_noise(n, 400.0, 3000.0) * (0.8 + 0.2 * np.sin(2 * np.pi * 4 * np.arange(n) / n)) * 0.004

    return mixdown(song, {
        "pad": {"cut": 3200, "room": True, "verb": 0.5},
        "veil": {"cut": 4000, "verb": 0.8},
        "arp": {"cut": 3000, "room": True, "verb": 0.35},
        "bass": {"cut": 1400},
        "box": {"cut": 5000, "echo": (0.75, (0.32, 0.16, 0.07)), "verb": 0.45},
        "call": {"cut": 2200, "echo": (1.5, (0.55, 0.38, 0.25, 0.15)), "verb": 1.0},
        "glass": {"cut": 3600, "echo": (0.75, (0.3, 0.14)), "verb": 0.5},
        "warm": {"cut": 1500, "room": True, "verb": 0.15},
        "fire": {"cut": 3500},
        "drums": {"cut": 6000, "squash": 1.5, "verb": 0.12},
        "wind": {"cut": 6000},
    }, reverb_s=3.2, wet=0.55)


# --------------------------------------------------------------------------
# Level 7's finish, avalanche: the pass lets go behind the crew and they sled
# down it on a split log. The frost's theme at exactly twice its tempo, in
# bright octaves over a galloping bass and the rumble of the snow behind.
# --------------------------------------------------------------------------
AVALANCHE_SLIP = ["Dm", "Dm", "Bb", "C7"]       # the slab lets go
AVALANCHE_SLALOM = ["F", "Gm", "Bb", "C7"]
AVALANCHE_CALLS = [MELODY_A[0], [], MELODY_A[0], MELODY_B[7]]  # the head, shouted twice, then the climb into the theme
AVALANCHE_HEADS = [  # the head (A C E-D) a step lower every bar, downhill; the last one turns up into the theme
    shifted(MELODY_A[:1], -k)[0] for k in range(3)
] + [[(1.0, 0.5, 64), (1.5, 0.5, 67), (2.0, 1.5, 70), (3.5, 0.5, 72)]]
AVALANCHE_GALLOP = ((0.0, 0.5, 0), (0.5, 0.25, 12), (0.75, 0.25, 12))  # (beat, length, step), on every beat: dum da-da
AVALANCHE_BEATS = {
    "slip": {"low": "x..x..x.x..x..x."},
    "slip2": {"kick": "x.......x.......", "low": "x..x..x.x..x..x.", "hat": "x.x.x.x.x.x.x.x."},
    "run": {"kick": "x.......x.x.....", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x."},
    "jump": {"kick": "x.....x...x.....", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x.", "jingle": "..x...x...x...x."},
    "slalom": {"kick": "x...x...x...x...", "snare": "....x.......x...", "hat": "..x...x...x...x.", "low": "x..x..x.x..x..x."},
    "rush": {"kick": "x.xx....x.xx....", "snare": "....x..o....x..o", "hat": "x.x.x.x.x.x.x.x.", "jingle": "..x...x...x...x."},
    "roll": {"kick": "x...x...x...x..."},                                                   # plus a snare roll
    "fill": {"kick": "x.......x.......", "snare": "....x...xoxoxxxx", "hat": "x.x.x.x........."},
    "turn": {"kick": "x.......x.......", "snare": "....x...........", "hat": "x.x.x.x........."},  # plus a tom run
}
AVALANCHE_DRUMS = {  # the groove each bar plays
    "slip": ["slip", "slip", "slip2", "fill"],
    "run": ["run"] * 7 + ["fill"],
    "jump": ["jump"] * 7 + ["fill"],
    "slalom": ["slalom"] * 3 + ["roll"],
    "rush": ["rush"] * 7 + ["turn"],
}


def avalanche(song: Song) -> np.ndarray:
    """Level 7's finish: sledding down the pass on a split log, an avalanche behind. Fast and bright, still cozy."""
    form = [  # 32 bars: the slip, the theme, the B tune in thirds, a slalom, the theme at full tilt
        ("slip", AVALANCHE_SLIP, AVALANCHE_CALLS),
        ("run", TRIADS_A, MELODY_A),
        ("jump", TRIADS_B, MELODY_B),
        ("slalom", AVALANCHE_SLALOM, AVALANCHE_HEADS),
        ("rush", TRIADS_A, MELODY_A),
    ]
    kit = {
        "kick": (lambda: kick(0.2, low=52.0, sweep_hz=120.0, bend=34.0, decay=14.0), 0.48),
        "snare": (lambda: snare(0.16, tone=210.0, snap=5200.0), 0.24),
        "hat": (lambda: hat(0.035, 85.0), 0.04),
        "low": (lambda: tom(98.0, 0.3), 0.26),
        "jingle": (jingle, 0.045),
    }
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS

            # Bass: a held D as the slab lets go, then a gallop on every beat, out to the fifth on beat 3.
            if part == "slip" and i < 2:
                if i == 0:
                    song.note("bass", b0, 2 * BAR_BEATS, root, 0.4, kind="tri", env=(0.004, 0.4, 0.0, 1.0))
            else:
                for beat in range(BAR_BEATS):
                    low = fifth_of(root) if beat == 2 else root
                    for off, length, step in AVALANCHE_GALLOP:
                        song.note("bass", b0 + beat + off, length, low + step, 0.4 if off == 0 else 0.3, kind="tri", gate=0.8)

            # Brass under the tunes, and snow spray: sixteenths on a thin pulse.
            if part in ("run", "jump", "rush"):
                pad_chord(song, "pad", b0, notes, 0.02, voices=((0.25, 0.0), (0.5, 0.06)), env=(0.1, 0.3, 0.0, 1.0))
            if part != "slip" or i >= 2:
                pattern = (0, 1, 2, 3, 4, 3, 2, 1) * 2 if part in ("jump", "rush") else (0, 2, 1, 2) * 4
                arpeggiate(song, "arp", b0, notes, pattern, 0.25, 0.045 if part == "slip" else 0.055, duty=0.125)

            # Tunes.
            if part in ("slip", "run", "slalom"):  # the theme in bright octaves
                sing(song, "lead", b0, tune[i], 0.11, duty=0.25, gate=0.85)
                sing(song, "lead", b0, tune[i], 0.07, shift=12, duty=0.125, gate=0.85)
            elif part == "jump":  # the B tune up high, in thirds, over off-beat stabs
                sing(song, "lead", b0, tune[i], 0.1, shift=12, duty=0.25)
                sing(song, "harmony", b0, HARMONY_B[i], 0.06, shift=12, duty=0.125)
                for beat in (0.5, 1.5, 2.5, 3.5):
                    strum(song, "stab", b0 + beat, notes[:3], 0.25, 0.03, spread=0.0)
            else:  # rush: high, low and in thirds
                sing(song, "lead", b0, tune[i], 0.1, shift=12, duty=0.125)
                sing(song, "lead", b0, tune[i], 0.09, gate=0.85)
                sing(song, "harmony", b0, HARMONY_A[i], 0.06, shift=12, duty=0.25)

            # Drums, the crack of the slab, the log swooshing round the bends.
            beat = AVALANCHE_DRUMS[part][i]
            groove(song, b0, AVALANCHE_BEATS[beat], kit)
            if beat == "turn":  # a tom run down into the next downbeat (the loop's last one runs back to the top)
                for k in range(8):
                    song.hit("drums", b0 + 2 + k * 0.25, tom(FALLS_TOMS[k // 2]), 0.28)
            elif beat == "roll":  # a snare roll swelling into the last run
                for k in range(16):
                    song.hit("drums", b0 + k * 0.25, snare(0.1, tone=210.0, snap=5200.0), 0.04 + 0.16 * k / 15)
            if part == "slip" and i == 0:
                song.hit("fx", b0, thunder(), 0.45)
            if i == 0:
                song.hit("drums", b0, crash(), 0.065)
            if part == "jump" and i == 0:  # off a drift and into the air
                song.hit("fx", b0 - 1, whoosh(0.6), 0.2)
            elif part == "slalom":
                song.hit("fx", b0 + 2, whoosh(0.4), 0.14)
            bar += 1

    # The avalanche behind: a low rumble that surges, and the hiss of the log on the snow.
    n = song.loop_n
    t = np.arange(n) / n
    song.bed += colored_noise(n, 30.0, 160.0) * (0.75 + 0.25 * np.sin(2 * np.pi * 8 * t)) * 0.035
    song.bed += colored_noise(n, 1500.0, 6000.0) * (0.8 + 0.2 * np.sin(2 * np.pi * 16 * t + 0.5)) * 0.004

    return mixdown(song, {
        "pad": {"cut": 1500, "room": True},
        "arp": {"cut": 3000, "room": True},
        "stab": {"cut": 2200, "room": True},
        "harmony": {"cut": 3000, "room": True},
        "lead": {"cut": 3800, "echo": (0.75, (0.22, 0.08))},
        "bass": {"cut": 1800},
        "drums": {"cut": 6500, "squash": 1.8},
        "fx": {"cut": 3000, "squash": 1.5},
    })


# --------------------------------------------------------------------------
# Level 8, squall: the boss. The storm's D minor theme again, now at a run,
# for the crew's fight with the Old Squall, a giant grumpy cloud squatting on
# the ridge above the home lake. It brings its own thunder; the level brings
# the rain and the wind, so there's no bed.
# --------------------------------------------------------------------------
SQUALL_HIT = ["Dm", "Dm", "Bb", "A7"]
SQUALL_GRUMBLE = [[], STORM_CHASE[0], STORM_CHASE[2], STORM_CHASE[3]]  # the cloud mutters the chase figure
SQUALL_HARMONY_B = shifted(STORM_MELODY_B[:7], -2) + shifted(STORM_MELODY_B[7:], -2, D_HARMONIC)
SQUALL_COUNTER = shifted(COUNTER_A[:7], -2) + shifted(COUNTER_A[7:], -2, D_HARMONIC)  # COUNTER_A, in D minor
SQUALL_PUNCH = (0.004, 0.06, 0.18, 0.55)  # a square lead that bites, then settles
SQUALL_BASS = {  # steps above the root, one per eighth
    "hit": (0, 0, 0, 0, 0, 0, 12, 12),
    "verse": (0, 0, 12, 0, 0, 0, 12, 0),
    "chorus": (0, 0, 12, 0, 0, 12, 0, 12),
    "break": (0, 0, 0, 0, 0, 0, 12, 12),
    "climax": (0, 12) * 4,
}
SQUALL_ARPS = {
    "hit": (0, 2, 1, 2) * 4,
    "verse": (0, 1, 2, 1, 3, 2, 1, 2) * 2,
    "chorus": (0, 1, 2, 3, 4, 3, 2, 1) * 2,
    "break": (0, 2, 1, 2) * 4,
    "climax": (0, 2, 1, 3, 2, 4, 3, 1) * 2,
}
SQUALL_BEATS = {
    "war": {"kick": "x.......x.......", "low": "x..x..x.x..x..x."},
    "war2": {"kick": "x.......x.......", "low": "x..x..x.x..x..x.", "mid": "....x.......x...", "hat": "..x...x...x...x."},
    "gallop": {"kick": "x.xx....x.xx....", "snare": "....x.......x...", "hat": "xoxoxoxoxoxoxoxo"},
    "drive": {"kick": "x.....x.x.....x.", "snare": "....x.......x...", "hat": "xoxoxoxoxoxoxoxo", "open": "..x...x...x...x."},
    "charge": {"kick": "x.xx..x.x.xx..x.", "snare": "....x..o....x.o.", "hat": "xoxoxoxoxoxoxoxo", "open": "..x...x...x...x."},
    "stalk": {"kick": "x.........x.....", "hat": "..x...x...x...x.", "low": "x.......x......."},
    "stalk2": {"kick": "x.........x.....", "hat": "..x...x...x...x.", "low": "x..x..x.x..x..x."},
    "build": {"kick": "x...x...x...x...", "hat": "xoxoxoxoxoxoxoxo", "low": "x...x...x...x...", "mid": "..x...x...x...x."},
    "roll": {"kick": "x...x...x...x..."},                                       # plus a snare roll
    "fill": {"kick": "x.......x.......", "snare": "....x...xoxoxxxx", "hat": "x.x.x.x........."},
    "turn": {"kick": "x.xx....x.......", "snare": "....x...........", "hat": "x.x.x.x........."},  # plus a tom run
}
SQUALL_DRUMS = {  # the groove each bar plays
    "hit": ["war", "war", "war2", "turn"],
    "verse": ["gallop"] * 7 + ["fill"],
    "chorus": ["drive"] * 7 + ["fill"],
    "break": ["stalk", "stalk2", "build", "roll"],
    "climax": ["charge"] * 7 + ["turn"],
}
SQUALL_THUNDER = {("hit", 0), ("chorus", 0), ("break", 0), ("climax", 0), ("climax", 4)}  # bars that open on a thunderclap
SQUALL_CRASH = {("hit", 0), ("verse", 0), ("chorus", 0), ("climax", 0), ("climax", 4)}
SQUALL_TOMS = (196.0, 165.0, 131.0, 98.0)


def squall_layers(song: Song, b0: float, notes: list, root: int, bar: int) -> None:
    """The fight's own layers over one bar of the Squall's loop. "eye": while its
    eye is open, the home theme's sparkle breaks through the storm, a music box
    running up the chord two octaves high, and a held glimmer on its third.
    "howl": the tempest, a gale that never quite drops, thunder every other phrase."""
    up = [notes[0], notes[1], notes[2], notes[3], notes[2], notes[1]]
    for k in range(16):
        m = up[k % len(up)] + 24 + (12 if k >= 12 and bar % 2 else 0)
        song.note("eye", b0 + k * 0.25, 0.25, m, 0.085 if k % 4 else 0.12, kind="sine", env=TINE)
        if k % 4 == 0:
            song.note("eye", b0 + k * 0.25, 0.25, m, 0.035, duty=0.125, env=BELL)
    song.note("glimmer", b0, BAR_BEATS, notes[1] + 12, 0.045, kind="sine", vibrato=0.006, env=(0.4, 0.4, 0.0, 1.0))
    if bar % 2 == 0:
        song.hit("howl", b0, gale(2 * BAR_BEATS * song.beat), 0.32)
    if bar % 8 == 4:
        song.hit("howl", b0 + 2, thunder(), 0.34)
    song.note("howl", b0, BAR_BEATS, root - 12, 0.05, duty=0.125, env=(0.3, 0.3, 0.0, 1.0), vibrato=0.02)


def squall(song: Song) -> np.ndarray:
    """Level 8: the boss, a giant grumpy storm cloud on the ridge above home. Driving and urgent, never mean."""
    form = [  # 32 bars: the hit, the theme, the B tune in thirds, a breakdown, the theme again at full tilt
        ("hit", SQUALL_HIT, SQUALL_GRUMBLE),
        ("verse", STORM_A, STORM_MELODY_A),
        ("chorus", STORM_B, STORM_MELODY_B),
        ("break", STORM_RUN, STORM_CHASE),
        ("climax", STORM_A, STORM_MELODY_A),
    ]
    kit = {
        "kick": (lambda: kick(0.22, low=52.0, sweep_hz=130.0, bend=34.0, decay=13.0), 0.5),
        "snare": (lambda: snare(0.2, tone=205.0, snap=4400.0), 0.26),
        "hat": (hat, 0.045),
        "open": (lambda: hat(0.12, 24.0), 0.04),
        "low": (lambda: tom(98.0), 0.3),
        "mid": (lambda: tom(131.0), 0.24),
    }
    bar = 0
    for part, chords, tune in form:
        for i, name in enumerate(chords):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS

            # Bass: a held D while the storm gathers, then driving eighths that kick up the octave.
            if (part == "hit" and i < 3) or (part == "break" and i < 2):
                song.note("bass", b0, 4, root, 0.4, kind="tri", env=(0.004, 0.3, 0.0, 1.0))
            else:
                for k, step in enumerate(SQUALL_BASS[part]):
                    song.note("bass", b0 + k * 0.5, 0.5, root + step, 0.4, kind="tri", gate=0.8)

            # Under it all: a low buzzing drone at first, then a dark pad.
            if part == "hit":
                for m in (notes[0], notes[2]):
                    song.note("drone", b0, BAR_BEATS, m - 24, 0.03, duty=0.125, env=(0.3, 0.3, 0.0, 1.0))
            else:
                pad_chord(song, "pad", b0, notes, 0.022)

            # Arp: tense sixteenths on a thin 12.5% pulse, creeping up through the breakdown.
            if part != "hit" or i >= 2:
                gain = {"hit": 0.035, "verse": 0.055, "chorus": 0.06, "break": 0.04 + 0.01 * i}.get(part, 0.07)
                arpeggiate(song, "arp", b0, notes, SQUALL_ARPS[part], 0.25, gain, duty=0.125)

            # Tunes.
            if part == "hit":  # the cloud grumbling, low and staccato
                sing(song, "grumble", b0, tune[i], 0.1, shift=-12, duty=0.25, gate=0.65, vibrato=0.0)
            elif part == "verse":  # the theme on a punchy square; the counter-line joins halfway
                sing(song, "lead", b0, tune[i], 0.11, gate=0.85, env=SQUALL_PUNCH)
                if i >= 4:
                    sing(song, "counter", b0, SQUALL_COUNTER[i], 0.07, shift=12, duty=0.25, vibrato=0.01,
                         env=(0.03, 0.12, 0.6, 0.7))
            elif part == "chorus":  # up an octave and in thirds, over off-beat stabs
                sing(song, "lead", b0, tune[i], 0.1, shift=12, duty=0.25)
                sing(song, "harmony", b0, SQUALL_HARMONY_B[i], 0.065, shift=12, duty=0.125)
                sing(song, "lead", b0, tune[i], 0.075, gate=0.85, env=SQUALL_PUNCH)
                for beat in (0.5, 1.5, 2.5, 3.5):
                    strum(song, "stab", b0 + beat, notes[:3], 0.25, 0.03, spread=0.0)
            elif part == "break":  # the chase figure down the cadence, doubled up high as it builds
                sing(song, "lead", b0, tune[i], 0.09 + 0.01 * i, duty=0.25)
                if i >= 2:
                    sing(song, "lead", b0, tune[i], 0.05, shift=12, duty=0.125)
            else:  # climax: high, low and in thirds, over galloping power chords
                sing(song, "lead", b0, tune[i], 0.11, shift=12, duty=0.125)
                sing(song, "lead", b0, tune[i], 0.1, gate=0.85, env=SQUALL_PUNCH)
                sing(song, "harmony", b0, STORM_HARMONY[i], 0.065, shift=12, duty=0.25)
                for beat in range(BAR_BEATS):
                    for off, length, gain in ((0.0, 0.5, 0.045), (0.5, 0.25, 0.034), (0.75, 0.25, 0.034)):
                        for m in (notes[0], notes[2]):
                            song.note("chug", b0 + beat + off, length, m - 12, gain, duty=0.25, env=STAB, gate=0.8)

            # Drums, thunder, cymbals, wind.
            beat = SQUALL_DRUMS[part][i]
            groove(song, b0, SQUALL_BEATS[beat], kit)
            if beat == "turn":  # a tom run down into the next downbeat (the last bar's runs back to the top)
                for k in range(8):
                    song.hit("drums", b0 + 2 + k * 0.25, tom(SQUALL_TOMS[k // 2]), 0.3)
            elif beat == "roll":  # a snare roll swelling into the climax
                for k in range(16):
                    song.hit("drums", b0 + k * 0.25, snare(0.12, tone=205.0, snap=4400.0), 0.05 + 0.17 * k / 15)
            if part == "break" and i == 2:  # the gale gets up for two bars and stops dead on the climax
                song.hit("wind", b0, gale(2 * BAR_BEATS * song.beat), 0.5)
            if (part, i) in SQUALL_THUNDER:
                song.hit("fx", b0, thunder(), 0.5)
            if (part, i) in SQUALL_CRASH:
                song.hit("drums", b0, crash(), 0.065)
            if EXTRA_LAYERS:
                squall_layers(song, b0, notes, root, bar)
            bar += 1

    return mixdown(song, {
        "eye": {"cut": 6000, "echo": (0.75, (0.3, 0.14))},
        "glimmer": {"cut": 5000, "room": True},
        "howl": {"cut": 2600},
        "drone": {"cut": 900},
        "pad": {"cut": 1000, "room": True},
        "arp": {"cut": 2800, "room": True},
        "stab": {"cut": 2200, "room": True},
        "chug": {"cut": 1800},
        "grumble": {"cut": 1600, "room": True},
        "counter": {"cut": 1900, "room": True},
        "harmony": {"cut": 3000, "room": True},
        "lead": {"cut": 3600, "echo": (0.75, (0.25, 0.1))},
        "bass": {"cut": 1800},
        "drums": {"cut": 7000, "squash": 1.8},
        "fx": {"cut": 3200, "squash": 1.5},
        "wind": {"cut": 5000},
    })


# --------------------------------------------------------------------------
# Level 9, finale: the canopy theme in its fullest dress. Same key, tune and
# tempo, plus a counter-melody, harmonies, bells and a warmer band.
# --------------------------------------------------------------------------
FINALE_COUNTER_B = [  # a fiddle under MELODY_B, moving where the tune holds still
    [(1.0, 0.5, 57), (1.5, 0.5, 60), (2.0, 0.5, 62), (2.5, 0.5, 65), (3.0, 1.0, 64)],
    [(0.0, 1.5, 62), (1.5, 0.5, 58), (2.0, 2.0, 57)],
    [(1.0, 0.5, 57), (1.5, 0.5, 60), (2.0, 0.5, 64), (2.5, 0.5, 65), (3.0, 1.0, 64)],
    [(0.0, 2.0, 64), (2.0, 1.0, 62), (3.0, 1.0, 59)],
    [(0.0, 1.0, 57), (1.0, 1.0, 60), (2.0, 1.0, 62), (3.0, 1.0, 65)],
    [(0.0, 2.0, 62), (2.0, 1.0, 65), (3.0, 1.0, 64)],
    [(0.0, 1.0, 62), (1.0, 1.0, 60), (2.0, 1.0, 58), (3.0, 1.0, 57)],
    [(0.0, 2.0, 58), (2.0, 2.0, 60)],
]


def finale(song: Song) -> np.ndarray:
    """Level 9: the last day home, from sunny forest to dusk at the cabin. Triumphant, still cozy."""
    form = [  # 32 bars: A B A B, the second pair up an octave
        ("A", PROG_A, MELODY_A, COUNTER_A),
        ("B", PROG_B, MELODY_B, FINALE_COUNTER_B),
        ("A2", PROG_A, MELODY_A, COUNTER_A),
        ("B2", PROG_B, MELODY_B, FINALE_COUNTER_B),
    ]
    harmony = {"B": HARMONY_B, "A2": HARMONY_A, "B2": HARMONY_B}
    bar = 0
    for part, prog, tune, counter in form:
        for i, name in enumerate(prog):
            notes, root = CHORDS[name]
            b0 = bar * BAR_BEATS
            up = part in ("A2", "B2")
            lift = 12 if up and i % 2 == 1 else 0

            # The canopy's band: lazy arp, walking bass, pad.
            pattern = [0, 2, 1, 3, 2, 1, 3, 2] if i % 2 == 0 else [0, 1, 2, 3, 1, 2, 3, 1]
            for k, idx in enumerate(pattern):
                song.note("arp", b0 + k * 0.5, 0.42, notes[idx] + lift, 0.1 if k % 2 == 0 else 0.075, duty=0.25, env=PLUCK)
            for beat, length, step in [(0.0, 1.25, 0), (1.5, 0.45, 7), (2.5, 0.9, 0), (3.5, 0.45, 12)]:
                song.note("bass", b0 + beat, length, root + step, 0.42, kind="tri")
            pad_chord(song, "pad", b0, notes, 0.03)
            if up:  # warm strings: a soft triangle an octave under the pad
                song.note("strings", b0, BAR_BEATS, notes[0] - 12, 0.1, kind="tri", env=SWELL)

            # The tune, then a third below it, then the counter-melody.
            shift = 12 if up else 0
            sing(song, "lead", b0, tune[i], 0.11 if up else 0.13, shift=shift, duty=0.125 if up else 0.5)
            if up:
                sing(song, "lead", b0, tune[i], 0.06)
            if part in harmony:
                sing(song, "harmony", b0, harmony[part][i], 0.065, shift=shift, duty=0.25, vibrato=0.004)
            if part != "A" or i >= 4:
                sing(song, "counter", b0, counter[i], 0.09 if counter is COUNTER_A else 0.08,
                     duty=0.25, vibrato=0.01, env=(0.03, 0.12, 0.6, 0.7))
            for beat, length, m in tune[i]:  # bells answer the long notes
                if length >= 1.5:
                    song.note("bells", b0 + beat + 0.5, 0.5, m + 12, 0.05, duty=0.125, env=BELL)

            # Drums: the canopy's boom-bap, fuller in the second half.
            for beat in (0.0, 2.5) + ((3.75,) if i % 4 == 3 else ()):
                song.hit("drums", b0 + beat, kick(), 0.55)
            for beat in (1.0, 3.0):
                song.hit("drums", b0 + beat, snare(), 0.2)
            for k in range(16 if up else 8):
                step = 0.25 if up else 0.5
                song.hit("drums", b0 + k * step, hat(), 0.05 * (1.0 if k % 2 == 0 else 0.55))
            if part in ("B", "B2"):
                for k in range(8):
                    song.hit("drums", b0 + k * 0.5 + 0.25, shaker(), 0.02)
            if i == 0 and up:
                song.hit("drums", b0, crash(), 0.06)
            if part == "B2" and i == 7:
                for k in range(4):
                    song.hit("drums", b0 + 3 + k * 0.25, tom((196.0, 165.0, 131.0, 110.0)[k]), 0.3)
            bar += 1

    return mixdown(song, {
        "arp": {"cut": 2200, "room": True},
        "pad": {"cut": 1100, "room": True},
        "strings": {"cut": 1200, "room": True},
        "counter": {"cut": 1900, "room": True},
        "harmony": {"cut": 2600, "room": True},
        "lead": {"cut": 3400, "echo": (0.75, (0.32, 0.12))},
        "bells": {"cut": 4500, "echo": (0.75, (0.3, 0.12))},
        "bass": {"cut": 1800},
        "drums": {"cut": 7000},
    })


# --------------------------------------------------------------------------
# The soundtrack.
# --------------------------------------------------------------------------
class Loop(NamedTuple):
    compose: Callable[[Song], np.ndarray]
    bpm: float
    bars: int
    swing: float = 0.0
    rate: int = 32000
    seed: int = 1977
    file: str = ""


SONGS = {
    "canopy": Loop(canopy, 76.0, 32, swing=0.085, file="canopy_lofi"),
    "storm": Loop(storm, 112.0, 40, seed=2),
    "village": Loop(village, 84.0, 32, swing=0.06, seed=3),
    "falls": Loop(falls, 96.0, 32, seed=4),
    "dream": Loop(dream, 90.0, 32, rate=48000, seed=5),
    "giants": Loop(giants, 100.0, 32, seed=6),
    "frost": Loop(frost, 80.0, 64, seed=7),
    "avalanche": Loop(avalanche, 160.0, 32, seed=10),
    "squall": Loop(squall, 138.0, 32, seed=9),
    "finale": Loop(finale, 76.0, 32, swing=0.085, seed=8),
}


class Stems(NamedTuple):
    song: str                    # the loop in SONGS they are cut from
    stems: dict                  # stem name -> the buses in it (or "*": every bus no other stem takes)
    master: tuple                # the stems the loudness is set by (the fight at its usual pitch)


# Boss fights play their loop as synchronised stems the game turns up and down as
# the fight goes (Audio.set_layers). Each stem is assets/music/<name>_<stem>.ogg.
STEMS = {
    # The Old Squall: its storm (core), the theme over it, the fury of round two,
    # the tempest of round three, and the home theme's sparkle when its eye opens.
    "squall": Stems("squall", {
        "core": ["bass", "drums", "drone", "pad", "grumble"],
        "theme": ["lead", "counter", "harmony"],
        "fury": ["chug", "stab", "arp"],
        "tempest": ["fx", "wind", "howl"],
        "eye": ["eye", "glimmer"],
    }, ("core", "theme")),
    # Chief Halldor's challenge: the giants' own loop (so the level's music runs on
    # into the fight without a seam), then war drums, then the moot horns.
    "moot": Stems("giants", {"core": "*", "war": ["war"], "horn": ["horn"]}, ("core",)),
}


def render_stems(name: str, out_dir: str) -> None:
    """Renders a boss fight's stems: one composition, its buses split into stems,
    each mastered with the same gain and drive (set by the `master` stems), so
    they add up to the whole and can be faded in and out in step."""
    global SR, rng, EXTRA_LAYERS
    st = STEMS[name]
    spec = SONGS[st.song]
    SR, rng = spec.rate, np.random.default_rng(spec.seed)
    EXTRA_LAYERS = True
    BUS_OUT.clear()
    song = Song(spec.bpm, spec.bars, spec.swing)
    spec.compose(song)
    EXTRA_LAYERS = False
    taken = {b for buses in st.stems.values() if buses != "*" for b in buses}
    parts = {}
    for stem, buses in st.stems.items():
        names = [b for b in BUS_OUT if b not in taken] if buses == "*" else buses
        x = np.zeros(song.total)
        for b in names:
            x += BUS_OUT[b]
        parts[stem] = x
    first = next(iter(st.stems))
    parts[first] = parts[first] + vinyl(song.total)
    looped = {k: wrap(v, song.loop_n) + (song.bed if k == first else 0.0) for k, v in parts.items()}
    # The master: set on the usual mix, then applied the same to every stem.
    base = lowpass(sum(looped[k] for k in st.master), 6500, wrap=True)
    scale = 1.0 / np.max(np.abs(base))
    lo, hi = 0.6, MAX_DRIVE
    for _ in range(24):
        drive = float(np.sqrt(lo * hi))
        if rms_db(saturate(base * scale, drive)) < TARGET_RMS_DB:
            lo = drive
        else:
            hi = drive
    y = np.tanh(drive * base * scale) / np.tanh(drive)
    peak = np.max(np.abs(y)) / 0.84
    for stem, x in looped.items():
        x = lowpass(x, 6500, wrap=True) * scale
        out = np.round(np.tanh(drive * x) / np.tanh(drive) / peak * 512.0) / 512.0
        write_ogg(out, os.path.abspath(os.path.join(out_dir, f"{name}_{stem}.ogg")))
        print(f"wrote {name}_{stem}.ogg  ({song.loop_s:.3f}s, RMS {rms_db(out):.2f} dB)")


def write_ogg(out: np.ndarray, out_path: str) -> None:
    pcm = (np.clip(out, -1.0, 1.0) * 32767).astype("<i2")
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


def render(name: str, out_dir: str) -> None:
    global SR, rng
    spec = SONGS[name]
    SR, rng = spec.rate, np.random.default_rng(spec.seed)
    song = Song(spec.bpm, spec.bars, spec.swing)
    mix = spec.compose(song)
    mix += vinyl(song.total)
    looped = wrap(mix, song.loop_n) + song.bed
    if name == "canopy":  # mastered exactly as it shipped
        out, drive = cassette(looped, wrap_ends=False)
    else:
        out, drive = cassette(looped, TARGET_RMS_DB)

    out_path = os.path.abspath(os.path.join(out_dir, f"{spec.file or name}.ogg"))
    pcm = (out * 32767).astype("<i2")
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
    print(f"wrote {out_path}  ({song.loop_s:.3f}s loop, {spec.bpm:g} BPM, {os.path.getsize(out_path) // 1024} KiB, "
          f"RMS {rms_db(out):.2f} dB, drive {drive:.2f})")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("names", nargs="*", default=["all"], help=f"loops to render: all, {', '.join(SONGS)}, or a boss fight's stems: {', '.join(STEMS)}")
    parser.add_argument("--out", default=os.path.join(os.path.dirname(__file__), "..", "assets", "music"))
    args = parser.parse_args()
    # (The Squall's loop ships only as its stems.)
    names = [n for n in SONGS if n not in ("canopy", "squall")] + list(STEMS) if "all" in args.names else args.names
    unknown = [n for n in names if n not in SONGS and n not in STEMS]
    if unknown:
        parser.error(f"unknown loop(s): {', '.join(unknown)}")
    os.makedirs(args.out, exist_ok=True)
    for name in names:
        if name in STEMS:
            render_stems(name, args.out)
        else:
            render(name, args.out)


if __name__ == "__main__":
    sys.exit(main())
