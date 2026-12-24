# Gen 3 Challenge: adv_ai, adv_scaling, adv_difficulty

The Challenge pack for the Gen 3 games on gen1recomp (Ruby, Sapphire,
Emerald, FireRed, LeafGreen): a trainer AI that plays better, level
scaling, and the Hard and Ultra difficulties. They are new mods, not ports (prefix `adv_`, gpicart's pick; no clash in the mod index):
every Gen 2 mod of this repository requires Gen 2 engine modules, so the
rules and the data come over and the code is written again.

Status: proposed. Merging this pull request is gpicart's OK to start coding.

## What was checked

gen1recomp v0.4.20 (`ed201a9`, 2026-12-21, the newest release). Gen 3 is
"beta" in its README.

| Engine piece | Where | What it means here |
| --- | --- | --- |
| Gen 3 mod API | `docs/mod-api-gen3-compat.md` | Hooks with a real Gen 3 call site: `trainer.party`, `trainer.before_battle`, `battle.damage`, `battle.enemy_switch_or_item`, `encounter.roll`, `encounter.species`, `ui.options.rows`, `save.writing`, `save.loading`. |
| Module access | `src/mods/Loader.lua` `crossGenerationDenial` | With `engine_internals` a mod may require `src.*.game3.*` on a Gen 3 boot. |
| Trainer party | `src/core/game3/battle_bridge.lua` `hooked_trainer_party` | The hook gets named party rows with species, level, IVs, EVs, held item, moves and personality (nature = personality mod 25). Teams, levels, EVs and natures all fit there. |
| Trainer AI | `src/core/game3/battle/ai.lua`, `ai_switch.lua`, `ai_items.lua` | pret's AI scripts, picked per trainer by `aiFlags`. Switching and item use are the cart's own code. |
| AI flags per trainer | `src/core/game3/scripting/trainers.lua` | Each trainer row carries `aiFlags`, `aiClass` and `aiMods`. |
| AI registry | `ai_classes` (doc section "AI classes") | A `layer` rescores moves after the scripts; a `class` runs before the cart's switch and item logic. |
| Badges | `battle_bridge.lua` `count_badges` | `FLAG_BADGE01_GET`..`FLAG_BADGE08_GET` = flags `0x820`..`0x827`, in every Gen 3 game. |
| Mod save | `src/mods/UnifiedWorld.lua` | `save.modData[modId]`. |

AI flags in the ROMs (pret `src/data/trainers.h`):

| Game | Trainers | Only `CHECK_BAD_MOVE` | `BAD_MOVE + TRY_TO_FAINT + CHECK_VIABILITY` | Other |
| --- | --- | --- | --- | --- |
| Emerald | 855 | 640 | 173 | 42 |
| FireRed | 742 | 657 | 85 | 0 |

Three trainers in four only avoid useless moves. They never look for the
KO and never weigh what a move does. That is the cheapest and biggest gain.

## Decisions taken in the brainstorm

- The Gen 3 Challenge pack goes first. The physical/special split is done
  in parallel in its own thread (`adv_split`).
- No run rules (Nuzlocke, challenges, randomizer) for Gen 3.
- No EV mod: Gen 3 already has modern EVs (510 total, 255 per stat).
- The AI is cut down: the native AI is pret's and is far better than
  Crystal's, so `gleaming_ai` is not ported whole. Hard and Ultra turn on the
  good native scripts for every trainer, and the mod only adds the layers
  Gen 3 lacks.
- Boss teams for all five games: three tables (Emerald, Ruby/Sapphire,
  FireRed/LeafGreen).
- Every mod claims `"games": ["gen3"]`.

## Shared with the split thread

Agreed with the `adv_split` thread so it is done once:

- Mods live in this repository under `mods/<id>/`. Ids: `adv_ai`,
  `adv_scaling`, `adv_difficulty`, `adv_split` and the
  pack `adv_pack_challenge`. Manifest: `"api": 3`,
  `"games": ["gen3"]`, permission `engine_internals`.
- A second engine pin only for Gen 3: v0.4.20 in `.upstream3/`, with
  `tools/upstream3.sh` and `tools/driver3.sh`
  (`VERSION=emerald|ruby|sapphire|firered|leafgreen`). The Gen 2 pin stays
  v0.4.7. The split's PR 1 builds it; these mods reuse it.
- The split exports `category(moveId)` (`"physical"`, `"special"`,
  `"status"`) and `enabled()`. The AI and the EV spreads read the category
  from there when the split is on, else from the move's type.

## The mods

| Mod | Options | Needs |
| --- | --- | --- |
| `adv_ai` | TRAINER AI: GAME / IMPROVED / SHARP | nothing; optional `adv_split` |
| `adv_scaling` | LEVEL SCALING: OFF / BOSSES / ALL, WILD SCALING: OFF / ON, SCALE FROM | nothing |
| `adv_difficulty` | DIFFICULTY: NORMAL / HARD / ULTRA | `adv_ai`; optional `adv_scaling`, `adv_split` |
| `adv_pack_challenge` | none | the three mods |

The rows go in the game's own OPTIONS screen through `ui.options.rows`
(two screens: Ruby/Sapphire/Emerald and FireRed/LeafGreen). A picture of
both is sent before the first row is coded.

## adv_ai

- IMPROVED (default): every trainer gets
  `CHECK_BAD_MOVE | TRY_TO_FAINT | CHECK_VIABILITY`, what the ROM gives
  only to leaders and some trainers. Flags are raised, never lowered.
- SHARP: IMPROVED plus `SETUP_FIRST_TURN` and the layers below. Hard and
  Ultra ask for SHARP, as on Gen 2.
- Layers (only what the native AI lacks, each measured first):
  - Switch out of a lost matchup, and pick the replacement after a faint
    by matchup (native code sends the next healthy member).
  - Healing items: no heal when the player's shown damage would KO anyway
    (Gen 2's SHARP rule).
  - Reflect, Light Screen and stat drops read the foe's moves, not its
    types (the native scripts use type lists; with the split on that is
    wrong more often).
- Measuring: a Gen 3 version of `tools/ai_report.sh` (battles between
  stock teams, TSV out) gives the baseline before any layer, and every
  layer PR shows before/after numbers.

## adv_scaling

The Gen 2 rules, unchanged:

- Reference = mean of the player's three highest levels. Bosses go to
  reference + 2, everyone else (ALL) to reference - 5, wild Pokemon to
  reference - 10. Levels only rise, never drop.
- Evolve on the way (level evolutions; stone, trade and friendship lines at
  Gen 2's fixed levels) and learn up to two level moves met on the way.
- SCALE FROM: the badge count from which scaling starts.
- Nothing is stored; it is computed when the battle starts.
- Bosses per game come from the difficulty tables when that mod is on,
  else from a short list of trainer classes (leaders, Elite Four,
  champion, rival, team bosses and admins).

## adv_difficulty

Same rules as `gleaming_difficulty`, with Gen 3's data:

- HARD: bosses get their table team (bigger as badges grow, up to six),
  natures, abilities from the species' two slots, held items, and EVs by
  badge share (0-1 badges 1/3, 2 badges 2/3, 3 on full). Ordinary trainers
  from one badge: short teams +1, levelled sets, one TM attack at most.
- ULTRA: six Pokemon for every boss, full EVs, IVs 31.
- EVs always legal: 510 total, 252 per stat, never 252 in all six.
  Attack side by the move categories (the split's when it is on).
- Untouched: the first rival battle, the Battle Frontier, Battle Tents,
  Trainer Hill and Trainer Tower (they have their own rules).
- Teams use only moves the species can learn in that game (level, TM, HM,
  tutor, egg), checked by a test like Gen 2's `src/Legal.lua`.
- Bosses use their bag on Hard and Ultra (the native item code).

Boss tables (each one sent to gpicart as a table before it is coded):

| Table | Bosses |
| --- | --- |
| Emerald | 8 leaders (Juan 8th), Elite Four, Wallace, May/Brendan (all battles, 3 starters), Wally, Maxie, Archie, admins (Tabitha, Matt, Shelly, Courtney), Steven at Meteor Falls |
| Ruby/Sapphire | 8 leaders (Wallace 8th), Elite Four, Steven, May/Brendan, Wally, Maxie or Archie and their admins |
| FireRed/LeafGreen | 8 leaders, Elite Four (both rounds), rival (all battles, 3 starters), Giovanni (3 battles) |

Emerald's leader rematches keep their ROM teams on NORMAL and follow the
same rules on HARD and ULTRA.

## Pull requests

| # | Mod | What |
| --- | --- | --- |
| 0 | split thread | `.upstream3/`, `tools/driver3.sh`, test runner for Gen 3 mods |
| 1 | ai | Skeleton, OPTIONS row (picture first), IMPROVED and SHARP flags, Gen 3 `ai_report` + baseline |
| 2 | ai | Switch and replacement layers |
| 3 | ai | Item rule and screens/drops by moves |
| 4 | scaling | Skeleton, rows, trainer levels, evolve and moves on the way |
| 5 | scaling | WILD SCALING, SCALE FROM, closing |
| 6 | difficulty | Skeleton, DIFFICULTY row, rules (EVs, natures, IVs, items, legality test), boss lists per game |
| 7 | difficulty | Emerald boss table |
| 8 | difficulty | Ruby/Sapphire boss table |
| 9 | difficulty | FireRed/LeafGreen boss table |
| 10 | difficulty | Ordinary trainers, bags, `adv_pack_challenge`, docs, closing |

## Order

PR 0 first (split thread). Then PRs 1 and 4 in parallel; 2, 3 and 5 after
their mod's first PR. PR 6 after 1 (it asks for SHARP); 7, 8 and 9 in
parallel after 6; 10 last.

## Tests

- Unit tests per mod as in Gen 2 (`tests/`), run against `.upstream3/`.
- Drivers on Emerald and FireRed for every PR; Ruby or Sapphire for the
  tables and the OPTIONS row once their ROMs are uploaded. LeafGreen shares
  FireRed's code and tables: one boot driver is enough.
- `boss_report` for Gen 3: every boss team per difficulty and game, TSV.

## Out of this plan

Run rules, the physical/special split (own thread), new moves and
abilities, UI restyles, and the other packs.
