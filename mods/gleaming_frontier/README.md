# Gleaming Frontier

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Battle Points for the original Pokemon Crystal, the Trial Isle, the Battle Hall and the Battle Arcade, and a BP shop to spend them in.

The plan is [docs/dev/frontier-plan.md](../../docs/dev/frontier-plan.md) (9 pull requests). In so far: Battle Points and the BP shop (pull request 1), the training items (pull request 2).

## What it changes

- **Battle Points (BP).** A second currency, kept in the mod's own save data (up to 9999). Crystal's Battle Tower pays 2 BP a battle won and 6 more for the seventh, 20 for a whole run; its vitamins at the counter stay as they were. The Trial Isle, the Battle Hall, the Battle Arcade and the other Gleaming mods' events pay them in the plan's later pull requests.
- **The BP shop.** A clerk in the Battle Tower's lobby, at the right-hand end of the counter beside the PC. She tells you your points and offers three shelves; each opens Crystal's buy list (quantity, YES/NO, "not enough") paid in BP. B on a list brings the shelves back.
  - **TRAINING**: RARE CANDY 16, PP UP 24, MACHO BRACE 16, the six Power items 24 each (with Gleaming EVs), ABILITY CAP 32 (with Gleaming Abilities).
  - **EVOLUTION**: FIRE, WATER, THUNDER, LEAF, SUN and MOON STONE 16 each; KING'S ROCK, METAL COAT, DRAGON SCALE and UP-GRADE 24 each.
  - **TMs**: every TM from TM01 to TM50 that Crystal gives only once (no mart sells it and no Game Corner trades it, 35 of them), 32 each.
  - With Gleaming Menus' MART GLEAMING the lists are its cards, under a "BP Shop" pill, with every price in BP.
- **Training items.** Seven new held items, sold for Battle Points in the Frontier's shop. All of them halve their holder's Speed in battle.
  - **MACHO BRACE**: every Pokemon its holder helps defeat trains it twice as much: twice Crystal's stat experience, or twice the EVs with Gleaming EVs installed.
  - **POWER WEIGHT, POWER BRACER, POWER BELT, POWER LENS, POWER BAND, POWER ANKLET** (with Gleaming EVs installed): every Pokemon its holder helps defeat gives 8 more EVs of one stat (HP, Attack, Defense, Special Attack, Special Defense, Speed) on top of what it gives anyway, up to 252 a stat and 510 in all. Pokerus doubles them too. Without Gleaming EVs they do nothing, and the shop does not sell them.

## Installing

From gen1recomp's mod manager, or download `gleaming_frontier-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The shop is the engine's mart (`src/ui/gen2/MartMenu.lua`), opened with a field of this mod's own; wraps (permission `engine_internals`) on its `new`, `money`, `setMoney`, `leaveBuy` and draw functions act only on that mart, so every other mart of the game is untouched. The clerk is one object added to `BATTLE_TOWER_1F` as the map is set (a wrap on `World:setMap`).
- Other mods: `exports.count()`, `exports.give(n)`, `exports.take(n)` move the points; `exports.addRow{ shelf = "TRAINING", item = "MY_ITEM", bp = 32 }` puts a row of theirs on a shelf.
- The training items are seven new records of the engine's `items` registry (their indices given by the engine) and three wraps (permission `engine_internals`): `Mon.gainStatExp` (`src/battle/gen2/Mon.lua`) for the training, `Battle:awardExperience` to pay EVs once per defeated Pokemon, and `Battle:effectiveSpeed` (`src/battle/gen2/Battle.lua`) for the Speed. With Gleaming EVs installed, that mod loads first and these wraps sit outside its own. Another mod that also changes stat experience or Speed composes with them as long as it calls the function it wraps.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
