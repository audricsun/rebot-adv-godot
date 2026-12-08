#!/usr/bin/env python3
"""
Build the "Firearm Mutant" enemy sprite set.

A hooded, black-suited mutant carrying a blue-liquid laser rifle. Same
technical frame as the SR-7 robot: 64x64 frames, faces RIGHT, pivot at the
ground between the boots, 14-colour palette, 1px dark outline, straight alpha.

Unlike the robot the mutant is a Walker: boots plant on the ground, the coat
and hood carry the secondary motion, and the rifle is drawn as a rigid group
that pitches around the front shoulder so `aim` / `fire` keep the muzzle in a
predictable place.

Outputs (assets/character/firearm_mutant/)
  mutant-sheet.png            64x64 x 19 frames, one row
  mutant-sheet.json           frame rects, pivot, clips, muzzle hint, hitbox
  mutant-preview@4x.png       labelled 4x contact sheet
  mutant-readability.png      idle over dark / mid / light backgrounds
  mutant-anim-preview.gif     4x animated preview
  alert-marker.png            16x24 x 3 frames (! pop)
  alert-marker.json
  acid-glob.png               12x12 x 3 frames (projectile)
  acid-glob.json
  acid-droplet.png            7x7 particle sprite
  mutant-lineup.png           mutant vs robot at 4x (if the robot sheet exists)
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
BASE_Y = 59.0
CX = 32.0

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

LIGHT = np.array([-0.50, -0.72, 0.48], np.float32)
LIGHT /= np.linalg.norm(LIGHT)

BINS = np.array([-0.18, 0.02, 0.26, 0.50, 0.72, 0.90], np.float32)
CLOTH_RAMP = ["deep", "deep", "deep", "gray_dark",
              "gray_dark", "gray_mid", "gray_mid"]
METAL_RAMP = ["outline", "deep", "gray_dark", "gray_dark",
              "gray_mid", "gray_light", "gray_light"]

BAYER = np.array([[0, 8, 2, 10],
                  [12, 4, 14, 6],
                  [3, 11, 1, 9],
                  [15, 7, 13, 5]], np.float32) / 16.0

YY, XX = np.mgrid[0:FH, 0:FW].astype(np.float32)
XX += 0.5
YY += 0.5

# ----------------------------------------------------------------------------
# Helpers
# ----------------------------------------------------------------------------


def paint(rgb: np.ndarray, mask: np.ndarray, name: str) -> None:
    if mask.any():
        rgb[mask] = PALETTE[name]


def snap(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    flat = rgb.reshape(-1, 3)
    d = ((flat[:, None, :] - PAL_RGB[None, :, :]) ** 2).sum(-1)
    idx = d.argmin(1)
    out = PAL_RGB[idx].reshape(rgb.shape)
    out[alpha <= 0] = 0.0
    return out


def rrect(x, y, cx, cy, hw, hh, r):
    qx = np.abs(x - cx) - (hw - r)
    qy = np.abs(y - cy) - (hh - r)
    ax = np.maximum(qx, 0.0)
    ay = np.maximum(qy, 0.0)
    return np.sqrt(ax * ax + ay * ay) + np.minimum(np.maximum(qx, qy), 0.0) - r


def capsule(x, y, ax, ay, bx, by, r):
    px, py = x - ax, y - ay
    bx_, by_ = bx - ax, by - ay
    h = np.clip((px * bx_ + py * by_) / (bx_ * bx_ + by_ * by_ + 1e-6), 0.0, 1.0)
    dx, dy = px - bx_ * h, py - by_ * h
    return np.sqrt(dx * dx + dy * dy) - r


def ellipse(x, y, cx, cy, rx, ry):
    nx = (x - cx) / rx
    ny = (y - cy) / ry
    return (np.sqrt(nx * nx + ny * ny) - 1.0) * min(rx, ry)


def sdf_light(sdf: np.ndarray, pitch: float = 0.0) -> tuple[np.ndarray, ...]:
    """Lambert term, world-space normal in x/y, and distance-to-edge."""
    gy, gx = np.gradient(sdf)
    ln = np.sqrt(gx * gx + gy * gy)
    safe = ln > 1e-5
    nx = np.where(safe, gx / np.maximum(ln, 1e-5), 0.0)
    ny = np.where(safe, gy / np.maximum(ln, 1e-5), 0.0)
    nz = np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.0, 1.0))
    c, s = math.cos(pitch), math.sin(pitch)
    wx = c * nx - s * ny
    wy = s * nx + c * ny
    lam = wx * LIGHT[0] + wy * LIGHT[1] + nz * LIGHT[2]
    return lam, wx, wy, np.clip(-sdf, 0.0, None)


def paint_ramp(rgb, mask, sdf, ramp, pitch=0.0, rim=1.0):
    lam, wx, wy, edge = sdf_light(sdf, pitch)
    idx = np.digitize(lam, BINS)
    for i, name in enumerate(ramp):
        paint(rgb, mask & (idx == i), name)
    if rim > 0.0:
        prox = np.clip(1.0 - edge / 2.4, 0.0, 1.0)
        side = np.clip(wx * 0.62 + wy * 0.78, 0.0, 1.0) ** 1.35
        r = prox * side * rim
        paint(rgb, mask & (r > 0.34), "blue_dark")
        paint(rgb, mask & (r > 0.66), "blue_mid")
        paint(rgb, mask & (r > 0.94), "blue_light")


def paint_cloth(rgb, mask, sdf, pitch=0.0, rim=0.8):
    paint_ramp(rgb, mask, sdf, CLOTH_RAMP, pitch, rim)


def paint_metal(rgb, mask, sdf, pitch=0.0, rim=0.45):
    paint_ramp(rgb, mask, sdf, METAL_RAMP, pitch, rim)


def blob(emit, x, y, cx, cy, r, power):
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


def rot_into(gx, gy, px, py, pitch):
    """World design coords -> gun-local coords around (px, py)."""
    dx, dy = gx - px, gy - py
    c, s = math.cos(pitch), math.sin(pitch)
    return c * dx + s * dy, -s * dx + c * dy


def rot_out(lx, ly, px, py, pitch):
    """Gun-local coords -> world design coords."""
    c, s = math.cos(pitch), math.sin(pitch)
    return px + c * lx - s * ly, py + s * lx + c * ly

# ----------------------------------------------------------------------------
# Geometry constants (local design space: y = 0 at the ground)
# ----------------------------------------------------------------------------

HIP_Y = -16.5
SHOULDER_F = (5.2, -36.8)
SHOULDER_B = (-5.4, -36.8)
MUZZLE_L = (20.8, -0.4)
GRIP_L = (2.2, 2.6)
FORE_GRIP_L = (13.2, 1.7)
TANK_CX, TANK_CY = -8.9, -30.6

# ----------------------------------------------------------------------------
# Frame renderer
# ----------------------------------------------------------------------------


def render(spec: dict) -> Image.Image:
    ub = float(spec.get("ub", 0.0))          # upper-body vertical offset
    ux = float(spec.get("ux", 0.0))          # upper-body horizontal offset
    pitch = float(spec.get("pitch", 0.10))
    recoil = float(spec.get("recoil", 0.0))
    flash = float(spec.get("flash", 0.0))
    eye = float(spec.get("eye", 1.0))
    tank = float(spec.get("tank", 1.0))
    tail = float(spec.get("tail", 0.0))
    step = spec.get("step")                  # None -> idle stance

    rgb = np.zeros((FH, FW, 3), np.float32)
    alpha = np.zeros((FH, FW), np.float32)
    emit = np.zeros((FH, FW), np.float32)
    solid = np.zeros((FH, FW), bool)

    # ---- legs ------------------------------------------------------------
    if step is None:
        feet = [(-4.6, -2.2, 0.0), (3.6, -2.2, 0.0)]
    else:
        a = 2.0 * math.pi * float(step)
        f1 = 5.5 * math.cos(a)
        f2 = 5.5 * math.cos(a + math.pi)
        l1 = max(0.0, math.sin(a)) * 3.1
        l2 = max(0.0, math.sin(a + math.pi)) * 3.1
        feet = [(-0.6 + f2, -2.2 - l2, 1.0), (1.6 + f1, -2.2 - l1, 1.0)]

    # back leg
    _leg(rgb, solid, feet[0], HIP_Y, back=True)
    # coat tail behind the body: three tapered panels + a front hem
    tail_s = tail
    c1 = capsule(XX, YY, -3.2 + ux, -23.4 + ub,
                 -6.6 + ux, -17.2 + ub, 3.0)
    c2 = capsule(XX, YY, -6.6 + ux, -17.2 + ub,
                 -8.8 - tail_s, -12.8 + ub, 2.6)
    c3 = capsule(XX, YY, -0.8 + ux, -22.8 + ub,
                 -3.8 + ux, -18.2 + ub, 2.7)
    c4 = capsule(XX, YY, -3.8 + ux, -18.2 + ub,
                 -5.5 - tail_s * 1.2, -13.8 + ub, 2.35)
    c5 = capsule(XX, YY, 2.4 + ux, -21.6 + ub,
                 4.8 + ux, -16.4 + ub, 2.25)
    coat_sdf = np.minimum.reduce([c1, c2, c3, c4, c5])
    cm = coat_sdf <= 0.0
    # tattered hem notches
    for nx in (-9.2, -7.1, -5.3):
        cm &= ~((np.abs(XX - CX - nx) < 0.5) & (YY > BASE_Y - 15.2 + ub))
    paint_cloth(rgb, cm, coat_sdf, rim=0.40)
    paint(rgb, cm & (YY > BASE_Y - 14.6 + ub), "outline")
    # long seam down the back panel
    paint(rgb, cm & (np.abs(XX - CX - ux + 6.4) < 0.45)
          & (YY > BASE_Y - 22.0 + ub) & (YY < BASE_Y - 15.0 + ub), "deep")
    solid |= cm

    # ---- back canister + hose (slim, pokes out behind the coat) ----------
    t_sdf = capsule(XX, YY, CX + TANK_CX, BASE_Y + TANK_CY - 2.0 + ub,
                    CX + TANK_CX, BASE_Y + TANK_CY + 3.2 + ub, 2.35)
    tm = t_sdf <= 0.0
    paint_metal(rgb, tm, t_sdf, rim=0.35)
    # narrow glass window, liquid lower half
    glass = (np.abs(XX - CX - TANK_CX) < 1.45) & \
            (YY > BASE_Y + TANK_CY - 1.4 + ub) & \
            (YY < BASE_Y + TANK_CY + 2.4 + ub)
    glass &= tm
    paint(rgb, glass, "blue_deep")
    liquid = glass & (YY > BASE_Y + TANK_CY + 0.2 + ub)
    paint(rgb, liquid, "blue_mid")
    paint(rgb, liquid & (YY > BASE_Y + TANK_CY + 1.4 + ub), "blue_light")
    paint(rgb, liquid & (np.abs(XX - CX - TANK_CX + 0.8) < 0.5), "cyan")
    paint(rgb, glass & (np.abs(XX - CX - TANK_CX + 1.0) < 0.4)
          & (YY < BASE_Y + TANK_CY + 0.2 + ub), "gray_dark")
    emit[liquid] = np.maximum(emit[liquid], 0.58 * tank)
    # cap + band
    paint(rgb, tm & (YY < BASE_Y + TANK_CY - 1.7 + ub), "gray_mid")
    paint(rgb, tm & (np.abs(YY - BASE_Y - TANK_CY - 0.1 - ub) < 0.55),
          "outline")
    solid |= tm

    hose = capsule(XX, YY, CX + TANK_CX + 1.8, BASE_Y + TANK_CY - 0.6 + ub,
                   CX - 6.4, BASE_Y - 34.4 + ub, 0.75)
    hose2 = capsule(XX, YY, CX - 6.4, BASE_Y - 34.4 + ub,
                    CX - 2.2, BASE_Y - 35.4 + ub, 0.75)
    hm = (hose <= 0.0) | (hose2 <= 0.0)
    paint(rgb, hm, "gray_dark")
    paint(rgb, hm & (hose < -0.25) & (hose2 < -0.25), "deep")
    solid |= hm

    # ---- back arm (world space, reaches the grip) ------------------------
    gwx, gwy = rot_out(GRIP_L[0], GRIP_L[1],
                       SHOULDER_F[0], SHOULDER_F[1] + ub, pitch)
    arm_b = capsule(XX, YY, CX + SHOULDER_B[0], BASE_Y + SHOULDER_B[1] + ub,
                    CX + gwx, BASE_Y + gwy, 2.35)
    abm = arm_b <= 0.0
    paint_cloth(rgb, abm, arm_b, rim=0.3)
    # back glove
    glove_b = rrect(XX, YY, CX + gwx, BASE_Y + gwy, 2.2, 2.2, 1.0)
    gbm = glove_b <= 0.0
    paint_metal(rgb, gbm, glove_b, rim=0.25)
    solid |= abm | gbm

    # ---- torso -----------------------------------------------------------
    torso_sdf = rrect(XX, YY, CX + 0.4 + ux, BASE_Y - 30.3 + ub, 8.0, 11.4, 3.8)
    pelvis_sdf = rrect(XX, YY, CX + ux, BASE_Y - 18.6 + ub * 0.25, 6.6, 3.4, 2.4)
    body_sdf = np.minimum(torso_sdf, pelvis_sdf)
    bm = body_sdf <= 0.0
    paint_cloth(rgb, bm, body_sdf)
    solid |= bm

    # belt
    belt = bm & (np.abs(YY - (BASE_Y - 22.2 + ub)) < 1.25) & \
        (np.abs(XX - CX - ux) < 7.0)
    paint(rgb, belt, "outline")
    buckle = belt & (np.abs(XX - CX - ux - 4.0) < 1.5) & \
        (np.abs(YY - (BASE_Y - 22.2 + ub)) < 1.1)
    paint(rgb, buckle, "gray_mid")
    paint(rgb, buckle & (np.abs(YY - (BASE_Y - 22.2 + ub)) < 0.4), "gray_light")

    # coat front seam + chest strap
    seam = bm & (np.abs(XX - CX - ux - 3.6) < 0.55) & \
        (YY < BASE_Y - 22.0 + ub) & (YY > BASE_Y - 38.0 + ub)
    paint(rgb, seam, "outline")
    strap = capsule(XX, YY, CX - 4.0 + ux, BASE_Y - 35.6 + ub,
                    CX + 2.2 + ux, BASE_Y - 24.2 + ub, 1.15)
    sm = (strap <= 0.0) & bm
    paint(rgb, sm, "gray_dark")
    paint(rgb, sm & (np.abs(strap) < 0.45), "gray_mid")

    # chest charge indicator (the only friendly-looking light on the suit)
    chip = (np.abs(XX - CX - ux - 5.2) < 1.0) & \
        (np.abs(YY - (BASE_Y - 32.0 + ub)) < 2.2)
    chip &= bm
    paint(rgb, chip, "blue_deep")
    paint(rgb, chip & (np.abs(YY - (BASE_Y - 32.0 + ub)) < 0.9), "cyan")
    emit[chip & (np.abs(YY - (BASE_Y - 32.0 + ub)) < 0.9)] = np.maximum(
        emit[chip & (np.abs(YY - (BASE_Y - 32.0 + ub)) < 0.9)], 0.55 * eye)

    # front leg (over the coat hem)
    _leg(rgb, solid, feet[1], HIP_Y, back=False)

    # shoulder pads
    for pad_x, pad_y, pad_rim in ((SHOULDER_B[0], SHOULDER_B[1], 0.35),
                                  (SHOULDER_F[0], SHOULDER_F[1], 0.75)):
        ps = rrect(XX, YY, CX + pad_x + ux, BASE_Y + pad_y + 0.6 + ub,
                   4.4, 3.4, 2.4)
        pm = ps <= 0.0
        paint_cloth(rgb, pm, ps, rim=pad_rim)
        solid |= pm

    # ---- head / hood -----------------------------------------------------
    # A low, broad cowl — no horn. The peak is a soft fold at the back and
    # the drape merges into the shoulders, so the silhouette stays "hooded
    # figure", not "helmet".
    hood_e = ellipse(XX, YY, CX + 1.0 + ux, BASE_Y - 43.4 + ub, 8.7, 8.5)
    peak = capsule(XX, YY, CX + 0.4 + ux, BASE_Y - 46.8 + ub,
                   CX - 5.4 + ux, BASE_Y - 50.0 + ub, 2.5)
    drape = capsule(XX, YY, CX - 4.8 + ux, BASE_Y - 45.2 + ub,
                    CX - 8.0 + ux, BASE_Y - 37.4 + ub, 3.1)
    hood_sdf = np.minimum(np.minimum(hood_e, peak), drape)
    hm = hood_sdf <= 0.0
    paint_cloth(rgb, hm, hood_sdf, rim=0.65)
    solid |= hm

    # angled cowl seam instead of a flat cap brim
    seam_y = BASE_Y - 45.2 + ub + 0.09 * (XX - CX - ux)
    fold = hm & (np.abs(YY - seam_y) < 0.6) & \
        (XX > CX - 5.0 + ux) & (XX < CX + 9.0 + ux)
    paint(rgb, fold, "outline")
    fold_hi = hm & (np.abs(YY - (seam_y - 1.0)) < 0.45) & \
        (XX > CX - 4.0 + ux) & (XX < CX + 8.0 + ux)
    paint(rgb, fold_hi, "gray_dark")

    # face void: a narrow slot under the brim, only the eye slits emit
    face = ellipse(XX, YY, CX + 4.6 + ux, BASE_Y - 41.4 + ub, 3.9, 4.2)
    fm = (face <= 0.0) & hm
    paint(rgb, fm, "outline")
    jaw = fm & (YY > BASE_Y - 40.2 + ub)
    paint(rgb, jaw, "blue_deep")
    paint(rgb, jaw & (YY > BASE_Y - 39.2 + ub), "deep")
    brow = fm & (YY < BASE_Y - 44.0 + ub)
    paint(rgb, brow, "deep")

    # fabric mask over the lower face (no readable mouth)
    mask = fm & (YY > BASE_Y - 40.4 + ub) & \
        (np.abs(XX - CX - ux - 4.8) < 3.3)
    paint(rgb, mask, "deep")
    paint(rgb, mask & (np.abs(YY - (BASE_Y - 40.0 + ub)) < 0.5), "gray_dark")

    # narrow eyes, asymmetric so the face still reads at 1x
    eye_l = (np.abs(XX - CX - ux - 3.5) < 0.65) & \
        (np.abs(YY - (BASE_Y - 43.1 + ub)) < 0.8) & fm
    eye_r = (np.abs(XX - CX - ux - 6.3) < 0.8) & \
        (np.abs(YY - (BASE_Y - 43.1 + ub)) < 0.8) & fm
    eyes = eye_l | eye_r
    paint(rgb, eye_l, "cyan")
    paint(rgb, eye_r, "cyan_hot")
    emit[eyes] = np.maximum(emit[eyes], 1.0 * eye)
    emit[eye_r] = np.maximum(emit[eye_r], 1.25 * eye)

    # hood brim catches the key light above the face
    brim = hm & (face > -1.2) & (face <= 0.0) & \
        (YY < BASE_Y - 43.6 + ub) & (XX > CX + 1.2 + ux)
    paint(rgb, brim, "gray_dark")
    paint(rgb, brim & (YY < BASE_Y - 45.8 + ub), "gray_mid")

    # neck wrap / cowl collar, hides the neck gap and shadows the jaw
    collar_sdf = capsule(XX, YY, CX - 5.6 + ux, BASE_Y - 38.4 + ub,
                         CX + 6.2 + ux, BASE_Y - 37.8 + ub, 2.15)
    cm2 = collar_sdf <= 0.0
    paint_cloth(rgb, cm2, collar_sdf, rim=0.45)
    paint(rgb, cm2 & (YY < BASE_Y - 39.2 + ub), "outline")
    solid |= cm2

    # ---- front arm + rifle ----------------------------------------------
    px, py = SHOULDER_F[0] + ux, SHOULDER_F[1] + ub
    gx, gy = rot_into(XX, YY, CX + px, BASE_Y + py, pitch)

    upper = capsule(gx, gy, 0.0, 0.0, 6.4, 2.4, 2.45)
    fore = capsule(gx, gy, 6.4, 2.4, FORE_GRIP_L[0], FORE_GRIP_L[1], 2.35)
    arm_f = np.minimum(upper, fore)
    afm = arm_f <= 0.0
    paint_cloth(rgb, afm, arm_f, pitch, rim=0.5)
    solid |= afm

    # rifle group, shifted back by recoil
    rx = gx - recoil
    ry = gy
    stock = rrect(rx, ry, -1.4, 1.0, 3.2, 1.9, 1.0)
    receiver = rrect(rx, ry, 7.0, 0.0, 6.7, 2.5, 1.1)
    barrel = rrect(rx, ry, 16.2, -0.5, 5.4, 1.15, 0.55)
    muzzle_ring = rrect(rx, ry, 20.2, -0.5, 1.15, 1.7, 0.55)
    rail = rrect(rx, ry, 7.4, -3.0, 4.2, 1.0, 0.45)
    grip = capsule(rx, ry, 3.2, 1.6, 4.4, 5.4, 1.2)
    gun_sdf = np.minimum.reduce([stock, receiver, barrel, muzzle_ring,
                                 rail, grip])
    gm = gun_sdf <= 0.0
    paint_metal(rgb, gm, gun_sdf, pitch, rim=0.35)
    solid |= gm

    # barrel energy line
    line = gm & (np.abs(ry + 0.7) < 0.6) & (rx > 11.0) & (rx < 19.8)
    paint(rgb, line, "cyan")
    paint(rgb, line & (rx > 16.0), "cyan_hot")
    emit[line] = np.maximum(emit[line], 0.85 * eye)

    # under-barrel liquid cell
    cell = rrect(rx, ry, 10.2, 3.0, 4.7, 2.1, 1.2)
    cm = cell <= 0.0
    paint(rgb, cm, "blue_deep")
    paint(rgb, cm & (ry > 2.4), "blue_mid")
    paint(rgb, cm & (ry > 3.4), "blue_light")
    paint(rgb, cm & (np.abs(ry - 3.4) < 0.5) & (rx > 7.0), "cyan")
    paint(rgb, cm & (np.abs(ry - 1.9) < 0.45), "gray_dark")
    emit[cm & (ry > 2.7)] = np.maximum(emit[cm & (ry > 2.7)], 1.05 * tank)
    solid |= cm

    # front glove on the foregrip
    glove_f = rrect(rx, ry, FORE_GRIP_L[0], FORE_GRIP_L[1], 2.25, 2.25, 1.0)
    gfm = glove_f <= 0.0
    paint_metal(rgb, gfm, glove_f, pitch, rim=0.2)
    solid |= gfm

    # rear glove on the pistol grip
    glove_r = rrect(rx, ry, GRIP_L[0], GRIP_L[1], 2.2, 2.2, 1.0)
    grm = glove_r <= 0.0
    paint_metal(rgb, grm, glove_r, pitch, rim=0.2)
    solid |= grm

    # ---- muzzle flash (emissive, outside the outline) --------------------
    mwx, mwy = rot_out(MUZZLE_L[0] - recoil, MUZZLE_L[1],
                       CX + px, BASE_Y + py, pitch)
    if flash > 0.0:
        blob(emit, XX, YY, mwx, mwy, 5.4 * flash + 1.2, 1.4 * flash)
        core = (XX - mwx) ** 2 + (YY - mwy) ** 2 <= (1.7 * flash) ** 2
        paint(rgb, core, "cyan_hot")
        alpha[core] = 1.0
        for ang, length in ((-0.35, 4.2), (0.0, 6.0), (0.35, 4.2)):
            tx = mwx + math.cos(ang) * length * flash
            ty = mwy + math.sin(ang) * length * flash
            ray = capsule(XX, YY, mwx, mwy, tx, ty, 0.55 * flash)
            rm = ray <= 0.0
            paint(rgb, rm, "cyan")
            alpha[rm] = 1.0
            emit[rm] = np.maximum(emit[rm], 1.1 * flash)

    # ---- 1px outline -----------------------------------------------------
    outline = dilate(solid) & ~solid & (alpha <= 0.0)
    paint(rgb, outline, "outline")
    alpha[outline] = 1.0
    alpha[solid] = 1.0

    # ---- bloom -----------------------------------------------------------
    gi = np.clip(blur(emit) * 2.2, 0.0, 1.7)
    outside = alpha <= 0.0
    tier = np.zeros_like(gi)
    tier = np.where(gi > 0.12, 1, tier)
    tier = np.where(gi > 0.34, 2, tier)
    tier = np.where(gi > 0.62, 3, tier)
    tier = np.where(gi > 0.95, 4, tier)
    tier = np.where(gi > 1.30, 5, tier)

    cols = ["blue_deep", "blue_dark", "blue_mid", "blue_light", "cyan",
            "cyan_hot"]
    for t, name in enumerate(cols, start=1):
        paint(rgb, outside & (tier == t), name)

    a_float = np.clip((gi - 0.10) / 0.80, 0.0, 0.92)
    thr = BAYER[np.arange(FH)[:, None] % 4, np.arange(FW)[None, :] % 4]
    steps = np.floor(a_float * 4.0 + thr)
    glow_alpha = np.clip(steps / 4.0, 0.0, 1.0) * 232.0
    glow_alpha = np.where(outside, glow_alpha, 0.0)
    alpha = np.maximum(alpha * 255.0, glow_alpha)

    # ---- cyan spill on the suit, then palette snap -----------------------
    # Keep this low: the suit is near-black, and too much spill turns into
    # dithered speckle instead of a glow.
    spill = np.clip(blur(emit, passes=1) * 0.26, 0.0, 0.40)
    spill_mask = solid & (spill > 0.20)
    cyan = np.array(PALETTE["cyan"], np.float32)
    rgb[spill_mask] = (rgb[spill_mask] * (1.0 - spill[spill_mask, None])
                       + cyan * spill[spill_mask, None])

    rgb = snap(rgb, alpha)
    out = np.dstack([rgb, alpha[:, :, None]]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def _leg(rgb, solid, foot, hip_y, back):
    fx, fy, _ = foot
    hip_x = -1.4 if back else 1.4
    knee_x = (hip_x + fx) * 0.5 + 1.9
    knee_y = (hip_y + fy) * 0.5
    thigh = capsule(XX, YY, CX + hip_x, BASE_Y + hip_y,
                    CX + knee_x, BASE_Y + knee_y, 2.7)
    shin = capsule(XX, YY, CX + knee_x, BASE_Y + knee_y,
                   CX + fx, BASE_Y + fy - 1.4, 2.45)
    boot = rrect(XX, YY, CX + fx, BASE_Y + fy, 3.2, 2.2, 1.6)
    toe = capsule(XX, YY, CX + fx, BASE_Y + fy,
                  CX + fx + 3.6, BASE_Y + fy + 0.2, 1.75)
    sdf = np.minimum.reduce([thigh, shin, boot, toe])
    m = sdf <= 0.0
    paint_cloth(rgb, m, sdf, rim=0.15 if back else 0.55)
    # sole
    sole = m & (YY >= BASE_Y - 0.6)
    paint(rgb, sole, "outline")
    paint(rgb, m & (YY < BASE_Y - 0.6) & (YY > BASE_Y - 1.8) & (fx > 0),
          "gray_dark")
    solid |= m

# ----------------------------------------------------------------------------
# Clips
# ----------------------------------------------------------------------------


def clip_idle():
    return [
        dict(ub=0.0, pitch=0.10, eye=1.00, tank=0.95, tail=0.0),
        dict(ub=-0.7, pitch=0.12, eye=0.86, tank=1.05, tail=0.4),
        dict(ub=0.0, pitch=0.10, eye=1.00, tank=0.95, tail=0.0),
        dict(ub=0.6, pitch=0.08, eye=1.12, tank=0.90, tail=-0.4),
    ]


def clip_walk():
    out = []
    for i in range(6):
        phase = i / 6.0
        a = 2.0 * math.pi * phase
        out.append(dict(
            ub=-0.9 * abs(math.sin(a)),
            pitch=0.10 + 0.025 * math.sin(a),
            eye=1.0,
            tank=1.0,
            tail=2.2 * math.sin(a + 0.6),
            step=phase,
        ))
    return out


def clip_spot():
    return [
        # sharp upright startle, gun yanked up, eyes wide
        dict(ub=-1.4, pitch=-0.10, eye=1.55, tank=1.1, tail=-1.2),
        # settle into the raised ready pose
        dict(ub=-0.4, pitch=-0.04, eye=1.30, tank=1.0, tail=-0.4),
    ]


def clip_aim():
    return [
        dict(ub=-0.2, ux=0.5, pitch=-0.01, eye=1.15, tank=1.05, tail=-0.6),
        dict(ub=0.2, ux=0.5, pitch=0.00, eye=1.25, tank=1.05, tail=-0.3),
    ]


def clip_fire():
    return [
        dict(ub=0.2, ux=-0.6, pitch=0.05, recoil=1.2, flash=0.55,
             eye=1.4, tank=1.2, tail=1.0),
        dict(ub=0.6, ux=-1.6, pitch=0.09, recoil=2.4, flash=1.0,
             eye=1.5, tank=1.3, tail=1.8),
        dict(ub=0.1, ux=-0.4, pitch=0.03, recoil=1.0, flash=0.25,
             eye=1.2, tank=1.0, tail=0.8),
    ]


def clip_hurt():
    return [
        dict(ub=1.0, ux=-2.2, pitch=0.18, recoil=0.6, eye=0.0,
             tank=0.5, tail=2.4),
        dict(ub=0.4, ux=-1.2, pitch=0.14, eye=0.35, tank=0.7, tail=1.2),
    ]


CLIPS = [
    ("idle", 6, True, clip_idle()),
    ("walk", 10, True, clip_walk()),
    ("spot", 12, False, clip_spot()),
    ("aim", 8, True, clip_aim()),
    ("fire", 14, False, clip_fire()),
    ("hurt", 10, False, clip_hurt()),
]

# ----------------------------------------------------------------------------
# Marker / projectile / droplet art
# ----------------------------------------------------------------------------


def render_alert_marker(step: int) -> Image.Image:
    w, h = 16, 24
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    xx += 0.5
    yy += 0.5
    rgb = np.zeros((h, w, 3), np.float32)
    alpha = np.zeros((h, w), np.float32)
    emit = np.zeros((h, w), np.float32)
    solid = np.zeros((h, w), bool)

    grow = [0.55, 1.0, 1.0][step]
    bar = rrect(xx, yy, 8.0, 8.0, 1.45 * grow, 4.4 * grow, 1.0)
    dot = rrect(xx, yy, 8.0, 15.4, 1.55 * grow, 1.55 * grow, 1.2)
    m = (bar <= 0.0) | (dot <= 0.0)
    if step == 2:
        # blink frame: one column of the bar drops out
        m &= ~((np.abs(xx - 8.4) < 0.55) & (yy > 2.0) & (yy < 6.2))
    paint(rgb, m, "white")
    paint(rgb, m & (xx < 7.5), "white_hot")
    paint(rgb, m & (yy > 12.0), "white_hot")
    rim = m & (xx > 8.4)
    paint(rgb, rim, "cyan")
    emit[m] = 1.6 if step != 2 else 0.9
    solid |= m

    outline = dilate(solid) & ~solid
    paint(rgb, outline, "outline")
    alpha[outline] = 1.0
    alpha[solid] = 1.0

    gi = np.clip(blur(emit) * 1.7, 0.0, 1.5)
    outside = alpha <= 0.0
    tier = np.zeros_like(gi)
    tier = np.where(gi > 0.18, 1, tier)
    tier = np.where(gi > 0.50, 2, tier)
    tier = np.where(gi > 0.95, 3, tier)
    cols = ["blue_dark", "blue_light", "cyan_hot"]
    for t, name in enumerate(cols, start=1):
        paint(rgb, outside & (tier == t), name)
    a_float = np.clip((gi - 0.14) / 0.75, 0.0, 0.88)
    thr = BAYER[(np.arange(h) % 4)[:, None], (np.arange(w) % 4)[None, :]]
    steps = np.floor(a_float * 4.0 + thr)
    alpha = np.maximum(alpha * 255.0,
                       np.where(outside, np.clip(steps / 4.0, 0.0, 1.0) * 220.0,
                                0.0))
    rgb = snap(rgb, alpha)
    return Image.fromarray(
        np.dstack([rgb, alpha[:, :, None]]).astype(np.uint8), "RGBA")


def render_acid_glob(step: int) -> Image.Image:
    w = h = 12
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    xx += 0.5
    yy += 0.5
    rgb = np.zeros((h, w, 3), np.float32)
    alpha = np.zeros((h, w), np.float32)
    emit = np.zeros((h, w), np.float32)
    solid = np.zeros((h, w), bool)

    cx, cy = 6.0, 6.0
    rx = [3.4, 4.0, 3.0][step]
    ry = [3.0, 4.0, 3.7][step]
    body = ellipse(xx, yy, cx, cy, rx, ry)
    m = body <= 0.0
    # a trailing tail for frame 2
    if step == 2:
        tail = capsule(xx, yy, cx - 2.0, cy + 1.0, cx - 5.2, cy + 3.2, 1.1)
        m |= tail <= 0.0
    paint(rgb, m, "blue_mid")
    paint(rgb, m & (body > -1.8), "blue_light")
    paint(rgb, m & (xx < cx - 0.5) & (yy < cy), "cyan")
    paint(rgb, m & (body > -0.9), "blue_deep")
    hi = m & ((xx - cx + 1.1) ** 2 + (yy - cy + 1.2) ** 2 < 1.4 ** 2)
    paint(rgb, hi, "cyan_hot")
    emit[m] = 1.1
    emit[hi] = 1.6
    solid |= m

    outline = dilate(solid) & ~solid
    paint(rgb, outline, "outline")
    alpha[outline] = 1.0
    alpha[solid] = 1.0

    gi = np.clip(blur(emit) * 2.0, 0.0, 1.5)
    outside = alpha <= 0.0
    tier = np.zeros_like(gi)
    tier = np.where(gi > 0.18, 1, tier)
    tier = np.where(gi > 0.50, 2, tier)
    tier = np.where(gi > 0.95, 3, tier)
    for t, name in enumerate(["blue_deep", "blue_mid", "cyan"], start=1):
        paint(rgb, outside & (tier == t), name)
    a_float = np.clip((gi - 0.14) / 0.75, 0.0, 0.85)
    thr = BAYER[(np.arange(h) % 4)[:, None], (np.arange(w) % 4)[None, :]]
    steps = np.floor(a_float * 4.0 + thr)
    alpha = np.maximum(alpha * 255.0,
                       np.where(outside, np.clip(steps / 4.0, 0.0, 1.0) * 210.0,
                                0.0))
    rgb = snap(rgb, alpha)
    return Image.fromarray(
        np.dstack([rgb, alpha[:, :, None]]).astype(np.uint8), "RGBA")


def render_droplet() -> Image.Image:
    w = h = 7
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    xx += 0.5
    yy += 0.5
    rgb = np.zeros((h, w, 3), np.float32)
    alpha = np.zeros((h, w), np.float32)
    m = ellipse(xx, yy, 3.5, 3.5, 2.7, 2.7) <= 0.0
    paint(rgb, m, "blue_mid")
    paint(rgb, m & (yy < 3.0), "blue_light")
    paint(rgb, m & (xx < 3.0), "cyan")
    paint(rgb, m & (yy > 4.6), "blue_deep")
    hi = m & ((xx - 2.4) ** 2 + (yy - 2.3) ** 2 < 1.0)
    paint(rgb, hi, "cyan_hot")
    outline = dilate(m) & ~m
    paint(rgb, outline, "outline")
    alpha[m] = 1.0
    alpha[outline] = 0.85
    rgb = snap(rgb, alpha * 255.0)
    return Image.fromarray(
        np.dstack([rgb, alpha[:, :, None] * 255.0]).astype(np.uint8), "RGBA")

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


def strip(frames):
    return Image.fromarray(
        np.concatenate([np.array(f, dtype=np.uint8) for f in frames], axis=1),
        "RGBA")


def write_frames_json(path, name, image, fw, fh, pivot, animations, frames,
                      notes, provenance, extra=None):
    data = {
        "name": name,
        "image": image,
        "frameWidth": fw,
        "frameHeight": fh,
        "frameCount": len(frames),
        "facing": "right",
        "pivot": pivot,
        "pivotUnit": "pixels, top-left origin",
        "animations": animations,
        "frames": frames,
        "palette": {k: "#%02x%02x%02x" % v for k, v in PALETTE.items()},
        "notes": notes,
        "provenance": provenance,
    }
    if extra:
        data.update(extra)
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
    return data


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    outdir = os.path.join(here, "assets", "character", "firearm_mutant")
    os.makedirs(outdir, exist_ok=True)

    # ---- character sheet -------------------------------------------------
    frames = []
    for name, fps, loop, specs in CLIPS:
        for spec in specs:
            frames.append(render(spec))

    sheet = strip(frames)
    sheet_path = os.path.join(outdir, "mutant-sheet.png")
    sheet.save(sheet_path)

    idx = 0
    animations = {}
    entries = []
    for name, fps, loop, specs in CLIPS:
        ids = list(range(idx, idx + len(specs)))
        animations[name] = {"frames": ids, "fps": fps, "loop": loop}
        for _ in specs:
            entries.append({"index": idx, "x": idx * FW, "y": 0,
                            "w": FW, "h": FH,
                            "durationMs": round(1000 / fps)})
            idx += 1

    data = write_frames_json(
        os.path.join(outdir, "mutant-sheet.json"),
        "Firearm Mutant",
        "mutant-sheet.png", FW, FH,
        {"x": int(CX), "y": int(BASE_Y)},
        animations, entries,
        [
            "Alpha is straight (not premultiplied): 1-bit on the character, "
            "dithered alpha only in the glow bloom.",
            "Sprite faces RIGHT. Flip the Visual node horizontally for LEFT; "
            "the Muzzle marker lives under the same flipped node.",
            "All frames share pivot (32, 59), the ground between the boots.",
            "The rifle pitches around the front shoulder; frames are authored "
            "for the muzzle hint below, not an off-screen origin.",
            "The alert '!' is a separate marker sheet, so it can pop without "
            "being baked into every combat frame.",
            "Import with nearest-neighbour filtering and mipmaps off.",
        ],
        {
            "kind": "procedural / generated in-house",
            "tool": "scripts/build_mutant_sheet.py",
            "licence": "project-owned",
        },
        extra={
            "hitboxHint": {"x": -8, "y": -44, "w": 16, "h": 44,
                           "unit": "pixels relative to pivot; tune in engine"},
            "muzzleHint": {"x": 26.0, "y": -37.2,
                           "unit": "pixels relative to pivot at aim pitch"},
            "eyeLineHint": {"y": -43.1, "unit": "pixels relative to pivot"},
        },
    )
    print("wrote", len(frames), "frames ->", sheet_path,
          "(%dx%d)" % (sheet.width, sheet.height))

    # ---- alert marker ----------------------------------------------------
    alert_frames = [render_alert_marker(i) for i in range(3)]
    alert_sheet = strip(alert_frames)
    alert_sheet.save(os.path.join(outdir, "alert-marker.png"))
    write_frames_json(
        os.path.join(outdir, "alert-marker.json"),
        "Firearm Mutant alert marker",
        "alert-marker.png", 16, 24,
        {"x": 8, "y": 24},
        {"pop": {"frames": [0, 1, 2], "fps": 14, "loop": False}},
        [{"index": i, "x": i * 16, "y": 0, "w": 16, "h": 24,
          "durationMs": 71} for i in range(3)],
        ["Marker floats above the hood; pivot is its bottom-centre.",
         "Frame 0 pops in, frame 1 holds, frame 2 blinks."],
        {"kind": "procedural / generated in-house",
         "tool": "scripts/build_mutant_sheet.py", "licence": "project-owned"},
    )

    # ---- acid glob + droplet --------------------------------------------
    glob_frames = [render_acid_glob(i) for i in range(3)]
    glob_sheet = strip(glob_frames)
    glob_sheet.save(os.path.join(outdir, "acid-glob.png"))
    write_frames_json(
        os.path.join(outdir, "acid-glob.json"),
        "Firearm Mutant acid glob",
        "acid-glob.png", 12, 12,
        {"x": 6, "y": 6},
        {"fly": {"frames": [0, 1, 2], "fps": 13, "loop": True}},
        [{"index": i, "x": i * 12, "y": 0, "w": 12, "h": 12,
          "durationMs": 77} for i in range(3)],
        ["Projectile sprite spins in-engine; pivot is the centre.",
         "The splash is code-drawn (ring + puddle) plus CPUParticles2D."],
        {"kind": "procedural / generated in-house",
         "tool": "scripts/build_mutant_sheet.py", "licence": "project-owned"},
    )
    render_droplet().save(os.path.join(outdir, "acid-droplet.png"))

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
    sheet_px.convert("RGB").save(
        os.path.join(outdir, "mutant-preview@4x.png"))

    # ---- readability on three backgrounds -------------------------------
    bgs = [(9, 12, 18), (38, 46, 62), (138, 149, 168)]
    names = ["dark #090c12", "mid #262e3e", "light #8a95a8"]
    pw = cw + 32
    read = Image.new("RGB", (pw * 3, ch + 86), (0, 0, 0))
    dr = ImageDraw.Draw(read)
    f_h = font(16)
    hero = frames[animations["aim"]["frames"][0]].resize((cw, ch),
                                                         Image.NEAREST)
    for i, bg in enumerate(bgs):
        dr.rectangle([i * pw, 0, (i + 1) * pw - 1, ch + 85], fill=bg)
        read.paste(hero, (i * pw + 16, 26), hero)
        dr.text((i * pw + 16, 8), names[i], font=f_h,
                fill=(240, 236, 220) if i < 2 else (20, 24, 30))
    read.save(os.path.join(outdir, "mutant-readability.png"))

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
    gif_frames[0].save(os.path.join(outdir, "mutant-anim-preview.gif"),
                       save_all=True, append_images=gif_frames[1:],
                       duration=durations, loop=0, optimize=False)

    # ---- lineup against the robot (if present) ---------------------------
    robot_path = os.path.join(here, "assets", "character", "robot",
                              "robot-sheet.png")
    if os.path.exists(robot_path):
        robot = Image.open(robot_path).convert("RGBA")
        robot_idle = robot.crop((0, 0, 64, 64))
        mutant_idle = frames[animations["idle"]["frames"][0]]
        pad2 = 24
        cell = 64 * 4
        line = Image.new("RGB", (cell * 2 + pad2 * 3, cell + pad2 * 2 + 34),
                         (13, 17, 26))
        dl = ImageDraw.Draw(line)
        for i, (im, label) in enumerate(((robot_idle, "SR-7  hero"),
                                         (mutant_idle, "FIREARM MUTANT"))):
            big = im.resize((cell, cell), Image.NEAREST)
            x = pad2 + i * (cell + pad2)
            dl.rectangle([x, pad2, x + cell - 1, pad2 + cell - 1],
                         outline=(52, 64, 84))
            line.paste(big, (x, pad2), big)
            dl.text((x + 6, pad2 + cell + 8), label, font=font(18),
                    fill=(198, 226, 250))
        line.save(os.path.join(outdir, "mutant-lineup.png"))

    # ---- sanity checks ---------------------------------------------------
    assert sheet.size == (FW * len(frames), FH)
    for i, fr in enumerate(frames):
        a = np.array(fr)[:, :, 3]
        assert a.any(), "frame %d is empty" % i
        # the character is 1-bit; only the dithered bloom outside it is partial
        assert (a == 255).any(), "frame %d has no solid pixels" % i


if __name__ == "__main__":
    main()
