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
