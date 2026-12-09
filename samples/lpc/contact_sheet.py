#!/usr/bin/env python3
"""Build the LPC evaluation contact sheet.

Reads the four generator exports in this directory and writes contact-sheet.png.
Every frame is upscaled 4x with nearest-neighbour (no smoothing).
"""
from PIL import Image, ImageDraw, ImageFont
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SCALE = 4
GAP = 16
LABEL_W = 300
MARGIN = 24
BG = (26, 30, 38, 255)
FG = (231, 239, 248, 255)
DIM = (150, 163, 184, 255)
ACCENT = (139, 226, 255, 255)
WARN = (236, 126, 34, 255)

FONT = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
FONT_R = "/System/Library/Fonts/Supplemental/Arial.ttf"
f_title = ImageFont.truetype(FONT, 27)
f_sub = ImageFont.truetype(FONT_R, 17)
f_small = ImageFont.truetype(FONT_R, 15)

FRAME = 64
WALK_COLS = 9

CHARS = [
    dict(slug="01-rifleman", name="RIFLEMAN",
         note="leather cap + trench coat + crossbow (no firearm in catalogue)",
         attack_label="attack / thrust", attack_frames=8, attack_row=7, attack_size=64, attack_dir="right"),
    dict(slug="02-knight", name="HELMETED KNIGHT",
         note="full plate + greathelm + longsword + heater shield",
         attack_label="attack / slash (oversize row)", attack_frames=6, attack_extra_offset=576, attack_size=192, attack_dir="right"),
    dict(slug="03-caster", name="HOODED CASTER",
         note="cloth hood + frock coat + simple staff",
         attack_label="attack / spellcast", attack_frames=7, attack_row=3, attack_size=64, attack_dir="right"),
    dict(slug="04-brute", name="ARMOURED BRUTE",
         note="horned helm + plate + pauldrons + waraxe",
         attack_label="attack / slash (oversize row)", attack_frames=6, attack_extra_offset=576, attack_size=192, attack_dir="right"),
]


def frame_cells(img, y, count, size):
    """Yield the RGBA cell for each frame in a row whose cells are `size` px."""
    for i in range(count):
        yield img.crop((i * size, y, (i + 1) * size, y + size))


def strip_from_row(img, row, count, size):
    return list(frame_cells(img, row * FRAME, count, size))


def strip_from_extra(img, offset, count, size):
    # Custom animation areas start at y=3456; offset is within the area (0=n,192=w,384=s,576=e)
    return list(frame_cells(img, 3456 + offset, count, size))


def render_strip(cells):
    """Trim cells to the union vertical bounds, scale 4x, keep per-frame x bbox."""
    boxes = [c.getbbox() for c in cells]
    ys = [(b[1], b[3]) for b in boxes if b]
    ymin, ymax = min(y[0] for y in ys), max(y[1] for y in ys)
    out = []
    for cell, box in zip(cells, boxes):
        if not box:
            out.append(None)
            continue
        x0, x1 = box[0], box[2]
        c = cell.crop((x0, ymin, x1, ymax))
        c = c.resize((c.width * SCALE, c.height * SCALE), Image.NEAREST)
        out.append(c)
    return out, (ymax - ymin) * SCALE


canvas_w = LABEL_W + MARGIN * 2 + 2560  # widest strip (9 frames x 64 x 4 + gaps)
strips = {}
for ch in CHARS:
    img = Image.open(os.path.join(HERE, ch["slug"], "spritesheet.png")).convert("RGBA")
    walk_l = render_strip(strip_from_row(img, 9, WALK_COLS, 64))
    walk_r = render_strip(strip_from_row(img, 11, WALK_COLS, 64))
    if "attack_row" in ch:
        atk = strip_from_row(img, ch["attack_row"], ch["attack_frames"], ch["attack_size"])
    else:
        atk = strip_from_extra(img, ch["attack_extra_offset"], ch["attack_frames"], ch["attack_size"])
    atk = render_strip(atk)
    strips[ch["slug"]] = dict(walk_l=walk_l, walk_r=walk_r, atk=atk)

# vertical layout
row_h = {}
for slug, s in strips.items():
    row_h[slug] = [s["walk_l"][1], s["walk_r"][1], s["atk"][1]]

block_h = {}
for ch in CHARS:
    hs = row_h[ch["slug"]]
    block_h[ch["slug"]] = 46 + 30 + sum(hs) + GAP * 2 + 10

header_h = 96
footer_h = 78
total_h = header_h + sum(block_h.values()) + footer_h + MARGIN

sheet = Image.new("RGBA", (canvas_w, total_h), BG)
d = ImageDraw.Draw(sheet)

d.text((MARGIN, 22), "LPC Universal Spritesheet Generator — evaluation samples for game-01",
       font=f_title, fill=FG)
d.text((MARGIN, 58),
       "4x nearest-neighbour · frames shown: walk left, walk right, attack right · source frames are 64×64 px",
       font=f_small, fill=DIM)

y = header_h
for ch in CHARS:
    s = strips[ch["slug"]]
    d.rectangle((MARGIN, y, canvas_w - MARGIN, y + 3), fill=ACCENT)
    y += 12
    d.text((MARGIN, y), ch["name"], font=f_title, fill=FG)
    d.text((MARGIN, y + 31), ch["note"], font=f_small, fill=DIM)
    y += 56

    for label, key in (("walk · left", "walk_l"), ("walk · right", "walk_r"), (ch["attack_label"], "atk")):
        frames, h = s[key]
        d.text((MARGIN, y + 6), label, font=f_sub, fill=DIM)
        x = MARGIN + LABEL_W
        baseline = y + h
        for fr in frames:
            if fr is None:
                x += GAP
                continue
            sheet.alpha_composite(fr, (x, baseline - fr.height))
            x += fr.width + GAP
        y += h + GAP
    y += 10

# footer
fy = total_h - footer_h
d.rectangle((MARGIN, fy, canvas_w - MARGIN, fy + 2), fill=WARN)
d.text((MARGIN, fy + 10), "LICENCES: all four characters include CC-BY-SA 3.0 and/or GPL 3.0 layers — "
       "share-alike, NOT CC0-only.", font=f_sub, fill=WARN)
d.text((MARGIN, fy + 38), "See each folder's credits.csv / credits.txt for the per-layer licence rows.",
       font=f_small, fill=DIM)

out = os.path.join(HERE, "contact-sheet.png")
sheet.convert("RGB").save(out, optimize=True)
print("wrote", out, sheet.size)
