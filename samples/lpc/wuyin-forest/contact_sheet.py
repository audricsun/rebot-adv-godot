#!/usr/bin/env python3
"""Build the 雾隐森林 (Wuyin Forest) concept contact sheet from the generator exports.

Reads characters.json + each folder's spritesheet.png, writes contact-sheet.png.
All frames are upscaled with nearest-neighbour, no smoothing.
"""
from PIL import Image, ImageDraw, ImageFont
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
SCALE = 3
GAP = 10
LABEL_W = 230
MARGIN = 24
BG = (24, 28, 34, 255)
FG = (231, 239, 248, 255)
DIM = (150, 163, 184, 255)
GREEN = (110, 200, 130, 255)
AMBER = (236, 168, 60, 255)
WARN = (236, 126, 34, 255)

FONT_B = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
FONT_R = "/System/Library/Fonts/Supplemental/Arial.ttf"
FONT_CJK = "/System/Library/Fonts/Hiragino Sans GB.ttc"

f_title = ImageFont.truetype(FONT_B, 26)
f_cjk = ImageFont.truetype(FONT_CJK, 25)
f_sub = ImageFont.truetype(FONT_R, 16)
f_small = ImageFont.truetype(FONT_R, 14)
f_cjk_small = ImageFont.truetype(FONT_CJK, 15)

chars = json.load(open(os.path.join(HERE, "characters.json")))


def cells(img, y, count, size):
    for i in range(count):
        yield img.crop((i * size, y, (i + 1) * size, y + size))


def render(cells_list):
    boxes = [c.getbbox() for c in cells_list]
    ys = [(b[1], b[3]) for b in boxes if b]
    if not ys:
        return [], 0
    ymin, ymax = min(y[0] for y in ys), max(y[1] for y in ys)
    out = []
    for cell, box in zip(cells_list, boxes):
        if not box:
            out.append(None)
            continue
        c = cell.crop((box[0], ymin, box[2], ymax))
        c = c.resize((c.width * SCALE, c.height * SCALE), Image.NEAREST)
        out.append(c)
    return out, (ymax - ymin) * SCALE


ROWS = [("正面 · front", 10), ("侧左 · left", 9), ("侧右 · right", 11)]

blocks = []
for slug, cfg in chars.items():
    img = Image.open(os.path.join(HERE, slug, "spritesheet.png")).convert("RGBA")
    strips = []
    for label, row in ROWS:
        strips.append((label, render(list(cells(img, row * 64, 9, 64)))))
    a = cfg["attack"]
    if "extra" in a:
        cl = list(cells(img, 3456 + a["extra"], a["frames"], a["size"]))
    else:
        cl = list(cells(img, a["row"] * 64, a["frames"], a["size"]))
    strips.append((a["label"], render(cl)))
    blocks.append((slug, cfg, strips))

max_strip = max(
    sum(f.width + GAP for f in strip if f) for _, _, strips in blocks for _, (strip, _) in strips
)
canvas_w = MARGIN * 2 + LABEL_W + max_strip + 8
row_heights = []
for _, _, strips in blocks:
    row_heights.append([h for _, (_, h) in strips])
head_h = 40 + 18
block_heights = [head_h + sum(hs) + GAP * 4 + 18 for hs in row_heights]
footer_h = 76
total_h = 104 + sum(block_heights) + footer_h + MARGIN

sheet = Image.new("RGBA", (canvas_w, total_h), BG)
d = ImageDraw.Draw(sheet)

d.text((MARGIN, 20), "雾隐森林 · LPC 精灵生成器设定稿 (concept drafts)", font=f_cjk, fill=FG)
d.text((MARGIN, 56),
       f"walk front / left / right + attack row · {SCALE}x nearest-neighbour, 64x64 source frames · "
       "LPC catalogue approximations for the CR-2026-001 monster cast",
       font=f_small, fill=DIM)

y = 104
for slug, cfg, strips in blocks:
    d.rectangle((MARGIN, y, canvas_w - MARGIN, y + 2), fill=GREEN)
    y += 10
    d.text((MARGIN, y), f"{cfg['name']}  {cfg['en']}", font=f_cjk, fill=FG)
    loose = cfg["note"].startswith("LOOSE")
    d.text((MARGIN, y + 30), cfg["note"], font=f_small, fill=AMBER if loose else DIM)
    y += 50
    for label, (frames, h) in strips:
        d.text((MARGIN, y + 6), label, font=f_sub, fill=DIM)
        x = MARGIN + LABEL_W
        baseline = y + h
        for fr in frames:
            if fr is None:
                continue
            sheet.alpha_composite(fr, (x, baseline - fr.height))
            x += fr.width + GAP
        y += h + GAP
    y += 16

fy = total_h - footer_h
d.rectangle((MARGIN, fy, canvas_w - MARGIN, fy + 2), fill=WARN)
d.text((MARGIN, fy + 10),
       "许可证：LPC 基础身体/头部及各图层为 CC-BY-SA 3.0 + GPL 3.0，属 share-alike（非 CC0）；"
       "逐层明细见各目录 credits.csv。",
       font=f_cjk_small, fill=WARN)
d.text((MARGIN, fy + 38),
       "创世石 / 穿云鲤 无法用该生成器构造（目录无道具/鱼类身体）；树人/树人之王仅能做出人形近似稿，"
       "不满足 5 倍体型、树冠、炮臂、胸口漩涡等设定。",
       font=f_cjk_small, fill=DIM)

out = os.path.join(HERE, "contact-sheet.png")
sheet.convert("RGB").save(out, optimize=True)
print("wrote", out, sheet.size)
