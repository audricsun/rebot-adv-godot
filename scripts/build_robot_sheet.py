#!/usr/bin/env python3
"""
Build the "SR-7" scout robot sprite sheet.

Side-on (3/4) character for a Dead Cells-style platformer roguelike.
The sprite faces RIGHT; flip horizontally in-engine for LEFT.

Deterministic pixel-art pipeline: every frame is rasterised from signed
distance fields at native resolution, shaded in 7 bands with a cool key light
plus a cyan rim, then snapped to a 14-colour palette. That gives:

  * true 1-bit alpha on the character (no baked checkerboard, no halo),
  * a pixel-exact frame grid (64x64, one row),
  * identical proportions / palette across every frame,
  * one PNG the engine can slice.

Clips
  idle   4f  loop       hover bob + glow pulse
  run    6f  loop       forward lean + hand pump
  jump   3f  once       takeoff squash, stretch, apex
  fall   1f  loop       airborne pose
  land   1f  once       landing squash
  attack 3f  once       wind-up, thrust + cyan crescent, recover
  hurt   1f  once       recoil
  shotgun 3f once       chest charge, reactor flare, recover
  missile 3f once       back hatch, launch flare, recover

Outputs (assets/character/robot/)
  robot-sheet.png            1600x64 RGBA, 25 frames
  robot-sheet.json           frame rects, pivot, clip defs, hitbox hint
  robot-preview@4x.png       4x labelled contact sheet on a checkerboard
  robot-readability.png      sprite over dark / mid / light backgrounds
  robot-anim-preview.gif     4x animated preview on a dark background
"""

from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

# ----------------------------------------------------------------------------
# Canvas, palette, light
# ----------------------------------------------------------------------------

FW = FH = 64
BASE_Y = 59.0          # body underside == ground contact / pivot row
CX = 32.0              # world centre column

PALETTE = {
    "outline":    (9, 13, 21),
    "deep":       (21, 31, 49),
    "gray_dark":  (56, 72, 98),
    "gray_mid":   (99, 117, 145),
    "gray_light": (150, 167, 190),
    "white_soft": (200, 213, 229),
    "white":      (231, 239, 248),
    "white_hot":  (255, 255, 255),
    "blue_deep":  (17, 50, 94),
    "blue_dark":  (31, 82, 148),
    "blue_mid":   (46, 128, 205),
    "blue_light": (94, 190, 245),
    "cyan":       (139, 226, 255),
    "cyan_hot":   (206, 246, 255),
}
PAL_NAMES = list(PALETTE)
PAL_RGB = np.array([PALETTE[n] for n in PAL_NAMES], np.float32)

# cool key from upper-left, in front of the sprite (y grows downwards)
LIGHT = np.array([-0.50, -0.72, 0.48], np.float32)
LIGHT /= np.linalg.norm(LIGHT)

BINS = np.array([-0.18, 0.02, 0.26, 0.50, 0.72, 0.90], np.float32)
RAMP = ["deep", "gray_dark", "gray_mid", "gray_light",
        "white_soft", "white", "white_hot"]

BAYER = np.array([[0, 8, 2, 10],
                  [12, 4, 14, 6],
                  [3, 11, 1, 9],
                  [15, 7, 13, 5]], np.float32) / 16.0

YY, XX = np.mgrid[0:FH, 0:FW].astype(np.float32)
XX += 0.5
YY += 0.5

# ----------------------------------------------------------------------------
# Geometry (local space: x=0 centre, y=0 underside of the chassis)
# ----------------------------------------------------------------------------

BODY_HW, BODY_HH = 8.0, 9.5
BODY_CY = -10.0

HEAD_CX, HEAD_CY, HEAD_R = 2.0, -31.5, 10.5

HAND_HW, HAND_CX, HAND_CY = 3.7, 15.0, -13.0

VISOR_CY = -32.0

# ----------------------------------------------------------------------------
# Helpers
# ----------------------------------------------------------------------------


def paint(rgb: np.ndarray, mask: np.ndarray, name: str) -> None:
    if mask.any():
        rgb[mask] = PALETTE[name]


def set_ramp(rgb: np.ndarray, mask: np.ndarray, lam: np.ndarray,
             shift: float = 0.0) -> None:
    """Quantise a lambert term into the 7-step grey ramp."""
    if shift:
        lam = lam + shift
    idx = np.digitize(lam, BINS)
    for i, name in enumerate(RAMP):
        m = mask & (idx == i)
        if m.any():
            rgb[m] = PALETTE[name]


def rrect(x, y, cx, cy, hw, hh, r):
    """Signed distance to a rounded rectangle (negative inside)."""
    qx = np.abs(x - cx) - (hw - r)
    qy = np.abs(y - cy) - (hh - r)
    ax = np.maximum(qx, 0.0)
    ay = np.maximum(qy, 0.0)
    return np.sqrt(ax * ax + ay * ay) + np.minimum(np.maximum(qx, qy), 0.0) - r


def sphere(x, y, cx, cy, r):
    """Sphere shading: inside mask, lambert, rim strength, z."""
    u = (x - cx) / r
    v = (y - cy) / r
    m = u * u + v * v
    inside = m <= 1.0
    z = np.sqrt(np.clip(1.0 - m, 0.0, 1.0))
    lam = u * LIGHT[0] + v * LIGHT[1] + z * LIGHT[2]
    rc = np.clip(u * 0.72 + v * 0.70, 0.0, 1.0)
    rim = rc ** 1.7 * (1.0 - z) * 1.9
    return inside, lam, rim, z


def paint_sphere(rgb, x, y, cx, cy, r, rim_strength=1.0, shift=0.0):
    inside, lam, rim, _z = sphere(x, y, cx, cy, r)
    set_ramp(rgb, inside, lam, shift)
    if rim_strength > 0:
        rr = rim * rim_strength
        paint(rgb, inside & (rr > 0.15), "blue_mid")
        paint(rgb, inside & (rr > 0.48), "blue_light")
        paint(rgb, inside & (rr > 0.95), "cyan")
    return inside


def box_shade(x, y, cx, cy, hw, hh, flat=0.85):
    """Pseudo-normal shading for a rounded box."""
    nx = np.clip((x - cx) / hw * flat, -1.0, 1.0)
    ny = np.clip((y - cy) / hh * flat, -1.0, 1.0)
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    lam = (nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]) / ln
    return nx, ny, lam


def blob(emit, x, y, cx, cy, r, power):
    """Dithered soft light blob (hover jets, sparks)."""
    d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
    fall = np.clip(1.0 - d / r, 0.0, 1.0) ** 1.7
    thr = BAYER[np.arange(FH)[:, None] % 4, np.arange(FW)[None, :] % 4]
    fall = np.where(fall * 2.0 > thr, fall, 0.0)
    emit[:] = np.maximum(emit, fall * power)


def blur(a: np.ndarray, passes: int = 2) -> np.ndarray:
    p = np.pad(a, 2, mode="constant")
    for _ in range(passes):
        p = (p + np.roll(p, 1, 0) + np.roll(p, -1, 0)
             + np.roll(p, 1, 1) + np.roll(p, -1, 1)) / 5.0
    return p[2:-2, 2:-2]


def dilate(mask: np.ndarray, diagonal: bool = True) -> np.ndarray:
    out = mask.copy()
    out[1:] |= mask[:-1]
    out[:-1] |= mask[1:]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    if diagonal:
        out[1:, 1:] |= mask[:-1, :-1]
        out[1:, :-1] |= mask[:-1, 1:]
        out[:-1, 1:] |= mask[1:, :-1]
        out[:-1, :-1] |= mask[1:, 1:]
    return out


def snap(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    flat = rgb.reshape(-1, 3)
    d = ((flat[:, None, :] - PAL_RGB[None, :, :]) ** 2).sum(-1)
    idx = d.argmin(1)
    out = PAL_RGB[idx].reshape(rgb.shape)
    out[alpha <= 0] = 0.0
    return out

# ----------------------------------------------------------------------------
# Parts
# ----------------------------------------------------------------------------


def draw_body(rgb, emit, solid, lx, ly, glow):
    sdf = rrect(lx, ly, 0.0, BODY_CY, BODY_HW, BODY_HH, 3.6)
    inside = sdf <= 0.0
    nx, ny, lam = box_shade(lx, ly, 0.0, BODY_CY, BODY_HW, BODY_HH)
    set_ramp(rgb, inside, lam)

    # cyan edge light on the shadow side
    edge = inside & (sdf > -1.7) & ((nx + ny) > 0.45)
    paint(rgb, edge & ((nx + ny) > 1.15), "blue_light")
    paint(rgb, edge & ((nx + ny) <= 1.15), "blue_mid")

    # ambient occlusion where the head sits on the chassis
    ao = inside & (ly < -17.4) & (np.abs(lx) < 6.2)
    paint(rgb, ao, "gray_dark")
    paint(rgb, ao & (np.abs(lx) < 4.0), "deep")

    # ---- glowing reactor core -------------------------------------------
    dx, dy = lx - 0.9, ly + 13.2
    dist = np.sqrt(dx * dx + dy * dy)
    bezel = inside & (dist <= 4.0)
    paint(rgb, bezel, "gray_dark")
    paint(rgb, bezel & (dy < -2.4), "deep")

    glass = inside & (dist <= 3.3)
    paint(rgb, glass, "blue_deep")
    ring = inside & (dist <= 2.7)
    paint(rgb, ring, "blue_dark")
    paint(rgb, ring & (dy > 0.2), "blue_mid")
    mid = inside & (dist <= 2.0)
    paint(rgb, mid, "blue_mid")
    core = inside & (dist <= 1.35)
    paint(rgb, core, "cyan")
    hot = inside & (dist <= 0.7)
    paint(rgb, hot, "cyan_hot")

    glint = inside & (np.abs(dx + 1.7) < 0.6) & (np.abs(dy + 1.6) < 0.6)
    paint(rgb, glint, "cyan_hot")

    emit[inside & (dist <= 2.2)] = np.maximum(
        emit[inside & (dist <= 2.2)], 1.25 * glow)

    # forward shoulder vent
    strip = (inside & (np.abs(lx - 6.3) <= 1.35)
             & (ly > -16.4) & (ly < -14.9))
    paint(rgb, strip, "cyan")
    paint(rgb, strip & (np.abs(lx - 6.3) < 0.6), "cyan_hot")
    emit[strip] = np.maximum(emit[strip], 0.7 * glow)

    # rear exhaust port
    rear = inside & (np.abs(lx + 6.5) < 1.0) & (ly > -15.6) & (ly < -13.0)
    paint(rgb, rear, "blue_deep")
    paint(rgb, rear & (np.abs(lx + 6.5) < 0.5), "blue_mid")
    emit[rear] = np.maximum(emit[rear], 0.32 * glow)

    # lower plate seam
    seam = inside & (np.abs(ly + 5.4) < 0.55) & (np.abs(lx) < BODY_HW - 1.6)
    paint(rgb, seam, "outline")

    # hover vent along the underside (reads as one slot, not two feet)
    under = inside & (ly > -2.0) & (np.abs(lx) < 5.4)
    paint(rgb, inside & (ly > -3.2) & (np.abs(lx) < 6.0), "deep")
    paint(rgb, under, "cyan")
    paint(rgb, under & (np.abs(lx) < 2.6), "cyan_hot")
    emit[under] = np.maximum(emit[under], 1.05 * glow)

    solid |= inside
    return inside


def draw_head(rgb, emit, solid, lx, ly, glow):
    inside = paint_sphere(rgb, lx, ly, HEAD_CX, HEAD_CY, HEAD_R)

    # visor: near-horizontal dark glass band biased to the front
    yc = ly + 0.006 * (lx - HEAD_CX) ** 2
    band = (rrect(lx, yc, HEAD_CX + 1.6, VISOR_CY, 7.5, 2.35, 2.2) <= 0.0)
    band &= inside
    paint(rgb, band, "deep")
    paint(rgb, band & (yc < VISOR_CY - 1.9), "blue_deep")   # glass bevel

    # emissive slit, brighter towards the leading edge
    slit = (rrect(lx, yc, HEAD_CX + 1.8, VISOR_CY - 0.15, 6.5, 1.3, 1.25) <= 0.0)
    slit &= inside
    paint(rgb, slit, "blue_light")
    paint(rgb, slit & (lx > HEAD_CX - 2.2), "cyan")
    paint(rgb, slit & (lx > HEAD_CX + 2.3), "cyan_hot")
    emit[slit] = np.maximum(emit[slit], 0.85 * glow)
    emit[slit & (lx > HEAD_CX + 2.3)] = np.maximum(
        emit[slit & (lx > HEAD_CX + 2.3)], 1.45 * glow)

    # back-swept antenna with a glowing bead
    x_line = (HEAD_CX - 5.0) + (ly + 38.8) * 0.66
    ant = (np.abs(lx - x_line) <= 0.9) & (ly < -38.8) & (ly > -46.2)
    paint(rgb, ant, "gray_mid")
    paint(rgb, ant & (np.abs(lx - x_line) > 0.45), "gray_dark")

    tip_cx = (HEAD_CX - 5.0) + (-46.4 + 38.8) * 0.66
    tip_in, tip_lam, _r, _z = sphere(lx, ly, tip_cx, -46.4, 2.0)
    set_ramp(rgb, tip_in, tip_lam)
    paint(rgb, tip_in, "blue_light")
    paint(rgb, tip_in & (tip_lam > -0.1), "cyan")
    paint(rgb, tip_in & (tip_lam > 0.45), "cyan_hot")
    emit[tip_in] = np.maximum(emit[tip_in], 1.4 * glow)

    solid |= inside
    solid |= ant
    solid |= tip_in
    return inside


def draw_attack_fx(rgb, emit, fx, X, Y, hx, hy, strength):
    """Cyan energy crescent in front of the thrusting hand (drawn after the
    outline so it reads as light, not as part of the silhouette)."""
    if strength <= 0.0:
        return
    dx = X - hx
    dy = Y - hy
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    outer = 5.0 + 3.6 * strength
    arc = (r > 5.0) & (r < outer) & (ang > -1.2) & (ang < 0.9)
    if not arc.any():
        return
    paint(rgb, arc, "blue_light")
    paint(rgb, arc & (r < outer - 1.2), "cyan")
    paint(rgb, arc & (r < 5.0 + 0.9 * strength), "cyan_hot")
    emit[arc] = np.maximum(emit[arc], 1.7 * strength)
    fx |= arc


def draw_skill_flash(rgb, emit, fx, X, Y, cx, cy, strength):
    """Small radial flare for the chest laser and the back missile hatch."""
    if strength <= 0.0:
        return
    d = np.sqrt((X - cx) ** 2 + (Y - cy) ** 2)
    r = 2.0 + 2.6 * strength
    glow = d <= r
    core = d <= r * 0.5
    paint(rgb, glow, "cyan")
    paint(rgb, core, "cyan_hot")
    emit[glow] = np.maximum(emit[glow], 1.8 * strength)
    fx |= glow


def draw_hand(rgb, emit, solid, X, Y, cx, cy, inner_side, glow,
              hw=HAND_HW, shift=0.0, rim=1.0):
    sdf = rrect(X, Y, cx, cy, hw, hw, hw * 0.5)
    inside = sdf <= 0.0
    nx, ny, lam = box_shade(X, Y, cx, cy, hw, hw, flat=0.9)
    set_ramp(rgb, inside, lam, shift)

    edge = inside & (sdf > -1.4) & ((nx + ny) > 0.5)
    if rim > 0:
        paint(rgb, edge & ((nx + ny) > 1.2), "blue_light")
        paint(rgb, edge & ((nx + ny) <= 1.2), "blue_mid")

    # glowing strip on the outer face, away from the body
    sx = cx + inner_side * (hw - 1.5)
    strip = inside & (np.abs(X - sx) < 0.8) & (np.abs(Y - cy) < hw * 0.5)
    paint(rgb, strip, "cyan")
    paint(rgb, strip & (np.abs(X - sx) < 0.4), "cyan_hot")
    emit[strip] = np.maximum(emit[strip], 0.85 * glow)

    solid |= inside
    return inside

# ----------------------------------------------------------------------------
# Frame renderer
# ----------------------------------------------------------------------------


def render(spec: dict) -> Image.Image:
    hover = float(spec.get("hover", 0.0))
    tilt = math.radians(float(spec.get("tilt", 0.0)))
    sy = float(spec.get("squash_y", 1.0))
    sx = float(spec.get("squash_x", 1.0))
    glow = float(spec.get("glow", 1.0))

    rgb = np.zeros((FH, FW, 3), np.float32)
    alpha = np.zeros((FH, FW), np.float32)
    emit = np.zeros((FH, FW), np.float32)
    solid = np.zeros((FH, FW), bool)
    fx = np.zeros((FH, FW), bool)

    # ---- torso group: rotate + squash about the ground contact ------------
    wy = YY - (BASE_Y + hover)
    c, s = math.cos(tilt), math.sin(tilt)
    lx = (c * (XX - CX) + s * wy) / sx
    ly = (-s * (XX - CX) + c * wy) / sy

    # back hand first so the body occludes it (depth)
    bx, by = spec.get("hand_b", (0.0, 0.0))
    draw_hand(rgb, emit, solid, XX, YY,
              CX - HAND_CX + bx, BASE_Y + hover + HAND_CY + by,
              -1, glow, hw=HAND_HW * 0.86, shift=-0.16, rim=0.55)

    draw_body(rgb, emit, solid, lx, ly, glow)

    # dark neck joint keeps the head visually separate from the chassis
    neck = (np.abs(lx - 0.9) < 3.0) & (ly > -21.8) & (ly < -18.2)
    paint(rgb, neck, "deep")
    paint(rgb, neck & (lx < -0.2), "gray_dark")
    solid |= neck

    draw_head(rgb, emit, solid, lx, ly, glow)

    # front hand on top
    fx_off, fy_off = spec.get("hand_f", (0.0, 0.0))
    hand_x = CX + HAND_CX + fx_off
    hand_y = BASE_Y + hover + HAND_CY + fy_off
    draw_hand(rgb, emit, solid, XX, YY, hand_x, hand_y,
              1, glow, hw=HAND_HW, shift=0.02, rim=1.0)

    # ---- hover jet -------------------------------------------------------
    blob(emit, XX, YY, CX, BASE_Y + hover + 2.8, 6.2, 1.15 * glow)
    blob(emit, XX, YY, CX, BASE_Y + hover + 1.4, 3.2, 0.55 * glow)

    # ---- 1px outline -----------------------------------------------------
    outline = dilate(solid) & ~solid
    paint(rgb, outline, "outline")
    alpha[outline] = 1.0
    alpha[solid] = 1.0

    # ---- light-only fx: crescent, chest laser flare, back missile flare --
    arc = float(spec.get("arc", 0.0))
    if arc > 0.0:
        draw_attack_fx(rgb, emit, fx, XX, YY, hand_x, hand_y, arc)
    chest = float(spec.get("chest_flash", 0.0))
    if chest > 0.0:
        draw_skill_flash(rgb, emit, fx, XX, YY,
                         CX + 4.5, BASE_Y + hover - 13.0, chest)
    back = float(spec.get("back_flash", 0.0))
    if back > 0.0:
        draw_skill_flash(rgb, emit, fx, XX, YY,
                         CX - 6.0, BASE_Y + hover - 19.0, back)
    alpha[fx] = 1.0

    # ---- bloom -----------------------------------------------------------
    gi = np.clip(blur(emit) * 2.3, 0.0, 1.7)
    outside = alpha <= 0.0
    tier = np.zeros_like(gi)
    tier = np.where(gi > 0.12, 1, tier)
    tier = np.where(gi > 0.34, 2, tier)
    tier = np.where(gi > 0.62, 3, tier)
    tier = np.where(gi > 0.95, 4, tier)
    tier = np.where(gi > 1.30, 5, tier)

    cols = ["blue_deep", "blue_dark", "blue_mid", "blue_light", "cyan", "cyan_hot"]
    for t, name in enumerate(cols, start=1):
        paint(rgb, outside & (tier == t), name)

    a_float = np.clip((gi - 0.10) / 0.80, 0.0, 0.92)
    thr = BAYER[np.arange(FH)[:, None] % 4, np.arange(FW)[None, :] % 4]
    steps = np.floor(a_float * 4.0 + thr)
    glow_alpha = np.clip(steps / 4.0, 0.0, 1.0) * 232.0
    glow_alpha = np.where(outside, glow_alpha, 0.0)
    alpha = np.maximum(alpha * 255.0, glow_alpha)

    # ---- cyan spill on the chassis, then palette snap --------------------
    spill = np.clip(blur(emit, passes=1) * 0.55, 0.0, 0.75)
    spill_mask = solid & (spill > 0.10)
    cyan = np.array(PALETTE["cyan"], np.float32)
    rgb[spill_mask] = (rgb[spill_mask] * (1.0 - spill[spill_mask, None])
                       + cyan * spill[spill_mask, None])

    rgb = snap(rgb, alpha)
    out = np.dstack([rgb, alpha[:, :, None]]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")

# ----------------------------------------------------------------------------
# Clips
# ----------------------------------------------------------------------------


def clip_idle():
    hover = [0.0, -1.0, 0.0, 1.0]
    hands = [0.0, 1.0, 0.0, -1.0]
    glow = [1.00, 0.86, 1.00, 1.12]
    return [dict(hover=hover[i], tilt=1.0,
                 hand_f=(0.0, hands[i]), hand_b=(0.0, hands[i]),
                 glow=glow[i]) for i in range(4)]


def clip_run():
    out = []
    hover = [0.0, -1.0, 0.0, 0.0, -1.0, 0.0]
    tilt = [9.0, 11.0, 8.0, 9.0, 11.0, 8.0]
    glow = [1.05, 1.0, 0.92, 1.05, 1.0, 0.92]
    for i in range(6):
        a = 2.0 * math.pi * i / 6.0
        fx = 2.4 * math.cos(a)
        fy = -2.0 * math.sin(a)
        out.append(dict(hover=hover[i], tilt=tilt[i],
                        hand_f=(fx, fy), hand_b=(-fx, -fy),
                        squash_y=1.0, glow=glow[i]))
    return out


def clip_jump():
    return [
        # takeoff: squash, lean into it, hands thrown down/back
        dict(hover=-0.5, tilt=12.0, squash_y=0.84, squash_x=1.08,
             hand_f=(3.0, 4.0), hand_b=(-3.0, 4.0), glow=1.45),
        # rising: stretched, hands trailing
        dict(hover=0.0, tilt=6.0, squash_y=1.12, squash_x=0.93,
             hand_f=(1.0, 5.0), hand_b=(-1.0, 5.0), glow=1.10),
        # apex: neutral, hands tucked up
        dict(hover=0.0, tilt=2.0, squash_y=1.0, squash_x=1.0,
             hand_f=(1.2, -3.0), hand_b=(-1.2, -3.0), glow=0.90),
    ]


def clip_fall():
    return [
        # falling: slight stretch, hands up, leaning back
        dict(hover=0.0, tilt=-3.0, squash_y=1.06, squash_x=0.98,
             hand_f=(1.0, -5.0), hand_b=(-1.0, -5.0), glow=0.80),
        # landing: hard squash, hands out
        dict(hover=-0.5, tilt=0.0, squash_y=0.80, squash_x=1.12,
             hand_f=(2.0, 4.5), hand_b=(-2.0, 4.5), glow=1.30),
    ]


def clip_attack():
    return [
        # wind-up: lean back, front hand cocked at the chest
        dict(hover=0.0, tilt=-5.0, squash_y=1.0, squash_x=1.0,
             hand_f=(-5.5, -1.0), hand_b=(-2.0, 2.0), glow=1.2, arc=0.0),
        # strike: lunge, hand thrust, cyan crescent
        dict(hover=-0.5, tilt=9.0, squash_y=1.0, squash_x=1.0,
             hand_f=(5.0, -1.0), hand_b=(-4.0, 3.0), glow=1.7, arc=1.0),
        # recover: arm drifts back, arc fades
        dict(hover=0.0, tilt=4.0, squash_y=1.0, squash_x=1.0,
             hand_f=(2.5, 0.0), hand_b=(-2.0, 1.0), glow=1.1, arc=0.45),
    ]


def clip_hurt():
    return [
        dict(hover=-0.5, tilt=-8.0, squash_y=0.96, squash_x=1.03,
             hand_f=(-2.0, -4.0), hand_b=(2.0, -4.0), glow=0.6),
    ]


def clip_shotgun():
    return [
        # charge: brace, reactor spools up
        dict(hover=0.0, tilt=-2.0, squash_y=0.97, squash_x=1.01,
             hand_f=(-2.0, -1.0), hand_b=(-1.0, 1.0), glow=1.5, chest_flash=0.5),
        # fire: lean into the beam, reactor flare
        dict(hover=-0.5, tilt=5.0, squash_y=1.0, squash_x=1.0,
             hand_f=(-4.0, 1.0), hand_b=(-3.0, 1.0), glow=1.9, chest_flash=1.0),
        # recover
        dict(hover=0.0, tilt=2.0, squash_y=1.0, squash_x=1.0,
             hand_f=(-1.5, 0.0), hand_b=(-0.5, 0.0), glow=1.2, chest_flash=0.25),
    ]


def clip_missile():
    return [
        # hatch pops
        dict(hover=0.0, tilt=2.0, squash_y=1.02, squash_x=0.99,
             hand_f=(-1.0, 0.0), hand_b=(-2.0, 0.0), glow=1.3, back_flash=0.35),
        # launch: back flare, body kicks forward
        dict(hover=-0.5, tilt=5.0, squash_y=1.02, squash_x=0.99,
             hand_f=(-2.0, 1.0), hand_b=(-4.0, 2.0), glow=1.8, back_flash=1.0),
        # recover
        dict(hover=0.0, tilt=2.0, squash_y=1.0, squash_x=1.0,
             hand_f=(-1.0, 0.0), hand_b=(-2.0, 0.0), glow=1.1, back_flash=0.2),
    ]


CLIPS = [
    ("idle", 7, True, clip_idle()),
    ("run", 11, True, clip_run()),
    ("jump", 9, False, clip_jump()),
    ("fall", 8, True, clip_fall()[:1]),
    ("land", 8, False, clip_fall()[1:]),
    ("attack", 14, False, clip_attack()),
    ("hurt", 10, False, clip_hurt()),
    ("shotgun", 14, False, clip_shotgun()),
    ("missile", 14, False, clip_missile()),
]

# ----------------------------------------------------------------------------
# Output helpers
# ----------------------------------------------------------------------------


def checkerboard(w, h, cell=8):
    img = Image.new("RGB", (w, h), (32, 38, 50))
    d = ImageDraw.Draw(img)
    for y in range(0, h, cell):
        for x in range(0, w, cell):
            if (x // cell + y // cell) % 2 == 0:
                d.rectangle([x, y, x + cell - 1, y + cell - 1],
                            fill=(44, 52, 66))
    return img


def font(size):
    for path in ("/System/Library/Fonts/Supplemental/Menlo.ttc",
                 "/System/Library/Fonts/Menlo.ttc",
                 "/System/Library/Fonts/Helvetica.ttc"):
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                pass
    return ImageFont.load_default()


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    outdir = os.path.join(here, "assets", "character", "robot")
    os.makedirs(outdir, exist_ok=True)

    frames = []
    for name, fps, loop, specs in CLIPS:
        for spec in specs:
            frames.append(render(spec))

    sheet = Image.new("RGBA", (FW * len(frames), FH), (0, 0, 0, 0))
    # straight pixel copy: paste() with an alpha mask would composite the
    # partial-alpha bloom against black and corrupt the stored colours
    strip = np.concatenate([np.array(f, dtype=np.uint8) for f in frames], axis=1)
    sheet = Image.fromarray(strip, "RGBA")
    sheet_path = os.path.join(outdir, "robot-sheet.png")
    sheet.save(sheet_path)

    # ---- json ------------------------------------------------------------
    idx = 0
    animations = {}
    for name, fps, loop, specs in CLIPS:
        ids = list(range(idx, idx + len(specs)))
        idx += len(specs)
        animations[name] = {"frames": ids, "fps": fps, "loop": loop}

    data = {
        "name": "SR-7 scout robot",
        "image": "robot-sheet.png",
        "frameWidth": FW,
        "frameHeight": FH,
        "frameCount": len(frames),
        "facing": "right",
        "pivot": {"x": int(CX), "y": int(BASE_Y)},
        "pivotUnit": "pixels, top-left origin",
        "animations": animations,
        "frames": [],  # filled below from the clip table
        "palette": {k: "#%02x%02x%02x" % v for k, v in PALETTE.items()},
        "hitboxHint": {"x": -8, "y": -39, "w": 16, "h": 39,
                       "unit": "pixels relative to pivot; tune in engine"},
        "notes": [
            "Alpha is straight (not premultiplied): 1-bit on the character, "
            "dithered alpha only in the glow bloom.",
            "Sprite faces RIGHT. Flip horizontally for movement to the left.",
            "All frames share pivot (32, 59), the underside of the chassis.",
            "Hover bob is baked into idle/run; vertical travel comes from "
            "game physics, not the jump sheet.",
            "Import with nearest-neighbour filtering and mipmaps off.",
        ],
        "provenance": {
            "kind": "procedural / generated in-house",
            "tool": "scripts/build_robot_sheet.py",
            "licence": "project-owned",
        },
    }
    # frames list built cleanly from the clip table
    entries = []
    i = 0
    for name, fps, loop, specs in CLIPS:
        for _ in specs:
            entries.append({"index": i, "x": i * FW, "y": 0,
                            "w": FW, "h": FH,
                            "durationMs": round(1000 / fps)})
            i += 1
    data["frames"] = entries

    with open(os.path.join(outdir, "robot-sheet.json"), "w") as f:
        json.dump(data, f, indent=2)

    # ---- integration harness --------------------------------------------
    # single-file demo: metadata is inlined so it runs from file:// too
    tpl_path = os.path.join(here, "scripts", "preview.template.html")
    if os.path.exists(tpl_path):
        payload = {
            "image": "robot-sheet.png",
            "frameWidth": FW,
            "frameHeight": FH,
            "pivot": data["pivot"],
            "hitboxHint": data["hitboxHint"],
            "animations": animations,
            "frames": entries,
        }
        with open(tpl_path) as f:
            html = f.read()
        html = html.replace("__SHEET_DATA__", json.dumps(payload))
        with open(os.path.join(here, "preview.html"), "w") as f:
            f.write(html)

    # ---- 4x labelled contact sheet --------------------------------------
    scale = 4
    pad, label_h = 16, 34
    cw, ch = FW * scale, FH * scale
    n = len(frames)
    W = pad * 2 + cw * n
    H = pad * 2 + label_h + ch
    sheet_px = checkerboard(W, H, cell=16)
    d = ImageDraw.Draw(sheet_px)
    f_big, f_small = font(18), font(15)

    for i, im in enumerate(frames):
        big = im.resize((cw, ch), Image.NEAREST)
        x = pad + i * cw
        sheet_px.paste(big, (x, pad), big)
        d.rectangle([x, pad, x + cw - 1, pad + ch - 1], outline=(70, 80, 98))
        d.text((x + 8, pad + 8), str(i), font=f_small, fill=(150, 200, 240))

    x = pad
    for name, fps, loop, specs in CLIPS:
        w = cw * len(specs)
        d.rectangle([x, H - pad - label_h + 6, x + w - 1, H - pad - 4],
                    fill=(30, 37, 48))
        d.text((x + 10, H - pad - label_h + 12),
               f"{name.upper()}   {len(specs)}f   {fps}fps   "
               f"{'loop' if loop else 'once'}",
               font=f_big, fill=(190, 225, 255))
        x += w

    sheet_px.convert("RGB").save(os.path.join(outdir, "robot-preview@4x.png"))

    # ---- readability on three backgrounds --------------------------------
    bgs = [(9, 12, 18), (38, 46, 62), (138, 149, 168)]
    names = ["dark #090c12", "mid #262e3e", "light #8a95a8"]
    pw = cw + 32
    read = Image.new("RGB", (pw * 3, ch + 86), (0, 0, 0))
    dr = ImageDraw.Draw(read)
    f_h = font(16)
    hero = frames[0].resize((cw, ch), Image.NEAREST)
    for i, bg in enumerate(bgs):
        dr.rectangle([i * pw, 0, (i + 1) * pw - 1, ch + 85], fill=bg)
        read.paste(hero, (i * pw + 16, 26), hero)
        dr.text((i * pw + 16, 8), names[i], font=f_h,
                fill=(240, 236, 220) if i < 2 else (20, 24, 30))
    read.save(os.path.join(outdir, "robot-readability.png"))

    # ---- animated preview ------------------------------------------------
    gif_frames, durations = [], []
    for name, fps, loop, specs in CLIPS:
        for spec in specs:
            im = render(spec)
            big = im.resize((cw, ch), Image.NEAREST)
            bg = Image.new("RGB", (cw, ch), (13, 17, 26))
            bg.paste(big, (0, 0), big)
            gif_frames.append(bg)
            durations.append(int(1000 / fps))
        for _ in range(3):
            gif_frames.append(gif_frames[-1])
            durations.append(240)
    gif_frames[0].save(os.path.join(outdir, "robot-anim-preview.gif"),
                       save_all=True, append_images=gif_frames[1:],
                       duration=durations, loop=0, optimize=False)

    print(f"wrote {len(frames)} frames -> {sheet_path} "
          f"({sheet.width}x{sheet.height})")


if __name__ == "__main__":
    main()
