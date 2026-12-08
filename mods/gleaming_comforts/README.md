# Gleaming Comforts

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Small comforts for the original Pokemon Crystal, each with its own row in the mod's OPTIONS group. None of them changes a battle; some show more of it.

The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_comforts, 8 pull requests). So far: pull request 1 (the mod, REPEL AGAIN, QUICK HEAL, RIDE MUSIC) and pull request 6 (EFFECTIVENESS, STAT TAGS).

## What it changes

- **REPEL AGAIN** (ON by default). When a Repel wears off and the bag still holds one, Crystal's "REPEL's effect wore off." is followed by "Use another SUPER REPEL?" with YES and NO. It offers the kind you used last; with none of it left, the weakest kind in the bag (REPEL, then SUPER REPEL, then MAX REPEL), and the question always names it. YES uses it, as from the bag; NO uses nothing. With no Repel in the bag nothing is asked. OFF: Crystal's line alone.
- **QUICK HEAL** (OFF by default). A Pokemon Center's nurse heals in one press: she turns to the machine, heals, the jingle plays, she turns back and says "Your POKéMON are fully healed." No greeting, no question, no goodbye. Pokerus is still found and told about as in Crystal. OFF: Crystal's nurse.
- **RIDE MUSIC** (ON by default). OFF keeps the map's own music on the bike and on the water, instead of the cycling and surfing songs. A change counts from the next time you get on the bike, start surfing or enter a map.

- **EFFECTIVENESS** (OFF by default). In battle, the move list's last column marks each move against the foe on the field: ▲ super effective, ▼ not very effective, × no effect, nothing when neutral. The move under the cursor shows its multiplier beside its PP: ×4, ×2, ×1, ×.5, ×.25 or ×0. It counts as Crystal's damage does: the foe's types as the battle has them (after Conversion or Transform), Foresight, Hidden Power's own type. A status move has no mark, except Thunder Wave, Poison Powder, Poison Gas and Toxic when Crystal would refuse them (×0). A move whose damage is fixed (Dragon Rage, Seismic Toss, Night Shade, Super Fang, Psywave, the one-hit KOs) shows only × when the type rules it out; Counter, Mirror Coat and Bide show nothing.
- **STAT TAGS** (ON by default). The stat changes on the field as short tags, ATK, DEF, SPD, SAT (special attack), SDF (special defense), ACC and EVA, with ▲ or ▼ and how many stages: the foe's under its HP bar (up to four), yours in the FIGHT menu's left box, which Crystal leaves empty (up to four). Yours show on the FIGHT menu only: the move list covers that box, and during the battle's lines it holds the text.

Crystal's font has no ▲: the mod draws its ▼ upside down, so both marks are the same tile.

Every row is read when its comfort happens, so a change counts at once, with no restart.

## For other mods

The mod wraps four engine functions no public hook reaches: `World:repelWoreOff` and `World:useRepel` (REPEL AGAIN), `World:playBikeMusic` and `Music.playMap` (RIDE MUSIC). For QUICK HEAL it moves Crystal's nurse std script (`PokecenterNurseScript`) to the key `gleaming_comforts:nurse:crystal` and puts a three-row dispatcher under the std key, which asks the `modcommand` verb `gleaming_comforts:quick_heal`; a mod that replaces the nurse's list before the game is ready leaves QUICK HEAL out. The kind of Repel used last is kept in the mod's save bucket (`lastRepel`).

EFFECTIVENESS and STAT TAGS wrap three draw steps of the battle screen (`BattleState:drawEnemyHud`, `drawBottom`, `drawMoveInfoBox`) rather than `battle.overlay`, so the tiles land where the screen puts its own in every layout, the wide one included. The rules are exported (`Effectiveness.of(battle, user, foe, move)`, `StatTags.list(stages, limit)`).
