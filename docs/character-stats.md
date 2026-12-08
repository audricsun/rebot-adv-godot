# Character stats — Abyss Dungeon

Source: designer-supplied **深渊地牢 怪物属性参数表** (pasted 2026-12-08).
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
