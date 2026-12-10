# Skeleton 骨骼拆解（概念验证）

把一张 Nano Banana 生成的概念立绘拆成刚性部件，绑到 Godot 的骨骼节点上，
用 `AnimationPlayer` 驱动待机 / 跑动 / 攻击 / 死亡四种状态。

![四种状态](../../../../docs/skeleton-rig-states.png)

## 流程

```
concept.png (1024×1024)
   │  scripts/cutout_rig.py      ← 背景抠像 + 按关节切断 + 关节处补像素
   ▼
rig/parts/*.png + rig.json       ← 8 个部件，记录 offset / pivot / parent
   │  scripts/build_skeleton_rig.py
   ▼
scenes/rig/skeleton_rig.tscn     ← 骨骼链 + Sprite2D + 4 段动画
   │  tests/capture_skeleton_rig.gd
   ▼
docs/skeleton-rig-states.png     ← 引擎内实拍对照图
```

原图按 1024 px 概念尺寸制作，场景根节点 `scale = 0.0625`（1/16），
落回项目的 **64 px 角色格**。

## 部件与骨骼

| 骨骼 | 父级 | 关节位置 (1024 空间) | 说明 |
|---|---|---|---|
| `torso` | — | (526, 560) | 髋部根骨骼，带胸腔、腰带、裙摆 |
| `head` | torso | (532, 296) | 颅骨，颈线处切断 |
| `arm_near_upper` | torso | (585, 345) | 持剑侧上臂，肩关节 |
| `arm_near_lower` | arm_near_upper | (612, 498) | 小臂 + 手 + 整把剑，肘关节 |
| `leg_far_upper` | torso | (448, 582) | 远侧大腿，髋关节 |
| `leg_far_lower` | leg_far_upper | (418, 730) | 远侧小腿 + 脚，膝关节 |
| `leg_near_upper` | torso | (562, 580) | 近侧大腿 |
| `leg_near_lower` | leg_near_upper | (600, 732) | 近侧小腿 + 脚 |

远侧手臂（持盾/垂下那只）没有单独拆骨，它跟随躯干，这样跑动时只有持剑臂摆动，
姿态更像「武器架势」，也避免了手臂与肋骨重叠处的破洞。

### 关节闭合

刚性部件在关节处旋转会裂开。`cutout_rig.py` 在切断后，把子部件向父部件方向
**膨胀 20 px 并复制父部件的像素**（`OVERLAP`）。静止时两层的像素完全重合、看不出来；
旋转时这一圈补片把缝隙盖住。

## 动画

| 名称 | 长度 | 循环 | 内容 |
|---|---|---|---|
| `idle` | 2.4 s | 是 | 呼吸式上下浮动，头部与持剑臂轻微摆动 |
| `run` | 0.7 s | 是 | 双腿交替大跨步，持剑臂前后摆，躯干前倾 + 双段起伏 |
| `attack` | 0.8 s | 否 | 蓄力后拉 → 挥砍 → 回位，躯干配合扭转 |
| `death` | 1.6 s | 否 | 先僵直，再整体向后倒下，最后淡出 |

所有旋转都以关节 pivot 为圆心，角度值写在 `scripts/build_skeleton_rig.py` 顶部，
改完重跑脚本即可重新生成 `.tscn`。

## 重新生成

```bash
# 1. 从概念图重新拆分部件（改 PARTS 里的切割矩形 / 关节坐标）
python3 scripts/cutout_rig.py \
  assets/character/skeleton/skeleton-concept.png \
  assets/character/skeleton/rig

# 2. 重新生成 Godot 场景（改动画曲线）
python3 scripts/build_skeleton_rig.py

# 3. 引擎内实拍四种状态到 /tmp/rig/
/Applications/Godot.app/Contents/MacOS/Godot --path . \
  --script res://tests/capture_skeleton_rig.gd

# 4. headless 校验
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_skeleton_rig.gd
```

## 文件

| 文件 | 说明 |
|---|---|
| `parts/*.png` | 8 个部件，带 alpha，坐标仍是 1024 空间 |
| `rig.json` | 每个部件的 `offset` / `size` / `pivot` / `parent` |
| `../../../scenes/rig/skeleton_rig.tscn` | 骨骼链 + Sprite2D + `AnimationPlayer` |

## 已知限制

- **刚性切割**：没有蒙皮权重，关节靠补片掩盖，大幅度旋转（>60°）仍可能出现轻微错位。
- **只有右向**：和现有精灵管线一致，左向由场景翻转节点实现。
- **手绘单帧**：所有状态都从同一张立绘推导，攻击没有第二套「出招」素材，
  剑是跟着小臂一起转的（剑没有独立骨骼）。
- **没有战斗接入**：这是渲染层的验证场景，还没有挂 `Enemy` / 碰撞 / 命中框。

## 下一步

1. 把 `Enemy` 的状态机接到这四个动画上（受击、行走、死亡）。
2. 用同一套 `cutout_rig.py` 处理牛头人、宙斯护卫等更「厚」的体型。
3. 若要真正的形变（布料、脊椎弯曲），再换成 `Skeleton2D` + 顶点权重。
