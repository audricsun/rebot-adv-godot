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
`Esc` to quit. **WUYIN FOREST** opens the second map, **CHARACTER CODEX** shows
all 18 characters and previews their skills, **FX PLAYGROUND** opens the effect
browser, and **BOSS: DRAGON** / **BOSS: LORD** jump straight into the two sealed
boss arenas.

**In game** — `A`/`D` or arrows to move, **double-tap left/right to dash**,
`Space`/`W`/`Up` to jump (hold for height), **jump a second time in the air and
keep holding to fire the booster**, `J` / gamepad **X** to attack,
**`K` / LB** for the shotgun, **`U` / RB** for the homing missile,
**`I` for the overload blast** (or mount/dismount when next to the Cloud Carp),
**`H` for a grenade**, `E` / gamepad **Y** to talk to the scavenger,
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

![boss arena — corrosive dragon](docs/boss-arena-dragon.png)

![boss arena — lord of binding](docs/boss-arena-lord.png)

- **Title screen** (`scenes/main_menu.tscn`) — Robot Adventure logo, `START GAME`,
  **FX PLAYGROUND**, **BOSS: DRAGON**, **BOSS: LORD** and `QUIT`, navigated
  with `W`/`S` (or arrows/gamepad) and confirmed with `J` (or Enter/Space),
  the hero idling beside the menu.
- **Boss arenas** (`scenes/boss_arena_dragon.tscn` / `boss_arena_lord.tscn`) —
  sealed one-screen rooms with a locked camera, walls, a boss **HP + 防御 bar**
  at the top, and a `BOSS DEFEATED` banner that returns to the menu. The base
  `boss_arena.tscn` takes any `boss_scene`, so more bosses can reuse it.
- **FX playground** (`scenes/fx_playground.tscn`) — browse all 244 pixelfx
  effects: category/effect pickers, 20 palette presets, speed, flip, stock-actor
  toggle, replay and Esc-to-menu. Shortcuts: `N`/`B` effect, `P` palette,
  `F` flip, `R` replay.
- **Display** — 448×252 canvas (~70% world scale) with integer auto-fit to the
  monitor and centring; UI and gameplay share the same crisp scale.
- **pixelfx effects** — vendored MIT library (`addons/pixelfx`, 244 effects)
  plus three project-authored attacks in `addons/pixelfx/fx/custom/`.
  Every gameplay effect used by the player, Wuyin enemies, Boss and environment
  is baked once at dev time into `assets/fx/baked/` by `tools/bake_fx.gd`;
  `FxLib` plays those sprite sheets first, so there is no runtime bake and no
  first-use hitch. The FX playground and rare unbaked codex previews still use
  the live library.
- **Player** (`scripts/player.gd`) — acceleration/friction, coyote time, jump
  buffering, variable jump height, landing squash, pit respawn, and a
  **double-jump booster** that burns fuel while jump is held and refills 3 s
  after the tank empties. **100 HP plus a
  depletable 200-point 防御 pool**, 0.85 s i-frames with a blink, knockback,
  death → respawn.
- **Melee** — 26×18 hitbox in front, active 0.06–0.17 s into the swing, **40
  damage**, one hit per enemy per swing, small forward lunge. Cyan crescent on
  the strike frame.
- **Skills** — `K` fires a **shotgun** blast: 6 hitscan pellets in a ±15°
  spread, 150 px, **13 damage each (~80 total)**, 0.45 s between shells, with
  the pixelfx `projectiles/muzzle-shotgun` flash baked into the shot. The
  magazine holds **7 shells** and **auto-reloads** in 1.3 s when empty. `U`
  launches a **computed homing missile**: preloaded sprite + smoke trail,
  straight up then steering toward the nearest enemy with a turn rate,
  exploding for **40 direct + 20 splash**. You carry **3 missile pods**, each
  on its own 3 s recharge, so you can fire a quick three-missile burst then
  wait for them to come back one at a time.
- **Audio** — 15 synthesised SFX (jump, swing, hit, hurt, enemy hurt/death,
  shotgun, laser charge/fire, missile launch, explosion, mutant glob, splash,
  UI) played
  through a pooled `Sfx` autoload on a dedicated SFX bus.
- **Enemies** (`scripts/enemy.gd` + per-enemy scripts). All stats come from the
  designer sheet in `data/character_stats.json`; 防御 is a depletable pool that
  soaks damage before HP.
  - **Crawler** — 2 HP (sheet says 0; treated as missing), 60 defence, 40
    contact damage; patrols, charges within 110 px, turns at walls and ledges.
  - **Flyer** — 1 HP (sheet says 0; treated as missing), 50 defence, 10 damage;
    hovers around its spawn, swoops at the player within 150 px, drifts home.
  - Both: contact damage, hurt stun, baked hurt flash, collapse death clip.
  - **Firearm Mutant** (`scripts/firearm_mutant.gd`) — 100 HP, 100 defence,
    30 ranged. Patrol/spot/aim/fire state machine, `!` reaction, arcing
    blue-liquid glob. Keeps the same `take_damage(amount, from_dir)` contract.
  - **Dungeon Worm** (`scripts/dungeon_worm.gd`) — 10 HP, 40 defence, 20 melee.
    Slow ledge patrol; stops, opens its maw for **1 second**, then bites.
  - **Rotting Corpse** (`scripts/corpse.gd`) — 30 HP, 0 defence, 10 melee and
    10 ranged. Gaunt, seaweed-wrapped shambler with an iron sword in its back;
    spits a short acid glob and turns at ledges.
  - **Corrosive Dragon** (`scripts/corrosive_dragon.gd`, mini-boss) — 400 HP,
    400 defence, 100 melee, 50 ranged. **Claw Swipe** (100), **Corrosive
    Breath** (fire 50, then fire-pillar 50) and **Pounce** (100); its defence
    is gone permanently once broken.
  - **Lord of Binding** (`scripts/binding_lord.gd`, boss) — 4000 HP, 1000
    defence, 180 melee, 100 ranged. **Hammer Strike** (200), **Corpse Summon**
    (6), **Afterimage Charge** (180 direct / 20 afterimage after 3 s),
    **Laser Eye** (50) and **Blood Orb** (100).
  - **Spawner** (`scripts/enemy_spawner.gd`) — weighted random crawler / flyer /
    mutant / worm / corpse spawns on platform tops (flyers above them), never
    within 130 px of the player, with a poof telegraph and a cap of 10 of its
    own spawns (hand-placed enemies do not count). Bosses are hand-placed, not
    random.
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
- **HUD** — 100 HP **health bar** with a 200-point **defence bar** beneath it,
  **shotgun shell and missile-pod icons** (dim slots for spent ammo, reload and
  recharge timers) and a bottom-centre **booster fuel gauge** with a 3 s refill
  countdown, plus **FPS + frame time** (right, colour-coded) and the
  clip/velocity debug readout.
- **Level** — 1280×360, solid ground, three pits, nine **one-way** ledges, generated
  dungeon backdrop, smoothed follow camera with limits. Population: 9 hand-placed
  enemies (3 crawlers, 2 flyers, 2 firearm mutants, 1 dungeon worm, 1 rotting
  corpse) plus the scavenger vendor after the first pit. A **timed spawner**
  drops a random enemy onto a random platform every 7 s (after a 6 s opening
  grace) and keeps at most 10 of its own spawns alive, so the level keeps
  pressure on without flooding the screen.
- **Art** — player, crawler, flyer, firearm mutant, scavenger, dungeon worm,
  rotting corpse, corrosive dragon and binding lord sheets, all procedural in
  one palette with amber/acid emissive accents. The mutant ships a separate `!`
  marker, acid glob and droplet; the scavenger has idle/walk/talk/wave clips.
  `scenes/dungeon_showcase.tscn` shows all four new characters in-engine.

## Character stats

The designer's **深渊地牢 怪物属性参数表** is the single source of truth:
[`data/character_stats.json`](data/character_stats.json), with a readable table
in [`docs/character-stats.md`](docs/character-stats.md). `CharacterStats`
(`scripts/character_stats.gd`, autoload) loads it at boot.

| 名称 | Name | HP | 防御 | 近战 | 远程 | 速度 |
|---|---|---:|---:|---:|---:|---:|
| 主角 | SR-7 (our little robot hero) | 100 | 200 | 40 | 80 | 20 |
| 持枪变异者 | Firearm Mutant | 100 | 100 | 0 | 30 | 20 |
| 爬行者 | Crawler | 0 → 2* | 60 | 40 | 0 | 30 |
| 飞行者 | Flyer | 0 → 1* | 50 | 10 | 10 | 20 |
| 地牢蠕虫 | Dungeon Worm | 10 | 40 | 20 | 0 | 10 |
| 腐尸 | Rotting Corpse | 30 | 0 | 10 | 10 | 10 |
| 腐蚀之龙 | Corrosive Dragon | 400 | 400 | 100 | 50 | 40 |
| 禁锢之主 | Lord of Binding | 4000 | 1000 | 180 | 100 | 25 |
| 拾荒者 | Scavenger | ∞ | 0 | 0 | 0 | 0 |

`*` The sheet lists 0 HP for Crawler and Flyer. The adapter treats that as a
missing value and keeps their previous HP; the warning stays in the JSON so the
designer can correct it. **速度** is a rating: 20 maps to the hero's 118 px/s,
so the conversion is `rating × 5.9`. **防御** is a depletable pool — damage
chews through it before HP, and a broken pool stays broken (the sheet's
"防御被打光之后，防御消失").

The same JSON now carries the designers' **样貌特点 (appearance)** for the
dungeon worm, corpse, corrosive dragon and Lord of Binding — exact Chinese text
plus an English translation (`appearance_zh` / `appearance_en`). It also holds
the full **boss skill** lists. Readable versions with every damage/effect are in
the Appearance and Boss skills sections of
[`docs/character-stats.md`](docs/character-stats.md).

- **腐蚀之龙 (Corrosive Dragon)** — Claw Swipe (100), Corrosive Breath (fire 50
  / pillar 50) and Pounce (100).
- **禁锢之主 (Lord of Binding)** — Hammer Strike (200), Corpse Summon (6 ×
  corpse), Afterimage Charge (180 direct / 20 per afterimage), Laser Eye (50)
  and Blood Orb (100).

## Structure

```
project.godot                  main scene, input map, combat/stat autoloads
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
  dungeon_worm.tscn            ground burrower
  corpse.tscn                  shambling ranged fodder
  corrosive_dragon.tscn        mini-boss
  binding_lord.tscn            boss
  dungeon_showcase.tscn        all four new characters in one scene
  boss_arena.tscn              reusable sealed boss room + locked camera
  boss_arena_dragon.tscn       dragon arena instance
  boss_arena_lord.tscn         lord arena instance
  level_wuyin_forest.tscn      second map with water, fog and 8 regulars
  boss_arena_tree_king.tscn    Tree King arena with floating platforms
  tree_king.tscn               6000 HP / two-phase boss
  character_codex.tscn         all-character codex + skill effect previews
  level_next_placeholder.tscn  "TO BE CONTINUED" after the boss door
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
  character_stats.gd           stat-sheet loader (autoload)
  defense_pool.gd              depletable defence value object
  dungeon_worm.gd              ledge patrol + lunge
  corpse.gd                    shambler + acid spit
  corrosive_dragon.gd          hover / dive / acid-fan mini-boss
  binding_lord.gd              boss state machine + Hammer Strike / Corpse Summon
  skeleton.gd / minotaur.gd    Wuyin basic + axe-throwing brute
  zeus_guard.gd                spear shield / blade wave variants
  mist_treant.gd               camo treant + fruit
  mutant_archer.gd             3-second red-line aim
  cloud_carp.gd                water-only rideable mount
  creation_stone.gd            invulnerable fruit / heal point
  tree_king.gd                 two-phase boss + 5 skills
  simple_projectile.gd         shared axe/spear/wave/fruit/arrow projectile
  tree_king_*.gd               light wave / bomb / root spike / black claw
  fog_layer.gd / water_zone.gd forest fog and water volumes
  scene_door.gd                interactable portal
  boss_arena.gd                arena wiring, victory flow, boss spawn
  boss_hud.gd                  boss HP + defence bar
  combat.gd                    hit-stop, shake, sparks (autoload)
  platform.gd / camera_follow.gd / debug_hud.gd / health_hud.gd
data/character_stats.json      designer stat sheet (source of truth)
resources/                     SpriteFrames for every sheet
resources/lpc_*_sprite_frames  adopted LPC concept frames (7 Wuyin units)
samples/lpc/wuyin-forest/      LPC concept sheets + credits + licences
assets/character/robot/        hero sheet + previews + import notes
assets/character/enemies/      crawler/flyer sheets + previews
assets/character/firearm_mutant/ mutant + marker + glob + docs
assets/character/scavenger/    NPC sheet + previews + docs
assets/character/dungeon_worm/ worm sheet + preview
assets/character/corpse/       corpse sheet + preview
assets/character/corrosive_dragon/ dragon sheet + preview
assets/character/binding_lord/ boss sheet + preview
assets/environment/            level backdrop
assets/audio/sfx/              14 generated WAV sound effects
assets/audio/music/            seamless ambient loop
assets/fx/baked/               baked combat effect sheets (muzzle/poof/spark)
assets/projectiles/            missile sheet
tools/bake_fx.gd               dev-time effect baker
addons/pixelfx/                vendored MIT pixel-effect library (LICENSE/NOTICE)
THIRD_PARTY.md                 provenance and licences
docs/art-direction.md          palette, lighting, faction colours
docs/character-stats.md        readable version of the designer stat sheet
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

# combat + integration: attack, kill, contact, defence, i-frames,
# death/respawn, mutant firing at the player, scavenger interaction
godot --headless --path . --script res://tests/test_combat.gd

# stat sheet: every row, speed conversion, 0-HP fallbacks, boss skills
godot --headless --path . --script res://tests/test_character_stats.gd

# new regulars + mini-boss: sheets, defence, worm 1 s tell, legacy dragon API
godot --headless --path . --script res://tests/test_dungeon_enemies.gd

# dragon: claw 100, fire/pillar 50, pounce 100, hazard cleanup
godot --headless --path . --script res://tests/test_dragon_skills.gd

# boss: 4000 HP / 1000 defence, hammer, summon, charge, laser, orb
godot --headless --path . --script res://tests/test_binding_lord.gd
godot --headless --path . --script res://tests/test_lord_skills.gd

# arenas: inherited scenes, locked camera, boss HUD, victory banner
godot --headless --path . --script res://tests/test_boss_arena.gd

# 雾隐森林: regular roster, mounts, creation stone, archer, guards
godot --headless --path . --script res://tests/test_wuyin_enemies.gd
godot --headless --path . --script res://tests/test_cloud_carp.gd
godot --headless --path . --script res://tests/test_creation_stone.gd
godot --headless --path . --script res://tests/test_zeus_guard.gd
godot --headless --path . --script res://tests/test_mutant_archer.gd
godot --headless --path . --script res://tests/test_wuyin_forest.gd
godot --headless --path . --script res://tests/test_wuyin_completion.gd
godot --headless --path . --script res://tests/test_wuyin_playthrough.gd
godot --headless --path . --script res://tests/test_player_mount.gd
godot --headless --path . --script res://tests/test_fog_water.gd
godot --headless --path . --script res://tests/test_character_codex.gd
godot --headless --path . --script res://tests/test_lpc_samples.gd
godot --headless --path . --script res://tests/test_custom_art.gd
godot --headless --path . --script res://tests/test_skeleton_rig.gd
godot --headless --path . --script res://tests/test_fx_library.gd
godot --headless --path . --script res://tests/test_custom_fx.gd
godot --headless --path . --script res://tests/test_fx_environment.gd
godot --headless --path . --script res://tests/test_effect_ids.gd

# Tree King: 6000 HP, 30 defence, phase 2, 5 skills, victory door
godot --headless --path . --script res://tests/test_tree_king.gd
godot --headless --path . --script res://tests/test_tree_king_playthrough.gd

# skills: 7-shell magazine + auto reload, 3 missile pods, homing + splash
godot --headless --path . --script res://tests/test_skills.gd

# spawner: random platform placement, player spacing, 10-enemy cap, timer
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
`tests/capture_main_menu.gd`, `tests/capture_enemy_showcase.gd`,
`tests/capture_npc_showcase.gd` and `tests/capture_boss_arena.gd` write the
in-engine captures under `docs/`.

## Regenerate

```bash
python3 scripts/build_robot_sheet.py       # hero sheet + JSON + previews
python3 scripts/build_enemies.py           # crawler + flyer sheets
python3 scripts/build_mutant_sheet.py      # mutant + "!" + glob + droplet
python3 scripts/build_scavenger_sheet.py   # scavenger NPC sheet + previews
python3 scripts/build_dungeon_enemies.py   # worm/corpse/dragon/boss sheets
python3 scripts/build_godot_resources.py   # player SpriteFrames .tres
python3 scripts/build_projectiles.py       # missile sheet + smoke puff
python3 scripts/build_sfx.py               # 15 WAV sound effects
python3 scripts/build_music.py             # 24 s looping ambient track
python3 scripts/build_backdrop.py          # level backdrop
godot --headless --path . --script res://tools/bake_fx.gd   # bake combat FX
godot --headless --path . --import
```

`build_godot_resources.py` also accepts `--sheet`, `--texture` and `--out`, e.g.
for the new sheets:

```bash
python3 scripts/build_godot_resources.py \
  --sheet assets/character/binding_lord/binding-lord-sheet.json \
  --texture res://assets/character/binding_lord/binding-lord-sheet.png \
  --out resources/binding_lord_sprite_frames.tres
```

The asset READMEs under `assets/character/` list the exact commands for the
mutant, marker, glob, scavenger and dungeon resources.

## Third-party

pixelfx for Godot (MIT) is vendored under `addons/pixelfx`; provenance, commit
and the exact effects used are in `THIRD_PARTY.md`, and the full effect ID list
is in `docs/pixelfx-catalog.md`. Keep its LICENSE/NOTICE with the build.

## Planning

When you have time, fill in `docs/future-plans-questionnaire.md` — vision, run
structure, combat, art/audio, platforms, production and priorities. Answer the
ranking in section 9 first if you only have a few minutes.

## 雾隐森林 / Mist-Hidden Forest

The second map is a brighter, quieter forest with intermittent fog, a water
route and a multi-phase boss. Enter it from the main menu's **WUYIN FOREST**
button. Skeleton, Minotaur, the two Zeus Guards and Mutant Archer use the LPC
concept sprites from `samples/lpc/wuyin-forest/`; Mist Treant, Cloud Carp and
Creation Stone use the project's own procedural art, and Tree King uses
keyframes extracted from the supplied concept video. See
`THIRD_PARTY.md` for the LPC share-alike licences. The main menu's
**CHARACTER CODEX** previews every character and lets you click each skill to
play its pixelfx effect.

- **骨头人 / Skeleton** — 20 HP, 160 defence, rusty blade.
- **牛头人 / Minotaur** — 200 HP, throws its blood axe for 10.
- **宙斯护卫·枪 / Spear Guard** — shield reduces damage by 80% and stops it
  attacking; hurls a returning spear for 20.
- **宙斯护卫·刀 / Blade Guard** — always takes 20% less damage; fires a
  30-damage sword wave.
- **创世石 / Creation Stone** — invulnerable floating rock. Fruit deals 20% max
  HP and instantly kills normal/elite monsters; sit in the grass on top to heal
  1 HP/s (not invulnerable).
- **雾影树人 / Mist Treant** — disguises as a tree, reveals when you get close
  or hit it.
- **穿云鲤 / Cloud Carp** — water-only mount. Press `I` nearby to ride.
- **变异弓手 / Mutant Archer** — aims for 3 seconds and paints a red line;
  step off the line to dodge.
- **树人之王 / Tree King** — 6000 HP, 30 defence, two phases. Light Wave 130,
  Claw 10, Bombs 40, Root Spikes 60 after a 3-second tell, and a phase-two
  Black Claw for 100. Defeat it to open the door to the next (placeholder) map.

Run the focused checks:

```bash
godot --headless --path . --script res://tests/test_wuyin_enemies.gd
godot --headless --path . --script res://tests/test_wuyin_forest.gd
godot --headless --path . --script res://tests/test_wuyin_completion.gd
godot --headless --path . --script res://tests/test_tree_king.gd
godot --headless --path . --script res://tests/test_boss_arena.gd
godot --headless --path . --script res://tests/test_character_codex.gd
godot --headless --path . --script res://tests/test_lpc_samples.gd
godot --headless --path . --script res://tests/test_custom_art.gd
godot --headless --path . --script res://tests/test_skeleton_rig.gd
godot --headless --path . --script res://tests/test_fx_library.gd
godot --headless --path . --script res://tests/test_custom_fx.gd
```

## Next

1. **Rooms + doors** — modular room scenes and a seeded run graph.
2. **Death = run over** — currently death respawns in place; wire it to the run reset.
3. **NPC dialogue + gem shop** — `E` already calls `interact()`; add a dialogue
   box and consume the scavenger's `talked_to` signal. Drop gems from kills and
   spend them on bread/food to restore HP (the sheet's scavenger note).
4. **Boss rush / more patterns** — chain the two arenas with a shared run state,
   and add another phase to 禁锢之主 below 50% HP.
5. **Upgrades** — a dash with a new clip, then damage/health pickups.
6. **Real HUD** — move the debug readout behind a key; add run state.
7. **More music** — combat layer for boss rooms, crossfaded from the ambient loop.
