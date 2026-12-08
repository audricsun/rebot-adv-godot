#!/usr/bin/env python3
"""Build the four new 深渊地牢 characters.

Reuses the SR-7 / mutant / scavenger SDF pixel pipeline: 1px outline, flat
14-colour-plus-extras palette, amber/acid emissive, straight alpha.

Outputs
  assets/character/dungeon_worm/dungeon-worm-sheet.png + .json + preview
  assets/character/corpse/corpse-sheet.png + .json + preview
  assets/character/corrosive_dragon/dragon-sheet.png + .json + preview
  assets/character/binding_lord/binding-lord-sheet.png + .json + preview
"""

from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_mutant_sheet as art  # noqa: E402

# ----------------------------------------------------------------------------
# Palette extensions: rot greens, bone, blood, acid, amber
# ----------------------------------------------------------------------------

EXTRA = {
    "rot_deep": (34, 46, 30),
    "rot_dark": (58, 78, 44),
    "rot_mid": (94, 116, 66),
    "rot_light": (138, 158, 102),
    "bone": (198, 196, 166),
    "blood": (118, 35, 38),
    "blood_deep": (48, 8, 14),
    "blood_dark": (104, 20, 28),
    "blood_hot": (255, 96, 84),
    "blood_pale": (255, 196, 186),
    "acid_deep": (28, 62, 34),
    "acid_dark": (52, 118, 46),
    "acid": (116, 196, 62),
    "acid_hot": (190, 240, 118),
    "amber_deep": (86, 40, 10),
    "amber_dark": (150, 74, 16),
    "amber": (236, 126, 34),
    "amber_hot": (255, 188, 104),
}
art.PALETTE.update(EXTRA)
art.PAL_NAMES = list(art.PALETTE)
art.PAL_RGB = np.array([art.PALETTE[n] for n in art.PAL_NAMES], np.float32)
P = art.PALETTE

AMBER_GLOW = ["amber_deep", "amber_dark", "amber", "amber_hot", "white_hot"]
ACID_GLOW = ["acid_deep", "acid_dark", "acid", "acid_hot", "white_hot"]
BLOOD_GLOW = ["blood_deep", "blood_dark", "blood", "blood_hot", "white_hot"]

WORM_RAMP = ["deep", "rot_deep", "rot_dark", "gray_dark",
             "rot_mid", "rot_light", "bone"]
FLESH_RAMP = ["deep", "rot_deep", "rot_dark", "rot_mid",
              "rot_light", "bone", "white_soft"]
COAT_RAMP = ["outline", "deep", "rot_deep", "rot_dark",
             "rot_dark", "rot_mid", "rot_light"]
SCALE_RAMP = ["deep", "deep", "gray_dark", "gray_dark",
              "gray_mid", "gray_light", "white_soft"]
IRON_RAMP = ["outline", "deep", "gray_dark", "gray_dark",
             "gray_mid", "gray_light", "white_soft"]
BONE_RAMP = ["deep", "gray_dark", "gray_mid", "gray_light",
             "white_soft", "white", "white_hot"]
LORD_RAMP = ["deep", "rot_deep", "rot_deep", "rot_dark",
             "rot_mid", "rot_light", "acid_dark"]
DRAGON_RAMP = ["outline", "deep", "deep", "gray_dark",
               "gray_dark", "gray_mid", "gray_light"]


def canvas(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return x + 0.5, y + 0.5


def poly_mask(x, y, pts):
    """Ray-cast polygon fill."""
    inside = np.zeros(x.shape, bool)
    n = len(pts)
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]
        xj, yj = pts[j]
        crosses = ((yi > y) != (yj > y)) & \
            (x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi)
        inside ^= crosses
        j = i
    return inside


def part(rgb, solid, sdf, ramp, rim=0.5, pitch=0.0):
    m = sdf <= 0.0
    art.paint_ramp(rgb, m, sdf, ramp, pitch, rim)
    solid |= m
    return m


def _chain(rgb, solid, x, y, a, b, phase, radius):
    """Draw a swaying chain of links from a to b."""
    length = math.hypot(b[0] - a[0], b[1] - a[1])
    n = max(2, int(length / 4.0))
    nx = -(b[1] - a[1]) / max(length, 1e-6)
    ny = (b[0] - a[0]) / max(length, 1e-6)
    for i in range(n + 1):
        t = i / n
        sway = math.sin(phase + t * 3.0) * 1.6 * (1.0 - t)
        px = a[0] + (b[0] - a[0]) * t + nx * sway
        py = a[1] + (b[1] - a[1]) * t + ny * sway
        link = np.hypot(x - px, y - py) <= radius + 0.7
        art.paint(rgb, link, "gray_dark")
        art.paint(rgb, np.hypot(x - px, y - py) <= radius, "gray_mid")
        art.paint(rgb, np.hypot(x - px, y - py) <= radius * 0.38, "deep")
        solid |= link


def finish(rgb, alpha, emit, solid, glow):
    h, w = alpha.shape
    outline = art.dilate(solid) & ~solid
    art.paint(rgb, outline, "outline")
    alpha[outline] = 1.0
    alpha[solid] = 1.0

    gi = np.clip(art.blur(emit) * 2.2, 0.0, 1.7)
    outside = alpha <= 0.0
    tier = np.zeros_like(gi)
    for threshold, level in ((0.12, 1), (0.38, 2), (0.66, 3),
                             (1.00, 4), (1.36, 5)):
        tier = np.where(gi > threshold, level, tier)
    for t, name in enumerate(glow, start=1):
        art.paint(rgb, outside & (tier == t), name)

    a_float = np.clip((gi - 0.10) / 0.82, 0.0, 0.92)
    thr = art.BAYER[np.arange(h)[:, None] % 4, np.arange(w)[None, :] % 4]
    steps = np.floor(a_float * 4.0 + thr)
    glow_alpha = np.clip(steps / 4.0, 0.0, 1.0) * 232.0
    glow_alpha = np.where(outside, glow_alpha, 0.0)
    alpha = np.maximum(alpha * 255.0, glow_alpha)

    spill = np.clip(art.blur(emit, passes=1) * 0.5, 0.0, 0.62)
    mask = solid & (spill > 0.16)
    col = np.array(P[glow[2]], np.float32)
    rgb[mask] = rgb[mask] * (1.0 - spill[mask, None]) + col * spill[mask, None]

    rgb = art.snap(rgb, alpha)
    return Image.fromarray(
        np.dstack([rgb, alpha[:, :, None]]).astype(np.uint8), "RGBA")


def blank(h, w):
    return (np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32),
            np.zeros((h, w), np.float32), np.zeros((h, w), bool))


# ----------------------------------------------------------------------------
# 地牢蠕虫 / Dungeon Worm  (64x64)
# ----------------------------------------------------------------------------


def render_worm(spec):
    """Mealworm silhouette: oversized head, thin body, no eyes, one big maw.

    `maw` 0 = closed, 1 = fully open for the 1-second wind-up.
    """
    w = h = 64
    x, y = canvas(w, h)
    phase = float(spec.get("phase", 0.0))
    lunge = float(spec.get("lunge", 0.0))
    maw = float(spec.get("maw", 0.0))
    hurt = bool(spec.get("hurt", False))
    death = int(spec.get("death", -1))
    bob = float(spec.get("bob", 0.0))
    rgb, alpha, emit, solid = blank(h, w)

    n = 6
    pts = []
    for i in range(n):
        t = i / (n - 1)
        px = 15.0 + 29.0 * t + 9.0 * lunge * t * t
        py = 54.0 - 2.5 * math.sin(phase * 2.0 * math.pi + t * 3.6) + bob
        # 头大身细: a fat head on a tapering body.
        pr = 3.4 - 1.0 * t + (3.6 if i == n - 1 else 0.0)
        if death >= 0:
            py = 55.0 + death * 0.7
            pr *= (1.0, 0.72, 0.45)[death]
        pts.append((px, py, pr))

    for i, (px, py, pr) in enumerate(pts):
        sdf = art.ellipse(x, y, px, py, pr, pr * 0.9)
        m = sdf <= 0.0
        if hurt:
            art.paint(rgb, m, "white_hot")
        else:
            art.paint_ramp(rgb, m, sdf, WORM_RAMP, rim=0.45)
            art.paint(rgb, m & (y > py + pr * 0.3), "rot_deep")
            if i > 0:
                art.paint(rgb, m & (np.abs(x - (px - pr * 0.9)) < 0.5),
                          "outline")
        solid |= m

    # ---- the only feature on the head: one big mouth ---------------------
    hx, hy, hr = pts[-1]
    if not hurt and death < 2:
        opening = 0.22 + 0.78 * max(maw, 0.12)
        mx = hx + hr * 0.68
        mouth_sdf = art.ellipse(x, y, mx, hy,
                                hr * 0.62 * opening, hr * 0.78 * opening)
        mouth = mouth_sdf <= 0.0
        art.paint(rgb, mouth, "deep")
        rim = (art.ellipse(x, y, mx, hy,
                           hr * 0.68 * opening, hr * 0.84 * opening) <= 0.0) \
            & ~mouth
        art.paint(rgb, rim, "blood")
        solid |= mouth | rim
        # blunt teeth around the maw
        for sy in (-1.0, 1.0):
            for k in (-0.55, 0.0, 0.55):
                tx = mx + k * hr * 0.42 * opening
                ty = hy + sy * hr * 0.62 * opening
                tooth = art.capsule(x, y, tx, ty, tx + 0.7,
                                    ty + sy * 1.0, 0.34) <= 0.0
                art.paint(rgb, tooth, "bone")
                solid |= tooth
        # a little drool at the closed corners
        if opening > 0.7:
            for sy in (-1.0, 1.0):
                drool = art.capsule(x, y, mx, hy + sy * hr * 0.55,
                                    mx + 1.0, hy + sy * (hr * 0.55 + 2.0),
                                    0.28) <= 0.0
                art.paint(rgb, drool, "rot_light")
                solid |= drool

    return finish(rgb, alpha, emit, solid, AMBER_GLOW)


def worm_clips():
    idle = [dict(phase=p, bob=b) for p, b in
            ((0.0, 0.0), (0.25, -0.5), (0.5, 0.0), (0.75, 0.35))]
    move = [dict(phase=i / 6.0, bob=(0.0, -0.6, 0.0, 0.4, 0.0, -0.4)[i])
            for i in range(6)]
    # The designer's tell: rear up, open the maw, hold for ~1 second.
    windup = [dict(maw=0.55, phase=0.0, bob=-1.0),
              dict(maw=1.0, phase=0.0, bob=-2.2)]
    lunge = [dict(maw=0.75, lunge=1.0, phase=0.0, bob=-1.4),
             dict(maw=0.25, lunge=0.62, phase=0.1, bob=-0.2)]
    hurt = [dict(hurt=True)]
    death = [dict(death=d, phase=0.0) for d in range(3)]
    return [("idle", 6, True, idle), ("move", 10, True, move),
            ("windup", 4, False, windup), ("lunge", 12, False, lunge),
            ("hurt", 10, False, hurt), ("death", 8, False, death)]


# ----------------------------------------------------------------------------
# 腐尸 / Rotting Corpse  (64x64)
# ----------------------------------------------------------------------------


def corpse_leg(rgb, solid, x, y, foot, back, step):
    fx, fy = foot
    hipx = -1.2 if back else 1.2
    knee_x = (hipx + fx) * 0.5 + 1.0
    knee_y = (-15.0 + fy) * 0.5
    thigh = art.capsule(x, y, 32.0 + hipx, 59.0 - 15.0,
                        32.0 + knee_x, 59.0 + knee_y, 2.15)
    shin = art.capsule(x, y, 32.0 + knee_x, 59.0 + knee_y,
                       32.0 + fx, 59.0 + fy - 1.0, 1.95)
    boot = art.rrect(x, y, 32.0 + fx, 59.0 + fy, 2.9, 1.8, 1.3)
    toe = art.capsule(x, y, 32.0 + fx, 59.0 + fy,
                      32.0 + fx + 2.8, 59.0 + fy + 0.2, 1.4)
    sdf = np.minimum.reduce([thigh, shin, boot, toe])
    m = sdf <= 0.0
    art.paint_ramp(rgb, m, sdf, COAT_RAMP, rim=0.12 if back else 0.42)
    art.paint(rgb, m & (y >= 58.2), "outline")
    if not back:
        art.paint(rgb, m & (y < 58.4) & (y > 57.2) & (fx > 0.0), "rot_mid")
    solid |= m


def render_corpse(spec):
    w = h = 64
    x, y = canvas(w, h)
    ub = float(spec.get("ub", 0.0))
    step = spec.get("step")
    hurt = bool(spec.get("hurt", False))
    death = int(spec.get("death", -1))
    spit = float(spec.get("spit", 0.0))
    rgb, alpha, emit, solid = blank(h, w)

    death_sink = (0.0, 2.0, 5.0)[death] if death >= 0 else 0.0
    squash = (1.0, 0.8, 0.6)[death] if death >= 0 else 1.0
    y_off = ub + death_sink

    if step is None:
        feet = [(-4.2, -2.0), (3.6, -2.0)]
    else:
        a = 2.0 * math.pi * float(step)
        feet = [(-1.0 + 3.6 * math.cos(a + math.pi),
                 -2.0 - max(0.0, math.sin(a + math.pi)) * 1.8),
                (1.0 + 3.6 * math.cos(a),
                 -2.0 - max(0.0, math.sin(a)) * 1.8)]
    corpse_leg(rgb, solid, x, y, feet[0], True, step)
    corpse_leg(rgb, solid, x, y, feet[1], False, step)

    # ---- iron sword stuck through the back -------------------------------
    if death < 2:
        blade_a = (31.0, 59.0 - 16.0 + y_off)
        blade_b = (21.0, 59.0 - 44.0 + y_off)
        blade = art.capsule(x, y, blade_a[0], blade_a[1],
                            blade_b[0], blade_b[1], 1.15)
        bm = blade <= 0.0
        art.paint(rgb, bm, "gray_mid")
        art.paint(rgb, bm & (np.abs(x - (blade_b[0] + 2.2)) < 0.6)
                  & (y < blade_a[1]), "white_soft")
        guard = art.capsule(x, y, 27.5, 59.0 - 16.0 + y_off,
                            34.0, 59.0 - 16.6 + y_off, 1.0)
        gm = guard <= 0.0
        art.paint(rgb, gm, "gray_light")
        grip = art.capsule(x, y, 31.5, 59.0 - 15.2 + y_off,
                           33.0, 59.0 - 10.0 + y_off, 1.0)
        grm = grip <= 0.0
        art.paint(rgb, grm, "rot_dark")
        solid |= bm | gm | grm

    # ragged coat / torso
    torso = art.rrect(x, y, 32.0 + 1.0, 59.0 - 24.0 + y_off,
                      6.6, 8.8 * squash, 3.4)
    tm = torso <= 0.0
    if hurt:
        art.paint(rgb, tm, "white_hot")
    else:
        art.paint_ramp(rgb, tm, torso, COAT_RAMP, rim=0.55)
        # torn hem
        for nx in (-5.0, -2.8, -0.5, 1.8, 4.0, 5.8):
            tear = tm & (np.abs(x - (32.0 + nx)) < 0.45) & \
                (y > 59.0 - 17.0 + y_off)
            art.paint(rgb, tear, "outline")
        # exposed ribs
        for ry in (-27.0, -24.5, -22.0):
            rib = tm & (np.abs(y - (59.0 + ry + y_off)) < 0.45) & \
                (x > 29.0) & (x < 37.0)
            art.paint(rgb, rib, "bone")
        blood = tm & (np.abs(x - 29.0) < 2.2) & \
            (np.abs(y - (59.0 - 22.0 + y_off)) < 2.6)
        art.paint(rgb, blood, "blood")
        # belt
        art.paint(rgb, tm & (np.abs(y - (59.0 - 17.0 + y_off)) < 1.0),
                  "outline")
    solid |= tm

    # back arm
    back_arm = art.capsule(x, y, 27.8, 59.0 - 29.0 + y_off,
                           25.0, 59.0 - 20.0 + y_off, 1.8)
    bm = back_arm <= 0.0
    art.paint_ramp(rgb, bm, back_arm, COAT_RAMP, rim=0.2)
    solid |= bm

    # front arm: hangs when idle, reaches for the spit
    if spit > 0.0:
        hand = (32.0 + 9.0 + 4.0 * spit, 59.0 - 25.0 + y_off)
    else:
        hand = (32.0 + 8.0, 59.0 - 18.0 + y_off)
    front = art.capsule(x, y, 36.4, 59.0 - 29.0 + y_off,
                        hand[0], hand[1], 1.85)
    fm = front <= 0.0
    art.paint_ramp(rgb, fm, front, COAT_RAMP, rim=0.4)
    hand_sdf = art.rrect(x, y, hand[0], hand[1], 1.7, 1.7, 0.8)
    hm = hand_sdf <= 0.0
    art.paint_ramp(rgb, hm, hand_sdf, BONE_RAMP, rim=0.0)
    solid |= fm | hm

    # head
    head = art.ellipse(x, y, 34.2, 59.0 - 36.0 + y_off, 5.4, 5.6 * squash)
    hmask = head <= 0.0
    if hurt:
        art.paint(rgb, hmask, "white_hot")
    else:
        art.paint_ramp(rgb, hmask, head, FLESH_RAMP, rim=0.0)
        art.paint(rgb, hmask & (x < 32.0), "rot_dark")
        art.paint(rgb, hmask & (y < 59.0 - 38.0 + y_off), "rot_mid")
        # empty sockets — this corpse has no eyes
        for ex in (32.8, 35.8):
            socket = hmask & (np.hypot(x - ex, y - (59.0 - 37.0 + y_off))
                              < 1.35)
            art.paint(rgb, socket, "deep")
            art.paint(rgb, socket & (np.hypot(x - ex, y - (59.0 - 37.0 + y_off))
                                     < 0.65), "outline")
        # red tumours
        for tx, ty, tr in ((29.8, 59.0 - 26.0 + y_off, 1.5),
                           (36.0, 59.0 - 21.0 + y_off, 1.2),
                           (32.3, 59.0 - 34.2 + y_off, 0.95),
                           (35.2, 59.0 - 29.8 + y_off, 0.8)):
            tumour = np.hypot(x - tx, y - ty) <= tr
            art.paint(rgb, tumour, "blood")
            art.paint(rgb, np.hypot(x - tx + 0.35, y - ty + 0.35)
                      <= tr * 0.45, "rot_deep")
        # jaw / mouth
        jaw = art.rrect(x, y, 34.6, 59.0 - 32.4 + y_off, 3.2, 1.2, 0.6)
        jm = jaw <= 0.0
        art.paint(rgb, jm, "bone")
        mouth = (np.abs(y - (59.0 - 32.2 + y_off)) < 0.7) & \
            (x > 32.5) & (x < 37.0)
        art.paint(rgb, mouth, "blood")
        if spit > 0.0:
            maw = np.hypot(x - 36.8, y - (59.0 - 32.2 + y_off)) < 1.6
            art.paint(rgb, maw, "acid_dark")
            emit[maw] = np.maximum(emit[maw], 0.9 * spit)
        solid |= jm
    solid |= hmask

    # ---- seaweed wrapped around the body --------------------------------
    if death < 2 and not hurt:
        strands = (
            ((27.0, 59.0 - 30.0 + y_off), (24.5, 59.0 - 17.0 + y_off)),
            ((37.0, 59.0 - 31.0 + y_off), (39.2, 59.0 - 18.0 + y_off)),
            ((30.0, 59.0 - 40.0 + y_off), (28.0, 59.0 - 32.5 + y_off)),
            ((36.5, 59.0 - 40.5 + y_off), (38.8, 59.0 - 33.0 + y_off)),
        )
        for a, b in strands:
            sdf = art.capsule(x, y, a[0], a[1], b[0], b[1], 0.75)
            sm = sdf <= 0.0
            art.paint(rgb, sm, "acid_deep")
            art.paint(rgb, sm & (np.abs(sdf) < 0.3), "rot_dark")
            leaf = art.ellipse(x, y, b[0], b[1], 1.35, 0.8) <= 0.0
            art.paint(rgb, leaf, "acid_dark")
            solid |= sm | leaf

    return finish(rgb, alpha, emit, solid, AMBER_GLOW)


def corpse_clips():
    idle = [dict(ub=b) for b in (0.0, -0.4, 0.0, 0.3)]
    walk = [dict(step=i / 6.0, ub=-0.3 * abs(math.sin(2 * math.pi * i / 6.0)))
            for i in range(6)]
    spit = [dict(spit=0.4), dict(spit=1.0), dict(spit=0.5)]
    hurt = [dict(hurt=True)]
    death = [dict(death=d) for d in range(3)]
    return [("idle", 5, True, idle), ("walk", 8, True, walk),
            ("spit", 9, False, spit), ("hurt", 10, False, hurt),
            ("death", 7, False, death)]


# ----------------------------------------------------------------------------
# 腐蚀之龙 / Corrosive Dragon  (96x96)
# ----------------------------------------------------------------------------


def render_dragon(spec):
    w = h = 96
    x, y = canvas(w, h)
    base = 88.0
    cx, cy = 46.0, 56.0
    bob = float(spec.get("bob", 0.0))
    flap = float(spec.get("flap", 0.0))
    hurt = bool(spec.get("hurt", False))
    death = int(spec.get("death", -1))
    breath = float(spec.get("breath", 0.0))
    charge = float(spec.get("charge", 0.0))
    rgb, alpha, emit, solid = blank(h, w)

    sink = (0.0, 6.0, 14.0)[death] if death >= 0 else 0.0
    cy += bob + sink

    # ---- tail (behind everything) ---------------------------------------
    tail1 = art.capsule(x, y, cx - 16.0, cy + 2.0,
                        cx - 32.0, cy + 10.0, 4.0)
    tail2 = art.capsule(x, y, cx - 30.0, cy + 9.0,
                        cx - 40.0, cy + 18.0, 2.4)
    tail3 = art.capsule(x, y, cx - 38.0, cy + 17.0,
                        cx - 43.0, cy + 24.0, 1.1)
    tdf = np.minimum.reduce([tail1, tail2, tail3])
    tm = tdf <= 0.0
    art.paint_ramp(rgb, tm, tdf, DRAGON_RAMP, rim=0.5)
    art.paint(rgb, tm & (y > cy + 8.0), "outline")
    solid |= tm

    # tail tuft tangled with filth
    for k in range(6):
        ang = 2.0 * math.pi * k / 6.0 + 0.3
        tx = cx - 43.0 + math.cos(ang) * 4.5
        ty = cy + 24.0 + math.sin(ang) * 4.5
        tuft = art.capsule(x, y, cx - 43.0, cy + 24.0, tx, ty, 0.9) <= 0.0
        art.paint(rgb, tuft, "rot_dark" if k % 2 else "gray_dark")
        solid |= tuft

    # glowing greatsword stuck through the back
    if death < 2:
        blade_a = (cx - 6.0, cy - 2.0)
        blade_b = (cx - 30.0, cy - 44.0 - 4.0 * flap)
        blade = art.capsule(x, y, blade_a[0], blade_a[1],
                            blade_b[0], blade_b[1], 1.3)
        blm = blade <= 0.0
        art.paint(rgb, blm, "gray_light")
        art.paint(rgb, blm & (np.abs(x - (blade_b[0] + 1.0)) < 0.5),
                  "white_hot")
        guard = art.capsule(x, y, cx - 12.0, cy - 8.0,
                            cx - 2.0, cy - 4.0, 1.0) <= 0.0
        art.paint(rgb, guard, "gray_mid")
        grip = art.capsule(x, y, cx - 4.0, cy - 0.5,
                           cx - 1.0, cy + 5.0, 1.1) <= 0.0
        art.paint(rgb, grip, "rot_dark")
        emit[blm] = np.maximum(emit[blm], 0.9)
        solid |= blm | guard | grip

    # ---- wings ----------------------------------------------------------
    up_pts = [(cx - 4.0, cy - 8.0),
              (cx - 24.0, cy - 30.0 - 8.0 * flap),
              (cx - 40.0, cy - 20.0 - 4.0 * flap),
              (cx - 32.0, cy + 1.0),
              (cx - 12.0, cy + 5.0)]
    low_pts = [(cx - 2.0, cy + 4.0),
               (cx - 22.0, cy + 15.0 + 6.0 * flap),
               (cx - 36.0, cy + 27.0 + 4.0 * flap),
               (cx - 25.0, cy + 29.0),
               (cx - 8.0, cy + 14.0)]
    for pts, shade in ((low_pts, "deep"), (up_pts, "gray_dark")):
        membrane = poly_mask(x, y, pts)
        # torn like a battle flag: bite two ragged holes out of each wing
        tear_a = poly_mask(x, y, [(cx - 38.0, cy - 18.0 - 4.0 * flap),
                                  (cx - 31.0, cy - 11.0),
                                  (cx - 36.0, cy - 2.0)])
        tear_b = poly_mask(x, y, [(cx - 34.0, cy + 26.0 + 4.0 * flap),
                                  (cx - 27.0, cy + 22.0),
                                  (cx - 30.0, cy + 15.0)])
        membrane = membrane & ~(tear_a | tear_b)
        art.paint(rgb, membrane, "outline")
        art.paint(rgb, membrane & (y < cy + 2.0), shade)
        # ribs
        origin = (cx - 4.0, cy)
        for tip in pts[1:4]:
            rib = art.capsule(x, y, origin[0], origin[1], tip[0], tip[1],
                              0.7)
            art.paint(rgb, (rib <= 0.0) & membrane, "gray_mid")
        solid |= membrane
    # leading-edge bone
    for a, b in ((up_pts[0], up_pts[1]), (low_pts[0], low_pts[1])):
        bone = art.capsule(x, y, a[0], a[1], b[0], b[1], 1.1)
        bm = bone <= 0.0
        art.paint(rgb, bm, "bone")
        solid |= bm

    # ---- body -----------------------------------------------------------
    body = art.ellipse(x, y, cx, cy, 22.0, 13.0)
    bm = body <= 0.0
    if hurt:
        art.paint(rgb, bm, "white_hot")
    else:
        art.paint_ramp(rgb, bm, body, DRAGON_RAMP, rim=0.9)
        art.paint(rgb, bm & (y > cy + 6.0), "outline")
        # scale ridges
        for sx in (-12.0, -4.0, 4.0, 12.0):
            ridge = bm & (np.abs(x - (cx + sx)) < 0.55) & \
                (y < cy + 2.0) & (y > cy - 12.0)
            art.paint(rgb, ridge, "gray_dark")
        # belly plates
        for sy in (6.0, 9.0):
            plate = bm & (np.abs(y - (cy + sy)) < 0.55) & \
                (x > cx - 15.0) & (x < cx + 15.0)
            art.paint(rgb, plate, "gray_mid")
        # battle wounds
        for wx, wy, wr in ((-8.0, -2.0, 3.2), (6.0, 5.0, 2.4),
                           (-1.0, 7.0, 1.8)):
            wound = bm & (np.hypot(x - (cx + wx), y - (cy + wy)) <= wr)
            art.paint(rgb, wound, "blood")
            art.paint(rgb, wound & (np.hypot(x - (cx + wx),
                                             y - (cy + wy)) <= wr * 0.5),
                      "blood_dark")
    solid |= bm

    # ---- legs: the back leg is severed above the ankle ------------------
    back_leg = art.capsule(x, y, cx - 10.0, cy + 8.0,
                           cx - 12.0, base - 16.0, 3.0)
    back_stump = art.capsule(x, y, cx - 12.0, base - 16.0,
                             cx - 16.0, base - 10.0, 1.6)
    sdf = np.minimum(back_leg, back_stump)
    lm = sdf <= 0.0
    art.paint_ramp(rgb, lm, sdf, DRAGON_RAMP, rim=0.15)
    art.paint(rgb, np.hypot(x - (cx - 16.0), y - (base - 10.0)) <= 1.2,
              "bone")
    solid |= lm

    front_leg = art.capsule(x, y, cx + 10.0, cy + 8.0,
                            cx + 8.0, base - 3.0, 3.2)
    front_foot = art.rrect(x, y, cx + 7.0, base - 2.0, 4.2, 2.4, 1.6)
    sdf = np.minimum(front_leg, front_foot)
    lm = sdf <= 0.0
    art.paint_ramp(rgb, lm, sdf, DRAGON_RAMP, rim=0.45)
    solid |= lm

    # ---- neck + head ----------------------------------------------------
    neck = art.capsule(x, y, cx + 13.0, cy - 5.0,
                       cx + 28.0 - 4.0 * charge, cy - 24.0 + 4.0 * charge,
                       5.6)
    nm = neck <= 0.0
    art.paint_ramp(rgb, nm, neck, DRAGON_RAMP, rim=0.7)
    solid |= nm

    hx = cx + 34.0 - 6.0 * charge
    hy = cy - 28.0 + 5.0 * charge
    head = art.ellipse(x, y, hx, hy, 9.0, 6.2)
    hm = head <= 0.0
    if hurt:
        art.paint(rgb, hm, "white_hot")
    else:
        art.paint_ramp(rgb, hm, head, DRAGON_RAMP, rim=0.8)
        # snout
        snout = art.capsule(x, y, hx + 4.0, hy + 1.0,
                            hx + 11.0, hy + 2.0, 3.0)
        sm = snout <= 0.0
        art.paint_ramp(rgb, sm, snout, DRAGON_RAMP, rim=0.4)
        solid |= sm
        # jaw / mouth
        jaw = art.capsule(x, y, hx + 4.0, hy + 4.0,
                          hx + 10.0, hy + 4.5, 2.0)
        jm = jaw <= 0.0
        art.paint_ramp(rgb, jm, jaw, DRAGON_RAMP, rim=0.2)
        mouth = (np.abs(y - (hy + 3.4)) < 1.0) & \
            (x > hx + 4.0) & (x < hx + 10.0)
        art.paint(rgb, mouth, "deep")
        if breath > 0.0:
            maw = np.hypot(x - (hx + 9.0), y - (hy + 3.4)) < 1.8 + breath
            art.paint(rgb, maw, "acid_dark")
            art.paint(rgb, maw & (np.hypot(x - (hx + 9.0),
                                           y - (hy + 3.4)) < 1.0),
                      "acid")
            emit[maw] = np.maximum(emit[maw], 0.9 + 0.6 * breath)
        # horns
        for sy in (-1.0, 1.0):
            horn = art.capsule(x, y, hx - 3.0, hy - 3.0 + sy * 1.5,
                               hx - 10.0, hy - 8.0 + sy * 3.0, 1.1)
            hornm = horn <= 0.0
            art.paint(rgb, hornm, "bone")
            solid |= hornm
        # one hollow socket, one live acid eye
        hollow = np.hypot(x - (hx + 1.0), y - (hy - 1.8)) <= 1.8
        art.paint(rgb, hollow, "deep")
        art.paint(rgb, hollow & (np.hypot(x - (hx + 1.0),
                                          y - (hy - 1.8)) < 1.1), "outline")
        eye = np.hypot(x - (hx + 4.2), y - (hy - 2.6)) <= 1.1
        art.paint(rgb, eye, "acid" if death < 0 else "acid_deep")
        if death < 0:
            emit[eye] = np.maximum(emit[eye], 1.35)
        # a raw wound across the snout
        snout_wound = (np.abs(x - (hx + 7.0)) < 2.2) & \
            (np.abs(y - (hy + 1.0)) < 0.8)
        art.paint(rgb, snout_wound & sm, "blood")
    solid |= hm

    if death == 0:
        emit[np.hypot(x - (hx + 2.0), y - hy) < 4.0] = 1.5

    return finish(rgb, alpha, emit, solid, ACID_GLOW)


def dragon_clips():
    fly = [dict(bob=b, flap=f) for b, f in
           ((0.0, 0.0), (-2.0, 1.0), (0.0, 0.0), (1.5, -1.0))]
    charge = [dict(charge=0.5, flap=-1.0), dict(charge=1.0, flap=-1.0, bob=1.0)]
    breath = [dict(breath=0.0), dict(breath=0.7), dict(breath=1.0)]
    hurt = [dict(hurt=True)]
    death = [dict(death=d, flap=-1.0) for d in range(3)]
    return [("fly", 6, True, fly), ("dive", 10, False, charge),
            ("breath", 8, False, breath), ("hurt", 10, False, hurt),
            ("death", 6, False, death)]


# ----------------------------------------------------------------------------
# 禁锢之主 / Lord of Binding  (128x128)
# ----------------------------------------------------------------------------


def render_lord(spec):
    """Giant green seaweed orb with one blood-red eye and four chains."""
    w = h = 128
    x, y = canvas(w, h)
    cx, cy = 64.0, 72.0
    ub = float(spec.get("ub", 0.0))
    step = spec.get("step")
    hammer = float(spec.get("hammer", 0.0))
    summon = float(spec.get("summon", 0.0))
    bolt = float(spec.get("bolt", 0.0))
    hurt = bool(spec.get("hurt", False))
    death = int(spec.get("death", -1))
    rgb, alpha, emit, solid = blank(h, w)

    sink = (0.0, 6.0, 14.0, 24.0)[death] if death >= 0 else 0.0
    squash = (1.0, 0.9, 0.72, 0.5)[death] if death >= 0 else 1.0
    roll = math.sin(2.0 * math.pi * float(step)) if step is not None else 0.0
    lean = hammer * 7.0
    spread = summon * 10.0
    phase = (float(step) if step is not None else 0.0) * 2.0 * math.pi
    body_cx = cx + lean + roll * 1.5
    body_cy = cy + ub + sink + abs(roll) * 1.2
    rx = 38.0 * (1.0 + 0.04 * bolt)
    ry = 33.0 * squash

    # ---- four heavy chains behind the orb ------------------------------
    back_anchors = ((-44.0, 42.0), (44.0, 42.0), (-36.0, -2.0), (36.0, -2.0))
    for i, (ax, ay) in enumerate(back_anchors):
        start = (body_cx + ax * 0.55, body_cy + ay * 0.40)
        end = (body_cx + ax - spread * (1.0 if ax > 0 else -1.0),
               body_cy + ay + 26.0 + sink)
        _chain(rgb, solid, x, y, start, end, phase + i * 1.7, 0.62)

    # ---- messy seaweed bristles ----------------------------------------
    if death < 2:
        for k in range(24):
            ang = 2.0 * math.pi * k / 24.0 + phase * 0.08
            length = 7.0 + 3.0 * math.sin(k * 1.7 + phase)
            ex = body_cx + math.cos(ang) * (rx - 2.0)
            ey = body_cy + math.sin(ang) * (ry - 2.0)
            tx = body_cx + math.cos(ang) * (rx + length)
            ty = body_cy + math.sin(ang) * (ry + length)
            barb = art.capsule(x, y, ex, ey, tx, ty, 0.7)
            bm = barb <= 0.0
            art.paint(rgb, bm, "rot_dark" if k % 3 else "acid_deep")
            art.paint(rgb, bm & (np.abs(barb) < 0.25), "rot_mid")
            solid |= bm

    # ---- seaweed ball ---------------------------------------------------
    body = art.ellipse(x, y, body_cx, body_cy, rx, ry)
    bm = body <= 0.0
    if hurt:
        art.paint(rgb, bm, "white_hot")
    else:
        art.paint_ramp(rgb, bm, body, LORD_RAMP, rim=0.8)
        for px, py, pr in ((-16, -12, 8), (14, 8, 10), (-8, 14, 6),
                           (16, -14, 5)):
            patch = np.hypot(x - (body_cx + px), y - (body_cy + py)) <= pr
            art.paint(rgb, bm & patch, "rot_deep")
        for a, b in (((body_cx - 20, body_cy - 18), (body_cx - 26, body_cy + 8)),
                     ((body_cx + 20, body_cy - 16), (body_cx + 27, body_cy + 10)),
                     ((body_cx - 4, body_cy + 22), (body_cx + 8, body_cy + 30))):
            strand = art.capsule(x, y, a[0], a[1], b[0], b[1], 0.8)
            sm = (strand <= 0.0) & bm
            art.paint(rgb, sm, "rot_dark")
            art.paint(rgb, sm & (np.abs(strand) < 0.25), "rot_light")
    solid |= bm

    # ---- the single huge blood-red eye ---------------------------------
    eye_cx = body_cx + lean * 0.4
    eye_cy = body_cy - 2.0
    eye_pulse = 1.0 + 0.10 * math.sin(phase * 2.0) + 0.22 * bolt
    erx = 15.0 * eye_pulse
    ery = 13.0 * eye_pulse
    socket = art.ellipse(x, y, eye_cx, eye_cy, erx + 3.0, ery + 3.0) <= 0.0
    art.paint(rgb, socket, "blood_deep")
    sclera = art.ellipse(x, y, eye_cx, eye_cy, erx, ery) <= 0.0
    art.paint(rgb, sclera, "blood")
    art.paint(rgb, sclera & (art.ellipse(x, y, eye_cx, eye_cy,
                                         erx * 0.86, ery * 0.86) <= 0.0),
              "blood_dark")
    pupil = art.ellipse(x, y, eye_cx + 1.0, eye_cy,
                        erx * 0.34, ery * 0.55) <= 0.0
    art.paint(rgb, pupil, "outline")
    hi = np.hypot(x - (eye_cx - erx * 0.35),
                  y - (eye_cy - ery * 0.35)) <= 1.6
    art.paint(rgb, hi & sclera, "blood_pale")
    if death < 0:
        emit[sclera & ~pupil] = np.maximum(emit[sclera & ~pupil],
                                          0.8 + 0.6 * bolt)
        emit[pupil] = np.maximum(emit[pupil], 0.25)
    solid |= socket | sclera | pupil

    # ---- front chain segments wrapped over the body --------------------
    for i, (ax, ay) in enumerate(((-1.0, 0.1), (1.0, 0.1))):
        start = (body_cx + ax * rx * 0.7, body_cy + ay * ry)
        end = (body_cx + ax * (rx + 14.0 + spread),
               body_cy + ay * ry + 12.0)
        _chain(rgb, solid, x, y, start, end, phase + 3.0 + i, 0.38)

    # ---- summon glyphs / blood-orb charge ------------------------------
    if summon > 0.0:
        for k in range(4):
            ang = 2.0 * math.pi * k / 4.0 + 0.4
            gx = body_cx + math.cos(ang) * (rx + 16.0)
            gy = body_cy + math.sin(ang) * (ry + 16.0)
            ring = np.abs(np.hypot(x - gx, y - gy) - 4.0) < 1.0
            art.paint(rgb, ring, "blood_dark")
            emit[ring] = np.maximum(emit[ring], 1.0 * summon)
            solid |= np.hypot(x - gx, y - gy) < 1.2
    if bolt > 0.0:
        orb = np.hypot(x - eye_cx, y - eye_cy) < 3.0 + 2.0 * bolt
        art.paint(rgb, orb, "blood_hot")
        emit[orb] = np.maximum(emit[orb], 1.6 * bolt)

    return finish(rgb, alpha, emit, solid, BLOOD_GLOW)


def lord_clips():
    idle = [dict(ub=b) for b in (0.0, -0.6, 0.0, 0.5)]
    walk = [dict(step=i / 6.0, ub=-0.4 * abs(math.sin(2 * math.pi * i / 6.0)))
            for i in range(6)]
    hammer = [dict(hammer=0.0), dict(hammer=0.8), dict(hammer=1.0),
              dict(hammer=-1.0)]
    summon = [dict(summon=0.3), dict(summon=0.8), dict(summon=1.0)]
    bolt = [dict(bolt=0.3), dict(bolt=0.8), dict(bolt=1.0)]
    hurt = [dict(hurt=True)]
    death = [dict(death=d) for d in range(4)]
    return [("idle", 5, True, idle), ("walk", 8, True, walk),
            ("hammer", 9, False, hammer), ("summon", 7, False, summon),
            ("bolt", 9, False, bolt), ("hurt", 10, False, hurt),
            ("death", 7, False, death)]


# ----------------------------------------------------------------------------
# Output
# ----------------------------------------------------------------------------


def write_character(name, render, clips, slug, folder, fw, fh, pivot):
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    outdir = os.path.join(here, "assets", "character", folder)
    os.makedirs(outdir, exist_ok=True)

    frames = []
    animations = {}
    entries = []
    idx = 0
    for clip, fps, loop, specs in clips:
        ids = []
        for spec in specs:
            frames.append(render(spec))
            ids.append(idx)
            entries.append({"index": idx, "x": idx * fw, "y": 0,
                            "w": fw, "h": fh,
                            "durationMs": round(1000 / fps)})
            idx += 1
        animations[clip] = {"frames": ids, "fps": fps, "loop": loop}

    sheet = art.strip(frames)
    sheet.save(os.path.join(outdir, f"{slug}-sheet.png"))
    art.write_frames_json(
        os.path.join(outdir, f"{slug}-sheet.json"),
        name, f"{slug}-sheet.png", fw, fh, pivot, animations, entries,
        [
            "Procedural, generated in-house with the existing SDF pipeline.",
            "Sprite faces RIGHT. Flip the Visual/Sprite node for LEFT.",
            "Straight alpha: 1-bit on the body, dithered glow spill.",
            "Import with nearest-neighbour filtering and mipmaps off.",
        ],
        {"kind": "procedural / generated in-house",
         "tool": "scripts/build_dungeon_enemies.py",
         "licence": "project-owned"},
    )

    scale = 4
    pad = 14
    cw, ch = fw * scale, fh * scale
    preview = art.checkerboard(pad * 2 + cw * len(frames), pad * 2 + ch,
                               cell=16)
    d = ImageDraw.Draw(preview)
    for i, im in enumerate(frames):
        big = im.resize((cw, ch), Image.NEAREST)
        px = pad + i * cw
        preview.paste(big, (px, pad), big)
        d.rectangle([px, pad, px + cw - 1, pad + ch - 1],
                    outline=(70, 80, 98))
        d.text((px + 6, pad + 6), str(i), font=art.font(13),
               fill=(150, 200, 240))
    preview.convert("RGB").save(
        os.path.join(outdir, f"{slug}-preview@4x.png"))
    print("wrote", len(frames), "frames ->", outdir, "(%dx%d)" %
          (sheet.width, sheet.height))
    return frames, animations


def main():
    write_character("Dungeon Worm", render_worm, worm_clips(),
                    "dungeon-worm", "dungeon_worm", 64, 64,
                    {"x": 32, "y": 59})
    write_character("Rotting Corpse", render_corpse, corpse_clips(),
                    "corpse", "corpse", 64, 64, {"x": 32, "y": 59})
    write_character("Corrosive Dragon", render_dragon, dragon_clips(),
                    "dragon", "corrosive_dragon", 96, 96,
                    {"x": 48, "y": 88})
    write_character("Lord of Binding", render_lord, lord_clips(),
                    "binding-lord", "binding_lord", 128, 128,
                    {"x": 64, "y": 120})


if __name__ == "__main__":
    main()
