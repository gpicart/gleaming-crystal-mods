# Gleaming Natures

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Natures for the original Pokemon Crystal: every Pokemon has one of the 25 natures of the modern games, which raises one stat by a tenth and lowers another by a tenth.

The plan is [docs/dev/natures-plan.md](../../docs/dev/natures-plan.md) (6 pull requests). The natures themselves and the summary screens are in; Goldenrod's mint tea, the Everstone and Synchronize, trades and the trainers' natures come in the next ones.

## What changes, said plainly

- **Every Pokemon has a nature.** Twenty of the 25 raise one stat (Attack, Defense, Speed, Special Attack or Special Defense) by 10% and lower another by 10%; five (Hardy, Docile, Serious, Bashful, Quirky) change nothing. HP is never moved.
- **The stat is worked out as in the modern games**: the raised stat x 1.1 and the lowered one x 0.9, rounded down, after the rest of the formula. With [Gleaming IVs](../gleaming_ivs/README.md) and [Gleaming EVs](../gleaming_evs/README.md) the nature goes on top of their formula.
- **New Pokemon roll one**, each of the 25 with the same odds: wild Pokemon, gifts, the starter.
- **Your Pokemon from before the mod get one** the first time the game is loaded or saved with it. It is not rolled: it comes from the Pokemon's DVs and its trainer's ID, so loading the same save twice gives every Pokemon the same nature. It is kept from then on. A Pokemon that joins later without one (a Day-Care Egg, a trade) gets one the same way when you save.
- **Enemy trainers, the Battle Tower and link opponents have none**: their Pokemon fight with Crystal's stats, as before.
- **The summary shows it.** On Crystal's summary the name stands on the first (pink) page, on the free row under LEVEL UP, and on the stats (blue) page a ▲ beside a value marks the stat the nature raises and a ▼ the one it lowers (a neutral nature has none; nor do Gleaming EVs' and Gleaming IVs' SELECT views, which put their own rows there). With [Gleaming Party](../gleaming_party/README.md)'s GLEAMING summary, Info has the nature under the ID, "Adamant +Atk -SpA", the raised stat in red and the lowered one in blue, and Stats shows those two values in the same colours.
- **The nature travels with the Pokemon**: through the PC boxes, the Day-Care, evolution, hatching and the save.

Installing the mod is the switch: there is no option. Removing it leaves every Pokemon neutral again, and nothing else changes.

## For other mods

`mod.find("gleaming_natures").exports`:

| Call | What it does |
| --- | --- |
| `NAMES` | The 25 names, row by row: the row is the stat raised, the column the stat lowered. |
| `STATS` | The five stats, in that order: `attack`, `defense`, `speed`, `specialAttack`, `specialDefense`. |
| `get(mon, data?)` | The nature's name. One of the player's Pokemon without one gets it first. Nil for a Pokemon nobody owns that has none (neutral). |
| `set(mon, name, data?)` | Writes a nature by name, any case, and works the stats out again. Answers the name, or nil. |
| `effect(name)` | The stat it raises and the stat it lowers, as `STATS` keys; nil, nil for a neutral one. |
| `pick(up, down)` | The name that raises `up` and lowers `down`; the same stat twice is that row's neutral nature. |
| `hasNature(dvs)` | Whether a Pokemon's `dvs` table carries one. |

## How it works

The nature is two keys of the mod's own inside the Pokemon's `dvs` table, `natUp` and `natDown`, each from 0 to 4 (the stat raised and the stat lowered). Every engine routine that copies a Pokemon carries that table, and the save keeps every key of it.

Engine functions wrapped (permission `engine_internals`), each with its reason in its file: `Mon.stats` (src/Stats.lua), `Mon.randomDVs` and `Gift.giveEgg` (src/Roll.lua), and Crystal's summary's `SummaryMenu.pinkPlacements`, `bluePlacements` and `drawPlacements` (src/Summary.lua: the lists only gain entries; Crystal's font has no ▲ while the stats screen is open, so the ▲ is its ▼ drawn upside down). They are put on when every mod has loaded, outside Gleaming IVs' and Gleaming EVs' own.

## Tests

    scripts/test.sh mods/gleaming_natures/tests/natures_test.lua
    CRYSTAL_ROM=<your Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/natures.lua
    CRYSTAL_ROM=<your Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/summary.lua
