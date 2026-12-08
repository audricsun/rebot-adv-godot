# Firearm Mutant

Hooded, black-suited mutant carrying a blue-liquid laser rifle. Side-view
pixel character for the SR-7 roguelike platformer. The sprite **faces right**;
the enemy scene mirrors the whole `Visual` node so the muzzle marker moves with
the gun.

![preview](mutant-preview@4x.png)
![in game](../../../docs/enemy-showcase-alert.png)

## Files

| File | What it is |
|---|---|
| `mutant-sheet.png` | 1216×64 RGBA, 19 frames of 64×64 in one row. Shipping sprite sheet. |
| `mutant-sheet.json` | Frame rects, pivot, clips, muzzle hint, hitbox hint, palette. |
| `alert-marker.png` | 48×24 RGBA, 3 frames of 16×24. The `!` reaction marker. |
| `alert-marker.json` | Marker clip + pivot. |
| `acid-glob.png` | 36×12 RGBA, 3 frames of 12×12. Projectile. |
| `acid-glob.json` | Projectile clip + pivot. |
| `acid-droplet.png` | 7×7 particle sprite used by the splash. |
| `mutant-preview@4x.png` | Labelled 4× contact sheet on a checkerboard. |
| `mutant-readability.png` | Aim pose over dark / mid / light backgrounds. |
| `mutant-anim-preview.gif` | 4× animated preview of all clips. |
| `mutant-lineup.png` | Mutant next to the SR-7 hero at 4×. |

## Sheet layout

| Clip | Frames | FPS | Loop | Notes |
|---|---|---|---|---|
| `idle` | 0–3 | 6 | yes | breathing, canister pulse, coat sway |
| `walk` | 4–9 | 10 | yes | boots plant, coat trails, gun bobs |
| `spot` | 10–11 | 12 | no | upright startle, rifle yanked up |
| `aim` | 12–13 | 8 | yes | level rifle, eyed the target |
| `fire` | 14–16 | 14 | no | recoil, muzzle flash, settle |
| `hurt` | 17–18 | 10 | no | flinch, eyes dim, then recover |

The muzzle flash is baked into the `fire` frames; the script spawns the glob
0.06 s into the clip so the flash and projectile line up. The `!` is **not**
baked into these frames — it is the separate marker so the reaction can pop
over any clip, including `hurt`.

## Anchor and collision

* Pivot: **`(32, 59)`** — the ground between the boots, identical on every frame.
* Suggested body box, relative to pivot: **`x -8, y -44, 16 × 44`**.
* Muzzle hint at aim pitch: **`(26, -37.2)`** relative to the pivot. The
  `Muzzle` `Marker2D` in `scenes/firearm_mutant.tscn` uses this value.
* Eye line: roughly `y = -43`.

## Art notes

* The suit is the palette's near-black end (`outline` / `deep` / `gray_dark`);
  cyan is reserved for the eyes, canister, gun cell, muzzle and rim light.
* The face is a dark void under the hood with two narrow eye slits — no mouth,
  no readable skin. That is the intended "hard to see the face" read.
* The hood peak is a soft fold, not a horn, so the silhouette says *hooded
  figure* rather than *helmet*. The coat has a tattered hem for the mutant read.
* Same technical frame as the SR-7: 64×64, 14-colour palette, 1-bit character
  alpha, 1 px outline, nearest filtering, no baked shadow.
* The canister is deliberately slim; at 64 px a big backpack square steals the
  silhouette from the hood.

## Godot wiring

| Resource | Path |
|---|---|
| SpriteFrames | `resources/firearm_mutant_sprite_frames.tres` |
| Enemy scene | `scenes/firearm_mutant.tscn` |
| Alert marker | `scenes/alert_marker.tscn` + `resources/alert_marker_sprite_frames.tres` |
| Projectile | `scenes/acid_glob.tscn` + `resources/acid_glob_sprite_frames.tres` |
| Splash | `scenes/acid_splash.tscn` |
| Behaviour | `scripts/firearm_mutant.gd` |
| Showcase | `scenes/enemy_showcase.tscn` |

Layer scheme used by the project:

* layer 1 = world geometry
* layer 2 = player
* layer 4 = enemies

The mutant is on **layer 4**, masks **1**, and joins the `enemies` group in
`_ready()`, so the player's `AttackArea` (mask 4) can strike it. Its sight ray
and glob ray use mask **3** (world + player). The glob ignores other enemies.

### Behaviour

```
PATROL --sees player--> SPOT (0.4 s, ! pops) --> AIM (0.32 s) --> FIRE
   ^                                                              |
   |                                         cooldown 1.35 s <-- RECOVER
   +------------------ lost sight 2.4 s -------------------------+
```

* `take_damage(amount, from_dir)` matches the shared `Enemy` API. It knocks the
  mutant back, plays `hurt`, keeps the `!` visible, and emits blue sparks via the
  `Combat` autoload when available.
* `_shoot()` solves a small ballistic arc so the glob lands on the player at the
  current range; `splash_radius` (20 px) applies the liquid splash damage.
* Signals: `spotted(target)`, `fired(from, direction)`, `died`.
* Tunables are exported: `patrol_speed`, `patrol_pause`, `sight_range`,
  `sight_height`, `lose_sight_time`, `aim_time`, `fire_cooldown`,
  `projectile_speed`, `projectile_gravity`, `splash_radius`, `damage`,
  `max_health`.

### Add it to a level

```gdscript
var mutant := preload("res://scenes/firearm_mutant.tscn").instantiate()
mutant.position = Vector2(420, 320)   # feet on the floor
mutant.start_facing = -1              # face left
add_child(mutant)
```

The player must be in group `player` (the existing `RobotPlayer` adds itself in
`_ready()`). For an isolated preview run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . res://scenes/enemy_showcase.tscn
```

## Rebuild

```bash
python3 scripts/build_mutant_sheet.py
python3 scripts/build_godot_resources.py \
  --sheet assets/character/firearm_mutant/mutant-sheet.json \
  --texture res://assets/character/firearm_mutant/mutant-sheet.png \
  --out resources/firearm_mutant_sprite_frames.tres
python3 scripts/build_godot_resources.py \
  --sheet assets/character/firearm_mutant/alert-marker.json \
  --texture res://assets/character/firearm_mutant/alert-marker.png \
  --out resources/alert_marker_sprite_frames.tres
python3 scripts/build_godot_resources.py \
  --sheet assets/character/firearm_mutant/acid-glob.json \
  --texture res://assets/character/firearm_mutant/acid-glob.png \
  --out resources/acid_glob_sprite_frames.tres
```

The palette, geometry and clip timings live near the top of
`scripts/build_mutant_sheet.py`.

## Checks

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_firearm_mutant.gd
```

Covers frame counts, pivots, layer/group wiring, the `!` reaction, firing,
ballistic impact, splash damage, hurt and death. It exits non-zero on failure.

Visual QA captures:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . \
  --script res://tests/capture_enemy_showcase.gd
```

writes `docs/enemy-showcase-alert.png`, `-fire.png` and `-splash.png` at 960×540
(3× the native 320×180 view).

## Provenance

Procedurally authored in-house by `scripts/build_mutant_sheet.py`; project-owned,
no third-party licence. Palette is the same 14-colour set as the SR-7 robot
(`docs/art-direction.md`). No AI-generated imagery is shipped for this asset.
