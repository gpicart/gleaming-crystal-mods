# Plan: CASUAL, Bottle Caps, the weekly cup and shiny trainers

Four things Gleaming Crystal has that no mod of this repository has yet,
brought to the original Pokemon Crystal inside the mods they belong to. No
new mod: each goes where its pieces already are.

| What | Goes into | Pull requests |
| --- | --- | --- |
| The weekly cup | `gleaming_frontier` | 2 |
| Shiny trainers | `gleaming_shiny` | 1 |
| Bottle Cap, Gold Bottle Cap, a Hyper Trainer | `gleaming_ivs` | 2 |
| CASUAL | `gleaming_comforts` | 1, plus small rows in the mods it touches |

## What was checked

- Gleaming's code: `cart/runtime/Cup.lua` (729 lines), `Casual.lua` (90),
  `GoldCap.lua` (154), `battle/Shinies.lua`.
- **The cup in Gleaming has five rules, not the three its docs list**:
  LITTLE, MONOTYPE, INVERSE, NO ITEMS and RENTAL, one a week in turn. A
  steward in the Indigo Plateau's Pokemon Center from the Hall of Fame on,
  one entry a week, three Pokemon picked on the Battle Tower's screen,
  copies at level 50, three trainers in a row healed between, 8 BP for the
  cup or 2 for each fight won short of it, a Gold Bottle Cap for every cup
  won, and Cap or Laser as the third trainer every other week.
- `gleaming_frontier` already has the BP (`exports.count/give/take`), sets
  built from Crystal's 251 for the Hall and the Arcade, level-50 copies of the
  party, and the Battle Tower's own pick screen.
- `gleaming_moveset` already edits the type chart (Fairy), so an inverted
  chart for one battle is within reach; checked for real in the cup's PR 2.
- **Crystal has no Bottle Caps and no Mr. Hyper.** In this repository Hyper
  Training is only planned, as the house TRAINER's row with `gleaming_ivs`
  (house-plan.md), not coded. `ivs-plan.md` left Bottle Caps for later.
  Without Hyper Training a Gold Bottle Cap has no use.
- New items are added by copying a template item's record
  (`gleaming_abilities/src/Items.lua`, from CALCIUM).
- In Crystal a shiny is its DVs (Defense, Speed and Special 10). Trainers'
  DVs are fixed by the game, and `gleaming_difficulty` raises them on Hard
  and Ultra (15 on Ultra). Forcing shiny DVs would weaken a boss there.
  `gleaming_shiny` leaves trainers alone today. The engine's `shiny.roll`
  hook gets only the DVs and is asked every time a Pokemon is drawn.
- Gleaming's CASUAL halves what the cart charges in money, doubles what
  trainers pay, gives the house for free and lets any Bottle Cap train all
  six stats. Crystal's own marts and BP are not touched.

## 1. The weekly cup (`gleaming_frontier`)

- **Where and when.** A steward in the Indigo Plateau's Pokemon Center, from
  the Hall of Fame on. One entry a week, won or lost. The week is the day
  counter of `gleaming_clock` in sevens, or the computer's date without it.
- **Five rules in turn**: LITTLE (species that can still evolve and have not
  evolved), MONOTYPE (the three share a type; the foes never have yours),
  INVERSE (the inverse type chart), NO ITEMS (nobody holds anything) and
  RENTAL (six Pokemon offered, three picked; your party is not used).
- **The entry.** Three Pokemon on the Battle Tower's screen, with its
  clauses and bans. A pick that breaks the week's rule is refused with the
  reason, and the entry is not spent.
- **The fights.** Three trainers in a row, healed between, three Pokemon each
  from the Hall's and Arcade's sets under the rule. Both sides at level 50 on
  copies, so a loss costs nothing. No money, no experience.
- **The rival.** With `gleaming_rivals`, every other week the third trainer
  is Kris (Chris), with a team of their own species where the rule allows.
- **Prizes.** 8 BP for the cup, 2 for each fight won short of it. Every cup
  won also gives a Gold Bottle Cap with `gleaming_ivs`, or 16 BP more
  without it.
- **RESULTS** at the steward: cups won under each rule, finals won against
  the rival.
- **Other mods.** AGENDA: the week's rule until you enter, and a GUIDE entry.
  RECORDS 2: CUPS. Debug tab: the week's rule, entry spent or not.

PR 1: the steward, the week, the five rules' checks, RESULTS, saves (no
battles yet; the picture of the steward's place first). PR 2: the fights,
INVERSE's chart, RENTAL, the rival, prizes, AGENDA/RECORDS/debug, docs.

## 2. Shiny trainers (`gleaming_shiny`)

- A row **SHINY TRAINERS**, ON by default.
- **Looks only.** The shiny colours and the sparkle, with no change to the
  DVs, so no stat changes on any difficulty. PR 1 starts by proving it on
  the engine (a palette choice for the trainer's Pokemon in battle).
  Fallback if the engine does not allow it: shiny DVs on NORMAL only, where
  the change is Attack 9 to 10.
- **Who**, always the same Pokemon in every battle and every save:
  - Silver's starter, and Kris's with `gleaming_rivals`, through their
    evolutions, from the first battle;
  - Bugsy's Scyther, Morty's Gengar, Clair's Kingdra, Misty's Starmie,
    Blaine's Rapidash, Sabrina's Alakazam, Karen's Houndoom and Blue's
    Arcanine, in the first battle and the rematches;
  - about one ordinary trainer in forty shows its last Pokemon shiny, by a
    hash of the class and name, so the phone rematches agree.
  - Lance and Red stay as Crystal has them.
- One shiny a team at most. Left out: the Battle Tower, the frontier, the
  cup, the wanderer, the challenger and the Rockets' squads.
- Debug tab row: "Shiny trainer here" for the next battle.

Status: done in PR 1. The engine draws the colours and the sparkle from the
Pokemon's `shiny` mark, so no DVs change and the fallback was not needed.

## 3. Bottle Caps and Hyper Training (`gleaming_ivs`)

- **Two items**: BOTTLE CAP (one IV to 31) and GOLD CAP (all six at 31).
  Copies of a template item's record, in the ITEM pocket, never sold for
  money.
- **A Hyper Trainer** in Celadon (a man in a house that has room, picture
  first). He asks which Pokemon and which stat, takes a cap, sets the IV to
  31; any level, no level rule (the game should not ask for grinding).
  The house
  TRAINER's HYPER TRAIN row (gleaming_house) calls the same code.
- **Where caps come from**: the BP shop's TRAINING shelf (BOTTLE CAP 18 BP,
  through `gleaming_frontier`'s `addRow`), the cup (GOLD CAP), COMPLETION at
  75% and 100% through `gleaming_records` (one GOLD CAP each), and a rare
  find in Gleaming Daily's market (one BOTTLE CAP a week at most).
- Without `gleaming_ivs` none of this exists and nothing asks for it.

PR 1: items, the Hyper Trainer, exports `hyperTrain(mon, stat)`. PR 2: the
sources in the other mods, debug rows, docs.

## 4. CASUAL (`gleaming_comforts`)

- A row **CASUAL**, OFF by default, for a player with little time. Nothing
  in a battle changes.
- **With it on**:
  - everything our mods charge in money costs half, rounded down to ¥100:
    the house and its upgrades, the market, EFFORT, Hyper Training's fee if
    any. Crystal's own marts, the Game Corner and BP are not touched;
  - trainers pay double, before the Amulet Coin's doubling;
  - the house is free at Nora's desk;
  - any BOTTLE CAP trains all six stats, as a GOLD CAP does.
- **How the others read it**: `comforts.exports.price(n)` (the halved price,
  or n) and `comforts.exports.casual()`. Each mod asks where it charges and
  where it says the price, so CASUAL works with any of them missing.
- It can be switched at any time; nothing is taken back when it goes off.

PR 1: the row, the pay, the exports, docs. Then a few lines in
`gleaming_house`, `gleaming_daily` and `gleaming_ivs` (in their own next PR,
or one small PR "CASUAL prices" touching the three).

## Order

All four can start in parallel. `gleaming_ivs` PR 1 before the cup's PR 2
and CASUAL's prices in it; the house's TRAINER row reuses `hyperTrain` when
it is coded. Every player-facing PR updates its mod's README and the
CHANGELOG.

## Left out

- Cap and Laser (not in Crystal; Kris takes the rival's place).
- MINT TEA (Crystal has no natures).
- Goldenrod's Mr. Hyper's brother and Mr. Efficient: the house TRAINER and
  the Hyper Trainer do their work.
