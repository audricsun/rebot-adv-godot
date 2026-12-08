#!/usr/bin/env python3
"""Projectile art: the homing missile (2 frames) and its smoke puff."""

import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MISSILE = os.path.join(ROOT, "assets", "projectiles", "missile-sheet.png")
SMOKE = os.path.join(ROOT, "assets", "fx", "smoke.png")

C = {
    "outline": (9, 13, 21),
    "gray_mid": (99, 117, 145),
    "gray_light": (150, 167, 190),
    "white": (231, 239, 248),
    "cyan": (139, 226, 255),
    "cyan_hot": (206, 246, 255),
    "blue_mid": (46, 128, 205),
}


def missile_frame(long_flame: bool) -> Image.Image:
    body = {}
    def put(x, y, c): body[(x, y)] = c
    def rect(x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                put(x, y, c)

    put(7, 1, "white"); put(8, 1, "white")
    for x in range(6, 10):
        put(x, 2, "white")
    for y in range(3, 11):
        put(6, y, "white"); put(7, y, "white")
        put(8, y, "gray_light"); put(9, y, "gray_mid")
    for x in range(6, 10):
        put(x, 7, "cyan")
    put(7, 7, "cyan_hot")
    put(8, 5, "outline"); put(9, 5, "outline")
    rect(4, 9, 5, 11, "gray_mid")
    rect(10, 9, 11, 11, "gray_mid")

    filled = set(body)
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for (x, y), c in body.items():
        img.putpixel((x, y), (*C[c], 255))
    for (x, y) in filled:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                if q not in filled and 0 <= q[0] < 16 and 0 <= q[1] < 16:
                    img.putpixel(q, (*C["outline"], 255))

    flame_to = 14 if long_flame else 13
    for y in range(12, flame_to + 1):
        for x in range(6, 10):
            img.putpixel((x, y), (*C["cyan"], 255))
    img.putpixel((6, 13), (*C["blue_mid"], 255))
    img.putpixel((9, 13), (*C["blue_mid"], 255))
    img.putpixel((7, 14), (*C["cyan_hot"], 255))
    img.putpixel((8, 14), (*C["cyan_hot"], 255))
    return img


def smoke_puff() -> Image.Image:
    img = Image.new("RGBA", (6, 6), (0, 0, 0, 0))
    for y in range(6):
        for x in range(6):
            d = ((x - 2.5) ** 2 + (y - 2.5) ** 2) ** 0.5
            a = max(0.0, 1.0 - d / 3.0)
            if a <= 0.0:
                continue
            a = (a * 1.6)
            a = min(1.0, a)
            g = 205 + int(25 * a)
            img.putpixel((x, y), (g, g, min(255, g + 8), int(a * 200)))
    return img


def main() -> None:
    sheet = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    sheet.paste(missile_frame(True), (0, 0))
    sheet.paste(missile_frame(False), (16, 0))
    os.makedirs(os.path.dirname(MISSILE), exist_ok=True)
    sheet.save(MISSILE)
    os.makedirs(os.path.dirname(SMOKE), exist_ok=True)
    smoke_puff().save(SMOKE)
    print("wrote", os.path.relpath(MISSILE, ROOT), "and", os.path.relpath(SMOKE, ROOT))


if __name__ == "__main__":
    main()
