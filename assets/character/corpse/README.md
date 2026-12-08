# Rotting Corpse (腐尸)

Slow shambling enemy for the Abyss Dungeon. Gaunt and green, wrapped in
seaweed-like growths with red tumours, no eyes, a bloody maw for its acid spit,
an iron sword stuck through its back and only scraps of clothing left. The
sprite **faces right**; the scene flips the `Sprite` node for left.

![preview](corpse-preview@4x.png)

## Appearance — 样貌特点

**中文：** 干瘦没有多余皮肉，无眼睛，全身绿色并缠绕海藻类物体，体表长有红色肿瘤；背部插一把铁剑，身上只残留少量破损衣物。

**English:** Gaunt with no excess flesh and no eyes; its body is entirely green
and wrapped in seaweed-like growths, with red tumours on its surface. An iron
sword is stuck in its back, and only a few tattered scraps of clothing remain on
it.

## Files

| File | What it is |
|---|---|
| `corpse-sheet.png` | 1088×64 RGBA, 17 frames of 64×64 in one row. |
| `corpse-sheet.json` | Frame rects, pivot, clips, palette, provenance. |
| `corpse-preview@4x.png` | Labelled 4× contact sheet. |

## Sheet layout

| Clip | Frames | FPS | Loop | Notes |
|---|---|---|---|---|
| `idle` | 0–3 | 5 | yes | ragged breathing sway |
| `walk` | 4–9 | 8 | yes | uneven shamble |
| `spit` | 10–12 | 9 | no | mouth opens, acid glow |
| `hurt` | 13 | 10 | no | white flash |
| `death` | 14–16 | 7 | no | collapse + sink |

## Anchor and collision

* Pivot: **`(32, 59)`**, the feet, on every frame.
* Body box: **`18 × 38`** centred at `(0, -19)`.
* Contact area: **`22 × 38`** centred at `(0, -19)`.
* Layer **4**, mask **1**, group **`enemies`**. `is_corpse()` returns true so the
  Lord of Binding can cap its summons.

## Stats and behaviour

From `data/character_stats.json`: **30 HP, 0 defence, 10 melee, 10 ranged,
speed 10** (rating × 5.9 → ~59 px/s). Shuffles toward the player; within
112 px it stops and lobs a short ballistic acid glob (`AcidGlob`, 10 damage).

## Rebuild

```bash
python3 scripts/build_dungeon_enemies.py
python3 scripts/build_godot_resources.py \
  --sheet assets/character/corpse/corpse-sheet.json \
  --texture res://assets/character/corpse/corpse-sheet.png \
  --out resources/corpse_sprite_frames.tres
```

## Checks

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_dungeon_enemies.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_binding_lord.gd
```

Procedurally authored in-house by `scripts/build_dungeon_enemies.py`;
project-owned. Same palette as the rest of the cast.
