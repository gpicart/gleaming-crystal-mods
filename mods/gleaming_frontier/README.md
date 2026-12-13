# Gleaming Frontier

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Battle Points for the original Pokemon Crystal, the Trial Isle, the Battle Hall and the Battle Arcade, and a BP shop to spend them in.

The plan is [docs/dev/frontier-plan.md](../../docs/dev/frontier-plan.md) (9 pull requests). In so far: the training items (pull request 2) and Trial Isle with its tower's lobby (pull request 3).

## What it changes

- **Training items.** Seven new held items, sold for Battle Points in the Frontier's shop. All of them halve their holder's Speed in battle.
  - **MACHO BRACE**: every Pokemon its holder helps defeat trains it twice as much: twice Crystal's stat experience, or twice the EVs with Gleaming EVs installed.
  - **POWER WEIGHT, POWER BRACER, POWER BELT, POWER LENS, POWER BAND, POWER ANKLET** (with Gleaming EVs installed): every Pokemon its holder helps defeat gives 8 more EVs of one stat (HP, Attack, Defense, Special Attack, Special Defense, Speed) on top of what it gives anyway, up to 252 a stat and 510 in all. Pokerus doubles them too. Without Gleaming EVs they do nothing, and the shop does not sell them.

- **Trial Isle.** From the fourth badge (Johto's or Kanto's), a sailor at the east end of Olivine's port sails to Trial Isle, a small island drawn with Crystal's own tiles: a tower in the north with its sign, an annex beside it (opened by a later pull request), and the sailor on the south tip who sails back. The tower's lobby is Crystal's Battle Tower lobby with a nurse at the counter who heals your team. The island has its own name on the map sign and on the POKéGEAR map, south-west of Olivine. You can save on the island and continue there. The tower's floors come in the next pull requests.

## Installing

From gen1recomp's mod manager, or download `gleaming_frontier-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The training items are seven new records of the engine's `items` registry (their indices given by the engine) and three wraps (permission `engine_internals`): `Mon.gainStatExp` (`src/battle/gen2/Mon.lua`) for the training, `Battle:awardExperience` to pay EVs once per defeated Pokemon, and `Battle:effectiveSpeed` (`src/battle/gen2/Battle.lua`) for the Speed. With Gleaming EVs installed, that mod loads first and these wraps sit outside its own. Another mod that also changes stat experience or Speed composes with them as long as it calls the function it wraps.

- Trial Isle and its lobby are two new maps of the engine's `maps` registry (`GLEAMING_TRIAL_ISLE` and `GLEAMING_TRIAL_ISLE_LOBBY`, in Olivine's map group, numbers 100 and 101; Gleaming mods number their maps from 100). The lobby takes its room from your own game's Battle Tower lobby when the game starts. The sailor and the nurse are objects added to `OLIVINE_PORT` and to the lobby; the island's name is a landmark added after Crystal's 96. A save made on the island and loaded without this mod continues in your room at home.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
