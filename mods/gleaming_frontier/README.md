# Gleaming Frontier

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Battle Points for the original Pokemon Crystal, the Trial Isle, the Battle Hall and the Battle Arcade, and a BP shop to spend them in.

The plan is [docs/dev/frontier-plan.md](../../docs/dev/frontier-plan.md) (9 pull requests). In so far: Battle Points and the BP shop (pull request 1), the training items (pull request 2), Trial Isle with its tower's lobby (pull request 3), the tower's run (pull request 4), the other mods paying BP (pull request 8).

## What it changes

- **Battle Points (BP).** A second currency, kept in the mod's own save data (up to 9999). Crystal's Battle Tower pays 2 BP a battle won and 6 more for the seventh, 20 for a whole run; its vitamins at the counter stay as they were. The Trial Isle, the Battle Hall and the Battle Arcade pay them in the plan's later pull requests.
- **The other Gleaming mods** (pull request 8), when installed: Gleaming Daily's missions pay their item and 3 BP in place of ¥1000, its wanderer 3 BP more and its challenger 3 BP more (one more every five defenses, 10 at most); Gleaming Rematch's leaders 2 BP more a daily rematch; Gleaming Card shows the count on the licence.
- **The BP shop.** A clerk in the Battle Tower's lobby, at the right-hand end of the counter beside the PC. She tells you your points and offers three shelves; each opens Crystal's buy list (quantity, YES/NO, "not enough") paid in BP. B on a list brings the shelves back.
  - **TRAINING**: RARE CANDY 16, PP UP 24, MACHO BRACE 16, the six Power items 24 each (with Gleaming EVs), ABILITY CAP 32 (with Gleaming Abilities).
  - **EVOLUTION**: FIRE, WATER, THUNDER, LEAF, SUN and MOON STONE 16 each; KING'S ROCK, METAL COAT, DRAGON SCALE and UP-GRADE 24 each.
  - **TMs**: every TM from TM01 to TM50 that Crystal gives only once (no mart sells it and no Game Corner trades it, 35 of them), 32 each.
  - With Gleaming Menus' MART GLEAMING the lists are its cards, under a "BP Shop" pill, with every price in BP.
- **Training items.** Seven new held items, sold for Battle Points in the Frontier's shop. All of them halve their holder's Speed in battle.
  - **MACHO BRACE**: every Pokemon its holder helps defeat trains it twice as much: twice Crystal's stat experience, or twice the EVs with Gleaming EVs installed.
  - **POWER WEIGHT, POWER BRACER, POWER BELT, POWER LENS, POWER BAND, POWER ANKLET** (with Gleaming EVs installed): every Pokemon its holder helps defeat gives 8 more EVs of one stat (HP, Attack, Defense, Special Attack, Special Defense, Speed) on top of what it gives anyway, up to 252 a stat and 510 in all. Pokerus doubles them too. Without Gleaming EVs they do nothing, and the shop does not sell them.

- **Trial Isle.** From the fourth badge (Johto's or Kanto's), a sailor at the east end of Olivine's port sails to Trial Isle, a small island drawn with Crystal's own tiles: a tower in the north with its sign, an annex beside it (opened by a later pull request), and the sailor on the south tip who sails back. The tower's lobby is Crystal's Battle Tower lobby with a nurse at the counter who heals your team. The island has its own name on the map sign and on the POKéGEAR map, south-west of Olivine. You can save on the island and continue there.
- **The tower's run.** The receptionist in the middle of the lobby's counter starts a run of ten floors; the nurse is at the left of the counter, a second BP clerk at the right end.
  - She asks whether you will use your PACK in the run: without it, every room pays double. Then she heals your team and sends you up.
  - Each floor is a hallway with three open doors; reading a door names what is behind it: TRAINER, WILD, HEAL or ITEM. Floors 5 and 10 have one door, the BOSS's. Floors 4 and 9 always have a HEAL door.
  - TRAINER: one of Crystal's Battle Tower trainers walks in through the room's back door with three Pokemon (four from floor 6), sets of Crystal's Battle Tower at your level minus 5 plus the floor, a little more trained each floor. WILD: a Pokemon of Crystal's grass or water tables (no legendary), evolved for its level. HEAL: a nurse heals your team. ITEM: three POKé BALLS, one item each (berries, potions and PP items low; FULL RESTORE, MAX REVIVE, RARE CANDY and vitamins from floor 6); take one.
  - Levels follow your team: the mean of its three highest levels. Your Pokemon keep their HP and PP between rooms; only the HEAL rooms and the lobby heal.
  - Every battle won pays BP: a trainer 2, a wild Pokemon 1, the bosses 5 and 10, all doubled without the PACK. Running from a wild Pokemon clears the room without points. Battles pay no money.
  - Lost, the run ends in the lobby with your team healed; there is no black-out. The hallway's receptionist ends the run where you stand (you keep the BP), and you can save in a hallway and continue from it later. Nothing is saved inside a room.
  - The bosses, until the next pull request, are a Battle Tower trainer with one more Pokemon, two levels over your team (five on floor 10). The ??? doors and the prize of floor 10 come next too.

## Installing

From gen1recomp's mod manager, or download `gleaming_frontier-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The shop is the engine's mart (`src/ui/gen2/MartMenu.lua`), opened with a field of this mod's own; wraps (permission `engine_internals`) on its `new`, `money`, `setMoney`, `leaveBuy` and draw functions act only on that mart, so every other mart of the game is untouched. The clerk is one object added to `BATTLE_TOWER_1F` as the map is set (a wrap on `World:setMap`).
- Other mods: `exports.count()`, `exports.give(n)`, `exports.take(n)` move the points; `exports.addRow{ shelf = "TRAINING", item = "MY_ITEM", bp = 32 }` puts a row of theirs on a shelf.
- The training items are seven new records of the engine's `items` registry (their indices given by the engine) and three wraps (permission `engine_internals`): `Mon.gainStatExp` (`src/battle/gen2/Mon.lua`) for the training, `Battle:awardExperience` to pay EVs once per defeated Pokemon, and `Battle:effectiveSpeed` (`src/battle/gen2/Battle.lua`) for the Speed. With Gleaming EVs installed, that mod loads first and these wraps sit outside its own. Another mod that also changes stat experience or Speed composes with them as long as it calls the function it wraps.

- Trial Isle and its lobby are two new maps of the engine's `maps` registry (`GLEAMING_TRIAL_ISLE` and `GLEAMING_TRIAL_ISLE_LOBBY`, in Olivine's map group, numbers 100 and 101; Gleaming mods number their maps from 100). The lobby takes its room from your own game's Battle Tower lobby when the game starts. The sailor and the nurse are objects added to `OLIVINE_PORT` and to the lobby; the island's name is a landmark added after Crystal's 96. A save made on the island and loaded without this mod continues in your room at home.
- The tower's hallway and room are two more maps (`GLEAMING_TRIAL_ISLE_HALL` and `GLEAMING_TRIAL_ISLE_ROOM`, numbers 102 and 103) filled from your game's Battle Tower hallway and battle room, with no warps (the doors are read). The run's scenes are one script row (`modcommand gleaming_frontier:run`) played through the `script.command` hook; the battles start through `World:startBattle` with Crystal's `BATTLETYPE_CANLOSE`. Two more wraps (permission `engine_internals`): `BattleState:openPack` refuses the PACK in a run's battle without it, `PackMenu:useSelected` refuses it in a run's hallway without it and the ESCAPE ROPE anywhere in the tower. The room's people use the event flags 4800-4803. The run is kept in the mod's save data (`run`).

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
