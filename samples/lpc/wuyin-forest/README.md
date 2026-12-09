# 雾隐森林 · LPC 设定稿（概念验证）

用 [Universal-LPC-Spritesheet-Character-Generator](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator)
为 **CR-2026-001「雾隐森林」** 的怪物阵容生成的一版**人形近似设定稿**，用于判断
LPC 素材能否承载这张地图的美术方向。生成器本体只作为临时工具使用，没有放进本仓库。

- 分支：`audricsun/art/wuyin-concept`
- 基于：`origin/main`（设计文档 `docs/change-request-wuyin-forest.md` 位于 `audricsun/feat/new-boss` 分支，本 PR 只带样例）
- 改动范围：只新增 `samples/lpc/wuyin-forest/`，未改任何游戏代码、场景、资源或数值。

## 先看这个

- `contact-sheet.png` — 7 个单位的正面 / 左侧 / 右侧 / 攻击行总览（3× 最近邻放大，1805×5096）
- `0x-*/spritesheet.png` — 生成器原样导出的 PNG（未裁剪、未调色）
- `0x-*/credits.csv` / `credits.txt` — 生成器导出的逐层 credits
- `0x-*/selections.json` — 实际生效的图层选择（生成器 JSON 导出）
- `license-summary.txt` — 每个单位的许可证计数

## 结论摘要

| 项 | 结果 |
|---|---|
| 能直接做出人形稿的单位 | 骨头人、牛头人、宙斯护卫·枪、宙斯护卫·刀、变异弓手 |
| 只能做“近似稿”的单位 | 雾影树人、树人之王（没有人形以外的树精/巨树身体） |
| 做不了的单位 | 创世石、穿云鲤（生成器没有岩石/道具/鱼类身体） |
| 与 game-01 画风 | **不匹配**：LPC 是明亮饱和的中世纪奇幻 3/4 RPG 小人；game-01 是冷色 14 色、暗色轮廓、机器人/科幻 |
| 许可证 | 除 Troll 头（CC-BY 3.0）外，全部含 **CC-BY-SA 3.0 / GPL 3.0**，属 share-alike |

## 各单位映射与差距

### 01 骨头人 / Skeleton

生成：`Skeleton` 身体 + `Skeleton` 头（white）+ `Dagger`。
设定要求：骷髅 + 生锈铁刀。
差距：只有普通匕首，没有锈色（LPC 武器没有“铁锈”调色板）；没有破布/残甲。

### 02 牛头人 / Minotaur

生成：`Minotaur` 头（brown）+ 棕色身体 + `Leather` 甲 + 黑裤 + 红腰带 + 黑鞋 + `Waraxe`。
设定要求：牛头人身、粗糙铠甲、黑裤红腰带、沾血大斧。
差距：`Leather` 是皮甲而非“粗糙铠甲”；斧头没有血迹；投斧是行为，不是静态稿能表达的。

### 03 宙斯护卫·枪 / Zeus Guard (spear)

生成：金色 `Plate` + 臂甲 + `Greathelm` + 金色腿/脚甲 + 白披风 + `Crusader shield` + 金色 `Spear`。
设定要求：镶金铠甲、金十字盾、金枪、西式全盔、带十字的披风。
差距：**披风没有十字**（LPC 没有带图案的披风；十字只出现在盾上）。举盾 -80% 需要另做动画/逻辑。

### 04 宙斯护卫·刀 / Zeus Guard (blade)

生成：与枪相同的金甲，换 `Armet`，白披风 + **一把** 金色 `Arming Sword`。
设定要求：两把镶金大宝剑、肌肉更明显。
差距：**生成器只有一个武器槽，无法双持**；“肌肉更明显”也无法与全身板甲同时呈现
（`muscular` 体型不支持 `Plate` 图层，会直接丢甲）。

### 05 雾影树人 / Mist Treant（LOOSE）

生成：绿色 `muscular` 身体 + `Troll` 头 + 棕色 `Tattered` 披风。
设定要求：黑色树枝、两只黄色眼睛、能伪装成树。
差距：**根本不是树**。LPC 没有树精/植物身体；这版只能看“森林巨怪”的体型和绿/棕配色，
不能当作树人设定。黄色眼睛、伪装、扔果实都没有。

### 06 变异弓手 / Mutant Archer

生成：黑 `Hood` + 黑 `Plain Mask`（无脸）+ 黑 `Tattered` 披风 + 炭色裤 + 黑鞋 + `Normal` 铁弓。
设定要求：破衣、看不见脸、生锈铁弓、黑色破披风。
差距：`walk` 行**看不到弓**（LPC 的弓只有 `shoot`/`hurt` 图层，walk 文件不存在），
只有 `shoot` 行才出现弓；破衣用“裸露上身 + 破披风”近似。

### 07 树人之王 / Tree King（LOOSE，基本不成立）

生成：棕色 `Troll` + 绿色破披风 + 蜥蜴尾 + 铁钩手。
设定要求：5 个玩家高的巨树、树冠、树尾、炮臂、木爪、胸口树根漩涡、二阶段黑爪。
差距：**全部缺失**。生成器没有巨树/非人形 Boss 身体、没有 5 倍缩放、没有不对称义肢
（只有钩手/木腿）、没有胸口漩涡。这版只能当“森林 Boss 的体型/配色反例”。

### 做不了的：创世石、穿云鲤

- **创世石**：生成器只拼人形图层，没有岩石/道具/可坐物体，也没有悬浮和草丛。
- **穿云鲤**：没有鱼类或水生身体；尾巴/翅膀只是人形附加件，拼不出鲤鱼。

## 生成命令（可复现）

生成器克隆在**仓库外的临时目录**：

```sh
TMPD=$(mktemp -d)
curl -L -o "$TMPD/lpc.tar.gz" \
  https://codeload.github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator/tar.gz/refs/heads/master
tar xzf "$TMPD/lpc.tar.gz" -C "$TMPD"
GEN="$TMPD/Universal-LPC-Spritesheet-Character-Generator-master"

cd "$GEN"
npm ci
npm run dev -- --port 5173 --strictPort

cd /path/to/wuyin-concept-art/samples/lpc/wuyin-forest
python3 tools/build_characters.py "$GEN"
LPC_GENERATOR="$GEN" node tools/export_samples.mjs
python3 contact_sheet.py
```

- 选择状态通过生成器的 legacy `#hash` URL 注入，例如
  `#sex=muscular&body=Body_Color_green&head=Troll&cape=Tattered_walnut`。
- `tools/build_characters.py` 从生成器的 `sheet_definitions/**/*.json` 反查
  `type_name` / name / variant，避免手写错名字。
- 7 个单位每个约 2.9–3.9 s（页面加载 + 渲染 + PNG/CSV/TXT 下载），总共约 24 s。
  同一个 hash 重复导出结果一致。

## 许可证（重要）

逐单位明细见 `license-summary.txt`。要点：

- LPC 基础身体/头部本身就是 **CC-BY-SA 3.0 + GPL 3.0**，因此 7 个单位全部被 share-alike 覆盖。
- 例外：`Troll` 头是 **CC-BY 3.0**（但只出现在树人/树人之王里，改变不了整体结论）。
- 如果要把这些精灵用于 game-01，衍生素材必须按 CC-BY-SA 3.0（和/或 GPL 3.0）分发并署名，
  与闭源发行不兼容。

## 生成器的已知坑（本批实际遇到）

- `credits.csv` 在 notes 含引号时会**列错位**（Troll 行）；`credits.txt` 正常。
- 部分图层没有 `run`/`climb`，会 404（例如 `legs/armour/plate/male/run.png`、`cape/*/bg/climb.png`）。
- 大剑/大斧/长枪的攻击帧不在标准 64px 行里，而是追加到 3456px 之后的自定义区域
  （剑 192px、矛/剑 128px 等），所以导出的 PNG 可能比 832×3456 更大；本目录的
  `spritesheet.png` 保持生成器原始尺寸，没有手工裁剪。

## 建议

1. **不要**把 LPC 当作 game-01 的正式美术来源：题材（无枪械、无科幻）、视角（3/4 RPG）
   和画风（明亮奇幻）都不匹配，许可证也不适合闭源。
2. 这份稿子的价值主要是**角色辨识度参考**：骨头人、牛头人、金甲护卫、无脸弓手的
   轮廓和配色可以直接借鉴到 game-01 自己的 14 色管线里重画。
3. 创世石、穿云鲤、树人之王必须走自绘/程序化美术，LPC 没有可用骨架。
