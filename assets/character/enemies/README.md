# Enemies

Two melee-range hostile sprites for the SR-7 platformer. The ranged
**Firearm Mutant** (with its `!` marker, acid glob and splash) lives in
`../firearm_mutant/`, and the friendly **Scavenger NPC** in `../scavenger/`. Same pixel pipeline and lighting as
the hero, but with **amber** emissive instead of cyan so threats read instantly
against the player and the dark backdrop.

![preview](enemies-preview@4x.png)

## Files

| File | What it is |
|---|---|
| `crawler-sheet.png` | 640×64 RGBA, 10 frames of 64×64, one row |
| `crawler-sheet.json` | frame rects, clips, pivot |
| `flyer-sheet.png` | 512×64 RGBA, 8 frames of 64×64, one row |
| `flyer-sheet.json` | frame rects, clips, pivot |
| `enemies-preview@4x.png` | labelled 4× contact sheet |

Both use pivot **`(32, 59)`** like the player, so `AnimatedSprite2D.offset =
Vector2(0, -27)` puts the art on the node origin.

## Crawler — ground

| Clip | Frames | FPS | Loop |
|---|---|---|---|
| `idle` | 0–1 | 6 | yes |
| `walk` | 2–5 | 10 | yes |
| `hurt` | 6 | 10 | no |
| `death` | 7–9 | 8 | no |

24×16 body at `(0, -8)`; contact box 26×18. Patrols its platform, charges when
the player is within 110 px, and turns at walls and ledges (a forward-down
`RayCast2D`). 2 HP.

## Flyer — air

| Clip | Frames | FPS | Loop |
|---|---|---|---|
| `fly` | 0–3 | 8 | yes |
| `hurt` | 4 | 10 | no |
| `death` | 5–7 | 8 | no |

Body sits ~30 px above the node origin; collision circle r 9 at `(0, -30)`,
contact r 10. Hovers around its spawn point, swoops to the player's flank within
150 px, drifts home when it loses them. 1 HP.

## Collision layers

| Layer | Use |
|---|---|
| 1 | world / platforms |
| 2 | player body |
| 4 | enemy bodies |

Enemies collide only with layer 1, so they pass through the player; contact
damage comes from their `ContactArea` (mask 2) and the player's strike from
`AttackArea` (mask 4).

## Rebuild

```bash
python3 scripts/build_enemies.py
python3 scripts/build_godot_resources.py
```

## Provenance

Procedurally authored in-house by `scripts/build_enemies.py`; project-owned.
14-colour hero palette extended with 5 amber tones.
