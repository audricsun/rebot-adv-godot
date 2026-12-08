# Scavenger NPC

Short, friendly scavenger/vendor for the SR-7 roguelike. Wide-brim hat, patched
coat, big pack and a cyan lantern on a walking staff. The face is deliberately
visible, so the NPC reads as non-hostile next to the hooded Firearm Mutant.
The sprite **faces right**; the scene mirrors the whole `Visual` node.

![preview](scavenger-preview@4x.png)
![in game](../../../docs/npc-showcase-wave.png)

## Files

| File | What it is |
|---|---|
| `scavenger-sheet.png` | 1024×64 RGBA, 16 frames of 64×64 in one row. Shipping sheet. |
| `scavenger-sheet.json` | Frame rects, pivot, clips, lantern hint, hitbox hint. |
| `scavenger-preview@4x.png` | Labelled 4× contact sheet. |
| `scavenger-readability.png` | Idle over dark / mid / light backgrounds. |
| `scavenger-anim-preview.gif` | 4× animated preview of all clips. |
| `scavenger-lineup.png` | Robot / mutant / scavenger at 4×. |

## Sheet layout

| Clip | Frames | FPS | Loop | Notes |
|---|---|---|---|---|
| `idle` | 0–3 | 6 | yes | breath, lantern sway, scarf settle |
| `walk` | 4–9 | 9 | yes | short waddle, staff tap, lantern swing |
| `talk` | 10–13 | 6 | yes | free hand gestures, head nod |
| `wave` | 14–15 | 7 | no | raised hand greeting |

## Anchor and collision

* Pivot: **`(32, 59)`** — the soles of the boots, identical on every frame.
* Suggested body box, relative to pivot: **`x -8, y -38, 16 × 38`**.
* Lantern hint: **`(13.2, -24.6)`** relative to the pivot. The `Lantern`
  `Marker2D` in `scenes/scavenger.tscn` uses this value and flips with `Visual`.
* Layer **8**, mask **1**, group **`npcs`**. It is not damageable: the player's
  attack mask is 4 and enemy projectiles use mask 3, so neither touches it.
* It stands on world layer 1 and uses the `FloorAhead` / `WallAhead` rays to
  stay on ledges.

## Art notes

* Coat is the mid-grey end of the same 14-colour palette: `gray_dark` /
  `gray_mid` / `gray_light`, with a cyan lantern and a blue scarf.
* Wide brim + crown, a tilted hat, and a large pack build a silhouette that
  cannot be confused with the hooded mutant or the floating robot.
* Face: light grey skin, one dark eye with a white glint, grey beard, no
  emissive eyes. That is the friendly read.
* The lantern is baked into the frames, including its dithered bloom; it is
  the only bright point on the character. `Lantern` exists for a future light
  or audio emitter.
* Same technical frame as the rest of the cast: 64×64, 1-bit character alpha,
  1 px outline, no baked shadow, nearest filtering.

## Behaviour

```
IDLE --timer--> WALK --timer--> IDLE
  |               |
  +-- player within greet_range --> WAVE (0.9 s) --> IDLE
  +-- interact(actor) -----------> TALK (3.2 s) --> IDLE
```

* Wanders up to `patrol_distance` from its spawn, turning at walls, ledges and
  the patrol bounds.
* Waves automatically when the player comes inside `greet_range`, once per
  approach. `stay_put = true` makes a stationary vendor.
* `interact(actor)` puts it in the talking pose and emits `talked_to(actor)`;
  call it from a future prompt/dialogue system. It also emits `waved(actor)`.
* `lantern_position()` returns the global lantern position for a light/audio
  hook.
* Tunables: `walk_speed`, `patrol_distance`, `idle_time`, `walk_time_min`,
  `walk_time_max`, `greet_range`, `wave_time`, `talk_time`, `stay_put`,
  `start_facing`.

### Add it to a level

```gdscript
var npc := preload("res://scenes/scavenger.tscn").instantiate()
npc.position = Vector2(420, 320)   # soles on the floor
npc.stay_put = true                # shopkeeper instead of a wanderer
add_child(npc)
```

For an isolated preview:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . res://scenes/npc_showcase.tscn
```

## Rebuild

```bash
python3 scripts/build_scavenger_sheet.py
python3 scripts/build_godot_resources.py \
  --sheet assets/character/scavenger/scavenger-sheet.json \
  --texture res://assets/character/scavenger/scavenger-sheet.png \
  --out resources/scavenger_sprite_frames.tres
```

The art script reuses the shared SDF/palette helpers from
`scripts/build_mutant_sheet.py`; geometry, clips and the lantern live near the
top of `scripts/build_scavenger_sheet.py`.

## Checks

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_scavenger.gd
```

Covers frame counts, layer/group contract, greeting wave, talk pose, and
wandering inside the home range. Exits non-zero on failure.

Visual captures:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path . \
  --script res://tests/capture_npc_showcase.gd
```

writes `docs/npc-showcase-wave.png` and `docs/npc-showcase-talk.png` at 960×540.

## Provenance

Procedurally authored in-house by `scripts/build_scavenger_sheet.py`;
project-owned, no third-party licence. Same 14-colour palette as the rest of the
cast. No AI-generated imagery is shipped for this asset.
