# 雾隐森林 — 效果库接入方案

> 本文记录战斗、角色能力、敌人技能与环境分别绑定哪个 pixelfx 效果，
> 以及场景加载时的预加载策略。效果 ID 均来自
> [`docs/pixelfx-catalog.md`](pixelfx-catalog.md)。

## 1. 加载与播放

- `FxLib`（`scripts/fx_library.gd`，autoload）负责访问 244 个库效果和 3 个自写攻击效果。
- **游戏内会出现的战斗/环境效果已经在开发期烘焙成 PNG 序列**：
  - 生成工具：`tools/bake_fx.gd`；
  - 输出：`assets/fx/baked/*.png` + `scripts/baked_fx_data.gd`；
  - `FxLib.play()` / `loop_effect()` 优先走 `Combat.baked_fx()`，运行时不再
    逐帧模拟，也不会在第一次释放技能时卡顿。
- 进入场景时仍调用 `FxLib.preload_all()` 加载全部 244 个效果脚本；
  环境循环只保留镜头附近的实例（`wuyin_fx_environment.gd` 做距离裁剪）。
- `warm_frames` 只用于尚未离线烘焙的效果（例如图鉴里临时点开的冷门效果），
  默认关闭。
- 单次效果：`FxLib.play(id, pos, parent, flip, scale, options, z)`。
- 循环效果：`FxLib.loop_effect(...)`，由调用方负责释放。
- 所有调用都通过 `get_node_or_null("/root/FxLib")` 保护，测试环境缺少
  autoload 时不会报错。

## 2. 玩家

| 行为 | 效果 | 说明 |
|---|---|---|
| 出场 / 死亡重生 | `spawn/respawn-beam` | 角色脚下播放重生光柱 |
| 双击左右冲锋 | `moves/dash-strike` | 冲锋开始时播放，按方向翻转 |
| I 超载爆炸 | `lightning/charge-up` → `lightning/thunderclap` | 先蓄力，约 0.7 秒后雷击并结算范围伤害 |
| H 手雷 | `explosions/grenade` | 手雷落地/引信结束时播放并结算范围伤害 |
| 喷射背包（后续补充） | `scifi/jetpack` | 推进时循环，停止推进后释放 |

> I 键在靠近穿云鲤或骑乘时仍然是上/下坐骑；只有不在坐骑交互范围时
> 才触发超载爆炸。

## 3. 敌人技能

| 单位 | 时机 | 效果 |
|---|---|---|
| 骨头人 | 近战挥刀 | `melee/sword-slash` |
| 牛头人 | 投斧蓄力/投出 | `melee/heavy-cleave`、`projectiles/cannonball` |
| 宙斯护卫·枪 | 举盾 | `impacts/shield-block` |
| 宙斯护卫·枪 | 投枪 | `melee/thrust` |
| 宙斯护卫·刀 | 双刀斩 / 剑气 | `melee/double-slash`、`custom/prismatic-cleave` |
| 雾影树人 | 现形 / 近战 / 果实 | `nature/leaf-storm`、`custom/thorn-lash` |
| 变异弓手 | 放箭 | `moves/arrow-shot`、`projectiles/arrow` |
| 穿云鲤 | 水面待机 / 骑乘 | `water/ripples`（循环）、`water/splash` |
| 创世石 | 掉落果实 / 回血 | `nature/leaf-storm`、`holy/heal` |
| 树人之王 | 二阶段 | `shadow/dark-explosion` |
| 树人之王 | 光波 | `arcane/arcane-beam` |
| 树人之王 | 爪击 | `melee/claw-swipe` |
| 树人之王 | 炸弹 | `explosions/grenade` |
| 树人之王 | 树根突刺 | `custom/root-eruption` |
| 树人之王 | 黑爪 | `shadow/grasping-hands` |
| 树人之王 | 死亡 | `explosions/big-explosion` |

## 4. 环境

| 区域 | 效果 | 方式 |
|---|---|---|
| 森林全局 | `weather/fog` | 多层循环雾 |
| 林地 | `weather/fireflies` | 夜间萤火 |
| 林地 | `weather/falling-leaves` | 落叶 |
| 水域 | `water/ripples` | 水面波纹 |
| 创世石附近 | `nature/leaf-storm` | 环绕落叶 |
| 营地/遗迹 | `fire/campfire`、`fire/torch` | 静态火光 |
| Boss 竞技场 | `weather/fog`、`weather/fireflies`、`weather/falling-leaves`、`nature/leaf-storm` | 场地氛围 |

## 5. 自写攻击效果

在 `addons/pixelfx/fx/custom/` 基于库的 `Px` 绘制原理新增：

| 效果 ID | 用途 | 表现 |
|---|---|---|
| `custom/thorn-lash` | 雾影树人近战 | 带刺藤蔓抽击、叶片与荆棘飞散 |
| `custom/prismatic-cleave` | 宙斯护卫·刀剑气 | 金/青/玫三色新月剑气 |
| `custom/root-eruption` | 树人之王树根突刺 | 地面裂开、四根巨根依次冲出 |

这些效果同样通过 `tools/bake_fx.gd` 离线烘焙，运行时走 `Combat.baked_fx()`。

## 6. 角色图鉴与精灵

- 主菜单 **CHARACTER CODEX** 使用同一套效果库：点击技能按钮会播放对应效果。
- 雾隐森林的 7 个人形单位已切换到
  `resources/lpc_*_sprite_frames.tres`（LPC 概念稿）；创世石与穿云鲤保留
  程序化占位。
- LPC 素材的授权与署名见 `THIRD_PARTY.md` 和
  `samples/lpc/wuyin-forest/license-summary.txt`。

## 7. 测试

- `tests/test_fx_library.gd`：244 个效果全部加载、预热、单次/循环播放。
- `tests/test_fx_environment.gd`：环境节点生成与全量加载。
- 各敌人/Boss 测试继续验证原有数值与技能，同时场景加载不报错。
- `tests/test_wuyin_completion.gd`：验证从出生点到 Boss 门可以真实走通。
