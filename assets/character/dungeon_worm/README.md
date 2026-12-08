# Dungeon Worm (地牢蠕虫)

Slow burrower for the Abyss Dungeon. Resembles a mealworm: a big head and a thin
body, no eyes, just one large mouth, crawling low along the ground. The sprite
**faces right**; the scene flips the `Sprite` node for left.

![preview](dungeon-worm-preview@4x.png)

## Appearance — 样貌特点

**中文：** 形似面包虫，头大身细，无眼睛，只有一张大嘴，贴地蠕动前进；爬到人物前方会张开大嘴停顿 1 秒，再完成咬击。

**English:** Resembles a mealworm: a big head and a thin body, no eyes, just one
large mouth, crawling forward low along the ground. When it reaches the front of
the character it opens its mouth wide and pauses for 1 second, then completes
the bite.

## Files

| File | What it is |
|---|---|
| `dungeon-worm-sheet.png` | 1152×64 RGBA, 18 frames of 64×64 in one row. |
| `dungeon-worm-sheet.json` | Frame rects, pivot, clips, palette, provenance. |
| `dungeon-worm-preview@4x.png` | Labelled 4× contact sheet. |

## Sheet layout

| Clip | Frames | FPS | Loop | Notes |
|---|---|---|---|---|
| `idle` | 0–3 | 6 | yes | body undulates in place |
| `move` | 4–9 | 10 | yes | travelling S-curve |
| `windup` | 10–11 | 4 | no | rears up, opens the maw (1 s tell) |
| `lunge` | 12–13 | 12 | no | stretch + bite forward |
| `hurt` | 14 | 10 | no | white flash |
| `death` | 15–17 | 8 | no | flatten + sink |

## Anchor and collision

* Pivot: **`(32, 59)`**, the ground line, on every frame.
* Body box: **`28 × 14`** centred at `(0, -7)`.
* Contact area: **`30 × 14`** centred at `(0, -7)`.
* Layer **4**, mask **1**, group **`enemies`**. The `LedgeRay` keeps it on the
  platform.

## Stats and behaviour

From `data/character_stats.json`: **10 HP, 40 defence, 20 melee, speed 10**
(rating × 5.9 → ~59 px/s). Patrols a ledge slowly; when the player is close it
stops, faces them, opens its mouth wide for a **1 second** `windup`, then lunges
at `lunge_speed` (2× sheet speed) for the bite, then recovers. The locked
direction during the tell gives the player time to step out of the bite.

## Rebuild

```bash
python3 scripts/build_dungeon_enemies.py
python3 scripts/build_godot_resources.py \
  --sheet assets/character/dungeon_worm/dungeon-worm-sheet.json \
  --texture res://assets/character/dungeon_worm/dungeon-worm-sheet.png \
  --out resources/dungeon_worm_sprite_frames.tres
```

## Checks

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_dungeon_enemies.gd
```

Procedurally authored in-house by `scripts/build_dungeon_enemies.py`;
project-owned. Same palette as the rest of the cast.
