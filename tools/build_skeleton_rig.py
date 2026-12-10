#!/usr/bin/env python3
"""Emit a Godot 4 Skeleton2D rig from assets/character/skeleton/rig/rig.json.

Every cut-out part becomes a Sprite2D bound to a Bone2D placed at its joint
pivot, so rotating a bone swings the part around that joint. The rig is authored
in the 1024 px concept space and scaled 1/16 at the root, which puts the
character on the project's 64 px gameplay grid.

Usage: python3 scripts/build_skeleton_rig.py [--out scenes/rig/skeleton_rig.tscn]
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RIG = ROOT / "assets/character/skeleton/rig"
OUT = ROOT / "scenes/rig/skeleton_rig.tscn"

# bone -> [(time, radians)]
IDLE_ROT = {
    "head": [(0.0, 0.0), (1.2, -0.035), (2.4, 0.0)],
    "arm_near_upper": [(0.0, 0.0), (1.2, 0.04), (2.4, 0.0)],
    "arm_near_lower": [(0.0, 0.0), (1.2, 0.03), (2.4, 0.0)],
}
RUN_ROT = {
    "torso": [(0.0, 0.12), (0.35, 0.16), (0.7, 0.12)],
    "head": [(0.0, -0.10), (0.35, -0.06), (0.7, -0.10)],
    "arm_near_upper": [(0.0, -0.45), (0.35, 0.50), (0.7, -0.45)],
    "arm_near_lower": [(0.0, -0.18), (0.35, 0.22), (0.7, -0.18)],
    "leg_far_upper": [(0.0, 0.50), (0.35, -0.44), (0.7, 0.50)],
    "leg_far_lower": [(0.0, -0.45), (0.35, 0.15), (0.7, -0.45)],
    "leg_near_upper": [(0.0, -0.44), (0.35, 0.50), (0.7, -0.44)],
    "leg_near_lower": [(0.0, 0.18), (0.35, -0.48), (0.7, 0.18)],
}
ATTACK_ROT = {
    "torso": [(0.0, 0.0), (0.25, -0.10), (0.45, 0.14), (0.8, 0.0)],
    "head": [(0.0, 0.0), (0.25, 0.05), (0.45, -0.04), (0.8, 0.0)],
    "arm_near_upper": [(0.0, 0.0), (0.25, -0.95), (0.45, 0.60), (0.8, 0.0)],
    "arm_near_lower": [(0.0, 0.0), (0.25, -0.30), (0.45, 0.25), (0.8, 0.0)],
    "leg_far_upper": [(0.0, 0.0), (0.25, -0.08), (0.45, 0.12), (0.8, 0.0)],
    "leg_near_upper": [(0.0, 0.0), (0.25, 0.08), (0.45, -0.07), (0.8, 0.0)],
}
DEATH_ROT = {
    "torso": [(0.0, 0.0), (0.30, 0.22), (0.95, -1.20), (1.6, -1.38)],
    "head": [(0.0, 0.0), (0.95, 0.12), (1.6, 0.20)],
    "arm_near_upper": [(0.0, 0.0), (0.95, -0.35), (1.6, -0.45)],
    "arm_near_lower": [(0.0, 0.0), (0.95, 0.15), (1.6, 0.25)],
    "leg_far_upper": [(0.0, 0.0), (0.95, -0.18), (1.6, -0.22)],
    "leg_far_lower": [(0.0, 0.0), (0.95, 0.20), (1.6, 0.28)],
    "leg_near_upper": [(0.0, 0.0), (0.95, 0.16), (1.6, 0.20)],
    "leg_near_lower": [(0.0, 0.0), (0.95, -0.22), (1.6, -0.30)],
}
POS = {
    "idle": {"torso": [(0.0, (526, 560)), (1.2, (526, 553)), (2.4, (526, 560))]},
    "run": {"torso": [(0.0, (526, 560)), (0.175, (526, 549)), (0.35, (526, 560)),
                      (0.525, (526, 549)), (0.7, (526, 560))]},
    "attack": {"torso": [(0.0, (526, 560)), (0.25, (520, 566)), (0.45, (532, 556)), (0.8, (526, 560))]},
    "death": {"torso": [(0.0, (526, 560)), (0.95, (520, 600)), (1.6, (516, 618))]},
}
ALPHA = {"death": [(0.0, 1.0), (1.05, 1.0), (1.6, 0.0)]}

ANIMS = [
    ("idle", 2.4, True, IDLE_ROT),
    ("run", 0.7, True, RUN_ROT),
    ("attack", 0.8, False, ATTACK_ROT),
    ("death", 1.6, False, DEATH_ROT),
]


def float_keys(keys: list[tuple[float, float]]) -> str:
    times = ", ".join(f"{t:g}" for t, _ in keys)
    vals = ", ".join(f"{v:g}" for _, v in keys)
    trans = ", ".join("1" for _ in keys)
    return (f'{{ "times": PackedFloat32Array({times}), '
            f'"transitions": PackedFloat32Array({trans}), '
            f'"update": 0, "values": PackedFloat32Array({vals}) }}')


def vec_keys(keys: list[tuple[float, tuple[int, int]]]) -> str:
    times = ", ".join(f"{t:g}" for t, _ in keys)
    vals = ", ".join(f"{v[0]:g}, {v[1]:g}" for _, v in keys)
    trans = ", ".join("1" for _ in keys)
    return (f'{{ "times": PackedFloat32Array({times}), '
            f'"transitions": PackedFloat32Array({trans}), '
            f'"update": 0, "values": PackedVector2Array({vals}) }}')


def track(idx: int, path: str, keys: str) -> list[str]:
    return [
        f'tracks/{idx}/type = "value"',
        f'tracks/{idx}/imported = false',
        f'tracks/{idx}/enabled = true',
        f'tracks/{idx}/path = NodePath("{path}")',
        f'tracks/{idx}/interp = 1',
        f'tracks/{idx}/loop_wrap = true',
        f'tracks/{idx}/keys = {keys}',
    ]


def build() -> str:
    rig = json.loads((RIG / "rig.json").read_text())
    parts = rig["parts"]
    by_name = {p["name"]: p for p in parts}
    parent = {p["name"]: p["parent"] for p in parts}
    pivot = {p["name"]: tuple(p["pivot"]) for p in parts}

    rel: dict[str, tuple[int, int]] = {}
    for p in parts:
        name, par = p["name"], p["parent"]
        if par is None:
            rel[name] = pivot[name]
        else:
            rel[name] = (pivot[name][0] - pivot[par][0], pivot[name][1] - pivot[par][1])

    out: list[str] = []
    n_ext = len(parts)
    n_sub = len(ANIMS) + 1
    out.append(f"[gd_scene load_steps={n_ext + n_sub + 1} format=3]")
    out.append("")
    for p in parts:
        out.append(
            f'[ext_resource type="Texture2D" '
            f'path="res://assets/character/skeleton/rig/{p["file"]}" id="tex_{p["name"]}"]'
        )
    out.append("")

    rig_paths = {p["name"]: "Rig/" + p["name"] for p in parts}
    for p in parts:
        chain, cur = [], p["name"]
        while cur is not None:
            chain.append(cur)
            cur = parent[cur]
        rig_paths[p["name"]] = "Rig/" + "/".join(reversed(chain))

    for anim_name, length, loop, rot in ANIMS:
        out.append(f'[sub_resource type="Animation" id="anim_{anim_name}"]')
        out.append(f'resource_name = "{anim_name}"')
        out.append(f"length = {length:g}")
        out.append(f"loop_mode = {1 if loop else 0}")
        idx = 0
        for bone, keys in rot.items():
            out.extend(track(idx, f"{rig_paths[bone]}:rotation", float_keys(keys)))
            idx += 1
        for bone, keys in POS.get(anim_name, {}).items():
            out.extend(track(idx, f"{rig_paths[bone]}:position", vec_keys(keys)))
            idx += 1
        if anim_name in ALPHA:
            out.extend(track(idx, ".:modulate:a", float_keys(ALPHA[anim_name])))
        out.append("")

    out.append('[sub_resource type="AnimationLibrary" id="anim_library"]')
    out.append("_data = {")
    entries = [f'&"{name}": SubResource("anim_{name}")' for name, *_ in ANIMS]
    out.append(",\n".join(entries))
    out.append("}")
    out.append("")

    out.append('[node name="SkeletonRig" type="Node2D"]')
    out.append("scale = Vector2(0.0625, 0.0625)")
    out.append("")
    out.append('[node name="Rig" type="Node2D" parent="."]')
    out.append("")

    def add_bone(name: str) -> None:
        par = parent[name]
        path = "Rig" if par is None else rig_paths[par]
        out.append(f'[node name="{name}" type="Node2D" parent="{path}"]')
        out.append(f"position = Vector2({rel[name][0]}, {rel[name][1]})")
        out.append("")
        part = by_name[name]
        sx = part["offset"][0] - part["pivot"][0]
        sy = part["offset"][1] - part["pivot"][1]
        out.append(f'[node name="{name}_sprite" type="Sprite2D" parent="{path}/{name}"]')
        out.append(f"position = Vector2({sx}, {sy})")
        out.append("texture_filter = 1")
        out.append(f'texture = ExtResource("tex_{name}")')
        out.append("centered = false")
        out.append("")
        for child in [p["name"] for p in parts if p["parent"] == name]:
            add_bone(child)

    for name in [p["name"] for p in parts if p["parent"] is None]:
        add_bone(name)

    out.append('[node name="AnimationPlayer" type="AnimationPlayer" parent="."]')
    out.append("libraries = {")
    out.append('&"": SubResource("anim_library")')
    out.append("}")
    out.append("")
    return "\n".join(out)


def main() -> int:
    out_path = OUT
    if "--out" in sys.argv:
        out_path = ROOT / sys.argv[sys.argv.index("--out") + 1]
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(build(), encoding="utf-8")
    print("wrote", out_path.relative_to(ROOT), len(build()), "chars")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
