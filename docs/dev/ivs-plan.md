# gleaming_ivs: plan

Modern individual values for the ORIGINAL Pokemon Crystal on gen1recomp, as
its own mod: six IVs from 0 to 31 in place of Gen 2's four DVs, and the
things Crystal reads out of the DVs (the shiny, the gender, Unown's letter,
Hidden Power, what an Egg inherits) each decided on its own.

Status: plan. Nothing coded yet.

## Why a mod of its own

In Crystal a shiny IS its DVs (Defense, Speed and Special 10, Attack one of
eight values), a female has a low Attack DV, Unown's letter and Hidden
Power's type are DV bits. So a shiny can never have perfect stats, and no
mod can hand out "a shiny with perfect DVs" (the house's garden pen wants
exactly that). `gleaming_evs` left the DVs alone on purpose; this mod is its
sibling for the other half of a Pokemon's training.

It stands alone, and it is an optional dependency of the mods that make
Pokemon (below).

## What changes for the player, said plainly

Strength barely moves: a DV of 15 is worth 30 points at level 100 and an IV
of 31 is worth 31. What changes:

- **HP has its own IV** (Crystal builds it from the low bits of the other
  four), and **Special Attack and Special Defense have one each**.
- **A shiny can have any IVs**, and any IVs can be shiny.
- **Gender follows the species' ratio and nothing else.** A female is no
  longer a Pokemon with a low Attack.
- **Unown's letter is its own roll** among the letters unlocked.
- **Hidden Power** takes its type from the six IVs with the modern rule and
  always has 60 power. Six IVs of 31 give Dark, as in the modern games.
- **Eggs inherit three IVs** from their parents.

The README says this in its first lines.

## Decisions taken in the brainstorm

- **Its own mod**, `mods/gleaming_ivs/`, id `gleaming_ivs`, no dependencies.
  Installing it is the switch: no option.
- **Six IVs**, 0 to 31. The stat's formula takes the IV where it took twice
  the DV.
- **Pokemon the player already has are converted**: IV = DV x 2 + 1, HP from
  Crystal's HP DV, Special to both special stats. A DV of 15 becomes 31 and
  no stat goes down. A shiny stays shiny, and gender and letter stay what
  they were.
- **Shiny is its own roll**, Crystal's 1 in 8192, kept on the Pokemon as a
  mark. `gleaming_shiny`'s SHINY ODDS adds its roll on top, as today.
- **Gender** is rolled from the species' ratio and kept.
- **Unown's letter** is rolled among the unlocked letters and kept.
- **Hidden Power**: modern type rule over the six IVs (the same sixteen
  types, in Crystal's order), power 60.
- **Breeding**: the Egg takes three different IVs from its parents (each
  from either parent at random) and rolls the rest. Crystal's "these two
  are too alike" rule (same Defense DV and low Special bits never breed) is
  dropped for Pokemon on IVs. An Egg with a shiny parent is shiny 1 time in
  64: in Crystal that was a side effect of the DVs, here it is a rule
  written down.
- **Links and trades** with a game without the mod: the Pokemon travels as
  Crystal's DVs worth the same stats, and a shiny arrives shiny.
- **The stats screen shows them**: a third view on the blue page (stats,
  EVs, IVs with SELECT). A mock-up is shown before coding.
- **Enemy trainers, the Battle Tower and link opponents are not touched**:
  their DVs are read with Crystal's formula, as they are today.
- **Bottle Caps** (an item that raises an IV to 31) are left for a later
  pull request, with `gleaming_frontier`'s Battle Points shop.

## How it is stored

IVs cannot be written over the DVs: the save reader clamps every value of a
Pokemon's `dvs` table to 0-15 (`scrubKnownMon`, `src/core/SaveData.lua`),
the boxes flag anything above 15, and the link packs four nibbles.

They live INSIDE the `dvs` table, under the mod's own keys, every value from
0 to 15 so that the clamp leaves them alone (it keeps the keys):

- Crystal's own four keys (`attack`, `defense`, `speed`, `special`) are the
  top four bits of the Attack, Defense, Speed and Special Attack IVs. So the
  table is always a legal set of Crystal DVs worth the same stats, with no
  second copy to keep in step.
- The mod's keys hold the rest: the low bit of each of those four, the HP
  and Special Defense IVs (top four bits and low bit apart), the shiny
  mark, the gender, Unown's letter (two keys), and a marker that says "this
  table is IVs". The names are fixed in pull request 1 (`src/Ivs.lua`), and
  nothing outside that file reads them.

Why inside `dvs` and not a field beside it: every routine of the engine that
matters is handed the `dvs` table and not the Pokemon. `Mon.stats`, the
`shiny.roll` and `gender.roll` hooks, `Unown.letterFromDVs`,
`Battle:hiddenPower` (Transform's copy included) and the Day-Care all read
that one table, so what it carries reaches all of them.

A table WITHOUT the marker is Crystal's DVs and is read with Crystal's
rules. That is the whole rule, as `special` is for `gleaming_evs`:

- An enemy trainer's Pokemon, a Battle Tower opponent, an NPC's trade and a
  link opponent keep what Crystal gives them.
- A Pokemon from before the mod is converted the first time the player's
  party or box is read after loading (above), and its stats recalculated.

Removing the mod: the four DVs are legal Crystal DVs and the other keys are
ignored. The Pokemon loses at most a point or two a stat, HP and Special
Defense go back to Crystal's rule, and a shiny whose DVs are not Crystal's
shiny DVs shows as shiny only where the engine reads the Pokemon's own
mark. The README says so.

To check in pull request 1, with a test for each: that the keys survive the
save, the boxes, the Day-Care and evolution; and the places that copy the
four DVs by name and so drop the rest (`Gift.lua`'s hatching copy is one),
each wrapped or listed.

## Engine seams

Public hooks first; where there is none, a `Patch.wrap` (permission
`engine_internals`), each in one file with its reason.

| Seam | What the mod does |
| --- | --- |
| `Mon.stats(baseStats, dvs, level, statExp)` (`src/battle/gen2/Mon.lua`) | A marked table takes the six IVs; anything else goes to the original. Wrapped outside `gleaming_evs`'s wrap, so the two work together and alone. |
| `Mon.new` | A Pokemon built with no DVs given (wild, gift, Egg) rolls six IVs, its shiny, gender and letter. One built with DVs given stays Crystal's until the player owns it, except Unown. |
| Hooks `shiny.roll`, `gender.roll` | Answer from the table's own marks. |
| `Unown.letterFromDVs` (`src/core/gen2/Unown.lua`) | The kept letter for a marked table. |
| Box display (`src/box/Catalog.lua`) | Reads Crystal's DV pattern and not the mark: the mark wins. |
| `Battle:hiddenPower` (`src/battle/gen2/Battle.lua`) | Modern type, power 60, for a marked table. |
| `Breeding` egg DVs and `Breeding.dvsMatch` (`src/core/gen2/Breeding.lua`) | Inheritance of three IVs, the 1 in 64, no "too alike" rule. |
| Hatching (`src/core/gen2/Gift.lua`) | The Egg's whole table is kept. |
| `Protocol.packMon2` (`src/link/Protocol.lua`) | A shiny leaves with Crystal's shiny DVs; the Pokemon at home is not changed. |
| `SummaryMenu` (`src/ui/gen2/SummaryMenu.lua`) | The IV view. |

Left as they are, and checked: the Bug Contest's score (it reads DV bits,
which stay legal), the Hall of Fame record, roamers (the slot keeps the
same table), the Red Gyarados (forced shiny).

## For the other mods

`mod.find("gleaming_ivs").exports`:

| Call | What it does |
| --- | --- |
| `MAX` | 31. |
| `get(mon)` | The six IVs of a Pokemon, as a new table (converted first if it was on DVs). |
| `set(mon, ivs)` | Writes six IVs, each cut to 0-31, and recalculates the stats. |
| `perfect()` | Six IVs of 31. |
| `isShiny(mon)`, `setShiny(mon, yes)` | The shiny mark, apart from the IVs. |
| `gender(mon)`, `setGender(mon, gender)` | The kept gender, within what the species allows. |
| `isIvs(dvs)` | Whether a table is on IVs. |

The mods that write DVs today move to these calls when this mod is
installed, and keep what they do when it is not (pull request 7):

- `gleaming_shiny`: `setShiny` instead of Crystal's shiny DVs.
- `gleaming_dexnav`: the chain's raised DVs and its shiny.
- `gleaming_abilities`: Cute Charm's choice of gender; the ability slot.
- `gleaming_party`: the summary's DV row shows IVs.
- `gleaming_debug`: its DV editor edits IVs, and this mod adds its own rows
  (`src/Debug.lua`): perfect, zero, shiny on and off, gender.
- `gleaming_daily`, `gleaming_rockets`, `gleaming_scaling`,
  `gleaming_records`, `gleaming_difficulty`: read through and checked; the
  Pokemon they build for trainers stay on Crystal's DVs.

The house mod's garden pen calls `set(mon, perfect())` and `setShiny`.

## Pull requests

1. **Skeleton, storage, formula.** Manifest, README, `src/Ivs.lua` (the
   keys, the marker, pack and unpack), `Mon.stats`, conversion of a save in
   progress, the exports `get`, `set`, `perfect`, `isIvs`. Unit tests on
   the real `Mon.stats` chain: a converted Pokemon never loses a stat, 31
   against Crystal's 15, unmarked tables untouched, with and without
   `gleaming_evs`, the keys through a save and a box.
2. **New Pokemon.** `Mon.new`, the shiny mark and its roll, gender, Unown's
   letter, the box display, hatching's copy; the exports `isShiny`,
   `setShiny`, `gender`, `setGender`. Tests: the rates over many rolls, a
   shiny with 31s, a female with Attack 31. Driver: catch a wild Pokemon,
   save, load, read it back.
3. **Hidden Power.** Type and power, and the type shown wherever a mod
   shows it. Test: the sixteen types reachable, 31s give Dark.
4. **Breeding.** Three inherited IVs, the 1 in 64, the dropped rule.
   Driver: a Day-Care Egg from two known parents.
5. **Links and trades.** What leaves, what comes back, NPC trades. The
   README's paragraph on trading with a game without the mod.
6. **Stats screen.** The IV view, alone and beside `gleaming_evs` and
   `gleaming_party`. Mock-up first, pictures of the real screen before it
   merges.
7. **The other mods.** The list above, each with its test.
8. **Closing.** Debug rows, README and CHANGELOG reviewed, the index
   listing, test zip.

Pull request 2 follows 1. Pull requests 3, 4, 5 and 6 are independent after
2 and can be coded in parallel; 7 after 2. The house mod can use the
exports after 2.

## Rules

The repository's own (CONTRIBUTING.md): English, public hooks first and
`Patch.wrap` only where no hook exists, no ROM data, no screenshots in the
tree, one squashed commit per pull request, CHANGELOG and README in every
pull request the player can notice.
