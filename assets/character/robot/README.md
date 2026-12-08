# SR-7 scout robot

Side-view pixel robot for a Dead Cells-inspired roguelike platformer.
The sprite **faces right** — mirror it in-engine for movement to the left.

![sheet](robot-preview@4x.png)

## Files

| File | What it is |
|---|---|
| `robot-sheet.png` | 1600×64 RGBA, 25 frames of 64×64 in one row. The shipping asset. |
| `robot-sheet.json` | Frame rects, durations, pivot, clip list, hitbox hint. |
| `robot-preview@4x.png` | Labelled 4× contact sheet on a checkerboard. |
| `robot-readability.png` | Idle frame over dark / mid / light backgrounds. |
| `robot-anim-preview.gif` | 4× animated preview of all clips. |

## Sheet layout

| Clip | Frames | FPS | Loop | Notes |
|---|---|---|---|---|
| `idle` | 0–3 | 7 | yes | hover bob + glow pulse |
| `run` | 4–9 | 11 | yes | forward lean + hand pump |
| `jump` | 10–12 | 9 | no | takeoff squash → stretch → apex (clamp last frame) |
| `fall` | 13 | 8 | yes | single airborne pose |
| `land` | 14 | 8 | no | impact squash, hold ~90 ms |
| `attack` | 15–17 | 14 | no | wind-up, hand thrust + cyan crescent, recover |
| `hurt` | 18 | 10 | no | recoil |
| `shotgun` | 19–21 | 14 | no | chest charge, flare, recover |
| `missile` | 22–24 | 14 | no | back-hatch launch pose |

Play `run` at ~6 fps if you want a walk instead of a sprint.

## Anchor

* Pivot: **`(32, 59)`** — bottom-centre of the chassis, identical on every frame.
* Suggested collision box, relative to the pivot: **`x -8, y -39, 16 × 39`**.
  The head and antenna deliberately overhang the capsule so ceilings feel generous.
* The hover jets are baked below the pivot; keep the entity ~1 px above the ground
  or let the capsule sit on it — both read fine.
* The attack hitbox lives in the game, not in the sheet: a 26×18 box in front of
  the chassis, active 0.06–0.17 s into the swing.

## Animation states

```
hurt timer active        -> hurt (cancels attack)
shotgun timer active     -> shotgun
missile timer active     -> missile
attack timer active      -> attack
landed hard (vy > 150)   -> land for 90 ms, then idle/run
airborne and vy < 0      -> jump   (clamp on the last frame)
airborne and vy >= 0     -> fall
grounded and |vx| > 0    -> run
otherwise                -> idle
```

Reset the clip timer whenever the state changes. Do not add vertical movement to the
jump frames — the body stays anchored, so the engine owns the arc.

## Import

### Godot 4 (wired in this project)

`resources/player_sprite_frames.tres` is generated from `robot-sheet.json` by
`scripts/build_godot_resources.py`, and `scenes/player.tscn` already uses it:

* Import: **Filter = Nearest**, **Mipmaps = Off**, **Compress = Lossless**
  (project default texture filter is Nearest).
* `AnimatedSprite2D`: `centered = true`, `offset = Vector2(0, -27)` so the pivot
  lands on the node origin.
* 9 animations at the FPS above; `jump`, `land`, `attack`, `hurt`, `shotgun` and `missile` are non-looping.
* `flip_h = velocity.x < 0`.

To reuse the sheet in another Godot project, copy the PNG and run the generator, or
slice a 64×64 grid manually and add the nine clips.

### Unity 6

1. Sprite Mode = **Multiple**, Grid By Cell Size **64×64**, Filter = **Point**,
   Compression = **None**.
2. Pivot: **Custom (0.5, 0.078125)** — that is `(32/64, (64-59)/64)`.
   Bottom-centre would put the sprite 5 px too low.
3. Build the clips in the Animator; `SpriteRenderer.flipX` for facing.

### Phaser / JS

```js
this.load.spritesheet('robot', 'robot-sheet.png', { frameWidth: 64, frameHeight: 64 });

this.anims.create({
  key: 'run',
  frames: this.anims.generateFrameNumbers('robot', { start: 4, end: 9 }),
  frameRate: 11,
  repeat: -1,
});

sprite.setOrigin(0.5, 59 / 64);
sprite.setFlipX(dir < 0);
```

### Anything else

`robot-sheet.json` is engine-neutral:

```json
{ "frameWidth": 64, "pivot": { "x": 32, "y": 59 },
  "animations": { "run": { "frames": [4,5,6,7,8,9], "fps": 11, "loop": true } },
  "frames": [ { "index": 4, "x": 256, "y": 0, "w": 64, "h": 64 } ] }
```

`../../preview.html` is a browser slicing/pivot/state-machine check for the sheet
(no server needed).

## Rebuild

```bash
python3 scripts/build_robot_sheet.py
```

Regenerates the sheet, JSON, previews, GIF and `preview.html`. The palette, geometry
and clip timing all live near the top of the script.

## Provenance

Procedurally authored in-house by `scripts/build_robot_sheet.py`; project-owned, no
third-party licence. 14-colour palette, 1-bit character alpha (dithered alpha only in
the glow bloom). If AI-generated art is added later, record the tool per asset — Steam's
content survey asks about AI content that ships.
