# Gleaming Comforts

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Small comforts for the original Pokemon Crystal, each with its own row in the mod's OPTIONS group. None of them changes a battle.

The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_comforts, 8 pull requests). Pull request 1 brought the mod, its OPTIONS group and its first three rows; pull request 4 adds LAST ITEM, PAGE JUMP and INSTANT TEXT.

## What it changes

- **REPEL AGAIN** (ON by default). When a Repel wears off and the bag still holds one, Crystal's "REPEL's effect wore off." is followed by "Use another SUPER REPEL?" with YES and NO. It offers the kind you used last; with none of it left, the weakest kind in the bag (REPEL, then SUPER REPEL, then MAX REPEL), and the question always names it. YES uses it, as from the bag; NO uses nothing. With no Repel in the bag nothing is asked. OFF: Crystal's line alone.
- **QUICK HEAL** (OFF by default). A Pokemon Center's nurse heals in one press: she turns to the machine, heals, the jingle plays, she turns back and says "Your POKéMON are fully healed." No greeting, no question, no goodbye. Pokerus is still found and told about as in Crystal. OFF: Crystal's nurse.
- **RIDE MUSIC** (ON by default). OFF keeps the map's own music on the bike and on the water, instead of the cycling and surfing songs. A change counts from the next time you get on the bike, start surfing or enter a map.
- **LAST ITEM** (ON by default). SELECT on the battle menu (FIGHT, PKMN, PACK, RUN) uses again the last item you chose from the PACK in a battle, exactly as if you picked it there: a ball is thrown, an X item spends the turn, a POTION opens the party list to choose who gets it (B there goes to the PACK). With no item used yet, or none of it left, SELECT opens the PACK. The item is kept in the save. Items that do nothing in a battle, key items and machines are never remembered; the catching tutorial, the Bug-Catching Contest, link battles and the Battle Tower are left alone. SELECT counts only when the menu is ready for a choice. OFF: SELECT does nothing, as in Crystal.
- **PAGE JUMP** (ON by default). Right and left move four rows (a screen) down and up in a mart's BUY list (every kind of shop) and in the item PC's WITHDRAW and TOSS lists, stopping at the first item and at CANCEL. The SELL list is the PACK, where left and right still change the pocket. OFF: left and right do nothing there, as in Crystal.
- **INSTANT TEXT** (OFF by default). Every page of text appears whole at once: on the map, in the menus and in battle. Each page still waits for A, and the lines Crystal always prints at its own pace (the save's "SAVING... DON'T TURN OFF THE POWER.") keep it. It is a row of its own rather than a fourth TEXT SPEED in Crystal's OPTION screen, so the save keeps Crystal's three speeds and removing the mod changes nothing.

Every row is read when its comfort happens, so a change counts at once, with no restart.

## For other mods

The mod wraps engine functions no public hook reaches: `World:repelWoreOff` and `World:useRepel` (REPEL AGAIN), `World:playBikeMusic` and `Music.playMap` (RIDE MUSIC), the Gen 2 battle screen's `useItem` and `update` (LAST ITEM: `battle.menu_auxiliary` is START only), `MartMenu:updateBuy` and `ItemPcMenu:update` (PAGE JUMP), `TextBox:update` and the Gen 2 `Typer:delay` (INSTANT TEXT). The item SELECT repeats is kept in the mod's save bucket (`lastBattleItem`) and exported as `lastBattleItem()`. For QUICK HEAL it moves Crystal's nurse std script (`PokecenterNurseScript`) to the key `gleaming_comforts:nurse:crystal` and puts a three-row dispatcher under the std key, which asks the `modcommand` verb `gleaming_comforts:quick_heal`; a mod that replaces the nurse's list before the game is ready leaves QUICK HEAL out. The kind of Repel used last is kept in the mod's save bucket (`lastRepel`).
