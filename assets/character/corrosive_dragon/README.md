# Corrosive Dragon (腐蚀之龙, mini-boss)

Hovering dragon mini-boss for the Abyss Dungeon. The sheet follows the
designer's 样貌特点: a Western fire-dragon silhouette with divine-dragon horns,
black scales, one hollow eye, battle wounds, torn flag-like wings, a broken leg,
a glowing greatsword through its back and a debris-tangled tail tuft. The sprite
**faces right**; the script flips the `Sprite` node for left.

![preview](dragon-preview@4x.png)

## Appearance — 样貌特点

*Also called 腐食之龙 in the recording — the same unit.*

**中文：** 整体类似西方火龙，头顶长神龙的角，体表覆盖黑色鳞片，一只眼睛空洞无物；身上多处明显伤口，翅膀破损如破旗，一只脚断裂，背部插一把亮光大宝剑；尾巴末端一撮毛缠满脏污杂物。

**English:** Overall like a Western fire dragon, with divine-dragon horns on its
head, black scales covering its body, and one eye hollow and empty; many obvious
wounds across its body, wings torn like tattered flags, one leg broken off, and
a glowing greatsword stuck in its back; a tuft of hair at the tip of its tail is
tangled with dirt and debris.

## Files

| File | What it is |
|---|---|
| `dragon-sheet.png` | 1248×96 RGBA, 13 frames of 96×96 in one row. |
| `dragon-sheet.json` | Frame rects, pivot, clips, palette, provenance. |
| `dragon-preview@4x.png` | Labelled 4× contact sheet. |

## Sheet layout

| Clip | Frames | FPS | Loop | Notes |
|---|---|---|---|---|
| `fly` | 0–3 | 6 | yes | hover bob + wing flap |
| `dive` | 4–5 | 10 | no | wings swept back, neck forward |
| `breath` | 6–8 | 8 | no | maw opens, acid glow |
| `hurt` | 9 | 10 | no | white flash |
| `death` | 10–12 | 6 | no | collapse + sink |

## Anchor and collision

* Pivot: **`(48, 88)`**, the ground line; `Sprite.offset = (0, -40)`.
* Body circle: **radius 22** at `(0, -33)`.
* Contact circle: **radius 25** at `(0, -33)`.
* Layer **4**, mask **1**, groups **`enemies`** and **`bosses`**.
* `motion_mode = FLOATING`, `gravity = 0`.

## Stats and behaviour

From `data/character_stats.json`: **400 HP, 400 defence, 100 melee, 50 ranged,
speed 40** (rating × 5.9 → ~236 px/s). Hovers above the player and picks a
claw, a fire sweep or a pounce. Defence is permanent once broken.

```
HOVER --2.4 s--> CLAW (0.38 s tell, 100) ------------> RECOVER --> HOVER
  |                                                       ^
  +-- mid-range --> BREATH (0.5 s tell, fire 50,        |
  |                 pillars 50 after landing) -----------+
  +-- far/random -> DIVE (0.5 s lane, pounce 100) -------+
```

The `dive` clip is reused for the claw/pounce poses; `breath` is the fire
sweep. The pounce line and claw arc are runtime `Line2D` nodes, not baked art.

## Skills

Designer skill list, stored under `corrosive_dragon` in
`data/character_stats.json`:

| 技能 | Skill | Damage | Effect |
|---|---|---:|---|
| 利爪抓击 | Claw Swipe | 100 | Melee claw swipe. |
| 腐蚀吐息 | Corrosive Breath | 50 | Fly from one end of the map to the other, continuously breathing fire at the ground. Fire contact 50; the fire burns briefly and leaves a ground marker. After landing, a fire pillar erupts at each marker and vanishes; pillar contact 50. |
| 飞扑跳 | Pounce | 100 | Leap into the air, show an indicator line, then pounce along it; contact 100. |

## Rebuild

```bash
python3 scripts/build_dungeon_enemies.py
python3 scripts/build_godot_resources.py \
  --sheet assets/character/corrosive_dragon/dragon-sheet.json \
  --texture res://assets/character/corrosive_dragon/dragon-sheet.png \
  --out resources/corrosive_dragon_sprite_frames.tres
```

## Checks

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_dungeon_enemies.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_dragon_skills.gd
```

Procedurally authored in-house by `scripts/build_dungeon_enemies.py`;
project-owned. Same palette as the rest of the cast, with acid-green emissive.
