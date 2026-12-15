# Plan: trade evolutions without trading

Gleaming Crystal lets every trade evolution happen without a second game.
This brings the same rule to the original Pokemon Gold, Silver and Crystal,
as one new OPTIONS row of `gleaming_comforts`: **TRADE EVOS**, on by
default.

| What | Goes into | Pull requests |
| --- | --- | --- |
| The rule, the bag use, CAN EVOLVE | `gleaming_comforts` | 1 |
| The Pokedex's line, debug rows, docs | `gleaming_dex`, `gleaming_comforts` | 1 |

## What was checked

- Gleaming Crystal's own rule (gleaming-crystal `cart/runtime/Evolutions.lua`,
  `docs/differences.md`): the Linking Cord rows (Kadabra, Machoke, Graveler,
  Haunter) evolve by level at 37; the trade items are used from the bag on
  the Pokemon, like a stone; a real trade holding the item still evolves it.
- gen1recomp v0.4.7 (`.upstream/src/core/gen2/Evolution.lua`): a species row
  is `{ method, into, level, item, time }`. `EVOLVE_TRADE` only answers
  `ctx.link` (a trade); a stone's use comes as `ctx.force` + `ctx.item`.
  `Evolution.methodFor` reads the `evolution_methods` registry before the
  engine's own records, so a mod can answer `EVOLVE_TRADE` its own way.
  `Evolution.apply` drops the held item on every `EVOLVE_TRADE` row that has
  an item, which is right only for a real trade.
- Crystal's ten trade rows: Kadabra -> Alakazam, Machoke -> Machamp,
  Graveler -> Golem, Haunter -> Gengar (no item); Poliwhirl -> Politoed and
  Slowpoke -> Slowking (King's Rock), Onix -> Steelix and Scyther -> Scizor
  (Metal Coat), Seadra -> Kingdra (Dragon Scale), Porygon -> Porygon2
  (Up-Grade). Gold and Silver have the same rows and the same four items.
- The four items are already found in all three games; none is added
  anywhere.
- Gen 2's party screen (`src/ui/gen2/PartyMenu.lua`) shows no ABLE / NOT
  ABLE for a stone (only Gen 1's does), so a trade item used from the bag
  looks exactly like a stone: the party list, then the evolution or "It
  won't have any effect.".
- `gleaming_comforts`' CAN EVOLVE (`src/CanEvolve.lua`) leaves trade rows
  unmarked on purpose; `gleaming_dex`'s `Facts.how` writes "Trade" and
  "Trade, Metal Coat". `gleaming_scaling` and `gleaming_difficulty` already
  count a trade row as level 37 for trainers' Pokemon.

## The rule (TRADE EVOS ON)

- **Kadabra, Machoke, Graveler and Haunter** evolve on a level up at **37 or
  more**, like a level row: after a battle, with a Rare Candy, and again on
  the next level when the player cancels it with B. An Everstone stops it.
- **King's Rock, Metal Coat, Dragon Scale and Up-Grade** are used from the
  bag on a party Pokemon, like a stone: on one it evolves, the evolution
  plays and the item is used up; on the rest, "It won't have any effect.". An
  Everstone stops it (Gleaming's rule; Crystal's stones ignore it). Holding
  the item does nothing by itself.
- **A real trade** still evolves a Pokemon of the ten rows as Crystal does
  (the item held for the six item rows, which the trade uses up).
- A level-37 evolution or a bag use keeps the Pokemon's held item.

With TRADE EVOS OFF, nothing changes from Crystal.

## 1. The rule (`gleaming_comforts`)

- The `TRADE EVOS` toggle, after CAN EVOLVE; its line in `gleaming_menus`'
  option help ("Trade evolutions happen without a trade.").
- `src/TradeEvos.lua`: an `EVOLVE_TRADE` record in `evolution_methods` that
  answers the three ways above when the row is on, and Crystal's own check
  when it is off; a wrap of `Evolution.apply` that keeps the held item when
  the evolution did not come from a trade.
- The four items get `fieldMenu = ITEMMENU_PARTY` and a stone `item_effects`
  record while the row is on (Crystal's own attributes when it is off).
- CAN EVOLVE marks the four at 37 or more and the six when their item is in
  the bag (it asks Crystal's check, which the hook answers).
- Unit tests for every row and the option off; a driver (`trade_evos`) on
  Crystal and Gold: Kadabra 36 -> Rare Candy -> Alakazam; Onix + Metal Coat
  from the bag -> Steelix holding its item; Seadra with an Everstone, refused;
  option off, no change. Pictures of the party list and the
  evolution before the merge.
- README and CHANGELOG.

## 2. The Pokedex and closing

- `gleaming_dex`'s evolution line reads "Lv37" and "Metal Coat" (the item
  alone, as a stone reads) for the
  trade rows when `gleaming_comforts`' TRADE EVOS is on (an export
  `tradeEvos()` the dex asks for), and "Trade" as now otherwise.
- `gleaming_debug`: on the Comforts tab, "Trade items" (one of each and a
  Rare Candy) and "Kadabra a level short" (a Kadabra at 36 joins).
- Docs: `gleaming_comforts` README, `gleaming_dex` README, CHANGELOG; this
  plan's Status line.

## Order

PR 1, then PR 2. Nothing asks for grinding: the four items are where Crystal
puts them.

## Left out

- A new item (a Linking Cord) for the four plain rows: the owner chose the
  level 37 rule, as in Gleaming Crystal.
- Gleaming's later-generation trade items (Protector, Electirizer...):
  Crystal has none of their evolutions.
- In-game trades with NPCs: unchanged.

Status: PR 1 #330 merged, PR 2 coded; gleaming_comforts TRADE EVOS done.
