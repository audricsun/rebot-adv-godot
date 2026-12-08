# Robot Adventure

A Dead Cells-inspired side-scrolling roguelike starring **SR-7**, built in
**Godot 4.7**.

![title screen](docs/main-menu.png)

## Run it

Open the folder in Godot 4.7 and press **F5** — you land on the title screen
(**START GAME** / **QUIT**), or:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

**Menu** — `Up`/`Down` (or stick/d-pad) to select, `Enter`/`Space` to confirm,
`Esc` to quit. **FX PLAYGROUND** opens the effect browser built into the game.

**In game** — `A`/`D` or arrows to move, `Space`/`W`/`Up` to jump (hold for
height), `J` / gamepad **X** to attack, **`K` / LB** for the shotgun,
**`U` / RB** for the homing missile, `E` / gamepad **Y** to talk to the scavenger,
**`Esc` to pause**. Gamepad: left stick + A to jump.

The window auto-fits your display: `DisplayFit` picks the largest **integer**
scale of the 448×252 canvas and centres it, so pixel art stays crisp. The canvas
is ~70% of the original world scale — characters are smaller and you see more of
the level.

## What's built

![gameplay](docs/gameplay.png)

![shotgun](docs/skills.png)

![pause menu](docs/pause-menu.png)

![fx playground](docs/fx-playground.png)

- **Title screen** (`scenes/main_menu.tscn`) — Robot Adventure logo, `START GAME`,
  **FX PLAYGROUND** and `QUIT`, keyboard/gamepad focus, the hero idling beside
  the menu.
- **FX playground** (`scenes/fx_playground.tscn`) — browse all 244 pixelfx
  effects: category/effect pickers, 20 palette presets, speed, flip, stock-actor
  toggle, replay and Esc-to-menu. Shortcuts: `N`/`B` effect, `P` palette,
  `F` flip, `R` replay.
- **Display** — 448×252 canvas (~70% world scale) with integer auto-fit to the
  monitor and centring; UI and gameplay share the same crisp scale.
- **pixelfx effects** — vendored MIT library (`addons/pixelfx`, 244 effects).
  The combat effects (shotgun muzzle, hit spark, impact poof) are baked once at
  dev time into `assets/fx/baked/` by `tools/bake_fx.gd`; combat plays plain
  sprite sheets, so there is no runtime bake and no first-hit hitch. The FX
  playground still runs the live library.
- **Player** (`scripts/player.gd`) — acceleration/friction, coyote time, jump
  buffering, variable jump height, landing squash, pit respawn. 3 HP, 0.85 s
  i-frames with a blink, knockback, death → respawn.
- **Melee** — 26×18 hitbox in front, active 0.06–0.17 s into the swing, one hit per
  enemy per swing, small forward lunge. Cyan crescent on the strike frame.
- **Skills** — `K` fires a **shotgun** blast: 6 hitscan pellets in a ±15°
  spread, 150 px, 1 damage each, 0.45 s between shells, with the pixelfx
  `projectiles/muzzle-shotgun` flash baked into the shot. The magazine holds
  **7 shells** and **auto-reloads** in 1.3 s when empty. `U` launches a
  **computed homing missile**: preloaded sprite + smoke trail, straight up then
  steering toward the nearest enemy with a turn rate, exploding for 2 direct +
  1 splash damage. You carry **3 missile pods**, each on its own 3 s recharge,
  so you can fire a quick three-missile burst then wait for them to come back
  one at a time.
- **Audio** — 15 synthesised SFX (jump, swing, hit, hurt, enemy hurt/death,
  shotgun, laser charge/fire, missile launch, explosion, mutant glob, splash,
  UI) played
  through a pooled `Sfx` autoload on a dedicated SFX bus.
- **Enemies** (`scripts/enemy.gd` + `crawler.gd`, `flyer.gd`)
  - **Crawler** — 2 HP, patrols, charges within 110 px, turns at walls and ledges.
  - **Flyer** — 1 HP, hovers around its spawn, swoops to the player's flank within
    150 px, drifts home.
  - Both: contact damage, hurt stun, baked hurt flash, collapse death clip.
  - **Firearm Mutant** (`scripts/firearm_mutant.gd`) — ranged rifleman with its
    own patrol/spot/aim/fire state machine. Pops a `!` when it sees you, then
    fires an arcing blue-liquid glob that splashes on impact. Keeps the same
    `take_damage(amount, from_dir)` contract as the melee enemies.
  - **Spawner** (`scripts/enemy_spawner.gd`) — weighted random crawler / flyer /
    mutant spawns on platform tops (flyers above them), never within 130 px of
    the player, with a poof telegraph and an 8-enemy cap.
- **Scavenger NPC** (`scripts/scavenger.gd`) — short, friendly vendor with a
  wide hat, pack and glowing lantern. Wanders a short beat, waves when you come
  close, and exposes `interact(actor)` for the future dialogue/shop prompt.
  Layer 8 / group `npcs`; not damageable.
- **Feedback** (`scripts/combat.gd`) — global hit-stop, trauma-based camera shake,
  amber/cyan spark bursts, landing squash. All combat feel in one place.
- **Pause menu** — `Esc` freezes the tree and opens Resume / Main Menu / Quit
  plus Music and SFX sliders; levels persist in `user://audio.cfg`.
- **Music** — 24 s seamless ambient loop on a Music bus that survives scene
  changes and pause.
- **HUD** — 3 health pips, `K` **shell count / reload timer**, `U` **ready pods /
  next recharge**, **FPS + frame time** (right, colour-coded), clip/velocity
  debug readout.
- **Level** — 1280×360, solid ground, three pits, nine **one-way** ledges, generated
  dungeon backdrop, smoothed follow camera with limits. Population: 7 hand-placed
  enemies (3 crawlers, 2 flyers, 2 firearm mutants) plus the scavenger vendor
  after the first pit. A **timed spawner** drops a random enemy onto a random
  platform every 7 s (after a 6 s opening grace) and keeps at most 8 alive, so
  the level keeps pressure on without flooding the screen.
- **Art** — player, crawler, flyer, firearm mutant and scavenger sheets, all
  procedural in one 14-colour + amber palette. The mutant ships a separate `!`
  marker, acid glob and droplet; the scavenger has idle/walk/talk/wave clips.

## Structure

```
project.godot                  main scene, input map, Combat autoload
scenes/
  main_menu.tscn               title screen (start / quit)
  level_01.tscn                playable level
  player.tscn                  CharacterBody2D + AnimatedSprite2D + AttackArea
  crawler.tscn                 ground enemy + ledge ray
  flyer.tscn                   air enemy
  firearm_mutant.tscn          ranged enemy
  alert_marker.tscn            floating "!" reaction marker
  acid_glob.tscn               blue-liquid projectile
  acid_splash.tscn             splash ring + droplet particles
  missile.tscn                 computed homing missile
  baked_fx.tscn                plays a pre-baked effect sheet
  scavenger.tscn               friendly NPC
  pause_menu.tscn              Esc pause + volume sliders
  fx_playground.tscn           effect browser from the menu
  enemy_showcase.tscn          isolated mutant preview
  npc_showcase.tscn            isolated scavenger preview
  platform.tscn                solid / one-way slab
scripts/
  main_menu.gd                 title screen wiring + title pulse
  player.gd                    movement, state machine, melee, health
  enemy.gd                     shared enemy base
  enemy_spawner.gd             timed random platform spawns
  crawler.gd / flyer.gd        AI
  firearm_mutant.gd            patrol / spot / aim / fire state machine
  alert_marker.gd              pop + fade for the "!"
  acid_glob.gd                 ballistic projectile + splash damage
  acid_splash.gd               code-drawn splash VFX
  missile.gd                   launch, steering, collision, splash
  baked_fx.gd                  sheet animation + auto-free
  baked_fx_data.gd             generated sheet manifest
  sfx.gd                       pooled SFX player (autoload)
  music.gd                     looping ambient track (autoload)
  audio_settings.gd            persisted Music/SFX levels (autoload)
  pause_menu.gd               pause / resume / volume UI
  fx_playground.gd            effect browser UI + preview
  display_fit.gd              integer window auto-fit (autoload)
  level.gd                    level entry: pre-bakes combat FX
  scavenger.gd                 wander / wave / talk NPC
  combat.gd                    hit-stop, shake, sparks (autoload)
  platform.gd / camera_follow.gd / debug_hud.gd / health_hud.gd
resources/                     SpriteFrames for every sheet
assets/character/robot/        hero sheet + previews + import notes
assets/character/enemies/      crawler/flyer sheets + previews
assets/character/firearm_mutant/ mutant + marker + glob + docs
assets/character/scavenger/    NPC sheet + previews + docs
assets/environment/            level backdrop
assets/audio/sfx/              14 generated WAV sound effects
assets/audio/music/            seamless ambient loop
assets/fx/baked/               baked combat effect sheets (muzzle/poof/spark)
assets/projectiles/            missile sheet
tools/bake_fx.gd               dev-time effect baker
addons/pixelfx/                vendored MIT pixel-effect library (LICENSE/NOTICE)
THIRD_PARTY.md                 provenance and licences
docs/art-direction.md          palette, lighting, faction colours
docs/future-plans-questionnaire.md  planning questions for the next milestone
docs/enemy-showcase-*.png      in-engine mutant captures
docs/npc-showcase-*.png        in-engine scavenger captures
```

## Collision layers

| Layer | Use |
|---|---|
| 1 | world / platforms |
| 2 | player body |
| 4 | enemy bodies |
| 8 | NPC bodies (not damageable) |

Enemies collide only with the world (layer 1) and damage the player through their
`ContactArea` (mask 2); the player's `AttackArea` (mask 4) hits enemy bodies. Nothing
physically pushes anything, which keeps contact damage authorable. NPCs sit on
layer 8 so both the attack area and enemy projectiles ignore them.

## Tests

```bash
# title screen: buttons, focus, main-scene setting, START loads the level
godot --headless --path . --script res://tests/test_menu.gd

# controller: falls, lands, jumps, runs, stops
godot --headless --path . --script res://tests/test_character_controller.gd -- res://scenes/player.tscn

# sprites, pivot, clips, input map, animation states, respawn
godot --headless --path . --script res://tests/test_player.gd

# combat + integration: attack, kill, contact, i-frames, death/respawn,
# mutant firing at the player, scavenger interaction

# skills: 7-shell magazine + auto reload, 3 missile pods, homing + splash
godot --headless --path . --script res://tests/test_skills.gd

# spawner: random platform placement, player spacing, 8-enemy cap, timer
godot --headless --path . --script res://tests/test_spawner.gd

# pause: open/freeze, resume, sliders drive the Music bus, ammo/pod labels
godot --headless --path . --script res://tests/test_pause.gd

# playground: registry, pickers, palette/speed, play_effect switching
godot --headless --path . --script res://tests/test_playground.gd
godot --headless --path . --script res://tests/test_combat.gd

# mutant: sheet, senses, "!", firing, splash damage, hurt/death
godot --headless --path . --script res://tests/test_firearm_mutant.gd

# scavenger: sheet, greeting wave, talk pose, wandering
godot --headless --path . --script res://tests/test_scavenger.gd
```

All exit non-zero on failure. `tests/capture_playthrough.gd` drives the level with a
bot for Godot's Movie Maker (`--write-movie … --script …`).
`tests/capture_enemy_showcase.gd` and `tests/capture_npc_showcase.gd` write the
in-engine captures under `docs/`.

## Regenerate

```bash
python3 scripts/build_robot_sheet.py       # hero sheet + JSON + previews
python3 scripts/build_enemies.py           # crawler + flyer sheets
python3 scripts/build_mutant_sheet.py      # mutant + "!" + glob + droplet
python3 scripts/build_scavenger_sheet.py   # scavenger NPC sheet + previews
python3 scripts/build_godot_resources.py   # player SpriteFrames .tres
python3 scripts/build_projectiles.py       # missile sheet + smoke puff
python3 scripts/build_sfx.py               # 15 WAV sound effects
python3 scripts/build_music.py             # 24 s looping ambient track
python3 scripts/build_backdrop.py          # level backdrop
godot --headless --path . --script res://tools/bake_fx.gd   # bake combat FX
godot --headless --path . --import
```

`build_godot_resources.py` also accepts `--sheet`, `--texture` and `--out`; the
asset READMEs under `assets/character/` list the exact commands for the mutant,
marker, glob and scavenger resources.

## Third-party

pixelfx for Godot (MIT) is vendored under `addons/pixelfx`; provenance, commit
and the exact effects used are in `THIRD_PARTY.md`, and the full effect ID list
is in `docs/pixelfx-catalog.md`. Keep its LICENSE/NOTICE with the build.

## Planning

When you have time, fill in `docs/future-plans-questionnaire.md` — vision, run
structure, combat, art/audio, platforms, production and priorities. Answer the
ranking in section 9 first if you only have a few minutes.

## Next

1. **Rooms + doors** — modular room scenes and a seeded run graph.
2. **Death = run over** — currently death respawns in place; wire it to the run reset.
3. **NPC dialogue** — `E` already calls `interact()`; add a dialogue box and shop UI
   and consume the scavenger's `talked_to` signal.
4. **More enemies** — turret and charger, one amber weak point each.
5. **Upgrades** — a dash with a new clip, then damage/health pickups.
6. **Real HUD** — move the debug readout behind a key; add run state.
7. **More music** — combat layer for boss rooms, crossfaded from the ambient loop.
