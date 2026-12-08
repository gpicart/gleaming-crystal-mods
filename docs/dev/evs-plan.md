# gleaming_evs: plan

Modern effort values for the ORIGINAL Pokemon Crystal on gen1recomp, as its
own mod: 510 in all and 252 a stat, in place of Gen 2's stat experience.
What a defeated Pokemon gives, the vitamins and the stats screen follow.

Status: plan. Nothing coded yet.

## Why a mod of its own

`gleaming_difficulty` (docs/dev/ai-scaling-difficulty-plan.md) gives its
bosses trained Pokemon, and its rule is that no boss is trained beyond what
the player can reach. With stat experience the player can max every stat, so
the rule means nothing; with modern EVs it is 510. `gleaming_difficulty` is
the only mod that needs this one. `gleaming_ai` and `gleaming_scaling` do
not.

It also stands alone, for a player who wants modern training on Crystal.

## What changes for the player, said plainly

The ceiling of one stat does not move: stat experience adds at most 63
points to a stat at level 100, and so do 252 EVs. What changes:

- **A total.** Crystal lets a Pokemon max all its stats. Here it maxes two
  and has 6 left over. A fully trained Pokemon is weaker than Crystal's; a
  Pokemon trained on purpose is as strong as ever where it matters. The
  README says this in its first lines.
- **What a defeated Pokemon gives**: 1 to 3 EVs in the stats its species is
  known for, not its whole base stats.
- **Special Attack and Special Defense are trained apart.**
- **It is fast.** 252 EVs are a few dozen battles, not hundreds.

## Decisions taken in the brainstorm

- **Its own mod**, `mods/gleaming_evs/`, id `gleaming_evs`, no dependencies.
  Installing it is the switch: no option.
- **Six EVs** (HP, Attack, Defense, Speed, Special Attack, Special Defense),
  0 to 252 each, 510 in all. The stat's formula takes `floor(EV / 4)` where
  it took the stat experience's term.
- **DVs are not touched.** They decide the shiny, the gender, Hidden Power
  and Unown's letter. The one Special DV still feeds both special stats.
- **The yields are the modern games' own**, typed by hand for the 251
  species (`src/Yields.lua`), a fact of the games like a base stat.
- **Everyone who took part gets the whole yield**, and so does the holder of
  an Exp. Share: no dividing, no halving. Pokerus doubles it.
- **Stats are recalculated when the battle ends**, not only on a level-up,
  so a level 100 Pokemon needs no box trick. Current HP rises by what the
  maximum rose.
- **Vitamins give 10 EVs up to 252**, without the old ceiling (Crystal has
  no training items, so a ceiling of 100 would leave 152 to battles alone).
  They refuse at 252 in the stat or 510 in all. Calcium trains Special
  Attack.
- **Zinc is a new item**, for Special Defense, sold beside Crystal's
  vitamins at their price.
- **A way to take EVs back**: a shop item that clears all of a Pokemon's EVs
  (name, price and shop in its pull request, shown first). Every battle
  gives EVs, wanted or not, and Crystal has no berries for this.
- **The stats screen shows them**: the blue page carries the total
  (`EVs 310/510`), and SELECT swaps the five stats for the six EVs.
- **Saves in progress are converted**, since the mod is public and will be
  installed on games already started (below).

## How it is stored

EVs live in the Pokemon's own `statExp` table, with six keys and no
`special`:

    statExp = { hp, attack, defense, speed, specialAttack, specialDefense }

This is the shape Gleaming Crystal's cartridge already uses, so it is known
to survive the engine's every path: saving, the boxes, the Day-Care,
evolution, hatching. The save and the boxes only clamp each value to
0-65535 and keep the keys.

A table WITH a `special` key is Crystal's stat experience and is read with
Crystal's formula. That is the whole rule, and it gives three things for
free:

- An enemy trainer's Pokemon (all zeros), a Battle Tower opponent and a link
  opponent keep the stats Crystal gives them.
- A new Pokemon (the engine makes it with five zeros) becomes six zeros the
  first time it gains or is shown.
- A Pokemon from before the mod is converted the first time the player's
  party or box is read after loading: each stat `min(252, ceil(sqrt(exp)))`,
  Special to both special stats, and if the six pass 510 they are scaled
  down in proportion (largest remainders first, so the total is exactly
  510). Its stats are recalculated then.

Removing the mod: the six-key table is read by Crystal's formula as very
little stat experience. The Pokemon is not broken, only untrained. The
README says so.

## Engine seams

None of these has a public hook, so they are `Patch.wrap`s (permission
`engine_internals`), each in one file with its reason, as in
`gleaming_split`:

| Seam | What the mod does |
| --- | --- |
| `Mon.stats(baseStats, dvs, level, statExp)` (`src/battle/gen2/Mon.lua`) | A six-key table takes the EV formula; anything else goes to the original. Every Gen 2 caller goes through it: level-up, evolution, vitamins, boxes, the battle's stats. |
| `Mon.gainStatExp(mon, loserDef, participants, doubled, halved)` | Replaced for the player's Pokemon: the species' yield, whole, doubled by Pokerus, stopped at 252 and 510. |
| `Mon.newStatExp()` | Left alone (see the `special` rule above). |
| The battle's end (`src/battle/gen2/Battle.lua`, where exp is given) | Recalculate the stats of who gained. |
| `ItemEffects` vitamins (`src/core/gen2/ItemEffects.lua`) | +10, the two ceilings, Calcium to Special Attack, Zinc. |
| `SummaryMenu.bluePlacements` and `update` (`src/ui/gen2/SummaryMenu.lua`) | The total, and SELECT's view. |

Zinc and the clearing item are registered as `gleaming_moveset` registers
its TMs (attributes copied from one of Crystal's own vitamins in the
player's data), and added to the marts by the mart's number, as
`gleaming_moveset/src/Places.lua` does.

To check in pull request 1, and written down in the README whatever the
answer: link battles and trades. The engine's link code sends the five
stat experience words by name (`src/link/Protocol.lua`), so a six-key table
arrives without its special part. The plan is to send nothing different
(a traded Pokemon arrives as Crystal's, with little stat experience) and to
say so; no change to the link code.

## For the other mods

`mod.find("gleaming_evs").exports`:

| Call | What it does |
| --- | --- |
| `MAX`, `TOTAL` | 252 and 510. |
| `get(mon)` | The six EVs of a Pokemon (converted if it was Crystal's). |
| `set(mon, evs)` | Writes six EVs, made legal, and recalculates the stats. |
| `legal(evs, first)` | A spread cut to 252 a stat and 510 in all, keeping the stats in `first` before the rest. `gleaming_difficulty` builds its bosses with it. |
| `yield(species)` | What the species gives. |

`gleaming_debug` (optional dependency): its party editor's stat experience
row edits EVs when this mod is installed, and this mod adds its own rows
(`src/Debug.lua`): max a spread, clear, a battle against a chosen yield.

## Pull requests

1. **Skeleton, formula, storage.** Manifest, README, the `special` rule,
   `Mon.stats`, conversion of a save in progress, the exports `get`, `set`,
   `legal`. The link check above. Unit tests on the real `Mon.stats` chain:
   an untrained Pokemon equals Crystal's, 252 equals Crystal's maxed stat,
   enemy and Battle Tower tables untouched, conversion totals.
2. **Yields.** `src/Yields.lua` for the 251 species, the gain (participants,
   Exp. Share, Pokerus, the two ceilings), stats after the battle. A test
   that every species has a yield of 1 to 3 in all, and a driver that
   defeats a wild Pokemon and reads the EVs.
3. **Vitamins and Zinc.** The five vitamins on EVs, Zinc as an item and in
   the marts that sell vitamins. Driver: buy and use.
4. **Stats screen.** The total and SELECT's view. Pictures of the real
   screen before it merges (the brainstorm's mock-up was approved as the
   idea).
5. **Clearing EVs.** The item, its shop and price, shown before coding.
6. **Closing.** `gleaming_debug` rows, `yield` export, README and CHANGELOG
   reviewed, the index listing, test zip.

Pull requests 2, 3 and 4 are independent after 1 and can be coded in
parallel. `gleaming_difficulty` can start on the exports after 1.

## Rules

The repository's own (CONTRIBUTING.md): English, public hooks first and
`Patch.wrap` only where no hook exists, no ROM data (the yields are typed by
hand), no screenshots in the tree, one squashed commit per pull request,
CHANGELOG and README in every pull request the player can notice.
