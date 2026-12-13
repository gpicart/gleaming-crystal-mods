# Gleaming Frontier

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Battle Points for the original Pokemon Crystal, the Trial Isle, the Battle Hall and the Battle Arcade, and a BP shop to spend them in.

The plan is [docs/dev/frontier-plan.md](../../docs/dev/frontier-plan.md) (9 pull requests). In so far: Battle Points and the BP shop (pull request 1), the training items (pull request 2), Trial Isle with its tower's lobby (pull request 3), the annex and the Battle Hall (pull request 6), the other mods paying BP (pull request 8).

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

- **Trial Isle.** From the fourth badge (Johto's or Kanto's), a sailor at the east end of Olivine's port sails to Trial Isle, a small island drawn with Crystal's own tiles: a tower in the north with its sign, an annex beside it (the Battle Hall's), and the sailor on the south tip who sails back. The tower's lobby is Crystal's Battle Tower lobby with a nurse at the counter who heals your team. The island has its own name on the map sign and on the POKéGEAR map, south-west of Olivine. You can save on the island and continue there. The tower's floors come in the next pull requests.
- **The annex and the Battle Hall.** The annex's door on Trial Isle leads into a lobby like the tower's, with two desks (the Battle Hall's on the left, the Battle Arcade's, opening later, on the right) and a board that shows the Hall's streak, its record and the Pokemon whose ranks they are.
  - Enter one Pokemon (no Egg). It battles at level 50 and comes back unchanged: no experience, no training, no PP or HP spent. The game is saved before the first battle.
  - Before each of ten battles you pick a type on a list (Crystal's seventeen, and FAIRY with Gleaming Moveset) and face one Pokemon of it, at the type's rank: rank 1 foes at level 46, rank 10 at 55, better trained and with better DVs as the rank and the challenge go on. Each win raises that type's rank by one and pays BP by the new rank (1 to 6).
  - The ranks belong to the Pokemon you entered; entering another starts them over (the desk asks first). Your streak of wins goes on from one challenge to the next until a loss.
  - The foes come from 147 sets written for this mod: every fully evolved Pokemon of Crystal and the ones that do not evolve, but the legendaries, Ditto, Unown, Smeargle and Wobbuffet. Their moves are legal at level 46 in Crystal, or with Gleaming Moveset's lists when its MOVESETS option is GLEAMING; with Gleaming Abilities each has an ability of its own species. The trainers are Crystal's Battle Tower trainers with their own lines.
  - B on the type list saves the challenge and leaves; the desk resumes it. A reset during a challenge (without that save) ends it.
  - The type list is Crystal's text box, or, with Gleaming UI, two columns of type pills with each rank.

## Installing

From gen1recomp's mod manager, or download `gleaming_frontier-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The shop is the engine's mart (`src/ui/gen2/MartMenu.lua`), opened with a field of this mod's own; wraps (permission `engine_internals`) on its `new`, `money`, `setMoney`, `leaveBuy` and draw functions act only on that mart, so every other mart of the game is untouched. The clerk is one object added to `BATTLE_TOWER_1F` as the map is set (a wrap on `World:setMap`).
- Other mods: `exports.count()`, `exports.give(n)`, `exports.take(n)` move the points; `exports.addRow{ shelf = "TRAINING", item = "MY_ITEM", bp = 32 }` puts a row of theirs on a shelf.
- The training items are seven new records of the engine's `items` registry (their indices given by the engine) and three wraps (permission `engine_internals`): `Mon.gainStatExp` (`src/battle/gen2/Mon.lua`) for the training, `Battle:awardExperience` to pay EVs once per defeated Pokemon, and `Battle:effectiveSpeed` (`src/battle/gen2/Battle.lua`) for the Speed. With Gleaming EVs installed, that mod loads first and these wraps sit outside its own. Another mod that also changes stat experience or Speed composes with them as long as it calls the function it wraps.

- Trial Isle and its lobby are two new maps of the engine's `maps` registry (`GLEAMING_TRIAL_ISLE` and `GLEAMING_TRIAL_ISLE_LOBBY`, in Olivine's map group, numbers 100 and 101; Gleaming mods number their maps from 100). The lobby takes its room from your own game's Battle Tower lobby when the game starts. The sailor and the nurse are objects added to `OLIVINE_PORT` and to the lobby; the island's name is a landmark added after Crystal's 96. A save made on the island and loaded without this mod continues in your room at home.
- The annex's lobby and the Hall's room are two more maps of the engine's `maps` registry (`GLEAMING_FRONTIER_ANNEX` and `GLEAMING_FRONTIER_HALL_ROOM`, numbers 106 and 107 in Olivine's group), filled from your game's Battle Tower lobby and battle room when the game starts; the island gets one more warp, at the annex's door. The battles are the engine's Battle Tower battles (`battleTower`: no money, no blackout), with copies of your Pokemon and of the foe, so nothing of the party changes. The Hall's state is in the mod's own save data. Gleaming Difficulty and Gleaming Scaling do not change the Hall's foes: the ranks set their levels and training.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
