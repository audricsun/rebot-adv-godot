#!/usr/bin/env python3
"""Cut a single-pose concept sprite into rigid parts for a 2D bone rig.

The concept art is a flat-background (near #090d15) pixel illustration. Every
opaque pixel is assigned to exactly one part by rectangular regions (cut on the
joint lines), each part is cropped, and its offset + joint pivot is recorded.
A Godot Skeleton2D scene binds every part to a Bone2D placed at its pivot.

Usage: python3 scripts/cutout_rig.py <concept.png> <out_dir> [--debug sheet.png]
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

BG = np.array([9, 13, 21])  # #090d15
ALPHA_SOFT = 24             # matte feather width
OVERLAP = 20                # px a child part borrows from its parent at the joint

# name, [cut rects in the 1024 canvas], pivot, parent
PARTS = [
    ("torso",          [(392, 282, 648, 566), (452, 540, 562, 706)], (526, 560), None),
    ("head",           [(450, 126, 620, 302)], (532, 296), "torso"),
    ("arm_near_upper", [(566, 326, 662, 512)], (585, 345), "torso"),
    ("arm_near_lower", [(585, 470, 715, 660), (674, 358, 886, 556)], (612, 498), "arm_near_upper"),
    ("leg_far_upper",  [(385, 566, 462, 748)], (448, 582), "torso"),
    ("leg_far_lower",  [(330, 720, 430, 952)], (418, 730), "leg_far_upper"),
    ("leg_near_upper", [(515, 566, 642, 750)], (562, 580), "torso"),
    ("leg_near_lower", [(555, 716, 690, 930)], (600, 732), "leg_near_upper"),
]

# later entries win when regions overlap (front-most last)
PRIORITY = [
    "leg_far_upper", "leg_far_lower", "leg_near_upper", "leg_near_lower",
    "torso", "arm_near_upper", "arm_near_lower", "head",
]


def build_alpha(rgb: np.ndarray) -> np.ndarray:
    dist = np.abs(rgb.astype(np.int16) - BG[None, None, :]).sum(axis=2)
    alpha = np.clip((dist - ALPHA_SOFT / 2) / ALPHA_SOFT, 0, 1) * 255
    alpha[dist <= ALPHA_SOFT / 2] = 0
    return alpha.astype(np.uint8)


def main() -> int:
    src = Path(sys.argv[1])
    out_dir = Path(sys.argv[2])
    debug_path = Path(sys.argv[sys.argv.index("--debug") + 1]) if "--debug" in sys.argv else None

    img = Image.open(src).convert("RGBA")
    rgba = np.asarray(img).copy()
    rgba[..., 3] = build_alpha(rgba[..., :3])
    h, w = rgba.shape[:2]

    index = {p[0]: i for i, p in enumerate(PARTS)}
    owner = np.full((h, w), -1, dtype=np.int16)
    for name in PRIORITY:
        for (x0, y0, x1, y1) in PARTS[index[name]][1]:
            owner[y0:y1, x0:x1] = index[name]

    def dilate(mask: np.ndarray, steps: int) -> np.ndarray:
        out = mask.copy()
        for _ in range(steps):
            grown = out.copy()
            grown[1:, :] |= out[:-1, :]
            grown[:-1, :] |= out[1:, :]
            grown[:, 1:] |= out[:, :-1]
            grown[:, :-1] |= out[:, 1:]
            out = grown
        return out

    parts_dir = out_dir / "parts"
    parts_dir.mkdir(parents=True, exist_ok=True)

    manifest = {"source": src.name, "canvas": [w, h], "parts": []}
    for name, _rect, pivot, parent in PARTS:
        sel = (owner == index[name]) & (rgba[..., 3] > 0)
        if parent is not None:
            # borrow a band of the parent's pixels so the joint stays closed
            # while the child rotates; the borrowed pixels are hidden at rest
            parent_sel = (owner == index[parent]) & (rgba[..., 3] > 0)
            sel = sel | (dilate(sel, OVERLAP) & parent_sel)
        if not sel.any():
            print(f"warn: part {name} is empty")
            continue
        ys, xs = np.where(sel)
        x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1
        crop = rgba[y0:y1, x0:x1].copy()
        crop[..., 3] = np.where(sel[y0:y1, x0:x1], crop[..., 3], 0)
        Image.fromarray(crop, "RGBA").save(parts_dir / f"{name}.png")
        manifest["parts"].append({
            "name": name,
            "file": f"parts/{name}.png",
            "offset": [x0, y0],
            "size": [x1 - x0, y1 - y0],
            "pivot": [int(pivot[0]), int(pivot[1])],
            "parent": parent,
        })
        print(f"{name:16s} {x1 - x0:4d}x{y1 - y0:<4d} at ({x0},{y0}) pivot {pivot}")

    (out_dir / "rig.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print("parts:", len(manifest["parts"]), "->", out_dir / "rig.json")

    if debug_path:
        draw_debug(manifest, out_dir, debug_path)
        print("debug:", debug_path)
    return 0


def draw_debug(manifest, out_dir: Path, path: Path) -> None:
    canvas_w, canvas_h = manifest["canvas"]
    scale = 0.75
    board = Image.new("RGB", (int(canvas_w * scale), int(canvas_h * scale)), (32, 36, 44))
    d = ImageDraw.Draw(board)
    for y in range(0, board.height, 32):
        for x in range(0, board.width, 32):
            if (x // 32 + y // 32) % 2:
                d.rectangle([x, y, x + 31, y + 31], fill=(48, 54, 64))
    for part in manifest["parts"]:
        px = Image.open(out_dir / part["file"]).convert("RGBA")
        px = px.resize((max(1, int(px.width * scale)), max(1, int(px.height * scale))), Image.NEAREST)
        x = int(part["offset"][0] * scale)
        y = int(part["offset"][1] * scale)
        board.paste(px, (x, y), px)
        pv = (int(part["pivot"][0] * scale), int(part["pivot"][1] * scale))
        d.ellipse([pv[0] - 4, pv[1] - 4, pv[0] + 4, pv[1] + 4], outline=(255, 60, 60), width=2)
    board.save(path)


if __name__ == "__main__":
    raise SystemExit(main())
