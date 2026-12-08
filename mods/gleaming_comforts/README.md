# Gleaming Comforts

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Small comforts for the original Pokemon Crystal, each with its own row in the mod's OPTIONS group. None of them changes a battle.

The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_comforts, 8 pull requests). So far: REPEL AGAIN, QUICK HEAL, RIDE MUSIC (pull request 1), RUN and FREE HMS (pull request 5).

## What it changes

- **REPEL AGAIN** (ON by default). When a Repel wears off and the bag still holds one, Crystal's "REPEL's effect wore off." is followed by "Use another SUPER REPEL?" with YES and NO. It offers the kind you used last; with none of it left, the weakest kind in the bag (REPEL, then SUPER REPEL, then MAX REPEL), and the question always names it. YES uses it, as from the bag; NO uses nothing. With no Repel in the bag nothing is asked. OFF: Crystal's line alone.
- **QUICK HEAL** (OFF by default). A Pokemon Center's nurse heals in one press: she turns to the machine, heals, the jingle plays, she turns back and says "Your POKéMON are fully healed." No greeting, no question, no goodbye. Pokerus is still found and told about as in Crystal. OFF: Crystal's nurse.
- **RIDE MUSIC** (ON by default). OFF keeps the map's own music on the bike and on the water, instead of the cycling and surfing songs. A change counts from the next time you get on the bike, start surfing or enter a map.

- **RUN** (HOLD B by default; OFF, HOLD B, ALWAYS). On foot, a step takes half the time: while B is held (HOLD B; B does nothing on Crystal's map), or always with B held to walk (ALWAYS). The player keeps the walking frames, played at the faster pace. Never on the bike (the Cycling Road included) or on the water. OFF: Crystal's pace.
- **FREE HMS** (OFF by default). A field move works with its machine in the bag even if nobody in the party knows it: the seven HMs, and ROCK SMASH with its TM. Crystal's badges are still needed. Pressing A at a tree, the water, a whirlpool, a waterfall, a boulder or a rock asks as Crystal does, and the first Pokemon in the party (not an Egg) uses the move. FLY and FLASH, which Crystal only offers from a Pokemon's menu, show in every Pokemon's menu while their machine is in the bag and their badge is won. HEADBUTT, DIG, TELEPORT and SWEET SCENT still need a Pokemon that knows them. OFF: Crystal's rule.

Two other authors' mods already do these: [Run](https://github.com/goldenroddeptstore/gen2run) (`gen2run`, with running sprites), [Run Forrest](https://github.com/alamops/RBYRunForrest) (`rby_run_forrest`) and [Running Shoes](https://github.com/MadeinTaly/gen1recomp-running-shoes) (`running_shoes`) for running, [Modern Field Moves](https://github.com/rogazrok/modern-field-moves) (`surf_without_hm_red`) for the field moves. Ours are plainer and come with the other comforts. With one of them installed, our row shows `OFF: OTHER MOD`, cannot be changed and does nothing, so two mods never answer the same press; the value you had chosen comes back if you remove the other mod.

Every row is read when its comfort happens, so a change counts at once, with no restart.

## For other mods

The mod wraps four engine functions no public hook reaches: `World:repelWoreOff` and `World:useRepel` (REPEL AGAIN), `World:playBikeMusic` and `Music.playMap` (RIDE MUSIC). For QUICK HEAL it moves Crystal's nurse std script (`PokecenterNurseScript`) to the key `gleaming_comforts:nurse:crystal` and puts a three-row dispatcher under the std key, which asks the `modcommand` verb `gleaming_comforts:quick_heal`; a mod that replaces the nurse's list before the game is ready leaves QUICK HEAL out. The kind of Repel used last is kept in the mod's save bucket (`lastRepel`).

RUN and FREE HMS use public hooks only: `movement.speed` (half the frames, after the chain's own answer), `fieldmove.eligibility` (asked only when the party's own answer is nobody) and `ui.party.submenu` (FLY and FLASH rows, out of battle, before STATS; CANCEL gives way at eight rows). The locks are decided on `game.ready` with `mod.find`.
