# Gleaming Comforts

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Small comforts for the original Pokemon Crystal, each with its own row in the mod's OPTIONS group. None of them changes a battle.

The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_comforts, 8 pull requests). This is pull request 1: the mod, its OPTIONS group and its first three rows.

## What it changes

- **REPEL AGAIN** (ON by default). When a Repel wears off and the bag still holds one, Crystal's "REPEL's effect wore off." is followed by "Use another SUPER REPEL?" with YES and NO. It offers the kind you used last; with none of it left, the weakest kind in the bag (REPEL, then SUPER REPEL, then MAX REPEL), and the question always names it. YES uses it, as from the bag; NO uses nothing. With no Repel in the bag nothing is asked. OFF: Crystal's line alone.
- **QUICK HEAL** (OFF by default). A Pokemon Center's nurse heals in one press: she turns to the machine, heals, the jingle plays, she turns back and says "Your POKéMON are fully healed." No greeting, no question, no goodbye. Pokerus is still found and told about as in Crystal. OFF: Crystal's nurse.
- **RIDE MUSIC** (ON by default). OFF keeps the map's own music on the bike and on the water, instead of the cycling and surfing songs. A change counts from the next time you get on the bike, start surfing or enter a map.

Every row is read when its comfort happens, so a change counts at once, with no restart.

## For other mods

The mod wraps four engine functions no public hook reaches: `World:repelWoreOff` and `World:useRepel` (REPEL AGAIN), `World:playBikeMusic` and `Music.playMap` (RIDE MUSIC). For QUICK HEAL it moves Crystal's nurse std script (`PokecenterNurseScript`) to the key `gleaming_comforts:nurse:crystal` and puts a three-row dispatcher under the std key, which asks the `modcommand` verb `gleaming_comforts:quick_heal`; a mod that replaces the nurse's list before the game is ready leaves QUICK HEAL out. The kind of Repel used last is kept in the mod's save bucket (`lastRepel`).
