# gleaming_natures: plan

Natures for the ORIGINAL Pokemon Crystal on gen1recomp, as their own mod:
each Pokemon has one of the 25 natures of the modern games, which raises one
stat by a tenth and lowers another by a tenth, and the game's people and
rules around them (Goldenrod's mint tea, the Everstone in the Day-Care,
Synchronize, the trainers' natures) come with it.

Status: done, version 1.0.0 (2026-12-14): pull requests 1 to 6 are in (#249, #256, #253, #251, #252 and the closing one).

## Why it is possible after all

The list of Gleaming features still without a mod had natures as "not
portable". The only reason given was that Crystal has none. That is not a
technical block: `gleaming_ivs` already keeps data of its own inside a
Pokemon's `dvs` table, and every engine routine that matters (the stats,
the Day-Care, the boxes, the save) is handed that table. Gleaming Crystal
itself keeps the nature there too (`dvs.nature`). So a nature can live in
the same place, travel with the Pokemon everywhere and reach the stats
formula.

It stands alone, and it is an optional dependency of the mods that use it
(below).

## What changes for the player, said plainly

- **Every Pokemon has a nature.** Twenty of the 25 raise one stat (Attack,
  Defense, Speed, Special Attack, Special Defense) by 10% and lower another
  by 10%; five are neutral. HP is never moved.
- **The summary shows it**, and which stat it raises and lowers.
- **A tea lady in Goldenrod's Flower Shop changes it** for ¥500 a cup.
- **An Everstone passes it on in the Day-Care**, and **Synchronize** makes
  wild Pokemon share it half the time (with `gleaming_abilities`).
- **Trainers**: Crystal's own trainers stay neutral, as today. With
  `gleaming_difficulty` on HARD and ULTRA, and for Cap, Laser and Kris
  (`gleaming_rivals`), their Pokemon get natures that fit them.

The README says this in its first lines.

## Decisions taken in the brainstorm

- **Its own mod**, `mods/gleaming_natures/`, id `gleaming_natures`, no
  dependencies. Installing it is the switch: no option.
- **The 25 natures of the modern games**, with their English names, in the
  modern order (a 5 x 5 grid: the row is the stat raised, the column the
  stat lowered; the diagonal is the five neutral natures).
- **New Pokemon roll one** at random: wild, gifts, Eggs, the starter.
- **Pokemon the player already has** get theirs from a sum over their DVs
  and their trainer ID, written down the first time the party or a box is
  read. So the same Pokemon always gets the same nature, even when a save
  is loaded twice without saving.
- **Enemy trainers, the Battle Tower and link opponents** keep no nature
  (neutral, as Crystal), except the two cases under Trainers.
- **Stats**: x1.1 and x0.9, rounded down, after the rest of the formula,
  as in the modern games.
- **Screens**: Crystal's look and gleaming_party's Gleaming look both show
  it. A mock-up is shown before coding.
- **Mint tea**: Goldenrod's Flower Shop, ¥500 a cup from the start, the
  stat it raises first and then the nature, the nature it already has free,
  B anywhere free. With `gleaming_house`, the house trainer's MINT TEA row,
  same price and rules.
- **Everstone**: a parent holding one (Ditto included) passes its nature to
  the Egg, every time; otherwise the Egg rolls one.
- **Synchronize** (with `gleaming_abilities`): when the first Pokemon of
  the party has it, a wild Pokemon takes its nature one time in two.
- **Trainers** (with `gleaming_difficulty` on HARD and ULTRA, from three
  badges, as in Gleaming): a nature that raises the side its moves hit
  with (`Difficulty.side`: Attack or Special Attack) and lowers the other
  attacking stat; a fast Pokemon (the spread that puts its second 252 in
  Speed) raises Speed instead (Jolly or Timid). The bosses' teams get the
  same rule: no team is typed by hand.
- **Cap, Laser and Kris** get Gleaming's natures back (Cap's and Laser's
  from `cart/runtime/rivals/Cap.lua` and `Laser.lua`; Kris's chosen the
  same way), and Cap's tip about the tea comes back.
- **Links and trades**: the nature travels with the Pokemon when both
  games have the mod. A Pokemon that comes back from a game without it
  gets the nature of the sum above, which may not be the one it had. The
  README says so.
- **Not touched**: DexNav, the daily alpha and the Battle Tower's teams.

## How it is stored

Two keys of the mod's own inside the `dvs` table, each from 0 to 4:

- `natUp`, the stat the nature raises (0 Attack, 1 Defense, 2 Speed,
  3 Special Attack, 4 Special Defense);
- `natDown`, the stat it lowers, in the same order.

The nature is the pair: `natUp == natDown` is one of the five neutral ones
(Hardy, Docile, Serious, Bashful, Quirky, on the diagonal). The names live
in `src/Natures.lua` and nothing outside that file reads the keys. Values
from 0 to 4 survive every clamp the engine has on DVs (0-15).

A table without the keys has no nature: it is read as neutral, and the
player's own Pokemon get one written the first time they are read.

Removing the mod: the two keys are ignored and every Pokemon is neutral
again. Nothing else changes.

To check in pull request 1, with a test for each: that the keys survive
the save, the boxes, the Day-Care, evolution and hatching, beside
`gleaming_ivs`'s keys; and each place that copies the DVs by name and so
drops the rest, wrapped or listed (`gleaming_ivs` found `Gift.giveEgg`).

## Engine seams

Public hooks first; where there is none, a `Patch.wrap` (permission
`engine_internals`), each in one file with its reason.

| Seam | What the mod does |
| --- | --- |
| `Mon.stats(baseStats, dvs, level, statExp)` (`src/battle/gen2/Mon.lua`) | Multiplies the five stats by the nature of the table. Installed at `game.ready`, OUTSIDE `gleaming_ivs`'s and `gleaming_evs`'s wraps: `gleaming_ivs` does not call the original for an IV table, so a nature wrap inside it would be skipped. |
| `Mon.randomDVs` | A new Pokemon's table gets a nature (Synchronize decides here when it applies). |
| Hatching (`src/core/gen2/Gift.lua`) | The Egg's keys are kept. |
| Hook `breeding.egg_created` | The Everstone, or a roll. |
| `SummaryMenu` (`src/ui/gen2/SummaryMenu.lua`) | The nature in Crystal's look. |
| `Protocol.packMon2` (`src/link/Protocol.lua`) | The nature in the packet's extra record, put back on arrival. |
| Party and boxes, once after loading | Pokemon without a nature get the one from the sum. |

## For the other mods

`mod.find("gleaming_natures").exports`:

| Call | What it does |
| --- | --- |
| `NAMES` | The 25 names, in the grid's order. |
| `get(mon)` | The nature's name (written first if it had none). |
| `set(mon, name)` | Writes a nature and recalculates the stats. |
| `effect(name)` | The stat it raises and the stat it lowers (nil, nil for a neutral one). |
| `pick(up, down)` | The name that raises `up` and lowers `down`. |
| `hasNature(dvs)` | Whether a table carries one. |

The mods that use them, each only when this mod is installed:

- `gleaming_party`: the Gleaming look's nature line and coloured stats.
- `gleaming_house`: the trainer's MINT TEA row (`src/Trainer.lua`, the row
  list already follows the installed mods).
- `gleaming_abilities`: Synchronize's README line; the rule itself lives
  in this mod and reads the lead's ability through abilities' exports.
- `gleaming_difficulty`: the trainers' natures above.
- `gleaming_rivals`: Cap's, Laser's and Kris's natures, and Cap's tea tip.
- `gleaming_debug`: a Nature row in the party tab (this mod's
  `src/Debug.lua`).

## Pull requests

1. **Skeleton, storage, formula.** Manifest, README, `src/Natures.lua`
   (names, keys, grid), the `Mon.stats` wrap, new Pokemon, the sum for old
   ones, hatching's copy, exports. Unit tests on the real `Mon.stats` chain
   with and without `gleaming_ivs` and `gleaming_evs`; the keys through a
   save and a box. Driver: catch a wild Pokemon, save, load, read it back.
2. **Screens.** Crystal's summary and gleaming_party's Gleaming look.
   Mock-up first, pictures of the real screens before it merges.
3. **Mint tea.** The tea lady in Goldenrod's Flower Shop (her place shown
   in a picture first) and the house trainer's MINT TEA row. Driver: a cup,
   a free cup, B.
4. **Everstone and Synchronize.** Driver: a Day-Care Egg from a parent
   holding an Everstone.
5. **Links, trades and debug.** The nature in the link packet, NPC
   trades, the debug row. The README's paragraph on trading with a game
   without the mod.
6. **Trainers and rivals, and closing.** Last, on purpose (the owner's
   pick): `gleaming_difficulty`'s natures on HARD and ULTRA, the bosses',
   Cap's, Laser's and Kris's, Cap's tea tip; then README and CHANGELOG
   reviewed, other mods' READMEs (abilities' Synchronize), the index
   listing, test zip.

Pull request 1 comes first. Pull requests 2, 3, 4 and 5 are independent
after 1 and can be coded in parallel; 6 last, once the rest is merged.

## Rules

The repository's own (CONTRIBUTING.md): English, public hooks first and
`Patch.wrap` only where no hook exists, no ROM data, no screenshots in the
tree, one squashed commit per pull request, CHANGELOG and README in every
pull request the player can notice. The tea lady's lines are written new:
Gleaming's came from Polished's ROM, which a mod for Crystal cannot read.
