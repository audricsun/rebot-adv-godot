#!/usr/bin/env python3
"""Synthesise the game's SFX set as 22.05 kHz mono WAVs.

Everything is generated from oscillators and noise with numpy — no samples, no
licences. Short, punchy, chiptune-adjacent sounds that sit under the pixel art.

Outputs (assets/audio/sfx/)
  ui_move ui_confirm jump swing hit hurt enemy_hurt enemy_death
  laser_charge laser_fire missile_launch explosion splash glob_fire shotgun_fire
"""

from __future__ import annotations

import os
import wave

import numpy as np

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")


def n_of(seconds: float) -> int:
    return max(1, int(SR * seconds))


def env(n: int, attack: float = 0.005, decay: float = 0.1,
        power: float = 1.0) -> np.ndarray:
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    d = np.exp(-t / max(decay, 1e-4))
    return (a * d) ** power


def sine(freq, n: int) -> np.ndarray:
    f = np.linspace(freq[0], freq[1], n) if isinstance(freq, tuple) else np.full(n, freq)
    return np.sin(2.0 * np.pi * np.cumsum(f) / SR)


def square(freq, n: int, duty: float = 0.5) -> np.ndarray:
    f = np.linspace(freq[0], freq[1], n) if isinstance(freq, tuple) else np.full(n, freq)
    ph = (np.cumsum(f) / SR) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def saw(freq, n: int) -> np.ndarray:
    f = np.linspace(freq[0], freq[1], n) if isinstance(freq, tuple) else np.full(n, freq)
    return 2.0 * ((np.cumsum(f) / SR) % 1.0) - 1.0


def noise(n: int, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).standard_normal(n)


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    a = 1.0 - np.exp(-2.0 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += a * (v - acc)
        y[i] = acc
    return y


def highpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    return x - lowpass(x, cutoff)


def normalise(x: np.ndarray, peak: float = 0.72) -> np.ndarray:
    m = float(np.max(np.abs(x)))
    return x * (peak / m) if m > 1e-9 else x


def write(name: str, x: np.ndarray) -> None:
    x = normalise(x)
    n = len(x)
    fade = min(n // 200, 48)
    if fade > 1:
        x[:fade] *= np.linspace(0.0, 1.0, fade)
        x[-fade:] *= np.linspace(1.0, 0.0, fade)
    data = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2")
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("wrote", os.path.relpath(path, ROOT), "%.2fs" % (n / SR))


def main() -> None:
    # ---- UI ------------------------------------------------------------
    n = n_of(0.045)
    write("ui_move", square(1046.0, n, 0.5) * env(n, 0.001, 0.02) * 0.5)

    a = n_of(0.06)
    b = n_of(0.08)
    write("ui_confirm", np.concatenate([
        square(659.0, a, 0.5) * env(a, 0.002, 0.05),
        square(988.0, b, 0.5) * env(b, 0.002, 0.06),
    ]) * 0.55)

    # ---- movement ------------------------------------------------------
    n = n_of(0.16)
    t = np.arange(n) / SR
    jump = (sine((240.0, 680.0), n) * 0.8
            + square((120.0, 340.0), n, 0.35) * 0.25)
    jump *= env(n, 0.004, 0.09)
    puff = lowpass(noise(n, 1), 1800.0) * env(n, 0.002, 0.03) * 0.35
    write("jump", jump + puff)

    # ---- melee ---------------------------------------------------------
    n = n_of(0.14)
    write("swing", (highpass(noise(n, 2), 900.0) * env(n, 0.006, 0.05)
                    + sine((520.0, 220.0), n) * env(n, 0.004, 0.04) * 0.35))

    n = n_of(0.10)
    write("hit", (sine((210.0, 70.0), n) * env(n, 0.001, 0.045)
                  + highpass(noise(n, 3), 1200.0) * env(n, 0.001, 0.022) * 0.55))

    # ---- damage --------------------------------------------------------
    n = n_of(0.28)
    write("hurt", (saw((420.0, 90.0), n) * 0.5
                   + square((210.0, 45.0), n, 0.3) * 0.35
                   + highpass(noise(n, 4), 800.0) * env(n, 0.002, 0.05) * 0.25)
          * env(n, 0.004, 0.12))

    n = n_of(0.10)
    write("enemy_hurt", (square(170.0, n, 0.5) * env(n, 0.001, 0.03)
                         + highpass(noise(n, 5), 1800.0) * env(n, 0.001, 0.02) * 0.5))

    n = n_of(0.40)
    write("enemy_death", (lowpass(noise(n, 6), 800.0) * env(n, 0.004, 0.18)
                          + sine((70.0, 40.0), n) * env(n, 0.004, 0.2) * 0.7
                          + highpass(noise(n, 7), 2500.0) * env(n, 0.001, 0.04) * 0.5))

    # ---- skills --------------------------------------------------------
    n = n_of(0.22)
    t = np.arange(n) / SR
    charge = sine((250.0, 1500.0), n) * (1.0 + 0.25 * np.sin(2 * np.pi * 38 * t))
    charge += square((500.0, 1300.0), n, 0.25) * 0.14
    write("laser_charge", charge * env(n, 0.02, 0.17))

    n = n_of(0.30)
    write("laser_fire", (
        saw((1500.0, 220.0), n) * env(n, 0.002, 0.09)
        + highpass(noise(n, 8), 900.0) * env(n, 0.002, 0.05) * 0.7
        + sine(2400.0, n) * env(n, 0.001, 0.03) * 0.4
        + sine((60.0, 40.0), n) * env(n, 0.002, 0.08) * 0.5
    ))

    n = n_of(0.38)
    write("missile_launch", (
        lowpass(noise(n, 9), 700.0) * env(n, 0.02, 0.24)
        + sine((70.0, 160.0), n) * env(n, 0.01, 0.24) * 0.55
        + highpass(noise(n, 10), 2500.0) * env(n, 0.001, 0.05) * 0.4
    ))

    n = n_of(0.55)
    write("explosion", (
        lowpass(noise(n, 11), 600.0) * env(n, 0.004, 0.28)
        + sine((45.0, 30.0), n) * env(n, 0.004, 0.33) * 0.8
        + highpass(noise(n, 12), 2500.0) * env(n, 0.001, 0.06) * 0.6
    ))

    n = n_of(0.28)
    write("shotgun_fire", (
        lowpass(noise(n, 20), 1400.0) * env(n, 0.001, 0.1)
        + sine((120.0, 55.0), n) * env(n, 0.002, 0.12) * 0.8
        + highpass(noise(n, 21), 3000.0) * env(n, 0.001, 0.025) * 0.6
    ))

    n = n_of(0.18)
    write("glob_fire", (
        lowpass(noise(n, 14), 500.0) * env(n, 0.004, 0.08)
        + sine((180.0, 90.0), n) * env(n, 0.004, 0.07) * 0.7
    ))

    n = n_of(0.22)
    write("splash", (
        (lowpass(noise(n, 13), 2000.0) - lowpass(noise(n, 13), 500.0))
        * env(n, 0.008, 0.08)
        + sine((300.0, 520.0), n) * env(n, 0.004, 0.05) * 0.4
    ))


if __name__ == "__main__":
    main()
