# LPC sample characters — evaluation for game-01

**Reference / evaluation asset only. Not adopted.** Nothing in this folder is
wired into a scene, script, resource, level, import preset or build. The game
does not load these files and game-01 code was not changed to accommodate them.

These are unmodified exports from the
[Universal-LPC-Spritesheet-Character-Generator](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator)
(`master`, fetched 2026-12-09), produced to judge whether its art fits
**game-01 / Robot Adventure**. The generator clone is *not* committed here — no
generator source, assets or `node_modules` are in this repository, only the
finished exports and the small scripts used to make them.

See `NOTICE.md` for authorship and licensing. These files are CC-BY-SA 3.0 and
GPL 3.0 (and in places OGA-BY / CC-BY), not project assets.

## Evaluation date

2026-12-09.

## What was evaluated

Whether the LPC character generator could supply player, NPC or enemy sheets for
game-01: a side-view, 448×252 pixel-art roguelike with a cold 14-colour palette,
1 px dark outlines and 64×64 character frames. Four characters were built to
match the game's intended cast — a rifleman, a helmeted soldier/knight, a hooded
caster and a heavy armoured brute — exported at full animation-set width, and
compared against the game's existing art direction and animation needs.

## Verdict

**Not adopted for game-01 assets.** Reasons, in order of weight:

1. **Wrong genre and style.** LPC is medieval fantasy with a 3/4 top-down RPG
   camera: bright, saturated, softly shaded, thick outlines, chibi proportions.
   game-01 is a cold sci-fi side-scroller with hard 7-band lighting and cyan/amber
   emissives. They do not read as the same game.
2. **No firearms.** The catalogue has bows, crossbows, slingshots and boomerangs;
   no musket/rifle/pistol exists anywhere in `sheet_definitions/` or
   `spritesheets/`. The "rifleman" sample is necessarily a crossbowman in a
   trench coat, not game-01's hooded cyan-rifle mutant.
3. **Animation gaps for a platformer.** The set is 4-directional, not side-on.
   There is no fall loop, landing, roll, ledge grab, directional hit reaction or
   death; `jump` has no distinct airborne/falling state. Only the `left`/`right`
   rows of each animation are usable in a side view, and those still show the
   tops of helmets and shoulders rather than a straight profile.
4. **Per-layer coverage holes.** Plate legs/feet, shields and many weapons are
   missing rows that the generator still expects, so the knight's `run` row
   renders with bare thighs (404 for
   `spritesheets/legs/armour/plate/male/run.png`). Oversized weapons (longsword,
   waraxe) are not drawn in the standard slash row at all; they append
   192 px-frame animation blocks below row 53, changing the sheet dimensions.

The mechanics are otherwise workable: the frame size matches game-01's 64×64
spec, figures occupy 48–54 px of a 64 px cell, the export loop is scriptable and
deterministic, and `README.md`-level reproduction takes seconds. The blocker is
art direction and animation coverage, not tooling.

## Contents

| Path | What |
|---|---|
| `contact-sheet.png` | 2908 × 3142 overview: walk-left, walk-right, attack-right per character at 4× nearest-neighbour |
| `01-rifleman/` | `spritesheet.png`, `credits.csv`, `credits.txt`, `selections.json` |
| `02-knight/` | same |
| `03-caster/` | same |
| `04-brute/` | same |
| `characters.json` | the four selection sets and the generator `#hash` URLs |
| `license-summary.txt` | one line per character: licence counts and share-alike/GPL layer count |
| `tools/build_characters.py` | builds `characters.json` from the generator's `sheet_definitions` |
| `tools/export_samples.mjs` | Playwright driver that loads each hash and saves PNG + credits |
| `contact_sheet.py` | builds `contact-sheet.png` from the four PNGs |
| `_export-report.json` | per-character load/export timings, selections actually applied, console errors |
| `NOTICE.md` | third-party authors and licence terms for the artwork |

## Cast mapping

game-01's cast was given as rifleman, helmeted soldier/knight, hooded caster and
heavy armoured brute. With no firearms in the catalogue, the closest matches
were chosen:

| Sample | LPC layers | Reads as |
|---|---|---|
| Rifleman | leather cap (black), trench coat (dark gray), long pants (charcoal), revised shoes (black), **crossbow** | colonial/watchman crossbowman — the only ranged silhouette available |
| Helmeted knight | full plate, arm armour, greathelm (steel), plate legs/feet, heater shield (walnut), longsword | late-medieval knight |
| Hooded caster | cloth hood (black), frock coat (black), pants + shoes, simple staff | dark cultist / hedge wizard |
| Armoured brute | plate, arm armour, pauldrons (charcoal), horned helmet, plate legs/feet, waraxe | armoured barbarian; same body silhouette as the knight, only gear differs |

## How the files were produced

All generation ran outside the workspace, in a temp clone
(`$TMPDIR/lpc-proxy.XXXXXX/Universal-LPC-Spritesheet-Character-Generator-master`).
The repo is ~40 MB as a tarball / ~379 MB checked out; it was never placed in a
repository. The whole tree here is ~2.0 MB.

```sh
# 1. clone (tarball, shallow) into a temp dir
TMPD=$(mktemp -d)
curl -L -o "$TMPD/lpc.tar.gz" \
  https://codeload.github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator/tar.gz/refs/heads/master
tar xzf "$TMPD/lpc.tar.gz" -C "$TMPD"
GEN="$TMPD/Universal-LPC-Spritesheet-Character-Generator-master"

# 2. install + dev server (Node 24.14; package.json wants ^22.19 || ^24 || >=26)
cd "$GEN"
npm ci
npm run dev -- --port 5173 --strictPort      # http://localhost:5173

# 3. build the four selection hashes, then export with Playwright
cd /path/to/samples/lpc
python3 tools/build_characters.py "$GEN"
LPC_GENERATOR="$GEN" node tools/export_samples.mjs   # ~13 s for all four

# 4. contact sheet
python3 contact_sheet.py
```

The URL hash is the generator's legacy state format, e.g.
`#sex=male&body=Body_Color_light&head=Human_Male_light&hat=Leather_Cap_black&...`.
`tools/build_characters.py` derives every `type_name`/name/variant from
`sheet_definitions/**/*.json`, so the selection is reproducible without clicking
through the catalogue. `tools/export_samples.mjs` loads each hash with Playwright,
waits for the offscreen canvas render to stabilise, and saves the real
"Spritesheet (PNG)", "Credits (CSV)" and "Credits (TXT)" downloads plus the
"Export to Clipboard (JSON)" state.

Per character that is **roughly 3–4 s**: 3.0 / 4.0 / 2.9 / 3.3 s for
rifleman/knight/caster/brute, including the PNG and both credits downloads.

| Step | Time |
|---|---|
| tarball download (via local proxy) | ~4 s |
| extract | ~5 s |
| `npm ci` (641 packages) | 30 s |
| Vite dev server ready | 2.1 s |
| Per character: page load → render → PNG + CSV + TXT downloads | 3.0 / 4.0 / 2.9 / 3.3 s |
| **All four characters** | **~13.2 s** |

Repeatability was checked directly: a second rifleman export produced a
byte-identical PNG (md5 `455866e113fa5e8098057fd0fec0ad31`) and identical credits.

## Technical reference

### Sheet format and animations

Humanoid bodies export a **832 × 3456 px** sheet: **64 × 64 px frames**, 13
columns, 54 rows (`SHEET_WIDTH = 832`, `SHEET_HEIGHT = 3456`, `FRAME_SIZE = 64`
in `sources/canvas/renderer.ts` / `sources/state/constants.ts`). Most animations
occupy **4 consecutive rows, one per direction, in the order up, left, down,
right** (`DIRECTIONS = ["up", "left", "down", "right"]`); `hurt` and `climb` are
the exceptions — each is a single direction-independent row.

Rows present (`ANIMATION_CONFIGS`, row = 0-based start):

| Animation | Rows | Frames per direction |
|---|---|---|
| spellcast | 0–3 | 7 |
| thrust | 4–7 | 8 |
| walk | 8–11 | 9 |
| slash | 12–15 | 6 |
| shoot | 16–19 | 13 |
| hurt | 20 | 6 (1 row) |
| climb | 21 | 6 (1 row) |
| idle | 22–25 | 2 |
| jump | 26–29 | 5 |
| sit | 30–33 | 3 |
| emote | 34–37 | 3 |
| run | 38–41 | 8 |
| combat idle | 42–45 | 2 |
| 1h slash / backslash | 46–49 | 7 / 12 (same 13-frame sheet) |
| 1h halfslash | 50–53 | 6 |

Exported dimensions vary by selection because oversized weapon animations are
appended below the standard 54 rows:

| Sample | Sheet size | Why |
|---|---|---|
| 01-rifleman | 832 × 3456 | crossbow animates inside the normal rows |
| 02-knight | 1536 × 5760 | longsword uses appended 192 px-frame blocks |
| 03-caster | 832 × 3456 | simple staff animates inside the normal rows |
| 04-brute | 1152 × 4224 | waraxe uses appended 192 px-frame blocks |

A naive "832 × 3456, crop row 12" importer will therefore show empty-handed
swings for the knight and brute.

## Licences — the important part

The generator's credits export is per-layer and was saved as-is in each
`credits.csv` / `credits.txt`. Aggregated:

| Sample | Layers | Licence set present |
|---|---|---|
| 01-rifleman | 7 | OGA-BY 3.0, **CC-BY-SA 3.0**, **GPL 3.0**, CC0 |
| 02-knight | 9 | OGA-BY 3.0, **CC-BY-SA 3.0**, **GPL 3.0**, CC-BY 3.0/4.0, **GPL 2.0** |
| 03-caster | 7 | OGA-BY 3.0, **CC-BY-SA 3.0**, **GPL 3.0**, CC0 |
| 04-brute | 9 | OGA-BY 3.0, **CC-BY-SA 3.0**, **GPL 3.0** |

**Every character is share-alike/GPL encumbered. There is no CC0-only or
CC-BY-only character here.** Specifically:

- The base body (`body/bodies/male/*`) and human head (`head/heads/human/male/*`)
  are **CC-BY-SA 3.0 + GPL 3.0 + OGA-BY 3.0** in all four samples.
- `torso/jacket/trench/male/*` (rifleman): **CC-BY-SA 3.0 + GPL 3.0**.
- `torso/jacket/frock/male/*` (caster): **CC-BY-SA 3.0 only** (no OGA-BY, no CC0).
- `hat/helmet/horned/adult/*` and `weapon/blunt/waraxe/*` (brute):
  **CC-BY-SA 3.0 + GPL 3.0**.
- `hat/helmet/greathelm/male/*` (knight): OGA-BY 3.0, CC-BY 3.0/4.0,
  **GPL 2.0 + GPL 3.0**.
- `weapon/sword/longsword/*`: OGA-BY 3.0 + **CC-BY-SA 3.0**.
- Only the crossbow (`weapon/ranged/crossbow/*`) and simple staff
  (`weapon/magic/simple/*`) are **CC0**; the heater shield is OGA-BY 3.0 only.

Practical consequence: using these sheets in game-01 would require the
derivative spritesheet to be distributed under CC-BY-SA 3.0 (and/or GPL 3.0)
with the attribution from the credits files — not compatible with a
closed-source build. That is why these stay reference-only; see `NOTICE.md`.

## Caveats observed

- The generator logs 404s for animation files it expects but that aren't in the
  catalogue. Knight: shield `thrust/slash/hurt/climb`, plate-legs `run` (8 × 404).
  Brute: waraxe `hurt`, plate-legs `run`. Those frames are simply absent.
- Exported sheet dimensions vary by selection because oversized weapon
  animations are appended below the standard 54 rows. This is the generator's
  normal output, not a failure.
- `Pauldrons` only accept the cloth palette in the hash resolver; "steel" is
  silently dropped, so the brute uses charcoal pauldrons.
- Environment note: direct GitHub HTTPS was throttled to ~3 KB/s here; the
  tarball was fetched through the local proxy on `127.0.0.1:7897`. `npm ci` and
  the dev server worked normally.
