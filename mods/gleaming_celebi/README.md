# Gleaming Celebi

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Celebi's event for the original Pokemon Crystal, with the trip to the past that HeartGold and SoulSilver added: the GS Ball, Kurt, the Ilex Forest shrine, Celebi, and then a journey three years back to see Giovanni leave Team Rocket and to fight him.

**In progress.** The plan is [docs/dev/celebi-plan.md](../../docs/dev/celebi-plan.md) (5 pull requests). The mod and the GS Ball, and the hints, are in; Celebi's descent, the trip to the past and Giovanni follow.

Part of [Gleaming Pack: Living Johto](../gleaming_pack_world/README.md).

## What changes, said plainly

- **The GS Ball comes back.** Crystal carries a whole GS Ball event, but outside Japan it was never switched on: only the Mobile System GB, and later the 3DS Virtual Console, told the game to start it. With this mod, once you have entered the Hall of Fame, the receptionist in Goldenrod's Pokemon Center calls you back as you step onto the door mat to leave, and gives you the GS Ball, with Crystal's own lines.
- **From there it is Crystal's own event**, untouched: Kurt in Azalea Town takes the ball and studies it for a day; the next time you come, he waits outside his house, gives it back and says the forest is restless; placed in the Ilex Forest shrine, it wakes Celebi, level 30. Catch it or not, the ball is used once.
- **Before the Hall of Fame, nothing changes.** The receptionist stays silent as in Crystal.
- **Hints, with the other Gleaming mods.** With Gleaming Agenda, the AGENDA's GUIDE gets a *Celebi* entry from the Hall of Fame on (the receptionist, Kurt, the shrine) and *The shrine again* once you have a Celebi; with Gleaming Rivals too, Kris calls twice: once after the Hall of Fame, while the receptionist still has the ball, and once when you have a Celebi and have not tried the trip yet. With Gleaming Records, RECORDS 2 gets a CELEBI mark (Giovanni beaten in the past), and while CELEBI EVENT is on the POKéDEX mark and COMPLETION's POKéDEX row ask for Celebi too (Mew stays out). Without those mods, nothing of this shows.
- **A save converted from the 3DS Virtual Console**, which already had the event switched on, plays as it did.

## Options

This mod's page under START > MODS (or OPTIONS with Gleaming Menus):

| Row | Values | What it does |
| --- | --- | --- |
| CELEBI EVENT | ON (default), OFF | Off, the receptionist never offers the ball, as in Crystal. A ball already given stays yours, and Kurt and the shrine keep working: they are Crystal's own. |

## Works with

- **Gleaming Agenda** and **Gleaming Rivals**: the two GUIDE entries and Kris's two calls.
- **Gleaming Records**: the CELEBI mark and Celebi counted in the Pokedex.
- **Gleaming Debug** (a development tool): a Celebi tab on its Mods page: *Event now* (the step you are at), *Jump to* (sets the save as the event stands at a step: the flags, the GS Ball, a Celebi in the party), *Trip* (none, lost, won), *Go to* (the receptionist, Kurt's door, the shrine) and *Ring a call* (Kris's two calls now).
- None of these is named in the manifest: the mod looks for them once the game is ready.
- **Not with Gmarc's Celebi Time Travel** (`gmarcs_gen2_celebi_time_travel`), which tells the same story its own way: the manifest declares the conflict, and the launcher will not run the two together.

## Games

Pokemon Crystal only. Gold and Silver have no GS Ball event in the game to switch on.

## For other mods

`mod.find("gleaming_celebi").exports`:

- `enabled()`: whether CELEBI EVENT is on.
- `gsBallOpen([save])`: whether the receptionist offers the ball now (the option on and the Hall of Fame entered). Whether the ball was already given is Crystal's own event flag, `EVENT_GOT_GS_BALL_FROM_GOLDENROD_POKEMON_CENTER`.
- `GsBall`: the decision itself (`src/GsBall.lua`).
- `stage([save])`: where the player stands in the event (`src/Progress.lua`): `off`, `wait` (before the Hall of Fame), `ball` (the receptionist has it), `kurt`, `shrine`, `gone` (Celebi met, not caught), `again` (a Celebi caught) or `done` (the trip won). `facts([save])` gives what it is read from.
- `trip()` / `setTrip(value)`: the trip's outcome, kept in the mod's own save: `nil`, `"lost"` or `"won"`.
- `debugJump(stage)`: sets the save as the event stands at a stage, as the debug menu's *Jump to* does (for drivers).

## How it works

Crystal's Goldenrod Pokemon Center asks `special BattleTowerAction` with `BATTLETOWERACTION_GSBALL` when you step onto its door mat, and starts the receptionist's scene only on the answer `GS_BALL_AVAILABLE`. gen1recomp gives that answer only to a save converted from one that had it. The mod wraps that one special (permission `engine_internals`): for that one action, with the option on and the Hall of Fame entered, it answers `GS_BALL_AVAILABLE`; every other action, and every other case, goes to the engine as before. Nothing is written to the save.

## Tests

- `tests/gsball_test.lua` (no ROM): the decision, the numbers against gen1recomp's, the wrapped special in gen1recomp's own loader, the option, the manifest's conflict and the pack tag.
- `tests/hints_test.lua` (no ROM): the stages, the GUIDE entries and calls on a stand-in of Gleaming Agenda's registry, the RECORDS mark and Celebi counted, the debug jumps and rows, the exports in gen1recomp's loader.
- `tests/drivers/hints.lua` (your own Crystal ROM, with Gleaming Agenda, Rivals and Records): the GUIDE entry in the Pokegear, both of Kris's calls in the game, the receptionist moving the stage on, the CELEBI mark and COMPLETION's count.
- `tests/drivers/gsball.lua` (your own Crystal ROM): `CRYSTAL_ROM=<rom> tools/driver.sh mods/gleaming_celebi/tests/drivers/gsball.lua` walks the whole event in the real game.
