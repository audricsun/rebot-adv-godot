#!/usr/bin/env python3
"""Build the enemy sprite sheets: Crawler (ground) and Flyer (air).

Reuses the SR-7 pixel pipeline so the lighting, outline and pixel density match
the hero. Enemies swap the cyan emissive for amber, which makes threats readable
at a glance against the player.

Outputs (assets/character/enemies/)
  crawler-sheet.png / crawler-sheet.json
  flyer-sheet.png   / flyer-sheet.json
  enemies-preview@4x.png
"""

from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_robot_sheet as art  # noqa: E402

# ----------------------------------------------------------------------------
# Palette: hero greys + amber hostile emissive
# ----------------------------------------------------------------------------

EXTRA = {
    "amber_deep": (86, 40, 10),
    "amber_dark": (150, 74, 16),
    "amber": (236, 126, 34),
    "amber_hot": (255, 188, 104),
    "rust": (108, 50, 22),
}
art.PALETTE.update(EXTRA)
art.PAL_NAMES = list(art.PALETTE)
art.PAL_RGB = np.array([art.PALETTE[n] for n in art.PAL_NAMES], np.float32)

P = art.PALETTE
FW = FH = 64
BASE_Y = 59.0
CX = 32.0
X, Y = art.XX, art.YY


def seg_dist(x, y, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    wx, wy = x - ax, y - ay
    t = np.clip((wx * vx + wy * vy) / (vx * vx + vy * vy + 1e-6), 0.0, 1.0)
    return np.hypot(wx - vx * t, wy - vy * t)


def leg(rgb, solid, ax, ay, bx, by, color, width=1.05):
    m = seg_dist(X, Y, ax, ay, bx, by) <= width
    art.paint(rgb, m, color)
    solid |= m
    return m


def finish(rgb, alpha, emit, solid):
    outline = art.dilate(solid) & ~solid
    art.paint(rgb, outline, "outline")
    alpha[outline] = 1.0
    alpha[solid] = 1.0

    gi = np.clip(art.blur(emit) * 2.3, 0.0, 1.7)
    outside = alpha <= 0.0
    tier = np.zeros_like(gi)
    tier = np.where(gi > 0.12, 1, tier)
    tier = np.where(gi > 0.38, 2, tier)
    tier = np.where(gi > 0.70, 3, tier)
    tier = np.where(gi > 1.05, 4, tier)
    tier = np.where(gi > 1.40, 5, tier)

    cols = ["amber_deep", "amber_dark", "amber", "amber_hot", "white_hot"]
    for t, name in enumerate(cols, start=1):
        art.paint(rgb, outside & (tier == t), name)

    a_float = np.clip((gi - 0.10) / 0.85, 0.0, 0.92)
    thr = art.BAYER[np.arange(FH)[:, None] % 4, np.arange(FW)[None, :] % 4]
    steps = np.floor(a_float * 4.0 + thr)
    glow_alpha = np.clip(steps / 4.0, 0.0, 1.0) * 232.0
    glow_alpha = np.where(outside, glow_alpha, 0.0)
    alpha = np.maximum(alpha * 255.0, glow_alpha)

    spill = np.clip(art.blur(emit, passes=1) * 0.55, 0.0, 0.72)
    mask = solid & (spill > 0.10)
    amber = np.array(P["amber"], np.float32)
    rgb[mask] = (rgb[mask] * (1.0 - spill[mask, None])
                 + amber * spill[mask, None])

    rgb = art.snap(rgb, alpha)
    out = np.dstack([rgb, alpha[:, :, None]]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")

# ----------------------------------------------------------------------------
# Crawler
# ----------------------------------------------------------------------------

CRAWLER_GAIT = [
    # (lift, swing) per near-side leg
    [(0, 0), (0, 0), (0, 0)],
    [(2, 2), (0, -1), (1, 1)],
    [(3, 1), (1, 1), (2, -1)],
    [(1, -1), (2, 1), (0, -2)],
]


def render_crawler(spec):
    bob = float(spec.get("bob", 0.0))
    gait = int(spec.get("gait", 0))
    hurt = bool(spec.get("hurt", False))
    death = int(spec.get("death", -1))
    squish = 1.0 if death < 0 else (0.72, 0.42, 0.28)[death]
    sink = 0.0 if death < 0 else (1.0, 3.0, 4.0)[death]
    by = -13.0 + bob + sink
    cy = BASE_Y + by
    hh = 6.0 * squish

    rgb = np.zeros((FH, FW, 3), np.float32)
    alpha = np.zeros((FH, FW), np.float32)
    emit = np.zeros((FH, FW), np.float32)
    solid = np.zeros((FH, FW), bool)

    # ---- far legs (behind the shell) ------------------------------------
    for i, hipx in enumerate((-8.0, -2.0, 4.0)):
        if death >= 0:
            lift, swing = 0.0, (2.0, 0.0, -2.0)[i]
        else:
            lift, swing = CRAWLER_GAIT[gait][i]
        fx = hipx * 1.75 + swing - 2.0
        leg(rgb, solid, CX + hipx - 2.0, cy + 2.0, CX + fx, BASE_Y - 3.0,
            "deep", 0.95)

    # ---- armored shell ---------------------------------------------------
    sdf = art.rrect(X, Y, CX, cy, 11.0, hh, 3.6)
    inside = sdf <= 0.0
    nx, ny, lam = art.box_shade(X, Y, CX, cy, 11.0, hh, flat=0.82)

    if hurt:
        art.paint(rgb, inside, "white_hot")
    else:
        art.set_ramp(rgb, inside, lam, shift=-0.06)
        edge = inside & (sdf > -1.7) & ((nx + ny) > 0.4)
        art.paint(rgb, edge & ((nx + ny) > 1.0), "amber")
        art.paint(rgb, edge & ((nx + ny) <= 1.0), "amber_dark")

        # plate seams + a lit spine
        for px in (-4.5, 1.5):
            seam = inside & (np.abs(X - (CX + px)) < 0.6)
            art.paint(rgb, seam, "outline")
        spine = inside & (np.abs(Y - (cy - hh + 1.0)) < 0.6) & (np.abs(X - CX) < 8.0)
        art.paint(rgb, spine, "gray_dark")

        # rear vent
        vent = inside & (np.abs(X - (CX - 8.0)) < 1.2) & (np.abs(Y - (cy - 1.0)) < 2.0)
        art.paint(rgb, vent, "amber_deep")
        art.paint(rgb, vent & (np.abs(X - (CX - 8.0)) < 0.5), "amber")
        emit[vent] = np.maximum(emit[vent], 0.35 if death < 0 else 0.0)

    # ---- head + sensor ---------------------------------------------------
    head_cx = CX + 10.5
    head_cy = cy - 1.0
    head = art.rrect(X, Y, head_cx, head_cy, 4.6, 4.0 * max(0.45, squish), 2.0) <= 0.0
    if hurt:
        art.paint(rgb, head, "white_hot")
    else:
        hnx, hny, hlam = art.box_shade(X, Y, head_cx, head_cy, 4.6, 4.0, flat=0.9)
        art.set_ramp(rgb, head, hlam, shift=-0.04)
        art.paint(rgb, head & (np.abs(Y - (head_cy - 2.2)) < 0.6), "gray_dark")

    eye_on = death < 2 and hurt is False
    eye = head & (np.abs(X - (head_cx + 2.2)) < 1.9) \
        & (np.abs(Y - (head_cy + 0.4)) < 1.5)
    if hurt:
        art.paint(rgb, eye, "amber_hot")
    elif death < 0:
        art.paint(rgb, eye, "amber")
        art.paint(rgb, eye & (np.abs(X - (head_cx + 2.2)) < 0.9), "amber_hot")
        emit[eye] = np.maximum(emit[eye], 1.1)
    elif death == 0:
        art.paint(rgb, eye, "amber_dark")
    else:
        art.paint(rgb, eye, "deep")

    # ---- near legs (in front of the shell) -------------------------------
    for i, hipx in enumerate((-8.0, -2.0, 4.0)):
        if death >= 0:
            lift, swing = 0.0, (4.0, 0.0, -4.0)[i]
        else:
            lift, swing = CRAWLER_GAIT[gait][i]
        fx = hipx * 1.75 + swing
        leg(rgb, solid, CX + hipx, cy + hh - 0.8, CX + fx, BASE_Y - lift,
            "gray_dark" if not hurt else "white", 1.15)
        # ankle
        ankle = np.hypot(X - (CX + fx), Y - (BASE_Y - lift)) < 1.6
        art.paint(rgb, ankle, "deep")

    solid |= inside
    solid |= head

    # embers on death
    if death == 0:
        for ex, ey in ((-9, -3), (6, -6), (11, 0)):
            emit[np.hypot(X - (CX + ex), Y - (cy + ey)) < 2.0] = 1.4

    return finish(rgb, alpha, emit, solid)

# ----------------------------------------------------------------------------
# Flyer
# ----------------------------------------------------------------------------


def render_flyer(spec):
    bob = float(spec.get("bob", 0.0))
    hurt = bool(spec.get("hurt", False))
    death = int(spec.get("death", -1))
    pulse = float(spec.get("pulse", 1.0))

    drop = (0.0, 2.0, 5.0, 8.0)[death + 1]
    cy = BASE_Y - 30.0 + bob + drop
    rx, ry = 8.0, 9.5
    if death >= 1:
        ry *= 0.72
        rx *= 1.06

    rgb = np.zeros((FH, FW, 3), np.float32)
    alpha = np.zeros((FH, FW), np.float32)
    emit = np.zeros((FH, FW), np.float32)
    solid = np.zeros((FH, FW), bool)

    # ---- side fins / thrusters ------------------------------------------
    for side in (-1.0, 1.0):
        fcx = CX + side * 9.5
        fin = art.rrect(X, Y, fcx, cy + 1.0, 3.0, 5.0, 1.8) <= 0.0
        if hurt:
            art.paint(rgb, fin, "white")
        else:
            fnx, fny, flam = art.box_shade(X, Y, fcx, cy + 1.0, 3.0, 5.0, flat=0.9)
            art.set_ramp(rgb, fin, flam, shift=-0.08)
            slit = fin & (np.abs(X - (fcx + side * 1.6)) < 0.7) \
                & (np.abs(Y - (cy + 1.0)) < 2.6)
            art.paint(rgb, slit, "amber" if death < 0 else "amber_deep")
            if death < 0:
                emit[slit] = np.maximum(emit[slit], 0.75 * pulse)
        solid |= fin

    # ---- main hull (ellipsoid) ------------------------------------------
    u = (X - CX) / rx
    v = (Y - cy) / ry
    m = u * u + v * v
    inside = m <= 1.0
    z = np.sqrt(np.clip(1.0 - m, 0.0, 1.0))
    lam = u * art.LIGHT[0] + v * art.LIGHT[1] + z * art.LIGHT[2]
    rc = np.clip(u * 0.72 + v * 0.70, 0.0, 1.0)
    rim = rc ** 1.7 * (1.0 - z) * 1.9

    if hurt:
        art.paint(rgb, inside, "white")
    else:
        art.set_ramp(rgb, inside, lam, shift=-0.05)
        art.paint(rgb, inside & (rim > 0.15), "amber_dark")
        art.paint(rgb, inside & (rim > 0.48), "amber")
        art.paint(rgb, inside & (rim > 0.95), "amber_hot")
        # top seam
        art.paint(rgb, inside & (np.abs(Y - (cy - ry + 2.0)) < 0.6)
                  & (np.abs(X - CX) < 6.0), "gray_dark")

    # ---- eye housing + lens ---------------------------------------------
    housing = art.rrect(X, Y, CX + 4.0, cy - 0.5, 4.6, 4.2, 2.2) <= 0.0
    if hurt:
        art.paint(rgb, housing, "white")
    else:
        art.paint(rgb, housing, "deep")
        art.paint(rgb, housing & (np.abs(Y - (cy - 3.4)) < 0.6), "outline")

    lens_r = 3.0 if death < 1 else 2.2
    lens = np.hypot(X - (CX + 5.0), Y - (cy - 0.6)) <= lens_r
    if hurt:
        art.paint(rgb, lens, "white_hot")
    elif death < 0:
        art.paint(rgb, lens, "amber")
        art.paint(rgb, lens & (np.hypot(X - (CX + 5.0), Y - (cy - 0.6)) <= 1.8),
                  "amber_hot")
        emit[lens] = np.maximum(emit[lens], 1.5 * pulse)
    elif death == 0:
        art.paint(rgb, lens, "amber_dark")
    else:
        art.paint(rgb, lens, "deep")

    # ---- dorsal antenna ---------------------------------------------------
    top = cy - ry + 1.0
    ant = (np.abs(X - (CX - 2.0)) < 0.6) & (Y < top) & (Y > top - 4.5)
    art.paint(rgb, ant, "gray_dark" if death < 0 else "deep")
    tip = np.hypot(X - (CX - 2.0), Y - (top - 5.0)) <= 1.5
    if death < 0 and not hurt:
        art.paint(rgb, tip, "amber")
        emit[tip] = np.maximum(emit[tip], 1.0)
    else:
        art.paint(rgb, tip, "deep")
    solid |= ant
    solid |= tip

    # ---- under-thruster ---------------------------------------------------
    if death < 0:
        art.paint(rgb, inside & (np.abs(X - CX) < 2.4) & (Y > cy + ry - 1.6),
                  "amber")
        emit[np.hypot(X - CX, Y - (cy + ry + 2.0)) < 4.0] = 0.9 * pulse

    solid |= inside
    solid |= housing

    if death == 0:
        emit[np.hypot(X - (CX + 2), Y - (cy - 4)) < 2.5] = 1.6

    return finish(rgb, alpha, emit, solid)

# ----------------------------------------------------------------------------
# Clips
# ----------------------------------------------------------------------------


def crawler_clips():
    idle = [dict(gait=0, bob=0.0), dict(gait=0, bob=-0.5)]
    walk = [dict(gait=g, bob=(0.0, -0.7, 0.0, -0.4)[g]) for g in range(4)]
    hurt = [dict(gait=0, hurt=True)]
    death = [dict(gait=0, death=d, bob=0.0) for d in range(3)]
    return [
        ("idle", 6, True, idle),
        ("walk", 10, True, walk),
        ("hurt", 10, False, hurt),
        ("death", 8, False, death),
    ]


def flyer_clips():
    fly = [dict(bob=(0.0, -1.0, 0.0, 1.0)[i],
                pulse=(1.0, 0.82, 0.95, 1.15)[i]) for i in range(4)]
    hurt = [dict(hurt=True)]
    death = [dict(death=d, bob=0.0, pulse=0.0) for d in range(3)]
    return [
        ("fly", 8, True, fly),
        ("hurt", 10, False, hurt),
        ("death", 8, False, death),
    ]

# ----------------------------------------------------------------------------
# Output
# ----------------------------------------------------------------------------


def font(size):
    for path in ("/System/Library/Fonts/Supplemental/Menlo.ttc",
                 "/System/Library/Fonts/Menlo.ttc"):
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                pass
    return ImageFont.load_default()


def write_sheet(name, render, clips, slug):
    frames = []
    meta = []
    idx = 0
    animations = {}
    for clip, fps, loop, specs in clips:
        ids = []
        for spec in specs:
            frames.append(render(spec))
            ids.append(idx)
            meta.append({"index": idx, "durationMs": round(1000 / fps)})
            idx += 1
        animations[clip] = {"frames": ids, "fps": fps, "loop": loop}

    strip = np.concatenate([np.array(f, np.uint8) for f in frames], axis=1)
    sheet = Image.fromarray(strip, "RGBA")
    outdir = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                          "assets", "character", "enemies")
    os.makedirs(outdir, exist_ok=True)
    sheet.save(os.path.join(outdir, f"{slug}-sheet.png"))

    data = {
        "name": name,
        "image": f"{slug}-sheet.png",
        "frameWidth": FW,
        "frameHeight": FH,
        "frameCount": len(frames),
        "facing": "right",
        "pivot": {"x": int(CX), "y": int(BASE_Y)},
        "animations": animations,
        "frames": [{"index": i, "x": i * FW, "y": 0, "w": FW, "h": FH,
                    "durationMs": m["durationMs"]}
                   for i, m in enumerate(meta)],
        "palette": {k: "#%02x%02x%02x" % v for k, v in P.items()},
        "provenance": {"kind": "procedural / generated in-house",
                       "tool": "scripts/build_enemies.py", "licence": "project-owned"},
    }
    with open(os.path.join(outdir, f"{slug}-sheet.json"), "w") as f:
        json.dump(data, f, indent=2)
    return frames, animations


def main():
    crawler, _ = write_sheet("Crawler", render_crawler, crawler_clips(), "crawler")
    flyer, _ = write_sheet("Flyer", render_flyer, flyer_clips(), "flyer")

    outdir = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                          "assets", "character", "enemies")
    scale = 4
    pad, label_h = 14, 28
    cw, ch = FW * scale, FH * scale
    rows = [("CRAWLER", crawler), ("FLYER", flyer)]
    n = max(len(r[1]) for r in rows)
    W = pad * 2 + cw * n
    H = pad + len(rows) * (ch + label_h + pad)
    out = Image.new("RGB", (W, H), (28, 34, 46))
    d = ImageDraw.Draw(out)
    f = font(18)
    for r, (label, frames) in enumerate(rows):
        y = pad + r * (ch + label_h + pad)
        d.text((pad, y), f"{label}  {len(frames)} frames", font=f, fill=(215, 230, 245))
        for i, im in enumerate(frames):
            big = im.resize((cw, ch), Image.NEAREST)
            x = pad + i * cw
            out.paste(big, (x, y + label_h), big)
            d.text((x + 4, y + label_h + 2), str(i), font=font(13), fill=(150, 200, 240))
    out.save(os.path.join(outdir, "enemies-preview@4x.png"))
    print(f"wrote crawler ({len(crawler)}f) and flyer ({len(flyer)}f)")


if __name__ == "__main__":
    main()
