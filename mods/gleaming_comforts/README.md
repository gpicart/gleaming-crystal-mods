# Gleaming Comforts

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Small comforts for the original Pokemon Crystal, each with its own row in the mod's OPTIONS group. None of them changes how a battle is fought.

The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_comforts, 8 pull requests). Pull requests 1 and 3 are in: the mod, its OPTIONS group and five rows.

## What it changes

- **REPEL AGAIN** (ON by default). When a Repel wears off and the bag still holds one, Crystal's "REPEL's effect wore off." is followed by "Use another SUPER REPEL?" with YES and NO. It offers the kind you used last; with none of it left, the weakest kind in the bag (REPEL, then SUPER REPEL, then MAX REPEL), and the question always names it. YES uses it, as from the bag; NO uses nothing. With no Repel in the bag nothing is asked. OFF: Crystal's line alone.
- **QUICK HEAL** (OFF by default). A Pokemon Center's nurse heals in one press: she turns to the machine, heals, the jingle plays, she turns back and says "Your POKéMON are fully healed." No greeting, no question, no goodbye. Pokerus is still found and told about as in Crystal. OFF: Crystal's nurse.
- **RIDE MUSIC** (ON by default). OFF keeps the map's own music on the bike and on the water, instead of the cycling and surfing songs. A change counts from the next time you get on the bike, start surfing or enter a map.
- **RETRY BOSSES** (OFF by default). Lose to a Gym Leader, the Elite Four, the Champion, your rival or Red and, once the battle fades out, the game asks "Try again?". YES puts you back right before the boss's scene started: on the same tile, with your party's HP and PP, your bag and your money as they were, the boss still unbeaten. Nothing is paid and nothing is healed. NO is Crystal's loss (the whiteout, or the story going on for the battle it lets you lose). Never in the Battle Tower, the Bug-Catching Contest, a link battle or against a wild Pokemon. It is off by default because it changes what a loss costs.
- **GIFTS TO PC** (ON by default). A gift Pokemon or Egg received with six in your party goes to the current box, as a catch does, with Crystal's own line once the scene ends ("EEVEE was sent to BILL's PC."): Dratini, Bill's Eevee, Tyrogue, the Togepi Egg, the Odd Egg, Kirk's Shuckie and the Game Corner's prizes. With the current box full, Crystal's "no room" answer. Kenya, the Spearow carrying a letter, still needs room in the party (a boxed Pokemon cannot hold mail). OFF: Crystal's answer with a full party.

Every row is read when its comfort happens, so a change counts at once, with no restart.

## For other mods

The mod wraps engine functions no public hook reaches: `World:repelWoreOff` and `World:useRepel` (REPEL AGAIN), `World:playBikeMusic` and `Music.playMap` (RIDE MUSIC), `World:tickFrameClocks` and `BattleState:completeBattle` (RETRY BOSSES), `World:readVar`, `World:givePoke`, `World:giveEgg` and the `GiveShuckle` and `GiveOddEgg` specials (GIFTS TO PC).

RETRY BOSSES keeps, while it is on, the save the engine's SAVE would write (`Game2:snapshotSave`) each time the world goes from idle to busy, as a string in memory; it never writes the save file. YES loads it as CONTINUE does, so `save.loaded` fires. GIFTS TO PC reads a full party as five only for a gift script's own question (`readvar VAR_PARTYCOUNT` followed by `ifequal 6` with a gift after it in the same list), and runs the engine's giver on a copy of the first five, then moves what it added to the box. For QUICK HEAL it moves Crystal's nurse std script (`PokecenterNurseScript`) to the key `gleaming_comforts:nurse:crystal` and puts a three-row dispatcher under the std key, which asks the `modcommand` verb `gleaming_comforts:quick_heal`; a mod that replaces the nurse's list before the game is ready leaves QUICK HEAL out. The kind of Repel used last is kept in the mod's save bucket (`lastRepel`).
