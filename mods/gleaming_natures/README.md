# Gleaming Natures

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Natures for the original Pokemon Gold, Silver and Crystal: every Pokemon has one of the 25 natures of the modern games, which raises one stat by a tenth and lowers another by a tenth.

Gold and Silver keep their Pokemon in the same DVs as Crystal and work their stats out with the same rules, so where this page says "Crystal's" (stats, summary, trainers) it means Gold's and Silver's too. Gold and Silver have no Battle Tower, and Gleaming Rivals and Gleaming House run on Crystal only, so the lines about them are Crystal's only.

Part of the [Modern Battle Mechanics Pack](../gleaming_pack_modern/README.md).

## What changes, said plainly

- **Every Pokemon has a nature.** Twenty of the 25 raise one stat (Attack, Defense, Speed, Special Attack or Special Defense) by 10% and lower another by 10%; five (Hardy, Docile, Serious, Bashful, Quirky) change nothing. HP is never moved.
- **The stat is worked out as in the modern games**: the raised stat x 1.1 and the lowered one x 0.9, rounded down, after the rest of the formula. With [Gleaming IVs](../gleaming_ivs/README.md) and [Gleaming EVs](../gleaming_evs/README.md) the nature goes on top of their formula.
- **New Pokemon roll one**, each of the 25 with the same odds: wild Pokemon, gifts, the starter.
- **The Everstone passes it on in the Day-Care.** A parent holding an EVERSTONE (a Ditto too) passes its nature to the Egg, every time; with both parents holding one, the Egg takes one of the two at random. Otherwise the Egg rolls its own. The nature is decided when Crystal decides the Egg (when the pair is left together), and the hatchling keeps it.
- **Synchronize** (with [Gleaming Abilities](../gleaming_abilities/README.md) installed and ABILITIES on): when the first Pokemon of your party has Synchronize, a wild Pokemon takes its nature one time in two, wherever it is met (grass, water, fishing, trees, the Bug-Catching Contest, a Pokemon that waits on the map). An Egg at the head of the party has no ability and does not count. A roaming beast takes it only the first time you meet it, and keeps that nature.
- **Your Pokemon from before the mod get one** the first time the game is loaded or saved with it. It is not rolled: it comes from the Pokemon's DVs and its trainer's ID, so loading the same save twice gives every Pokemon the same nature. It is kept from then on. A Pokemon that joins later without one (a trade) gets one the same way when you save. An Egg already waiting at the Day-Care when the mod is installed takes the nature of a parent holding an Everstone, or else its own sum.
- **Crystal's trainers, the Battle Tower and link opponents have none**: their Pokemon fight with Crystal's stats, as before, with two exceptions:
  - **With [Gleaming Difficulty](../gleaming_difficulty/README.md) on HARD or ULTRA**, the bosses' Pokemon (rivals included) from the first battle, apart from each rival's very first battle, and ordinary trainers' from your third badge have a nature that fits it: a fast one raises Speed (Jolly or Timid), a wall the defence it trained (Bold, Impish, Calm or Careful), any other the attack it hits with (Adamant or Modest); each lowers the attack it does not use. Your rival's first battle stays as Crystal has it.
  - **With [Gleaming Rivals](../gleaming_rivals/README.md)**, Cap and Laser have the natures Gleaming Crystal gives them (Cap's Vaporeon is Bold from Mahogany on, his last two teams and Laser's last are all natured), and Kris's last two teams have theirs, on every difficulty. Their other Pokemon are neutral, or follow Gleaming Difficulty's rule on HARD and ULTRA. Cap's phone tip about the mint tea comes back once you have been to Goldenrod.
- **The summary shows it.** On Crystal's summary the name stands on the first (pink) page, on the free row under LEVEL UP, and on the stats (blue) page the value of the stat the nature raises is printed in red and the one it lowers in blue (a neutral nature colours none; nor do Gleaming EVs' and Gleaming IVs' SELECT views, which put their own rows there). With [Gleaming Party](../gleaming_party/README.md)'s GLEAMING summary, Info has the nature under the ID, "Adamant +Atk -SpA", the raised stat in red and the lowered one in blue, and Stats shows those two values in the same colours.
- **The nature travels with the Pokemon**: through the PC boxes, the Day-Care, evolution, hatching and the save.
- **Mint tea changes it.** A lady in Goldenrod's Flower Shop, between the flower boxes at the back, brews a cup for ¥500 (half with [Gleaming Comforts](../gleaming_comforts/README.md)' CASUAL): pick the Pokemon, the stat the tea should bring out, then one of that stat's five natures (each says the stat it lowers). The nature it already has is free, B at any step leaves without paying, and an Egg is refused. She stands in the same place in Gold, Silver and Crystal: the Flower Shop is the same room in the three games. With [Gleaming House](../gleaming_house/README.md), the basement's trainer has a MINT TEA row: the same cup, in his words.

## Trading

- **With a game that has the mod**, a traded Pokemon keeps its nature.
- **With a game without the mod**, the Pokemon fights and is shown there with Crystal's stats, but the nature goes along hidden on it (gen1recomp keeps it with the Pokemon and in the save) and comes back with it. If that game installs the mod later, the Pokemon gets that same nature.
- **A Pokemon from a game that never had the mod** gets its nature from its DVs and its trainer ID, the same way your Pokemon from before the mod did. If it had a nature in a game with the mod long ago and the hidden record was lost on the way, this nature may not be the one it had.
- **NPC trades**: the Pokemon an NPC hands over gets its nature the same way, so the same trade always gives the same nature.
- **Link battles** use Crystal's stats for both sides, natures off, so both games work out the same numbers whether the other one has the mod or not.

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
| `teaUsed()` | Whether the player has ever had a nature changed by the tea (here or at the house). |
| `tea(vm, opts?)` | The mint tea's talk, from a script's mod command inside an open text box. `opts.lines` replaces her lines by key (`Tea.TEXT`), `opts.price` the base price. Answers `"no"`, `"poor"`, `"none"`, `"egg"`, `"same"` or `"changed"`. |

## How it works

The nature is two keys of the mod's own inside the Pokemon's `dvs` table, `natUp` and `natDown`, each from 0 to 4 (the stat raised and the stat lowered). Every engine routine that copies a Pokemon carries that table, and the save keeps every key of it.

Engine functions wrapped (permission `engine_internals`), each with its reason in its file: `Mon.stats` (src/Stats.lua), `Mon.randomDVs`, `Mon.new` (wild Pokemon only, for Synchronize), `Unown.wildDVs` (to tell its fresh roll from fixed DVs) and `Gift.giveEgg` (src/Roll.lua), `Protocol.packMon2` and `NpcTrade.perform` (src/Link.lua), and Crystal's summary's `SummaryMenu.pinkPlacements`, `bluePlacements` and `drawPlacements` (src/Summary.lua: the lists only gain entries, and the two values are drawn through the page's palette with a red or blue ink). They are put on when every mod has loaded, outside Gleaming IVs' and Gleaming EVs' own. The tea lady is an object added to the Flower Shop's map and a script of the mod's own (src/Tea.lua), no engine wrap.

In a trade the nature travels as a record in the packet's `extra` (key `gleaming_natures`: `v`, `up`, `down`), which gen1recomp carries and keeps on the Pokemon. A Pokemon announced by `pokemon.received` gets no nature until `trade.completed` makes it the player's; that handler runs last (priority -100), after mods that build the Pokemon's table again on the same event.

Public events: `breeding.egg_created` gives a Day-Care Egg its nature (the Everstone's or a roll), late, after Gleaming IVs builds the Egg's table again; `egg.hatched` makes sure the hatchling has it. The rules themselves are in src/Breed.lua.

## Debug menu

With `gleaming_debug` (a development tool, never in a release) installed: a **Nature** row after Held item in the party editor (A opens the 25, one tab per stat raised, SELECT goes round them; None takes it off), and a **Natures** card on the Mods page: Party natures, Clear the party (back to no nature, as before the mod: the next save gives the sum's), Trade the lead (the lead through the real link packet and back, with every mod's record) and Trade, no mod (the same without this mod's record).

## Tests

    scripts/test.sh mods/gleaming_natures/tests/*_test.lua
    CRYSTAL_ROM=<your Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/natures.lua
    CRYSTAL_ROM=<your Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/breed.lua
    CRYSTAL_ROM=<your Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/summary.lua
    CRYSTAL_ROM=<your Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_natures gleaming_ivs gleaming_evs" \
      tools/driver.sh mods/gleaming_natures/tests/drivers/link_debug.lua
    CRYSTAL_ROM=<your Crystal 1.1 ROM> DRIVER_MODS="gleaming_natures gleaming_house" tools/driver.sh mods/gleaming_natures/tests/drivers/tea.lua

The drivers run on Gold and Silver too, with that game's own ROM (the house part of `tea.lua` and the Crystal-only mods' parts are skipped there):

    VERSION=gold GOLD_ROM=<your Gold ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/natures.lua
    VERSION=silver SILVER_ROM=<your Silver ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/tea.lua

## Installing

From gen1recomp's mod manager, or download `gleaming_natures-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/natures-plan.md](../../docs/dev/natures-plan.md), [docs/dev/gold-silver-plan.md](../../docs/dev/gold-silver-plan.md).
