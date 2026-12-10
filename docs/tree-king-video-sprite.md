# 树人之王 — 视频关键帧 Sprite

源素材：用户提供的 `fti_inmv6wsgt5llxp26_6cd1bb58136f3647f0a4930b4d6d2975_video_MiniMax_H3_11337200_00001_.mp4`
（5.17 秒，1248×864，H.264）。

## 处理流程

1. 用 AVFoundation 均匀提取 **25 个关键帧**（约 0.215 秒间隔）。
2. 对薄荷绿背景做洪水填充抠图，并用首帧角色遮罩去掉背景放射光、脚下绿光和右下角水印。
3. 以角色包围盒统一裁剪，等比缩放到 **240×200**，保持脚底贴底。
4. 生成动画：
   - `idle`：25 帧循环
   - `walk`：13 帧循环
   - `bolt` / `hammer` / `summon`：各 5 帧
   - `hurt`：1 帧红白闪
   - `death`：3 帧压扁/变暗
5. 输出：
   - `assets/character/tree_king_video/tree-king-video-sheet.png`
   - `assets/character/tree_king_video/tree-king-video-sheet.json`
   - `resources/tree_king_video_sprite_frames.tres`

## 使用位置

- 游戏：`scenes/tree_king.tscn`
- 图鉴：`scripts/character_codex.gd` 的 `tree_king` 预览
- 竞技场 BossSlot 左移到 `(300, 220)`，避免炮臂被右边界裁切

## 说明

源视频带有白色雾气和少量背景放射线，抠图时保留了脚边白雾作为角色演出的一部分；
如果需要更干净的正式版，可以再手工擦除肩部少量白色射线。
