#!/usr/bin/env python3
"""Generate the ambient music loop (24 s, seamless) as a mono WAV.

Cold synth pad over Am - F - Dm - Em, a slow bass pulse, sparse bell notes and a
filtered wind texture. No samples, no licences. The loop tail is folded into the
head so the seam is inaudible.
"""

from __future__ import annotations

import os
import wave

import numpy as np

SR = 22050
BPM = 80.0
BEAT = 60.0 / BPM
BAR = 4.0 * BEAT
CHORD = 2.0 * BAR
DUR = 4.0 * CHORD
TAIL = 1.0
N = int(SR * DUR)
TOTAL = N + int(SR * TAIL)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "music", "ambient_loop.wav")

RNG = np.random.default_rng(11)


def buf(seconds: float) -> np.ndarray:
    return np.zeros(int(SR * seconds) + 1)


def add(dst: np.ndarray, src: np.ndarray, at: float, gain: float = 1.0) -> None:
    i = int(at * SR)
    n = min(len(src), len(dst) - i)
    if n > 0:
        dst[i:i + n] += src[:n] * gain


def sine(freq: float, n: int, phase: float = 0.0) -> np.ndarray:
    return np.sin(2.0 * np.pi * freq * np.arange(n) / SR + phase)


def triangle(freq: float, n: int) -> np.ndarray:
    ph = (freq * np.arange(n) / SR) % 1.0
    return 4.0 * np.abs(ph - 0.5) - 1.0


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    a = 1.0 - np.exp(-2.0 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def envelope(n: int, attack: float, release: float,
             sustain: float = 1.0) -> np.ndarray:
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-3), 0.0, 1.0)
    r = np.clip((n / SR - t) / max(release, 1e-3), 0.0, 1.0)
    return a * r * sustain


CHORDS = [
    # name, pad tones (Hz), bass root (Hz)
    ("Am", (220.00, 261.63, 329.63), 110.00),
    ("F", (174.61, 220.00, 261.63), 87.31),
    ("Dm", (146.83, 174.61, 220.00), 73.42),
    ("Em", (164.81, 196.00, 246.94), 82.41),
]


def pad() -> np.ndarray:
    out = buf(TOTAL / SR)
    seg = CHORD + 0.8
    for idx, (_, tones, root) in enumerate(CHORDS):
        n = int(seg * SR)
        env = envelope(n, 1.4, 1.6)
        voice = np.zeros(n)
        for tone in tones:
            voice += sine(tone, n) * 0.5
            voice += sine(tone * 1.0027, n, 0.7) * 0.3
            voice += triangle(tone * 0.5, n) * 0.18
        voice += sine(root, n) * 0.35           # sub root
        voice *= env
        add(out, voice, idx * CHORD, 0.16)
    return lowpass(out, 1350.0)


def bass() -> np.ndarray:
    out = buf(TOTAL / SR)
    step = 2.0 * BEAT
    t = 0.0
    i = 0
    while t < DUR + TAIL:
        chord = CHORDS[int(t // CHORD) % 4]
        root = chord[2]
        n = int(0.75 * SR)
        tt = np.arange(n) / SR
        env = np.clip(tt / 0.004, 0.0, 1.0) * np.exp(-tt / 0.28)
        note = sine(root, n) * 0.8 + sine(root * 2.0, n) * 0.2
        add(out, note * env, t, 0.34)
        t += step
        i += 1
    return lowpass(out, 380.0)


def bells() -> np.ndarray:
    out = buf(TOTAL / SR)
    step = BEAT
    t = 0.0
    while t < DUR + TAIL:
        chord = CHORDS[int(t // CHORD) % 4]
        tone = chord[1][RNG.integers(0, 3)] * 2.0
        n = int(0.55 * SR)
        tt = np.arange(n) / SR
        env = np.clip(tt / 0.003, 0.0, 1.0) * np.exp(-tt / 0.16)
        note = sine(tone, n) * 0.7 + sine(tone * 2.01, n) * 0.2
        add(out, note * env, t, 0.075)
        t += 2.0 * step
    return out


def wind() -> np.ndarray:
    n = TOTAL + 1
    noise = RNG.standard_normal(n)
    body = lowpass(noise, 700.0) - lowpass(noise, 160.0)
    lfo = 0.55 + 0.45 * np.sin(2.0 * np.pi * 0.043 * np.arange(n) / SR)
    return body * lfo


def delay(x: np.ndarray, seconds: float, feedback: float,
          mix: float) -> np.ndarray:
    d = int(seconds * SR)
    y = x.copy()
    for i in range(d, len(y)):
        y[i] += y[i - d] * feedback
    return x * (1.0 - mix) + y * mix


def main() -> None:
    mix = pad() + bass() + bells() + wind() * 0.03
    mix = delay(mix, 0.375, 0.28, 0.22)

    body = mix[:N].copy()
    tail = mix[N:N + int(SR * TAIL)]
    k = len(tail)
    ramp = np.linspace(0.0, 1.0, k)
    body[:k] = body[:k] * ramp + tail * (1.0 - ramp)

    peak = float(np.max(np.abs(body)))
    body *= 0.6 / peak if peak > 1e-9 else 1.0

    data = (np.clip(body, -1.0, 1.0) * 32767.0).astype("<i2")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with wave.open(OUT, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("wrote", os.path.relpath(OUT, ROOT), "%.1fs" % (len(body) / SR))


if __name__ == "__main__":
    main()
