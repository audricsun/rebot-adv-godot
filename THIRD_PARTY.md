# Third-party code

## pixelfx for Godot

- **Source**: https://github.com/winkidney/pixelfx-godot
- **Commit**: `88eeaaf3033987843265eb81f6061510c0dd664d`
- **Version**: 0.3.0 (vendored 2026-12-08)
- **Licence**: MIT — see `addons/pixelfx/LICENSE` and `addons/pixelfx/NOTICE.md`
- **Upstream**: [patch-gg/pixelfx](https://github.com/patch-gg/pixelfx) (MIT),
  with parts adapted from Hugo Duprez's MIT effects and Hollow Crown's MIT source.
- **Vendored at**: `addons/pixelfx/` (unmodified). Project Settings > Plugins
  has **pixelfx** enabled for its bake tool.

### Used by this project

| Where | Effect | Palette | Asset |
|---|---|---|---|
| Player melee hit | `impacts/hit-spark` | ice | `assets/fx/baked/hit_spark_ice.png` |
| Shotgun muzzle | `projectiles/muzzle-shotgun` | ice, height 13 | `assets/fx/baked/muzzle_shotgun.png` |
| Missile blast | `spawn/poof` | fire | `assets/fx/baked/poof_fire.png` |
| Enemy death | `spawn/poof` | fire | `assets/fx/baked/poof_fire.png` |

Combat effects are baked once at dev time by `tools/bake_fx.gd` (which uses the
addon's `Baker`), so the game never bakes during play. The FX playground runs the
live `PixelFx2D` library. The library is MIT; the notices above must travel with
the build.

## LPC concept sprites (雾隐森林)

- **Source**: [Universal-LPC-Spritesheet-Character-Generator](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator)
- **Samples**: `samples/lpc/wuyin-forest/` (7 units, exported 2026-12-09)
- **Generator state**: `characters.json`, per-unit `selections.json`
- **Licences**: per-layer credits are in each unit's `credits.txt` /
  `credits.csv`. The set is predominantly **CC-BY-SA 3.0** and **GPL 3.0**;
  the Troll head layer is **CC-BY 3.0**. See
  `samples/lpc/wuyin-forest/license-summary.txt` and
  `samples/lpc/wuyin-forest/README.md`.
- **Used by**: skeleton, minotaur, Zeus Guard (spear/blade), Mist Treant,
  Mutant Archer and Tree King, via `resources/lpc_*_sprite_frames.tres`.
- **Not covered**: Creation Stone and Cloud Carp (no LPC rock/fish body);
  they keep the procedural placeholders.
- **Important**: derivative art distributed with the game must comply with
  the share-alike terms of the LPC layers. These samples are concept/placeholder
  art, not a licence-free replacement for the project's own palette.
- **Credits**: `samples/lpc/wuyin-forest/0x-*/credits.txt` and
  `samples/lpc/NOTICE.md`.
