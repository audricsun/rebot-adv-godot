# Character stats — Abyss Dungeon

Source: designer-supplied **深渊地牢 怪物属性参数表** (pasted 2026-12-08),
plus the 雾隐森林 roster dictated on 2026-12-09.
Machine-readable copy: [`data/character_stats.json`](../data/character_stats.json).

| 名称 | Name | Role | 近战 | 防御 | 远程 | 速度 | 血量 | 备注 |
|---|---|---|---:|---:|---:|---:|---:|---|
| 持枪变异者 | Firearm Mutant | enemy | 0 | 100 | 30 | 20 | 100 | ranged rifleman |
| 主角 | SR-7 — the little robot hero | player | 40 | 200 | 80 | 20 | 100 | playable character |
| 爬行者 | Crawler | enemy | 40 | 60 | 0 | 30 | 0 ⚠ | ground melee |
| 飞行者 | Flyer | enemy | 10 | 50 | 10 | 20 | 0 ⚠ | airborne |
| 拾荒者 | Scavenger | npc | 0 | 0 | 0 | 0 | ∞ | trade gems for bread/food to heal |
| 地牢蠕虫 | Dungeon Worm | enemy | 20 | 40 | 0 | 10 | 10 | **new** |
| 腐尸 | Rotting Corpse | enemy | 10 | 0 | 10 | 10 | 30 | **new** |
| 腐蚀之龙 | Corrosive Dragon | mini-boss | 100 | 400 | 50 | 40 | 400 | **new**; defence disappears once depleted |
| 禁锢之主 | Lord of Binding | boss | 180 | 1000 | 100 | 25 | 4000 | **new**; defence disappears once depleted |
| 骨头人 | Skeleton | enemy | 20 | 160 | 0 | 20 | 20 | 雾隐森林; defence permanent once broken |
| 牛头人 | Minotaur | enemy | 50 | 100 | 10 | 20 | 200 | 雾隐森林; defence provisional |
| 宙斯护卫·枪 | Zeus Guard (Spear) | enemy | 30 | 0 | 20 | 20 | 260 | shield: takes 80% less, cannot attack |
| 宙斯护卫·刀 | Zeus Guard (Blades) | enemy | 60 | 0 | 30 | 20 | 200 | always takes 20% less |
| 创世石 | Creation Stone | scene | 0 | 0 | 0 | 0 | ∞ | invulnerable; fruit / heal point |
| 雾影树人 | Mist Treant | enemy | 20 | 0 | 10 | 20 | 100 | disguises as a tree |
| 穿云鲤 | Cloud Carp | mount | 1 | 0 | 0 | 20 | 50 | water-only mount; HP provisional |
| 变异弓手 | Mutant Archer | enemy | 10 | 0 | 30 | 30 | 100 | 3 s red-line aim |
| 树人之王 | Tree King | boss | 10 | 30 | 130 | 25 | 6000 | 雾隐森林 boss; 2 phases |

## Appearance — 样貌特点

### 地牢蠕虫 / Dungeon Worm

**中文：** 形似面包虫，头大身细，无眼睛，只有一张大嘴，贴地蠕动前进；爬到人物前方会张开大嘴停顿 1 秒，再完成咬击。

**English:** Resembles a mealworm: a big head and a thin body, no eyes, just one
large mouth, crawling forward low along the ground. When it reaches the front of
the character it opens its mouth wide and pauses for 1 second, then completes
the bite.

### 腐尸 / Rotting Corpse

**中文：** 干瘦没有多余皮肉，无眼睛，全身绿色并缠绕海藻类物体，体表长有红色肿瘤；背部插一把铁剑，身上只残留少量破损衣物。

**English:** Gaunt with no excess flesh and no eyes; its body is entirely green
and wrapped in seaweed-like growths, with red tumours on its surface. An iron
sword is stuck in its back, and only a few tattered scraps of clothing remain on
it.

### 腐蚀之龙 / Corrosive Dragon

*Also called 腐食之龙 in the recording — the same unit.*

**中文：** 整体类似西方火龙，头顶长神龙的角，体表覆盖黑色鳞片，一只眼睛空洞无物；身上多处明显伤口，翅膀破损如破旗，一只脚断裂，背部插一把亮光大宝剑；尾巴末端一撮毛缠满脏污杂物。

**English:** Overall like a Western fire dragon, with divine-dragon horns on its
head, black scales covering its body, and one eye hollow and empty; many obvious
wounds across its body, wings torn like tattered flags, one leg broken off, and
a glowing greatsword stuck in its back; a tuft of hair at the tip of its tail is
tangled with dirt and debris.

### 禁锢之主 / Lord of Binding

**中文：** 整体为巨大的绿色海藻球状，体表炸起杂乱杂毛，身体中间长一颗黑瞳血红色大眼，四周持续冒红光；被四条大锁链锁住，移动时锁链同步跟随。

**English:** Overall a giant green seaweed sphere, with messy bristles sticking
out all over its surface; a single large blood-red eye with a black pupil grows
in the middle of its body, and red light continuously radiates around it; it is
bound by four large chains that follow it as it moves.

## Boss skills

Both bosses keep their skill list in `data/character_stats.json`. Damage is per
contact, hit or explosion, exactly as supplied by the designer.

### 腐蚀之龙 / Corrosive Dragon (mini-boss)

| 技能 | Skill | Damage | Effect |
|---|---|---:|---|
| 利爪抓击 | Claw Swipe | 100 | Melee claw swipe. |
| 腐蚀吐息 | Corrosive Breath | 50 | Fly from one end of the map to the other, continuously breathing fire at the ground. Fire contact 50; the fire burns briefly and leaves a ground marker. After landing, a fire pillar erupts at each marker and vanishes; pillar contact 50. |
| 飞扑跳 | Pounce | 100 | Leap into the air, show an indicator line, then pounce along it; contact 100. |

### 禁锢之主 / Lord of Binding (boss)

| 技能 | Skill | Damage | Effect |
|---|---|---:|---|
| 重锤轰击 | Hammer Strike | 200 | Heavy melee slam in a short arc in front. |
| 腐尸召唤 | Corpse Summon | — | Summon 6 × 腐尸 (Rotting Corpse). |
| 残影冲撞 | Afterimage Charge | 180 direct / 20 afterimage | Charge forward with four chains, leaving afterimages along the path; all afterimages explode 3 seconds after the charge. Direct body hit 180, afterimage explosion 20. |
| 激光眼 | Laser Eye | 50 | Pick several random positions on the map and fire lasers from the eye; laser contact 50. |
| 血色光球 | Blood Orb | 100 | The eye enlarges and fires a red orb; orb explosion 100. |

## 雾隐森林 / Mist-Hidden Forest

### Appearance — 样貌特点

- **骨头人 / Skeleton** — 一具骷髅，手持一把生锈的铁刀。
- **牛头人 / Minotaur** — 牛头人身，穿粗糙铠甲，黑色裤子系红色腰带，手持一把沾血的大斧。
- **宙斯护卫·枪 / Zeus Guard (Spear)** — 步行骑士，镶金铠甲，十字架披风；一手大盾（金色十字架），一手金头长枪，戴西式骑士头盔，不露脸。
- **宙斯护卫·刀 / Zeus Guard (Blades)** — 同款铠甲，肌肉更明显，双手各持一把镶金大宝剑。
- **创世石 / Creation Stone** — 一块漂浮在场景中的巨大石头，顶部有草丛；不主动攻击。
- **雾影树人 / Mist Treant** — 黑色树枝，只能看见两只黄色眼睛；不攻击时像一棵普通树。
- **穿云鲤 / Cloud Carp** — 吉祥的鲤鱼，鳍和尾巴由云构成，红色眼睛；只能在水里移动。
- **变异弓手 / Mutant Archer** — 破破烂烂的衣服，看不见脸；生锈的铁弓，黑色破烂披风。
- **树人之王 / Tree King** — 约 5 个玩家高的巨树，后背长满草叶，尾巴像树；一只手是钢铁大炮，另一只是木质尖爪；地包天、黄眼，胸口有树根漩涡。

### Boss skills — 树人之王

| 技能 | Skill | Damage | Effect |
|---|---|---:|---|
| 光波 | Light Wave | 130 | Crouches at one end and fires a low horizontal wave; jump onto a floating platform to avoid it. |
| 爪击 | Claw Grab | 10 | Short-range wooden claw strike. |
| 炸弹 | Bomb Spit | 40 | Spits bombs that land at random spots and explode. |
| 树根突刺 | Root Spikes | 60 | Four holes open, then after 3 seconds giant roots thrust upward. |
| 黑爪 | Black Claw | 100 | Phase 2 only: the chest vortex opens and a huge black claw grabs at the arena. |

### 雾隐森林 rules

- **骨头人**、**牛头人** use a depletable defence pool; broken defence is permanent.
- **宙斯护卫·枪** has no pool: while its shield is up it cannot attack and takes 80% less damage.
- **宙斯护卫·刀** has no pool: it always takes 20% less damage.
- **创世石** is invulnerable. Its fruit deals 20% max HP to the player, instantly kills normal/elite monsters, and the player can sit on top to heal 1 HP/s without becoming invulnerable.
- **雾影树人** reveals when the player is close or it is hit.
- **穿云鲤** is a water-only mount; press `I` nearby to ride, and it cannot leave water.
- **变异弓手** locks a line for 3 seconds; stepping off the red line avoids the arrow.
- **树人之王** enters phase 2 at 50% HP and unlocks Black Claw.

## How the engine maps the sheet

Implemented by `CharacterStats` (`scripts/character_stats.gd`, autoload) and
`DefensePool` (`scripts/defense_pool.gd`). The **主角** row drives
`scenes/player.tscn` — it *is* SR-7, the little robot the player controls.

- **Health / defence / attacks** are used directly. The player is 100 HP + 200
  defence; 防御 soaks damage before HP and a broken pool stays broken.
- **Speed** is a rating, not px/s. The hero's sheet speed (20) is pinned to the
  existing 118 px/s run speed, giving `px/s = rating × 5.9`.
- **Ranged attack** is split by the player's weapon: shotgun pellets carry
  `80 / 6 ≈ 13` damage each, the missile carries `40` direct + `20` splash.
- **Crawler / Flyer 0 HP** is treated as a missing value (fallback 2 / 1 HP) and
  stays flagged in `data/character_stats.json`. Please confirm the intended HP.
- **拾荒者 (Scavenger)** is non-combat with infinite health; its gem-for-food
  healing shop is still a planned feature (see README "Next").
- **百分比减伤** is stored as `damage_reduction` (blade guard 0.2) or
  `shield_damage_reduction` (spear guard 0.8). It is applied before the
  depletable defence pool and is separate from `DefensePool`.
- **无敌场景单位** uses `invulnerable: true` (Creation Stone): it can be hit
  and plays feedback, but never loses health.
- **Boss 阶段** uses `phase_threshold` (Tree King 0.5). Skill rows also carry
  `phase: 2` for abilities that only unlock in the second phase.
- **坐骑** uses `role: "mount"`; the Cloud Carp is not in the `enemies` group.
