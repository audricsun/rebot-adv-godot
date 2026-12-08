#!/usr/bin/env python3
"""
Build the "Scavenger" NPC sprite set.

A short, friendly scavenger/vendor for the SR-7 roguelike. Same technical
frame as the robot and firearm mutant: 64x64, faces RIGHT, pivot at the
ground, 14-colour palette, 1px outline, straight alpha.

The silhouette is deliberately unlike the mutant: a wide-brim hat, a big
patched backpack with a bedroll, a walking staff and a small cyan lantern.
The face is visible (light face, dark eye, grey beard) so the NPC reads as
friendly even at 1x.

Clips
  idle  4f  loop   breathing, lantern sway, scarf settle
  walk  6f  loop   short waddle, staff tap, lantern swing
  talk  4f  loop   free hand gestures, head nod
  wave  2f  once   raised hand greeting

Outputs (assets/character/scavenger/)
  scavenger-sheet.png        64x64 x 16 frames, one row
  scavenger-sheet.json       frame rects, pivot, clips, hitbox hint
  scavenger-preview@4x.png   labelled contact sheet
  scavenger-readability.png  idle over dark / mid / light backgrounds
  scavenger-anim-preview.gif 4x animated preview
  scavenger-lineup.png       robot / mutant / scavenger at 4x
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

FW = FH = 64
BASE_Y = 59.0
CX = 32.0

PALETTE = art.PALETTE
YY, XX = art.YY, art.XX

# A friendlier coat than the mutant's near-black suit, still in the palette.
COAT_RAMP = ["deep", "deep", "gray_dark", "gray_dark",
             "gray_mid", "gray_mid", "gray_light"]
HAT_RAMP = ["deep", "gray_dark", "gray_dark", "gray_mid",
            "gray_mid", "gray_light", "gray_light"]
SKIN_RAMP = ["gray_dark", "gray_mid", "gray_mid", "gray_light",
             "gray_light", "white_soft", "white_soft"]
LEATHER_RAMP = ["outline", "deep", "deep", "gray_dark",
                "gray_dark", "gray_mid", "gray_mid"]

HAT_CY = -37.0
HEAD_CY = -31.6
HIP_Y = -12.5
SHOULDER_F = (5.2, -25.4)
SHOULDER_B = (-5.4, -25.4)


def paint_ramp(rgb, mask, sdf, ramp, rim=0.6):
    art.paint_ramp(rgb, mask, sdf, ramp, 0.0, rim)


def render(spec: dict) -> Image.Image:
    ub = float(spec.get("ub", 0.0))
    ux = float(spec.get("ux", 0.0))
    tail = float(spec.get("tail", 0.0))
    lamp_x = float(spec.get("lamp_x", 0.0))
    lamp_y = float(spec.get("lamp_y", 0.0))
    glow = float(spec.get("glow", 1.0))
    gesture = float(spec.get("gesture", 0.0))
    wave = float(spec.get("wave", 0.0))
    hand_y = float(spec.get("hand_y", 0.0))
    step = spec.get("step")

    rgb = np.zeros((FH, FW, 3), np.float32)
    alpha = np.zeros((FH, FW), np.float32)
    emit = np.zeros((FH, FW), np.float32)
    solid = np.zeros((FH, FW), bool)

    # ---- feet ------------------------------------------------------------
    if step is None:
        feet = [(-3.8, -2.0), (3.4, -2.0)]
    else:
        a = 2.0 * math.pi * float(step)
        f1 = 3.3 * math.cos(a)
        f2 = 3.3 * math.cos(a + math.pi)
        l1 = max(0.0, math.sin(a)) * 1.9
        l2 = max(0.0, math.sin(a + math.pi)) * 1.9
        feet = [(-0.8 + f2, -2.0 - l2), (1.2 + f1, -2.0 - l1)]

    _leg(rgb, solid, feet[0], HIP_Y, back=True)
    _leg(rgb, solid, feet[1], HIP_Y, back=False)

    # scarf tail behind the pack
    scarf_tail = art.capsule(XX, YY, CX - 4.0 + ux, BASE_Y - 27.0 + ub,
                             CX - 6.4 - tail, BASE_Y - 20.0 + ub, 1.55)
    st = scarf_tail <= 0.0
    art.paint(rgb, st, "blue_deep")
    art.paint(rgb, st & (scarf_tail > -0.8), "blue_dark")
    art.paint(rgb, st & (scarf_tail > -0.35), "gray_dark")
    solid |= st

    # ---- backpack + bedroll ---------------------------------------------
    pack = art.rrect(XX, YY, CX - 9.2 + ux, BASE_Y - 25.2 + ub,
                     4.4, 6.4, 2.7)
    pm = pack <= 0.0
    paint_ramp(rgb, pm, pack, LEATHER_RAMP, rim=0.25)
    art.paint(rgb, pm & (np.abs(YY - (BASE_Y - 28.4 + ub)) < 0.6)
              & (XX < CX - 6.0 + ux), "outline")
    # pack buckle / patch
    patch = (np.abs(XX - CX - ux + 7.0) < 1.6) & \
        (np.abs(YY - (BASE_Y - 23.0 + ub)) < 1.4) & pm
    art.paint(rgb, patch, "gray_light")
    art.paint(rgb, patch & (np.abs(XX - CX - ux + 7.0) < 1.1)
              & (np.abs(YY - (BASE_Y - 23.0 + ub)) < 0.9), "white_soft")
    solid |= pm

    bed = art.capsule(XX, YY, CX - 12.3 + ux, BASE_Y - 32.2 + ub,
                      CX - 6.0 + ux, BASE_Y - 32.2 + ub, 1.85)
    bm = bed <= 0.0
    art.paint(rgb, bm, "blue_deep")
    art.paint(rgb, bm & (YY < BASE_Y - 32.6 + ub), "blue_dark")
    art.paint(rgb, bm & (YY > BASE_Y - 30.9 + ub), "gray_dark")
    for sx in (-11.0, -8.0):
        strap = (np.abs(XX - CX - sx) < 0.55) & (bed <= 0.0)
        art.paint(rgb, strap, "gray_mid")
    solid |= bm

    # ---- back arm (hanging) ---------------------------------------------
    if wave <= 0.0 and gesture <= 0.0:
        arm = art.capsule(XX, YY, CX + SHOULDER_B[0], BASE_Y + SHOULDER_B[1] + ub,
                          CX - 6.6, BASE_Y - 17.4 + ub, 1.95)
        am = arm <= 0.0
        paint_ramp(rgb, am, arm, COAT_RAMP, rim=0.25)
        hand = art.rrect(XX, YY, CX - 6.7, BASE_Y - 16.6 + ub,
                         1.8, 1.8, 0.9)
        hm = hand <= 0.0
        art.paint_metal(rgb, hm, hand, rim=0.0)
        solid |= am | hm

    # ---- coat skirt / torso ---------------------------------------------
    skirt = art.rrect(XX, YY, CX + ux, BASE_Y - 14.6 + ub,
                      6.9, 3.6, 2.5)
    sm = skirt <= 0.0
    for nx in (-5.6, -3.4, -1.2, 1.0, 3.2):
        sm &= ~((np.abs(XX - CX - nx) < 0.4)
                & (YY > BASE_Y - 10.6 + ub))
    paint_ramp(rgb, sm, skirt, COAT_RAMP, rim=0.45)
    torso = art.rrect(XX, YY, CX + 0.3 + ux, BASE_Y - 21.0 + ub,
                      7.2, 7.6, 3.6)
    tm = torso <= 0.0
    paint_ramp(rgb, tm, torso, COAT_RAMP, rim=0.7)
    body = sm | tm
    solid |= body

    # belt + buckle
    belt = body & (np.abs(YY - (BASE_Y - 16.4 + ub)) < 1.15) & \
        (np.abs(XX - CX - ux) < 6.5)
    art.paint(rgb, belt, "outline")
    buckle = belt & (np.abs(XX - CX - ux - 3.8) < 1.3) & \
        (np.abs(YY - (BASE_Y - 16.4 + ub)) < 1.0)
    art.paint(rgb, buckle, "gray_light")
    art.paint(rgb, buckle & (np.abs(YY - (BASE_Y - 16.4 + ub)) < 0.4),
              "white_soft")

    # front seam and patched elbow
    art.paint(rgb, body & (np.abs(XX - CX - ux - 3.4) < 0.5)
              & (YY < BASE_Y - 16.0 + ub) & (YY > BASE_Y - 27.0 + ub),
              "outline")
    patch2 = body & (np.abs(XX - CX - ux + 4.4) < 1.5) & \
        (np.abs(YY - (BASE_Y - 19.5 + ub)) < 1.3)
    art.paint(rgb, patch2, "gray_light")
    art.paint(rgb, patch2 & (np.abs(YY - (BASE_Y - 19.0 + ub)) < 0.6),
              "white_soft")

    # chest strap for the pack
    strap = art.capsule(XX, YY, CX - 5.4 + ux, BASE_Y - 27.4 + ub,
                        CX + 3.4 + ux, BASE_Y - 17.4 + ub, 1.05)
    stm = (strap <= 0.0) & body
    art.paint(rgb, stm, "gray_dark")
    art.paint(rgb, stm & (np.abs(strap) < 0.4), "gray_mid")

    # side pouch
    pouch = art.rrect(XX, YY, CX + 5.4 + ux, BASE_Y - 14.0 + ub,
                      2.0, 2.3, 1.0)
    pum = pouch <= 0.0
    paint_ramp(rgb, pum, pouch, LEATHER_RAMP, rim=0.2)
    art.paint(rgb, pum & (YY < BASE_Y - 15.7 + ub), "gray_mid")
    solid |= pum

    # ---- scarf collar ----------------------------------------------------
    collar = art.capsule(XX, YY, CX - 5.4 + ux, BASE_Y - 27.4 + ub,
                         CX + 6.0 + ux, BASE_Y - 27.0 + ub, 2.05)
    cm = collar <= 0.0
    art.paint(rgb, cm, "blue_deep")
    art.paint(rgb, cm & (YY < BASE_Y - 28.3 + ub), "blue_dark")
    art.paint(rgb, cm & (np.abs(YY - (BASE_Y - 26.8 + ub)) < 0.6)
              & (XX > CX - 2.0 + ux), "gray_dark")
    solid |= cm

    # ---- head / face -----------------------------------------------------
    head = art.ellipse(XX, YY, CX + 1.6 + ux, BASE_Y + HEAD_CY + ub, 5.4, 5.6)
    hm = head <= 0.0
    paint_ramp(rgb, hm, head, SKIN_RAMP, rim=0.0)
    # shadow the back of the head; the front is the lit face plate
    art.paint(rgb, hm & (XX < CX - 0.2 + ux), "gray_mid")
    art.paint(rgb, hm & (XX < CX - 2.6 + ux), "gray_dark")
    art.paint(rgb, hm & (YY < BASE_Y - 34.4 + ub), "gray_mid")
    face_plate = hm & (XX > CX + 0.4 + ux) & (YY < BASE_Y - 27.2 + ub) & \
        (YY > BASE_Y - 35.4 + ub)
    art.paint(rgb, face_plate, "gray_light")
    art.paint(rgb, face_plate & (XX < CX + 2.6 + ux), "white_soft")

    # beard: darker than the skin so the face has a clear edge
    beard = hm & (YY > BASE_Y - 30.2 + ub) & \
        (XX > CX - 1.0 + ux) & (XX < CX + 6.6 + ux)
    art.paint(rgb, beard, "gray_mid")
    art.paint(rgb, beard & (YY > BASE_Y - 29.0 + ub), "gray_dark")
    mous = hm & (np.abs(YY - (BASE_Y - 30.3 + ub)) < 0.6) & \
        (XX > CX + 1.6 + ux) & (XX < CX + 6.2 + ux)
    art.paint(rgb, mous, "gray_dark")

    # eye: a plain dark dot with a highlight, not an emissive mutant slit
    eye = (np.abs(XX - CX - ux - 4.4) < 1.1) & \
        (np.abs(YY - (BASE_Y - 32.5 + ub)) < 1.05) & hm
    art.paint(rgb, eye, "outline")
    glint = (np.abs(XX - CX - ux - 4.0) < 0.45) & \
        (np.abs(YY - (BASE_Y - 32.9 + ub)) < 0.45) & hm
    art.paint(rgb, glint, "white_hot")
    brow = (np.abs(XX - CX - ux - 4.4) < 1.6) & \
        (np.abs(YY - (BASE_Y - 33.8 + ub)) < 0.55) & hm
    art.paint(rgb, brow, "gray_dark")

    # nose + cheek light
    nose = (np.abs(XX - CX - ux - 5.8) < 0.8) & \
        (np.abs(YY - (BASE_Y - 31.4 + ub)) < 1.15) & hm
    art.paint(rgb, nose, "gray_mid")
    art.paint(rgb, nose & (XX < CX + 5.4 + ux), "white_soft")
    cheek = (np.abs(XX - CX - ux - 2.2) < 1.3) & \
        (np.abs(YY - (BASE_Y - 32.2 + ub)) < 1.2) & hm
    art.paint(rgb, cheek, "white")
    solid |= hm

    # ---- wide-brim hat (tilted: right side up, left side dipped) ---------
    hdx = XX - (CX + 1.8 + ux)
    hdy = YY - (BASE_Y + HAT_CY + ub)
    hc, hs = math.cos(-0.10), math.sin(-0.10)
    hx = hc * hdx + hs * hdy
    hy = -hs * hdx + hc * hdy
    brim = art.ellipse(hx, hy, 0.0, 0.0, 9.8, 2.3)
    crown = art.rrect(hx, hy, 0.0, -3.0, 4.6, 3.0, 2.2)
    hat = np.minimum(brim, crown)
    hatm = hat <= 0.0
    paint_ramp(rgb, hatm, hat, HAT_RAMP, rim=0.5)
    # underside of the brim
    under = hatm & (hy > 1.1) & (np.abs(hx) > 3.0)
    art.paint(rgb, under, "deep")
    # hatband
    band = hatm & (np.abs(hy + 1.25) < 0.6) & (np.abs(hx) < 4.4)
    art.paint(rgb, band, "blue_dark")
    art.paint(rgb, band & (np.abs(hy + 1.05) < 0.3), "blue_mid")
    # crown highlight + patch
    art.paint(rgb, hatm & (hy < -4.2) & (hx < 1.6), "gray_light")
    hp = hatm & (np.abs(hx - 2.2) < 1.2) & (np.abs(hy + 3.2) < 0.9)
    art.paint(rgb, hp, "gray_light")
    art.paint(rgb, hp & (np.abs(hy + 3.2) < 0.45), "white_soft")
    solid |= hatm

    # ---- front arm, staff and lantern -----------------------------------
    arm_f = art.capsule(XX, YY, CX + SHOULDER_F[0] + ux,
                        BASE_Y + SHOULDER_F[1] + ub,
                        CX + 7.0 + ux, BASE_Y - 21.0 + ub, 2.0)
    arm_f2 = art.capsule(XX, YY, CX + 7.0 + ux, BASE_Y - 21.0 + ub,
                         CX + 8.1 + ux, BASE_Y - 17.6 + ub, 1.95)
    afm = np.minimum(arm_f, arm_f2) <= 0.0
    paint_ramp(rgb, afm, np.minimum(arm_f, arm_f2), COAT_RAMP, rim=0.4)
    art.paint(rgb, afm & (np.abs(XX - CX - ux - 7.0) < 0.5)
              & (YY > BASE_Y - 22.0 + ub) & (YY < BASE_Y - 18.0 + ub),
              "gray_dark")
    solid |= afm

    staff = art.capsule(XX, YY, CX + 8.7 + ux, BASE_Y - 29.0 + ub,
                        CX + 9.5 + ux, BASE_Y - 1.6, 0.85)
    stf = staff <= 0.0
    art.paint(rgb, stf, "gray_dark")
    art.paint(rgb, stf & (staff > -0.5), "gray_mid")
    hook = art.capsule(XX, YY, CX + 9.0 + ux, BASE_Y - 29.0 + ub,
                       CX + 13.2 + ux, BASE_Y - 29.0 + ub, 0.65)
    hkm = hook <= 0.0
    art.paint(rgb, hkm, "gray_mid")
    chain = art.capsule(XX, YY, CX + 13.2 + ux, BASE_Y - 28.9 + ub,
                        CX + 13.2 + ux, BASE_Y - 27.6 + ub, 0.45)
    chm = chain <= 0.0
    art.paint(rgb, chm, "gray_dark")
    solid |= stf | hkm | chm

    # front hand on the staff
    hand_f = art.rrect(XX, YY, CX + 8.2 + ux, BASE_Y - 17.4 + ub,
                       1.85, 1.85, 0.9)
    hfm = hand_f <= 0.0
    art.paint_metal(rgb, hfm, hand_f, rim=0.0)
    art.paint(rgb, hfm & (YY < BASE_Y - 18.0 + ub), "gray_light")
    solid |= hfm

    # lantern (sways with lamp_x / lamp_y)
    lx = CX + 13.2 + ux + lamp_x
    ly = BASE_Y - 24.6 + ub + lamp_y
    frame = art.rrect(XX, YY, lx, ly, 2.8, 3.4, 1.2)
    fm = frame <= 0.0
    art.paint_metal(rgb, fm, frame, rim=0.3)
    glass = (np.abs(XX - lx) < 2.0) & (np.abs(YY - ly) < 2.5) & fm
    art.paint(rgb, glass, "blue_deep")
    liquid = glass & (YY > ly - 0.6)
    art.paint(rgb, liquid, "blue_mid")
    art.paint(rgb, liquid & (YY > ly + 0.9), "cyan")
    art.paint(rgb, glass & (np.abs(XX - lx) < 0.5)
              & (np.abs(YY - ly) < 2.0), "cyan_hot")
    art.paint(rgb, glass & (np.abs(YY - (ly - 1.9)) < 0.5), "gray_dark")
    art.paint(rgb, fm & (np.abs(XX - lx) > 1.9), "gray_mid")
    cap = fm & (YY < ly - 2.8)
    art.paint(rgb, cap, "gray_mid")
    art.paint(rgb, fm & (YY > ly + 2.9), "gray_light")
    emit[liquid] = np.maximum(emit[liquid], 1.35 * glow)
    emit[glass & (np.abs(XX - lx) < 0.6)] = np.maximum(
        emit[glass & (np.abs(XX - lx) < 0.6)], 1.7 * glow)
    art.blob(emit, XX, YY, lx, ly, 5.0, 1.1 * glow)
    solid |= fm

    # ---- talking gesture hand (in front of the coat) --------------------
    if gesture > 0.0:
        gx = CX - 1.4 + ux - 2.0 * (1.0 - gesture)
        gy = BASE_Y - 24.0 + ub - 2.4 * gesture
        garm = art.capsule(XX, YY, CX + SHOULDER_B[0] + 1.0 + ux,
                           BASE_Y + SHOULDER_B[1] + 1.0 + ub,
                           gx, gy, 1.85)
        gm = garm <= 0.0
        paint_ramp(rgb, gm, garm, COAT_RAMP, rim=0.35)
        ghand = art.rrect(XX, YY, gx, gy - 0.6, 1.75, 1.75, 0.85)
        ghm = ghand <= 0.0
        art.paint_metal(rgb, ghm, ghand, rim=0.0)
        art.paint(rgb, ghm & (YY < gy - 0.8), "white_soft")
        art.paint(rgb, ghm & (YY < gy - 1.5), "white")
        solid |= gm | ghm

    # ---- waving arm (in front of the hat) -------------------------------
    if wave > 0.0:
        wx = CX - 10.6 + ux - 0.6 * wave
        wy = BASE_Y - 36.0 + ub - hand_y
        warm = art.capsule(XX, YY, CX + SHOULDER_B[0] + 1.0 + ux,
                           BASE_Y + SHOULDER_B[1] + 1.0 + ub,
                           wx, wy, 1.9)
        wm = warm <= 0.0
        paint_ramp(rgb, wm, warm, COAT_RAMP, rim=0.35)
        whand = art.rrect(XX, YY, wx, wy - 1.4, 1.9, 1.9, 0.95)
        whm = whand <= 0.0
        art.paint_metal(rgb, whm, whand, rim=0.0)
        art.paint(rgb, whm & (YY < wy - 1.8), "white_soft")
        art.paint(rgb, whm & (YY < wy - 2.5), "white")
        # two little finger nubs
        for fx in (-1.1, 0.1, 1.2):
            finger = (np.abs(XX - wx - fx) < 0.45) & \
                (np.abs(YY - (wy - 3.2)) < 0.7)
            art.paint(rgb, finger, "white_soft")
        solid |= wm | whm

    # ---- outline / bloom -------------------------------------------------
    outline = art.dilate(solid) & ~solid
    art.paint(rgb, outline, "outline")
    alpha[outline] = 1.0
    alpha[solid] = 1.0

    gi = np.clip(art.blur(emit) * 2.1, 0.0, 1.7)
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
        art.paint(rgb, outside & (tier == t), name)
    a_float = np.clip((gi - 0.10) / 0.80, 0.0, 0.92)
    thr = art.BAYER[np.arange(FH)[:, None] % 4, np.arange(FW)[None, :] % 4]
    steps = np.floor(a_float * 4.0 + thr)
    glow_alpha = np.clip(steps / 4.0, 0.0, 1.0) * 228.0
    glow_alpha = np.where(outside, glow_alpha, 0.0)
    alpha = np.maximum(alpha * 255.0, glow_alpha)

    spill = np.clip(art.blur(emit, passes=1) * 0.26, 0.0, 0.40)
    spill_mask = solid & (spill > 0.20)
    cyan = np.array(PALETTE["cyan"], np.float32)
    rgb[spill_mask] = (rgb[spill_mask] * (1.0 - spill[spill_mask, None])
                       + cyan * spill[spill_mask, None])

    rgb = art.snap(rgb, alpha)
    return Image.fromarray(
        np.dstack([rgb, alpha[:, :, None]]).astype(np.uint8), "RGBA")


def _leg(rgb, solid, foot, hip_y, back):
    fx, fy = foot
    hip_x = -1.2 if back else 1.2
    knee_x = (hip_x + fx) * 0.5 + 1.3
    knee_y = (hip_y + fy) * 0.5
    thigh = art.capsule(XX, YY, CX + hip_x, BASE_Y + hip_y,
                        CX + knee_x, BASE_Y + knee_y, 2.25)
    shin = art.capsule(XX, YY, CX + knee_x, BASE_Y + knee_y,
                       CX + fx, BASE_Y + fy - 1.2, 2.05)
    boot = art.rrect(XX, YY, CX + fx, BASE_Y + fy, 2.9, 1.9, 1.4)
    toe = art.capsule(XX, YY, CX + fx, BASE_Y + fy,
                      CX + fx + 2.9, BASE_Y + fy + 0.2, 1.5)
    sdf = np.minimum.reduce([thigh, shin, boot, toe])
    m = sdf <= 0.0
    paint_ramp(rgb, m, sdf, COAT_RAMP, rim=0.12 if back else 0.45)
    art.paint(rgb, m & (YY >= BASE_Y - 0.5), "outline")
    art.paint(rgb, m & (YY < BASE_Y - 0.5) & (YY > BASE_Y - 1.6)
              & (fx > 0), "gray_mid")
    solid |= m

# ----------------------------------------------------------------------------
# Clips
# ----------------------------------------------------------------------------


def clip_idle():
    return [
        dict(ub=0.0, lamp_x=0.0, lamp_y=0.0, tail=0.0, glow=1.0),
        dict(ub=-0.5, lamp_x=0.5, lamp_y=0.3, tail=0.4, glow=1.05),
        dict(ub=0.0, lamp_x=0.0, lamp_y=0.0, tail=0.0, glow=1.0),
        dict(ub=0.4, lamp_x=-0.5, lamp_y=-0.2, tail=-0.4, glow=0.92),
    ]


def clip_walk():
    out = []
    for i in range(6):
        phase = i / 6.0
        a = 2.0 * math.pi * phase
        out.append(dict(
            ub=-0.45 * abs(math.sin(a)),
            lamp_x=1.3 * math.sin(a + 0.5),
            lamp_y=0.7 * math.cos(a + 0.5),
            tail=1.6 * math.sin(a + 0.7),
            glow=1.0,
            step=phase,
        ))
    return out


def clip_talk():
    return [
        dict(ub=0.0, gesture=0.0, lamp_x=0.0, tail=0.0, glow=1.0),
        dict(ub=-0.5, gesture=1.0, lamp_x=0.2, tail=0.3, glow=1.02),
        dict(ub=0.1, gesture=0.45, lamp_x=0.0, tail=0.0, glow=1.0),
        dict(ub=-0.4, gesture=0.9, lamp_x=0.2, tail=0.3, glow=1.03),
    ]


def clip_wave():
    return [
        dict(ub=0.0, wave=1.0, hand_y=0.0, lamp_x=0.0, glow=1.02),
        dict(ub=-0.4, wave=1.0, hand_y=1.2, lamp_x=0.3, glow=1.06),
    ]


CLIPS = [
    ("idle", 6, True, clip_idle()),
    ("walk", 9, True, clip_walk()),
    ("talk", 6, True, clip_talk()),
    ("wave", 7, False, clip_wave()),
]

# ----------------------------------------------------------------------------
# Output
# ----------------------------------------------------------------------------


def main():
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    outdir = os.path.join(here, "assets", "character", "scavenger")
    os.makedirs(outdir, exist_ok=True)

    frames = []
    for _name, _fps, _loop, specs in CLIPS:
        for spec in specs:
            frames.append(render(spec))

    sheet = art.strip(frames)
    sheet_path = os.path.join(outdir, "scavenger-sheet.png")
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

    art.write_frames_json(
        os.path.join(outdir, "scavenger-sheet.json"),
        "Scavenger NPC",
        "scavenger-sheet.png", FW, FH,
        {"x": int(CX), "y": int(BASE_Y)},
        animations, entries,
        [
            "Alpha is straight (not premultiplied): 1-bit on the character, "
            "dithered alpha only in the lantern bloom.",
            "Sprite faces RIGHT. Flip the Visual node horizontally for LEFT.",
            "All frames share pivot (32, 59), the soles of the boots.",
            "The lantern glow is baked; the staff and lantern are part of the "
            "body, not separate nodes.",
            "The face is intentionally visible: friendly NPC, not a hostile.",
            "Import with nearest-neighbour filtering and mipmaps off.",
        ],
        {
            "kind": "procedural / generated in-house",
            "tool": "scripts/build_scavenger_sheet.py",
            "licence": "project-owned",
        },
        extra={
            "hitboxHint": {"x": -8, "y": -38, "w": 16, "h": 38,
                           "unit": "pixels relative to pivot; tune in engine"},
            "lanternHint": {"x": 13.2, "y": -24.6,
                            "unit": "pixels relative to pivot; sway is baked"},
        },
    )
    print("wrote", len(frames), "frames ->", sheet_path,
          "(%dx%d)" % (sheet.width, sheet.height))

    # ---- 4x contact sheet ------------------------------------------------
    scale = 4
    pad, label_h = 16, 34
    cw, ch = FW * scale, FH * scale
    n = len(frames)
    W = pad * 2 + cw * n
    H = pad * 2 + label_h + ch
    sheet_px = art.checkerboard(W, H, cell=16)
    d = ImageDraw.Draw(sheet_px)
    f_big, f_small = art.font(18), art.font(15)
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
        os.path.join(outdir, "scavenger-preview@4x.png"))

    # ---- readability -----------------------------------------------------
    bgs = [(9, 12, 18), (38, 46, 62), (138, 149, 168)]
    names = ["dark #090c12", "mid #262e3e", "light #8a95a8"]
    pw = cw + 32
    read = Image.new("RGB", (pw * 3, ch + 86), (0, 0, 0))
    dr = ImageDraw.Draw(read)
    f_h = art.font(16)
    hero = frames[animations["idle"]["frames"][0]].resize((cw, ch),
                                                         Image.NEAREST)
    for i, bg in enumerate(bgs):
        dr.rectangle([i * pw, 0, (i + 1) * pw - 1, ch + 85], fill=bg)
        read.paste(hero, (i * pw + 16, 26), hero)
        dr.text((i * pw + 16, 8), names[i], font=f_h,
                fill=(240, 236, 220) if i < 2 else (20, 24, 30))
    read.save(os.path.join(outdir, "scavenger-readability.png"))

    # ---- animated preview ------------------------------------------------
    gif_frames, durations = [], []
    for _name, fps, _loop, specs in CLIPS:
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
    gif_frames[0].save(os.path.join(outdir, "scavenger-anim-preview.gif"),
                       save_all=True, append_images=gif_frames[1:],
                       duration=durations, loop=0, optimize=False)

    # ---- lineup with the existing cast ----------------------------------
    cast = [
        ("assets/character/robot/robot-sheet.png", "SR-7  hero"),
        ("assets/character/firearm_mutant/mutant-sheet.png", "FIREARM MUTANT"),
        (None, "SCAVENGER  npc"),
    ]
    pad2 = 24
    cell = 64 * 4
    line = Image.new("RGB", (cell * 3 + pad2 * 4, cell + pad2 * 2 + 34),
                     (13, 17, 26))
    dl = ImageDraw.Draw(line)
    for i, (path, label) in enumerate(cast):
        if path is None:
            im = frames[animations["idle"]["frames"][0]]
        else:
            full = os.path.join(here, path)
            if not os.path.exists(full):
                continue
            im = Image.open(full).convert("RGBA").crop((0, 0, 64, 64))
        big = im.resize((cell, cell), Image.NEAREST)
        x = pad2 + i * (cell + pad2)
        dl.rectangle([x, pad2, x + cell - 1, pad2 + cell - 1],
                     outline=(52, 64, 84))
        line.paste(big, (x, pad2), big)
        dl.text((x + 6, pad2 + cell + 8), label, font=art.font(18),
                fill=(198, 226, 250))
    line.save(os.path.join(outdir, "scavenger-lineup.png"))

    assert sheet.size == (FW * len(frames), FH)
    for i, fr in enumerate(frames):
        a = np.array(fr)[:, :, 3]
        assert a.any(), "frame %d is empty" % i
        assert (a == 255).any(), "frame %d has no solid pixels" % i


if __name__ == "__main__":
    main()
