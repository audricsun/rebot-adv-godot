# Lord of Binding (禁锢之主, boss)

Boss for the Abyss Dungeon. The sheet follows the designer's 样貌特点: a giant
green seaweed sphere covered in messy bristles, a single huge blood-red eye with
a black pupil in the middle, a continuous red glow, and four large chains that
follow it as it moves. The sprite **faces right**; the script flips the `Sprite`
node for left.

![preview](binding-lord-preview@4x.png)

## Appearance — 样貌特点

**中文：** 整体为巨大的绿色海藻球状，体表炸起杂乱杂毛，身体中间长一颗黑瞳血红色大眼，四周持续冒红光；被四条大锁链锁住，移动时锁链同步跟随。

**English:** Overall a giant green seaweed sphere, with messy bristles sticking
out all over its surface; a single large blood-red eye with a black pupil grows
in the middle of its body, and red light continuously radiates around it; it is
bound by four large chains that follow it as it moves.

## Files

| File | What it is |
|---|---|
| `binding-lord-sheet.png` | 3200×128 RGBA, 25 frames of 128×128 in one row. |
| `binding-lord-sheet.json` | Frame rects, pivot, clips, palette, provenance. |
| `binding-lord-preview@4x.png` | Labelled 4× contact sheet. |

## Sheet layout

| Clip | Frames | FPS | Loop | Notes |
|---|---|---|---|---|
| `idle` | 0–3 | 5 | yes | seaweed ball breathes, eye pulses |
| `walk` | 4–9 | 8 | yes | rolls forward, chains sway |
| `hammer` | 10–13 | 9 | no | body/chain slam windup |
| `summon` | 14–16 | 7 | no | eye flares, chain glyphs spread |
| `bolt` | 17–19 | 9 | no | eye charges the blood orb |
| `hurt` | 20 | 10 | no | white flash |
| `death` | 21–24 | 7 | no | deflate + sink |

## Anchor and collision

* Pivot: **`(64, 120)`**, the ground line; `Sprite.offset = (0, -56)`.
* Body box: **`56 × 92`** centred at `(0, -46)`.
* Contact area: **`60 × 94`** centred at `(0, -47)`.
* Layer **4**, mask **1**, groups **`enemies`** and **`bosses`**.

## Stats and behaviour

From `data/character_stats.json`: **4000 HP, 1000 defence, 180 melee, 100
ranged, speed 25** (rating × 5.9 → ~147 px/s). Defence is permanent once
broken.

## Skills

Designer skill list, stored under `binding_lord` in `data/character_stats.json`:

| 技能 | Skill | Damage | Effect |
|---|---|---:|---|
| 重锤轰击 | Hammer Strike | 200 | Heavy melee slam in a short arc in front. |
| 腐尸召唤 | Corpse Summon | — | Summon 6 × 腐尸 (Rotting Corpse). |
| 残影冲撞 | Afterimage Charge | 180 direct / 20 afterimage | Charge forward with four chains, leaving afterimages along the path; all afterimages explode 3 seconds after the charge. Direct body hit 180, afterimage explosion 20. |
| 激光眼 | Laser Eye | 50 | Pick several random positions on the map and fire lasers from the eye; laser contact 50. |
| 血色光球 | Blood Orb | 100 | The eye enlarges and fires a red orb; orb explosion 100. |

Current script behaviour:

```
APPROACH --close + cooldown--> HAMMER_WINDUP (0.55 s) --> HAMMER (200) --> RECOVER
   |                                                                    ^
   +-- summon ready ----------> SUMMON (6 corpses) ---------------------+
   +-- mid-range + ready -----> CHARGE_WINDUP --> CHARGE (180 direct,   |
   |                            four ghosts explode for 20 after 3 s) ---+
   +-- ready -----------------> ORB_WINDUP --> ORB (blood orb, 100) -----+
   +-- ready -----------------> LASER_WINDUP --> LASER (4 beams, 50) ----+
   +-- far + bolt ready ------> BOLT (basic acid glob, 100) -------------+
```

## Rebuild

```bash
python3 scripts/build_dungeon_enemies.py
python3 scripts/build_godot_resources.py \
  --sheet assets/character/binding_lord/binding-lord-sheet.json \
  --texture res://assets/character/binding_lord/binding-lord-sheet.png \
  --out resources/binding_lord_sprite_frames.tres
```

## Checks

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_binding_lord.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_lord_skills.gd
```

Procedurally authored in-house by `scripts/build_dungeon_enemies.py`;
project-owned. Same palette as the rest of the cast, with blood-red emissive.
