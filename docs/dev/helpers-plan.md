# Plan: Gleaming Crystal's small helpers

Eight small things Gleaming Crystal has that no mod of this repository has
yet, brought to the original Pokemon Crystal. Seven go into the mods where
their pieces already are. The info key items and the TM Radar get a new,
optional mod, because they hide things the other mods show today.

| What | Goes into | Pull requests |
| --- | --- | --- |
| START on the summary opens the Pokedex; new entry after an evolution | `gleaming_dex` | 1 |
| Held Items pocket, no pocket limit, sorting | `gleaming_menus` | 2 |
| Critical captures; the Tree Mallet | `gleaming_comforts` | 2 |
| Moves of the pre-evolutions; the egg-move tutor | `gleaming_moveset` | 2 |
| Seven info key items and the TM Radar | new mod `gleaming_unlocks` | 3 |

## What was checked

- gen1recomp v0.4.7 (`.upstream`): the bag's pockets hold ITEM 20,
  BALL 12, KEY_ITEM 25, TM_HM 57 stacks (`src/inventory/Bag.lua`,
  `POCKET_CAPACITY`, read through `Bag.capacity`; ITEM also reads
  `data.constants.bagSize`).
- **Crystal has no critical capture.** `Catching.attempt` rolls once and
  leaves `shakes` empty. Porting it means adding the rule, not only showing
  it.
- `gleaming_dex` already opens the new entry after a catch (the engine's
  `PokedexMenu` `newEntry`). After an evolution the engine only marks the
  Pokedex (`Evolution.markPokedex`), with no screen.
- `gleaming_comforts`' RELEARN reads `data.pokemon[species].levelMoves`, the
  Pokemon's own list only. `gleaming_house`'s Tutor Master teaches the five
  tutors of `gleaming_moveset` and has no EGG MOVE row.
- `gleaming_menus`' bag: START switches between the cards and the grid.
- Crystal's Ilex Forest has the Headbutt tutor; `gleaming_dexnav`'s tree
  call says "Need Headbutt!" without a Pokemon that knows it.
- Gleaming's own docs (`docs/extras.md` of gleaming-crystal) for each helper.

## 1. `gleaming_dex`: from the summary, and after an evolution

- **START on a Pokemon's summary** (party or PC box, any page) opens its
  species' entry on the Moves tab; left and right turn the tabs, B comes
  back to the summary. Not in battle, not for an Egg, not before Oak's
  Pokedex. With Crystal's summary and with `gleaming_party`'s, which shows
  "START Dex" at the foot of Info and Stats when this mod is installed (an export the party
  mod asks for).
- **A new entry after an evolution**: when a Pokemon evolves into a species
  not caught yet, its entry opens after the evolution, with its cry and the
  red "New", as after a catch; A or B closes it. Every kind of evolution.
- Debug: "Evolve the lead" row on the Dex tab.

PR 1: both, the driver, docs.

## 2. `gleaming_menus`: the bag

- **No pocket is ever full.** `Bag.capacity` answers a number no bag reaches
  for every pocket (ITEM through `bagSize`, the others by a wrap), with BAG
  GLEAMING and CRYSTAL alike. Crystal's PC keeps its 50.
- **A Held Items pocket**, second, for every item whose only use is to be
  held (Leftovers, the type boosters, Quick Claw, King's Rock, Everstone,
  Lucky Egg, Amulet Coin...), and new held items of other mods. Its own
  tile on the bar; GIVE from the party opens on it. With BAG CRYSTAL the
  pocket is a fifth page of Crystal's pack (picture first).
- **Sorting**: START in the bag opens a small menu, Name, Qty, Type, View,
  Quit. Name sorts the pocket by name, Qty by quantity, Type puts the
  evolution items first in Items (elsewhere it is Name), View switches cards
  and grid as START does today. The TM/HM pocket has View only. In battle
  too.

PR 1: no limit + Held Items pocket (mock first; done). PR 2: the sort menu (mock
first), debug rows, docs (done; TYPE only in Items, where it differs from Name).

## 3. `gleaming_comforts`: critical captures and the Tree Mallet

- **CRITICAL CATCH**, ON by default (OFF: Crystal's single roll). Before the
  usual roll, a critical capture is rolled with the later games' rule, the
  catch value times a factor that grows with how many species you have
  caught. Crystal has 251, so the steps are the later games' at the same
  share of the Pokedex: none under 12 caught, x0.5 from 12, x1 from 58,
  x1.5 from 116, x2 from 174, x2.5 from 232. A critical capture always
  catches. It shows: four little stars fly out of the ball when it shuts,
  one shake, and "A critical capture!" before "Gotcha!". Gleaming Comforts'
  CATCH RATE counts it in its number.
- **The Tree Mallet**, a key item. The Headbutt tutor in Ilex Forest gives it
  before his usual offer to anyone who does not carry one, so a save past
  him gets it on the next talk. Facing a Headbutt tree, A asks "This tree
  could be shaken. Swing the Tree Mallet?" and YES reads "PLAYER swung the
  Tree Mallet!"; the tree is Crystal's (same Pokemon, same odds).
  `gleaming_dexnav`'s tree call accepts it (an export it asks for), and
  FREE HMS is unchanged.

PR 1: CRITICAL CATCH (stars drawn in code; picture first). PR 2: the Tree
Mallet, debug rows, docs.

## 4. `gleaming_moveset`: the line's moves and the egg-move tutor

- **Moves of the pre-evolutions**, with either MOVESETS, for your own
  Pokemon: an evolved Pokemon learns its pre-evolutions' level-up moves at
  the level of the nearest one that learns them (a Victreebel Weepinbell's
  moves, a Clefable Clefairy's), on a level-up, a Rare Candy and in the
  Day-Care; a move it learns itself keeps its own level. The species' lists
  are not changed, so wild Pokemon and trainers keep them. Exported
  `lineMoves(species)`, which `gleaming_comforts`' RELEARN and
  `gleaming_dex`'s Moves tab read. With CRYSTAL too, on Crystal's lists
  (the owner's pick in PR 1: Gleaming's lists were written stage by stage,
  so most of the gain is there).
- **The egg-move tutor**: a new person in the Day-Care's house on Route 34
  (picture first) teaches a party Pokemon one of its line's egg moves
  (`EggLists`, or Crystal's with MOVESETS CRYSTAL) for ¥3,000 a move,
  `gleaming_comforts`' price (half with CASUAL). B on the move list goes back
  to the party; the money is taken only when a move is learned.
  `gleaming_house`'s Tutor Master gets an **EGG MOVE** row, free, through
  an export of this mod.

PR 1: the line's moves. PR 2: the tutor, the Tutor Master row, debug rows,
docs.

## 5. `gleaming_unlocks` (new, optional): info key items and the TM Radar

What it does is hide things until the story gives them, so it is a mod of
its own: who does not want it does not install it, and the other mods show
everything as today. Each of them asks `mod.find("gleaming_unlocks")` and
its `has(key)`; no answer means open. An option **INFO** STORY (the default)
or ALL (everything open, the items still given).

| Giver (after the leader's TM) | Item | Without it |
| --- | --- | --- |
| Bugsy | TM Radar | no TM Radar (NEED row, USE) |
| Whitney | Stat Scope | the summary shows no DVs/IVs and no stat experience/EVs |
| Morty | Evo Chip | the Pokedex's evolution conditions read ??? |
| Chuck | Move Journal | no RELEARN row |
| Jasmine | Nav Antenna | the DexNav has no call ("Needs a Nav Antenna") |
| Pryce | Type Prism | Hidden Power's type reads ??? (summary, battle) |
| Clair | Move Chip | the Pokedex's Moves tab only for caught species, up to your highest level |
| Elm, after the Hall of Fame | Nav Booster | no DexNav chain |

- A save that already has a badge gets the item on load. Key items, copies
  of a template record.
- **The TM Radar**: START in the TM/HM pocket gets **NEED** (Gleaming
  Menus' `addStartRow`), and USE on the key in Key Items opens the same
  screen: its own list of the TMs you do not have, in number order, each
  with its best source under it ("Route 36 - Gift", "Goldenrod City -
  ¥3,000"); A lists every source of one. As built, the sources are read off
  the game's data when the radar first opens (balls, gifts, leaders, Game
  Corner prizes, marts with price), not a table written by hand, so
  `gleaming_moveset`'s TMs count by themselves. A Kanto source reads "In
  Kanto" until the Hall of Fame is entered (or INFO ALL). Crystal's TM09
  Psych Up has no source: "Nowhere known".
- As built, the DexNav's refusal reads "Need Antenna!", and Hidden Power's
  mark in battle is Gleaming Comforts' effectiveness mark.

PR 1: the mod, the items, INFO, `has`, the gates in the other mods (done,
#237). PR 2: the TM Radar (picture first; done, #241). PR 3: debug tab,
index listing, docs (done): `gleaming_unlocks` 1.0.0.

## Order

Everything can start in parallel. `gleaming_unlocks`' PR 1 touches the other
mods' gates in small lines, so it goes after `gleaming_dex` PR 1 and
`gleaming_menus` PR 2. Every player-facing PR updates its mod's README and
the CHANGELOG; nothing asks for grinding.

## Left out

- Regional forms, natures and Polished's species: Crystal has none.
- The Hidden Power guru (Crystal's Lake of Rage house gives TM10 as it is).
