# Gleaming Comforts

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Small comforts for the original Pokemon Crystal, each with its own row in the mod's OPTIONS group. None of them changes a battle.

The plan is [docs/dev/options-plan.md](../../docs/dev/options-plan.md) (gleaming_comforts, 8 pull requests). Pull request 1 made the mod, its OPTIONS group and its first three rows; pull request 2 adds AUTOSAVE.

## What it changes

- **REPEL AGAIN** (ON by default). When a Repel wears off and the bag still holds one, Crystal's "REPEL's effect wore off." is followed by "Use another SUPER REPEL?" with YES and NO. It offers the kind you used last; with none of it left, the weakest kind in the bag (REPEL, then SUPER REPEL, then MAX REPEL), and the question always names it. YES uses it, as from the bag; NO uses nothing. With no Repel in the bag nothing is asked. OFF: Crystal's line alone.
- **QUICK HEAL** (OFF by default). A Pokemon Center's nurse heals in one press: she turns to the machine, heals, the jingle plays, she turns back and says "Your POKéMON are fully healed." No greeting, no question, no goodbye. Pokerus is still found and told about as in Crystal. OFF: Crystal's nurse.
- **RIDE MUSIC** (ON by default). OFF keeps the map's own music on the bike and on the water, instead of the cycling and surfing songs. A change counts from the next time you get on the bike, start surfing or enter a map.

- **AUTOSAVE** (ON by default). After every map change and every battle, once you are free to walk again, the game is written to one of two autosaves of the mod's own, the older of the two each time. Your save is never written: only SAVE does that. When the newer autosave is newer than your save and is the same game (same player and ID), the title menu shows **AUTOSAVE** under CONTINUE; choosing it shows that autosave's panel (player, badges, Pokedex, time), A continues from it and B goes back. When your save is the newer one, or the row is OFF, the title is Crystal's. A map change within ten seconds of the last autosave waits until they have passed; a battle's end does not wait. Nothing is written in the Battle Tower's rooms, in the link rooms or during the Bug-Catching Contest, and an autosave equal to the last one is not written again.

Every row is read when its comfort happens, so a change counts at once, with no restart.

## For other mods

The mod wraps six engine functions no public hook reaches: `World:repelWoreOff` and `World:useRepel` (REPEL AGAIN), `World:playBikeMusic` and `Music.playMap` (RIDE MUSIC), `MainMenu:choose` and `MainMenu:update` (AUTOSAVE). For QUICK HEAL it moves Crystal's nurse std script (`PokecenterNurseScript`) to the key `gleaming_comforts:nurse:crystal` and puts a three-row dispatcher under the std key, which asks the `modcommand` verb `gleaming_comforts:quick_heal`; a mod that replaces the nurse's list before the game is ready leaves QUICK HEAL out. The kind of Repel used last is kept in the mod's save bucket (`lastRepel`).

AUTOSAVE writes the game as SAVE would (`Game2:snapshotSave`) into the mod's own storage (`mod.storage`, keys `autosave-a` and `autosave-b`, each `{ stamp, save }`), from the `core.update` hook after `map.entered` and `battle.ended`. The title's row comes from `ui.title_menu.items` (value `gleaming_comforts.autosave`, right under CONTINUE); choosing it is a wrap of `MainMenu:choose` and `MainMenu:update` (`src/ui/gen2/MainMenu.lua`), which put the autosave in the menu's `save` for the panel and for CONTINUE and put the slot's save back on B. The exports `autosave` (its state) and `autosaveNow(game)` write one at once.
