# Robot Adventure — Future Plans Questionnaire

> Fill this in at your own pace — there are no wrong answers, and "not sure yet"
> is a perfectly good answer. Tick boxes, add a sentence or two, skip anything
> that does not matter yet. The point is to align the next milestone, not to
> design the whole game today.
>
> When you are done, drop the file back in the project (or paste the answers in
> chat) and I will turn it into a concrete milestone plan.

## How to use this

1. Answer sections 1–4 first — they decide what the game *is*.
2. Sections 5–7 decide what it *looks and ships* like.
3. Section 8 is a ranking exercise; it is the most useful single answer.
4. Leave section 9 for anything the questions missed.

## Current snapshot (already decided)

| Item | Current state |
|---|---|
| Genre | Side-scrolling roguelike platformer, Dead Cells-inspired |
| Hero | SR-7, hovering white/cyan robot with floating hands |
| Combat | Melee (J), chest laser (K), homing back missile (U), 3 HP |
| Enemies | Crawler, Flyer, Firearm Mutant (acid globs) |
| Friendly NPC | Scavenger (waves, talks with E) |
| Level | One 1280×360 greybox level with pits and one-way ledges |
| Presentation | Pixel art, 448×252 canvas (~70% of the old scale), auto-fit integer window |
| Audio | 14 synthesised SFX + a 24 s ambient loop, pause/volume menu |
| Engine | Godot 4.7, GL Compatibility |

---

## 1. Vision and feel

**1.1** Finish this sentence: *"Robot Adventure is a game about ______."*

**1.2** What should the player feel in the first 60 seconds?

- [ ] Curious
- [ ] Tense / hunted
- [ ] Powerful
- [ ] Lonely / melancholic
- [ ] Playful / comedic
- [ ] Other: ______

**1.3** Name up to three references (games, films, books, music) and what to take
from each.

| Reference | Take from it |
|---|---|
| | |
| | |
| | |

**1.4** Is SR-7 a character with a personality (speaks, has a goal) or a silent
player avatar?

- [ ] Silent avatar
- [ ] Expressive but wordless
- [ ] Talks / has a defined personality
- [ ] Other: ______

**1.5** What is the emotional tone you want the finished game to have?

---

## 2. The run

**2.1** How long should one run take?

- [ ] 10–20 minutes
- [ ] 20–30 minutes
- [ ] 30–45 minutes
- [ ] 45–60+ minutes
- [ ] Other: ______

**2.2** How should the world be structured?

- [ ] One linear sequence of rooms
- [ ] Branching map you choose a path through (Slay the Spire-like)
- [ ] Biome floors with exits (Dead Cells-like)
- [ ] A hub with doors to separate levels
- [ ] Other: ______

**2.3** What happens when the player dies?

- [ ] Restart the run from the beginning
- [ ] Restart but keep some permanent progress
- [ ] Checkpoint at the start of each biome
- [ ] Other: ______

**2.4** How many distinct biomes/areas should version 1 have?

**2.5** What is the split between handcrafted rooms and procedural generation?

- [ ] Mostly handcrafted
- [ ] Mostly procedural
- [ ] Handcrafted rooms assembled procedurally
- [ ] Other: ______

**2.6** How hard should the game be?

- [ ] Forgiving (learn by trying)
- [ ] Challenging but fair (Dead Cells-like)
- [ ] Punishing (Hades heat / Spelunky-like)
- [ ] Needs difficulty options

---

## 3. Combat and builds

**3.1** How many weapons/skills should the player carry in a run?

- [ ] Melee + 2 skills (current)
- [ ] 2 weapons + 2 skills
- [ ] More, with a weapon swap
- [ ] Other: ______

**3.2** What makes two runs feel different?

- [ ] Different weapons/skills
- [ ] Random upgrades/mods
- [ ] Different room order and events
- [ ] Character choices
- [ ] Other: ______

**3.3** Should skills be fixed (current laser + missile) or found/swapped during a run?

- [ ] Fixed toolkit
- [ ] Found and swapped
- [ ] Fixed base + found variants
- [ ] Other: ______

**3.4** What resource should skills use?

- [ ] Cooldowns only (current)
- [ ] Energy that regenerates
- [ ] Ammo per run
- [ ] Heat/overheat risk
- [ ] Other: ______

**3.5** How many enemy types should version 1 have?

- [ ] 3–4 (current + one)
- [ ] 6–8
- [ ] 10+
- [ ] Other: ______

**3.6** How many bosses should version 1 have?

- [ ] None
- [ ] 1 final boss
- [ ] 1 per biome
- [ ] Other: ______

**3.7** How much should combat lean on melee vs ranged?

- [ ] Mostly melee
- [ ] Balanced
- [ ] Mostly ranged
- [ ] Other: ______

**3.8** Is the current hit feedback (hit-stop, shake, sparks, hurt flash) the right
level, or do you want it punchier / calmer?

---

## 4. Progression and replay

**4.1** What permanent progress should survive a death?

- [ ] Nothing (pure skill)
- [ ] New weapons/skills unlocked
- [ ] Stat upgrades
- [ ] Story/lore unlocks
- [ ] Cosmetics
- [ ] Other: ______

**4.2** How long should the meta-progression take to "finish"?

- [ ] A few hours
- [ ] 10–20 hours
- [ ] 30+ hours
- [ ] No end

**4.3** Should there be a reason to replay after beating the game?

---

## 5. World, story and characters

**5.1** Where does the game take place?

- [ ] A decaying facility
- [ ] A planet surface
- [ ] Inside a machine/network
- [ ] Other: ______

**5.2** How should story be delivered?

- [ ] Environmental details only
- [ ] Short NPC lines
- [ ] Dialogue boxes
- [ ] Logs/audio recordings
- [ ] Other: ______

**5.3** What is the Scavenger's role?

- [ ] Shop
- [ ] Quest giver
- [ ] Lore source
- [ ] Rescued companion
- [ ] Other: ______

**5.4** Does the game need an ending? If so, one or several?

**5.5** Is there a reason SR-7 is doing this (a goal, a lost owner, a signal)?

---

## 6. Art and audio

**6.1** Keep the current white/cyan hero, amber threats, dark dungeon palette?

- [ ] Yes, lock it
- [ ] Mostly, with tweaks: ______
- [ ] Redesign: ______

**6.2** Is the new 70% world scale right, or should it be smaller/larger?

- [ ] Keep it
- [ ] Smaller (~50%)
- [ ] Larger (~85–100%)
- [ ] Other: ______

**6.3** Which animations matter most next?

- [ ] Dash / roll
- [ ] Wall slide / climb
- [ ] Death
- [ ] Skill variants
- [ ] Other: ______

**6.4** Music direction: keep the ambient loop, add combat layers, boss themes,
or licensed/tracked music?

**6.5** Do you want a more diegetic UI (in-world) or keep the clean dark/cyan UI?

---

## 7. Platforms, UI and UX

**7.1** Which platforms are in scope for version 1?

- [ ] Windows
- [ ] macOS
- [ ] Linux
- [ ] Steam Deck
- [ ] Web
- [ ] Mobile
- [ ] Consoles

**7.2** Primary input?

- [ ] Keyboard + mouse
- [ ] Gamepad
- [ ] Both equally

**7.3** The window now auto-fits the display at the largest integer scale. Is that
the behaviour you want?

- [ ] Yes
- [ ] Prefer fullscreen
- [ ] Prefer a fixed window
- [ ] Other: ______

**7.4** What saves matter?

- [ ] Meta progress only
- [ ] Mid-run save
- [ ] Settings only
- [ ] Cloud saves

**7.5** Accessibility must-haves?

- [ ] Key rebinding
- [ ] Colourblind-safe palette
- [ ] Screen-shake toggle
- [ ] Difficulty options
- [ ] Subtitles / text size
- [ ] Other: ______

**7.6** Localisation planned? Which languages?

---

## 8. Production and release

**8.1** Target release window (even a rough quarter/year)?

**8.2** How many hours per week can you put into the project?

**8.3** Who else is involved (artist, composer, writer, tester)?

**8.4** Do you plan a Steam page, demo or playtests before release?

- [ ] Steam page early
- [ ] Demo / Next Fest
- [ ] Private playtests
- [ ] No marketing plan yet
- [ ] Other: ______

**8.5** What does success look like for version 1?

- [ ] Finished and released
- [ ] A certain number of wishlists/sales
- [ ] A portfolio piece
- [ ] A foundation for a bigger game
- [ ] Other: ______

**8.6** What are you willing to cut if time runs short?

---

## 9. Priorities (rank 1 = most important)

Rank these for the **next milestone**, not the whole game:

| Area | Rank |
|---|---|
| Run structure (rooms, doors, seeded map) | |
| Combat depth (weapons, upgrades, synergies) | |
| Enemies and bosses | |
| Meta progression | |
| Story, NPCs and dialogue | |
| Art and animation polish | |
| Audio and music | |
| Platform / UI / settings | |

**9.1** Top three must-haves for the next milestone:

1.
2.
3.

**9.2** Top three things you do **not** want in the game:

1.
2.
3.

---

## 10. Free space

Anything not covered above — a mechanic you have in mind, a scene you want to
build, a concern, a deadline, a reference image, anything.

---
