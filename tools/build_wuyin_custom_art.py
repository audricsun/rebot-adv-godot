#!/usr/bin/env python3
"""Generate semantic placeholder art for Wuyin units that LPC cannot represent:
Mist Treant, Cloud Carp and Tree King.

Outputs sheet PNG + JSON, then run scripts/build_godot_resources.py on each pair.
"""
from __future__ import annotations

import json
import math
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "character")


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0)), ImageDraw.Draw(new(w, h))[0] if False else None


def canvas(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def save(name, frames, animations, w, h):
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    meta = []
    for i, frame in enumerate(frames):
        sheet.alpha_composite(frame, (i * w, 0))
        meta.append({"x": i * w, "y": 0, "w": w, "h": h})
    png = os.path.join(folder, "%s-sheet.png" % name)
    js = os.path.join(folder, "%s-sheet.json" % name)
    sheet.save(png)
    with open(js, "w") as f:
        json.dump({"frames": meta, "animations": animations}, f, indent=1)
    print("wrote", os.path.relpath(png, ROOT), os.path.relpath(js, ROOT))


# --- Mist Treant -----------------------------------------------------------

TREANT_TRUNK = (80, 54, 31, 255)
TREANT_DARK = (39, 25, 15, 255)
TREANT_LEAF = (42, 72, 40, 255)
TREANT_BRANCH = (20, 15, 12, 255)
TREANT_EYE = (232, 196, 63, 255)


def treant_frame(phase, mode="idle", hurt=False, dead=0):
    img, d = canvas(64, 64)
    sway = int(round(math.sin(phase * math.tau) * 1.5))
    if dead:
        # collapsed trunk and scattered roots
        d.rectangle((20, 46 + dead * 3, 44, 61), fill=TREANT_DARK)
        d.rectangle((24, 42 + dead * 3, 40, 49 + dead * 3), fill=TREANT_TRUNK)
        d.line((12, 60, 28, 52), fill=TREANT_BRANCH, width=3)
        d.line((52, 60, 36, 52), fill=TREANT_BRANCH, width=3)
        d.ellipse((14, 52, 28, 59), fill=TREANT_LEAF)
        d.ellipse((38, 52, 52, 59), fill=TREANT_LEAF)
        return img
    # roots
    d.line((22, 60, 16, 55), fill=TREANT_DARK, width=3)
    d.line((42, 60, 48, 55), fill=TREANT_DARK, width=3)
    # trunk
    d.polygon([(26, 60), (24, 30), (31, 24), (40, 29), (39, 60)],
              fill=TREANT_TRUNK)
    d.polygon([(31, 60), (31, 29), (39, 60)], fill=TREANT_DARK)
    # branches
    d.line((29, 38, 14, 24 + sway), fill=TREANT_BRANCH, width=3)
    d.line((36, 34, 50, 20 - sway), fill=TREANT_BRANCH, width=3)
    d.line((27, 30, 22, 14), fill=TREANT_BRANCH, width=2)
    d.line((39, 28, 46, 12), fill=TREANT_BRANCH, width=2)
    d.ellipse((10, 16 + sway, 23, 27 + sway), fill=TREANT_LEAF)
    d.ellipse((44, 12 - sway, 58, 24 - sway), fill=TREANT_LEAF)
    d.ellipse((16, 7, 30, 18), fill=TREANT_LEAF)
    # eyes (dim when hidden by the script's modulate)
    if not hurt:
        d.rectangle((28, 32, 31, 35), fill=TREANT_EYE)
        d.rectangle((36, 32, 39, 35), fill=TREANT_EYE)
        d.rectangle((29, 33, 30, 34), fill=(20, 15, 10, 255))
        d.rectangle((37, 33, 38, 34), fill=(20, 15, 10, 255))
    if mode == "spit":
        d.ellipse((28, 39, 38, 45), fill=(18, 10, 8, 255))
        d.rectangle((30, 40, 36, 42), fill=(170, 60, 45, 255))
    if hurt:
        d.rectangle((24, 24, 40, 60), fill=(210, 90, 80, 255))
        d.rectangle((28, 32, 31, 35), fill=(255, 240, 180, 255))
        d.rectangle((36, 32, 39, 35), fill=(255, 240, 180, 255))
    return img


def build_treant():
    frames = []
    frames += [treant_frame(i / 4.0, "idle") for i in range(4)]
    frames += [treant_frame(i / 6.0 * 2.0, "walk") for i in range(6)]
    frames += [treant_frame(0.8 + i * 0.15, "spit") for i in range(3)]
    frames += [treant_frame(0.0, "idle", hurt=True)]
    frames += [treant_frame(0.0, "idle", dead=i) for i in range(1, 4)]
    anims = {
        "idle": {"frames": [0, 1, 2, 3], "fps": 5.0, "loop": True},
        "walk": {"frames": [4, 5, 6, 7, 8, 9], "fps": 10.0, "loop": True},
        "spit": {"frames": [10, 11, 12], "fps": 10.0, "loop": False},
        "hurt": {"frames": [13], "fps": 10.0, "loop": False},
        "death": {"frames": [14, 15, 16], "fps": 7.0, "loop": False},
    }
    save("mist_treant", frames, anims, 64, 64)


# --- Cloud Carp ------------------------------------------------------------

KOI_BODY = (232, 142, 62, 255)
KOI_LIGHT = (248, 220, 168, 255)
KOI_CLOUD = (196, 230, 242, 255)
KOI_CLOUD_DARK = (126, 186, 212, 255)
KOI_EYE = (214, 48, 54, 255)


def carp_frame(phase):
    img, d = canvas(64, 64)
    bob = int(round(math.sin(phase * math.tau) * 1.5))
    tail = int(round(math.sin(phase * math.tau + 1.2) * 2))
    y = 30 + bob
    # cloud tail
    for i, (cx, cy, r) in enumerate(((12, y + 2 + tail, 7),
                                      (8, y - 2 + tail, 5),
                                      (15, y - 3 + tail, 5),
                                      (10, y + 7 + tail, 5))):
        d.ellipse((cx - r, cy - r, cx + r, cy + r),
                  fill=KOI_CLOUD if i % 2 == 0 else KOI_CLOUD_DARK)
    # body
    d.ellipse((20, y - 9, 50, y + 9), fill=KOI_BODY)
    d.ellipse((24, y - 6, 47, y + 4), fill=KOI_LIGHT)
    # cloud dorsal/pectoral fins
    d.ellipse((26, y - 13, 38, y - 6), fill=KOI_CLOUD)
    d.ellipse((28, y + 5, 41, y + 12), fill=KOI_CLOUD_DARK)
    # eye and mouth
    d.ellipse((44, y - 4, 48, y), fill=KOI_EYE)
    d.rectangle((47, y - 3, 48, y - 2), fill=(255, 245, 210, 255))
    d.line((48, y + 4, 51, y + 3), fill=(120, 42, 32, 255), width=1)
    # whisker cloud wisps
    d.arc((44, y + 1, 58, y + 8), 20, 160, fill=KOI_CLOUD_DARK, width=1)
    return img


def build_carp():
    frames = [carp_frame(i / 6.0) for i in range(6)]
    anims = {"fly": {"frames": [0, 1, 2, 3, 4, 5], "fps": 8.0, "loop": True}}
    save("cloud_carp", frames, anims, 64, 64)


# --- Tree King -------------------------------------------------------------

KING_BARK = (92, 60, 34, 255)
KING_BARK_DARK = (46, 30, 18, 255)
KING_LEAF = (35, 62, 34, 255)
KING_LEAF_LIGHT = (58, 92, 48, 255)
KING_EYE = (234, 194, 54, 255)
KING_METAL = (74, 80, 90, 255)
KING_METAL_DARK = (32, 36, 42, 255)
KING_VORTEX = (120, 48, 128, 255)
KING_VORTEX_LIGHT = (190, 92, 200, 255)


def king_frame(phase, mode="idle", hurt=False, dead=0):
    img, d = canvas(128, 128)
    bob = int(round(math.sin(phase * math.tau) * 1.0))
    sway = int(round(math.sin(phase * math.tau + 0.5) * 1.5))
    if dead:
        d.rectangle((28, 92 + dead * 6, 100, 120), fill=KING_BARK_DARK)
        d.rectangle((36, 84 + dead * 6, 92, 104), fill=KING_BARK)
        d.line((18, 122, 50, 108), fill=KING_BARK_DARK, width=5)
        d.line((110, 122, 82, 108), fill=KING_BARK_DARK, width=5)
        d.ellipse((20, 100, 56, 120), fill=KING_LEAF)
        d.ellipse((76, 100, 112, 120), fill=KING_LEAF)
        return img
    # tail tree
    d.line((100, 96, 118, 104 + sway), fill=KING_BARK_DARK, width=5)
    d.ellipse((108, 96 + sway, 126, 110 + sway), fill=KING_LEAF)
    # trunk body
    d.polygon([(40, 120 + bob), (36, 42 + bob), (56, 30 + bob),
               (80, 34 + bob), (92, 48 + bob), (90, 120 + bob)],
              fill=KING_BARK)
    d.polygon([(58, 120 + bob), (58, 40 + bob), (90, 120 + bob)],
              fill=KING_BARK_DARK)
    # back canopy / grass
    d.ellipse((20, 12 + sway, 72, 52 + sway), fill=KING_LEAF)
    d.ellipse((58, 8 - sway, 110, 50 - sway), fill=KING_LEAF)
    d.ellipse((30, 20 + sway, 60, 40 + sway), fill=KING_LEAF_LIGHT)
    d.line((44, 42, 34, 14), fill=KING_BARK_DARK, width=4)
    d.line((84, 40, 96, 10), fill=KING_BARK_DARK, width=4)
    # face / underbite
    d.rectangle((48, 48 + bob, 84, 74 + bob), fill=KING_BARK_DARK)
    d.polygon([(52, 64 + bob), (82, 64 + bob), (78, 74 + bob),
               (56, 74 + bob)], fill=(150, 118, 80, 255))
    if not hurt:
        d.rectangle((56, 54 + bob, 62, 60 + bob), fill=KING_EYE)
        d.rectangle((72, 54 + bob, 78, 60 + bob), fill=KING_EYE)
        d.rectangle((58, 56 + bob, 60, 58 + bob), fill=(20, 12, 8, 255))
        d.rectangle((74, 56 + bob, 76, 58 + bob), fill=(20, 12, 8, 255))
    # cannon arm (left)
    cannon_y = 64 + bob
    if mode == "bolt":
        cannon_y -= 4
    d.rectangle((6, cannon_y - 7, 42, cannon_y + 7), fill=KING_METAL)
    d.rectangle((2, cannon_y - 10, 16, cannon_y + 10), fill=KING_METAL_DARK)
    d.rectangle((14, cannon_y - 4, 40, cannon_y + 4), fill=KING_METAL)
    if mode == "bolt":
        d.polygon([(2, cannon_y - 18), (2, cannon_y + 18),
                   (-10, cannon_y)], fill=(255, 224, 120, 255))
    # claw arm (right)
    claw_y = 66 + bob
    d.rectangle((88, claw_y - 8, 98, claw_y + 10), fill=KING_BARK_DARK)
    d.line((98, claw_y - 6, 118, claw_y - 14), fill=KING_BARK_DARK, width=5)
    d.line((98, claw_y, 120, claw_y), fill=KING_BARK_DARK, width=5)
    d.line((98, claw_y + 8, 118, claw_y + 14), fill=KING_BARK_DARK, width=4)
    if mode == "hammer":
        d.line((98, claw_y - 10, 116, claw_y + 2), fill=(160, 120, 72, 255), width=7)
    # chest vortex
    cx, cy = 64, 84 + bob
    for ring in range(3):
        r = 10 - ring * 3
        d.arc((cx - r, cy - r, cx + r, cy + r), phase * 360 + ring * 90,
              phase * 360 + ring * 90 + 250,
              fill=KING_VORTEX_LIGHT if ring == 0 else KING_VORTEX, width=2)
    d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=(20, 8, 22, 255))
    if hurt:
        d.rectangle((36, 40, 92, 120), fill=(210, 90, 80, 255))
    return img


def build_king():
    frames = []
    frames += [king_frame(i / 4.0, "idle") for i in range(4)]
    frames += [king_frame(i / 4.0, "walk") for i in range(4)]
    frames += [king_frame(0.1 + i * 0.2, "bolt") for i in range(3)]
    frames += [king_frame(0.2 + i * 0.2, "hammer") for i in range(3)]
    frames += [king_frame(0.3 + i * 0.2, "summon") for i in range(3)]
    frames += [king_frame(0.0, "idle", hurt=True)]
    frames += [king_frame(0.0, "idle", dead=i) for i in range(1, 4)]
    anims = {
        "idle": {"frames": [0, 1, 2, 3], "fps": 5.0, "loop": True},
        "walk": {"frames": [4, 5, 6, 7], "fps": 7.0, "loop": True},
        "bolt": {"frames": [8, 9, 10], "fps": 10.0, "loop": False},
        "hammer": {"frames": [11, 12, 13], "fps": 10.0, "loop": False},
        "summon": {"frames": [14, 15, 16], "fps": 8.0, "loop": False},
        "hurt": {"frames": [17], "fps": 10.0, "loop": False},
        "death": {"frames": [18, 19, 20], "fps": 6.0, "loop": False},
    }
    save("tree_king", frames, anims, 128, 128)


if __name__ == "__main__":
    build_treant()
    build_carp()
    # Tree King is generated from the supplied video keyframes instead.
