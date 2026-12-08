#!/usr/bin/env python3
"""Generate Godot SpriteFrames resources from an in-house sheet JSON.

Default (no arguments) rebuilds the SR-7 player resource, preserving the
original workflow:

    python3 scripts/build_godot_resources.py

Point it at any sheet with the same JSON shape (frames[] + animations):

    python3 scripts/build_godot_resources.py \
      --sheet assets/character/firearm_mutant/mutant-sheet.json \
      --texture res://assets/character/firearm_mutant/mutant-sheet.png \
      --out resources/firearm_mutant_sprite_frames.tres
"""

from __future__ import annotations

import argparse
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def build(sheet_json: str, texture: str, out: str) -> None:
    with open(sheet_json) as f:
        data = json.load(f)

    frames = data["frames"]
    animations = data["animations"]

    used = sorted({i for a in animations.values() for i in a["frames"]})
    sub = []
    for i in used:
        f = frames[i]
        sub.append(
            '[sub_resource type="AtlasTexture" id="AtlasTexture_f%d"]\n'
            'atlas = ExtResource("1_sheet")\n'
            "region = Rect2(%d, %d, %d, %d)\n"
            % (i, f["x"], f["y"], f["w"], f["h"])
        )

    anims = []
    for name, a in animations.items():
        entries = []
        for i in a["frames"]:
            entries.append(
                '{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_f%d")\n}' % i
            )
        anims.append(
            '{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'
            % (", ".join(entries), "true" if a["loop"] else "false", name, a["fps"])
        )

    load_steps = 1 + 1 + len(sub)  # ext + sub + resource
    out_lines = [
        '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n' % load_steps,
        '[ext_resource type="Texture2D" path="%s" id="1_sheet"]\n' % texture,
        "\n".join(sub),
        "[resource]\nanimations = [%s]\n" % ", ".join(anims),
    ]

    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w") as f:
        f.write("\n".join(out_lines))
    print("wrote", os.path.relpath(out, ROOT) if out.startswith(ROOT) else out,
          "with", len(used), "frames")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheet",
                    default=os.path.join(ROOT, "assets", "character", "robot",
                                         "robot-sheet.json"))
    ap.add_argument("--texture",
                    default="res://assets/character/robot/robot-sheet.png")
    ap.add_argument("--out",
                    default=os.path.join(ROOT, "resources",
                                         "player_sprite_frames.tres"))
    args = ap.parse_args()
    build(args.sheet, args.texture, args.out)


if __name__ == "__main__":
    main()
