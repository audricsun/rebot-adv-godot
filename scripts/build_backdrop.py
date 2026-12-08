#!/usr/bin/env python3
"""Generate the level 1 backdrop (1280x360) in the SR-7 palette.

A dark facility wall: cold horizon glow, structural silhouettes, brick courses,
a dim cyan light pool near the play line, and a vignette so the white robot
always wins the contrast fight. Re-run to tweak; the level sprite just points at
the PNG.
"""

from __future__ import annotations

import os
import random

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "environment", "backdrop_level01.png")

W, H = 1280, 360
RNG = random.Random(7)


def vertical_gradient() -> np.ndarray:
    """Dark at the top and bottom, a cold glow around the play line."""
    y = np.linspace(0.0, 1.0, H)[:, None]
    top = np.array([7, 10, 16], np.float32)
    glow = np.array([19, 27, 40], np.float32)
    bot = np.array([8, 11, 17], np.float32)
    t = np.clip(y / 0.78, 0.0, 1.0)
    lower = np.clip((y - 0.78) / 0.22, 0.0, 1.0)
    row = top * (1 - t)[:, :, None] + glow * t[:, :, None]
    row = row * (1 - lower)[:, :, None] + bot * lower[:, :, None]
    return np.repeat(row, W, axis=1)


def main() -> None:
    arr = vertical_gradient()
    img = Image.fromarray(arr.astype(np.uint8), "RGB")
    d = ImageDraw.Draw(img, "RGBA")

    # ---- structural silhouettes ----------------------------------------
    structures = [
        (26, 92, 132), (150, 54, 196), (214, 78, 96),
        (330, 44, 168), (404, 96, 208), (520, 60, 120),
        (612, 40, 176), (676, 108, 88), (800, 56, 150),
        (874, 88, 204), (980, 48, 110), (1050, 72, 170),
        (1148, 60, 96), (1222, 44, 186),
    ]
    for x, w, top_y in structures:
        shade = RNG.choice([(11, 16, 24), (10, 14, 21), (13, 19, 28)])
        d.rectangle([x, top_y, x + w - 1, 322], fill=shade)
        d.line([x, top_y, x, 322], fill=(20, 29, 42, 255))
        d.line([x + w - 1, top_y + 6, x + w - 1, 322], fill=(16, 23, 34, 255))
        # a couple of dim lit slots
        if RNG.random() < 0.55:
            sy = top_y + RNG.randint(18, max(19, min(120, 300 - top_y)))
            d.rectangle([x + w - 10, sy, x + w - 8, sy + 10],
                        fill=(28, 62, 92, 210))
        if RNG.random() < 0.35:
            sy = top_y + RNG.randint(16, max(17, min(150, 300 - top_y)))
            d.rectangle([x + 8, sy, x + 40, sy + 1],
                        fill=(17, 30, 45, 255))

    # ---- brick courses across the wall ---------------------------------
    for row, y in enumerate(range(6, 322, 18)):
        d.line([0, y, W, y], fill=(5, 8, 13, 110))
        offset = (row % 2) * 14
        for x in range(-28 + offset, W, 28):
            d.line([x, y, x, y + 18], fill=(5, 8, 13, 90))
            if RNG.random() < 0.10:
                d.rectangle([x + 2, y + 2, x + 26, y + 17],
                            fill=(18, 26, 39, 26))

    # ---- cold light pool + ground fog ----------------------------------
    base = np.array(img, np.float32)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d2 = ((xx - 660) / 460.0) ** 2 + ((yy - 300) / 150.0) ** 2
    pool = np.clip(1.0 - d2, 0.0, 1.0) ** 2
    tint = np.array([34, 86, 128], np.float32)
    base += pool[:, :, None] * tint * 0.20

    fog = np.clip((yy - 262) / 58.0, 0.0, 1.0) * (1.0 - np.clip((yy - 320) / 40.0, 0.0, 1.0))
    base += fog[:, :, None] * np.array([26, 48, 70], np.float32) * 0.10

    # ---- vignette -------------------------------------------------------
    vx = np.clip(np.abs(xx - W / 2) / (W / 2), 0.0, 1.0) ** 2.2
    vig = 1.0 - 0.55 * vx - 0.28 * np.clip((yy - 250) / 110.0, 0.0, 1.0) ** 2
    base *= vig[:, :, None]

    out = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT)
    print("wrote", os.path.relpath(OUT, ROOT), out.size)


if __name__ == "__main__":
    main()
