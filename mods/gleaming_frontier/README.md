# Gleaming Frontier

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Battle Points for the original Pokemon Crystal, the Trial Isle, the Battle Hall and the Battle Arcade, and a BP shop to spend them in.

The plan is [docs/dev/frontier-plan.md](../../docs/dev/frontier-plan.md) (9 pull requests). In so far: the training items (pull request 2).

## What it changes

- **Training items.** Seven new held items, sold for Battle Points in the Frontier's shop. All of them halve their holder's Speed in battle.
  - **MACHO BRACE**: every Pokemon its holder helps defeat trains it twice as much: twice Crystal's stat experience, or twice the EVs with Gleaming EVs installed.
  - **POWER WEIGHT, POWER BRACER, POWER BELT, POWER LENS, POWER BAND, POWER ANKLET** (with Gleaming EVs installed): every Pokemon its holder helps defeat gives 8 more EVs of one stat (HP, Attack, Defense, Special Attack, Special Defense, Speed) on top of what it gives anyway, up to 252 a stat and 510 in all. Pokerus doubles them too. Without Gleaming EVs they do nothing, and the shop does not sell them.

## Installing

From gen1recomp's mod manager, or download `gleaming_frontier-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The training items are seven new records of the engine's `items` registry (their indices given by the engine) and three wraps (permission `engine_internals`): `Mon.gainStatExp` (`src/battle/gen2/Mon.lua`) for the training, `Battle:awardExperience` to pay EVs once per defeated Pokemon, and `Battle:effectiveSpeed` (`src/battle/gen2/Battle.lua`) for the Speed. With Gleaming EVs installed, that mod loads first and these wraps sit outside its own. Another mod that also changes stat experience or Speed composes with them as long as it calls the function it wraps.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
