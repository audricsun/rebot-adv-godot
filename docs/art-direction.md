# Art direction — "SR-7"

A Dead Cells-inspired action platformer: tight, readable combat in a cold,
decaying facility. The look is **pixel art with realistic lighting**, not flat
cartoon pixels — think hand-pixeled materials lit by a volumetric rig.

## Technical frame

| Item | Value |
|---|---|
| Character frame | 64 × 64 px, sprite faces right, flip in-engine |
| Native play field | 320 × 180 px, integer-scaled (3× = 960 × 540) |
| Filtering | nearest, no mipmaps, integer camera zoom only |
| Character alpha | 1-bit (no anti-aliasing) |
| Palette | 14 colours (below), emissive accents allowed |
| Outline | 1 px dark outline on every gameplay silhouette |
| Shadows | dynamic, drawn by the engine — never baked into sprites |

## Shape language

* **Round head** — the hero's read at 8 px: a white sphere with a dark visor band.
* **Square chassis** — small, upright, with a recessed glowing core.
* **Floating cube hands** — no arms, no feet; the gap is the character.
* **Back-swept antenna** — a direction cue and a twitchy secondary motion.
* Silhouette first: every enemy should be identifiable as a black shape.

## Palette

| Role | Hex |
|---|---|
| outline | `#090d15` |
| deep | `#151f31` |
| gray dark | `#384862` |
| gray mid | `#637591` |
| gray light | `#96a7be` |
| white soft | `#c8d5e5` |
| white | `#e7eff8` |
| white hot | `#ffffff` |
| blue deep | `#11325e` |
| blue dark | `#1f5294` |
| blue mid | `#2e80cd` |
| blue light | `#5ebef5` |
| cyan | `#8be2ff` |
| cyan hot | `#cef6ff` |
| amber deep | `#56280a` |
| amber dark | `#964a10` |
| amber | `#ec7e22` |
| amber hot | `#ffbc68` |

Environment art should sit in the `deep → gray dark` range so the white/cyan hero
always wins the contrast fight. Reserve pure `cyan_hot` for things that emit light.

**Factions read by silhouette first, light second.** Crawler and flyer carry an
amber weak point. The Firearm Mutant is a tall hooded humanoid — its height and the
cyan-lit rifle separate it from the small white hero. The Scavenger is friendly:
visible face, wide hat, lantern, no aggressive profile. Never give a friendly NPC a
hooded, faceless read, and never make a threat the same shape as the hero.

## Lighting

* **Key**: cool white, upper-left, in front of the sprite (a hard 7-band ramp).
* **Rim**: cyan bounce on the lower-right edge — separates the character from the
  dark background and doubles as the "powered" read.
* **Emission**: visor, chest core, shoulder vent, hand strips, antenna bead,
  hover jet. Bake a tight dithered bloom in the sprite and let the engine add more.
* Materials: enamel white shell, graphite joints, dark glass visor. Keep edge
  highlights 1 px; no gradients, no soft brushes.

## Motion

* The robot **hovers** — no feet, no walk contact. The jet plume is the ground cue.
* Squash on takeoff/landing, stretch in the rise; the pivot never moves.
* Hands lag the body by 1–2 frames; the antenna lags more.
* Animations are short and snappy: 7–11 fps, no easing on the sprite itself.

## Rules

* No anti-aliased edges, no sub-pixel offsets, no baked drop shadows.
* No text in sprites; all UI is code-native.
* Keep every frame on the same canvas and the same pivot.
* One light direction per scene; rim colour belongs to the faction (cyan hero, amber crawler/flyer).
* Detail budget: at 64 px a shape gets ~3 values and one accent. Delete the rest.

## Cast language

* **SR-7 (hero)** — small, white, round head, floating hands, cyan emissive. Hovers.
* **Crawler** — low, wide, six legs, single amber sensor bar. Ground threat.
* **Flyer** — compact hover pod, side thrusters, one amber lens, underglow. Air threat.
* **Firearm Mutant** — tall hooded humanoid, angular coat, cyan-lit rifle. Ranged threat;
  the silhouette is nothing like the hero.
* **Scavenger (NPC)** — short, wide hat, big pack, lantern, face visible. Non-hostile;
  the only humanoid with an uncovered face.
* Threats sit darker than the hero so the amber eye, rifle or outline does the work.

## Next assets

1. **Tileset** — 16 px grid, 3-value stone, cyan-lit edges, no baked props.
2. **More enemies** — turret and a charger, keeping one amber weak point each.
3. **Props / VFX** — crates, terminals, dash trail, death burst, room doors.
4. **UI** — diegetic-ish dark panels, monospace labels, cyan focus states.
