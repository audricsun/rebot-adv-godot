# 角色图鉴 / Character Codex

主菜单新增 **角色图鉴** 入口，场景为 `scenes/character_codex.tscn`，
脚本为 `scripts/character_codex.gd`。

主菜单与图鉴均使用中文界面。字体主题为 `resources/cjk_theme.tres`：
优先使用系统 CJK 字体（macOS: Hiragino Sans GB / STHeiti，Windows: 微软雅黑，
其他平台回退到 Arial Unicode MS 等）。正式发行时建议改为随包分发的 CJK 字体，
避免目标系统缺字。

## 功能

- 左侧列表展示 `CharacterStats` 中的全部角色行（18 个），包括旧地牢角色与
  雾隐森林新角色。
- 中间展示角色外形：
  - 骨头人、牛头人、宙斯护卫·枪/刀、变异弓手使用
    `resources/lpc_*_sprite_frames.tres`（LPC 概念稿，另有副手剑/弓/破衣补绘）；
  - 雾影树人、穿云鲤使用自绘 SpriteFrames：
    `resources/mist_treant_sprite_frames.tres`、
    `resources/cloud_carp_sprite_frames.tres`；
  - 树人之王使用用户提供视频的关键帧：
    `resources/tree_king_video_sprite_frames.tres`；
  - 其余角色复用游戏内 SpriteFrames；
  - 创世石使用代码绘制的漂浮巨石 + 草丛；
  - **骨头人**在预览区使用 `scenes/rig/skeleton_rig.tscn` 的骨骼版，
    自动循环 idle → run → attack → death，可直接观察骨骼摆动、挥刀和倒地。
- 右侧展示：
  - 英文名 / 中文名
  - 角色定位（enemy / boss / npc / mount / scene / player）
  - 血量、防御、近战、远程、速度
  - 外观或备注文本
- 下方技能列表：
  - 有设计表 `skills` 的 Boss 直接读取技能行（腐蚀之龙、禁锢之主、树人之王）。
  - 其他角色使用 `SKILLS` 映射表补齐可预览技能。
  - 点击技能按钮会在预览区释放对应 pixelfx 效果；多段技能（玩家超载）会先
    播放 Charge Up，再播放 Thunderclap。
  - 方向性效果根据需求翻转；循环效果预览 2.5 秒后自动释放。

## 入口与操作

- 主菜单：`角色图鉴`
- 返回：`返回` 按钮或 `Esc`
- 预览第一个技能：`J` / `Enter`
- 技能按钮支持鼠标点击

## 效果预加载

- 图鉴打开时调用 `FxLib.preload_all()`，保证 244 个效果脚本已就绪。
- `warm_frames` 默认关闭；完整烘焙所有技能帧需要数十秒，会拖慢图鉴打开。
  需要零首次卡顿时，可在导出面板打开该开关，或只预热少量高频效果。

## 测试

```bash
godot --headless --path . --script res://tests/test_character_codex.gd
```

测试覆盖：18 个角色全部列出、树人之王 5 个技能、玩家技能、创世石自定义
外形、技能效果 ID、超载两段效果、主菜单入口。
