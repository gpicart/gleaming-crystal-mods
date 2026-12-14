# Gleaming Celebi

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Celebi's event for the original Pokemon Crystal, with the trip to the past that HeartGold and SoulSilver added: the GS Ball, Kurt, the Ilex Forest shrine, Celebi, and then a journey three years back to see Giovanni leave Team Rocket and to fight him.

**In progress.** The plan is [docs/dev/celebi-plan.md](../../docs/dev/celebi-plan.md) (5 pull requests). In so far: the mod and the GS Ball, and Route 22 three years ago. Celebi's descent, the cave with Giovanni's battle and the hints follow.

Part of [Gleaming Pack: Living Johto](../gleaming_pack_world/README.md).

## What changes, said plainly

- **The GS Ball comes back.** Crystal carries a whole GS Ball event, but outside Japan it was never switched on: only the Mobile System GB, and later the 3DS Virtual Console, told the game to start it. With this mod, once you have entered the Hall of Fame, the receptionist in Goldenrod's Pokemon Center calls you back as you step onto the door mat to leave, and gives you the GS Ball, with Crystal's own lines.
- **From there it is Crystal's own event**, untouched: Kurt in Azalea Town takes the ball and studies it for a day; the next time you come, he waits outside his house, gives it back and says the forest is restless; placed in the Ilex Forest shrine, it wakes Celebi, level 30. Catch it or not, the ball is used once.
- **The shrine again: Route 22, three years ago.** Once the ball has been placed in the shrine, come back with a Celebi leading your party (yours from the shrine, or any other) and read the shrine: Celebi glows and asks to take you somewhere. Say yes and the screen goes white: you are on Route 22, in front of the League gate, three years ago. Giovanni is telling a red-haired boy that Team Rocket is finished after his loss to a child, and that he will grow strong again alone. He walks off towards Viridian, stopping by you for a moment; the boy runs into you on his way after him. Then Celebi glows again and brings you back to the shrine. The trip can be made again. (The cave and Giovanni's battle come next.)
- **With Gleaming Rivals, Kris (or Chris) comes along** and wonders who that boy was. Without it, you go alone.
- **Before the Hall of Fame, nothing changes.** The receptionist stays silent as in Crystal.
- **A save converted from the 3DS Virtual Console**, which already had the event switched on, plays as it did.

## Options

This mod's page under START > MODS (or OPTIONS with Gleaming Menus):

| Row | Values | What it does |
| --- | --- | --- |
| CELEBI EVENT | ON (default), OFF | Off, the receptionist never offers the ball, as in Crystal, and the shrine never sends anyone to the past. A ball already given stays yours, and Kurt and the shrine keep working: they are Crystal's own. |

## Works with

- **Not with Gmarc's Celebi Time Travel** (`gmarcs_gen2_celebi_time_travel`), which tells the same story its own way: the manifest declares the conflict, and the launcher will not run the two together.

## Games

Pokemon Crystal only. Gold and Silver have no GS Ball event in the game to switch on.

## For other mods

`mod.find("gleaming_celebi").exports`:

- `enabled()`: whether CELEBI EVENT is on.
- `gsBallOpen([save])`: whether the receptionist offers the ball now (the option on and the Hall of Fame entered). Whether the ball was already given is Crystal's own event flag, `EVENT_GOT_GS_BALL_FROM_GOLDENROD_POKEMON_CENTER`.
- `GsBall`: the decision itself (`src/GsBall.lua`).
- `tripOpen([save])`: whether the shrine sends the player to the past now (the option on, the shrine's ball placed or Crystal's own record of Celebi caught, a Celebi first in the party, Giovanni not yet beaten).
- `past`: `{ id, group, map }` of the past's Route 22 (`CELEBI_ROUTE_22_PAST`, group 23, map 120), or nil when it could not be registered.
- `Trip`, `PastRoute`: the gate and the map (`src/Trip.lua`, `src/PastRoute.lua`).
- `store()`: the mod's save. `placed` is true once the mod heard the shrine's ball placed; `trip` is nil, `"lost"` or `"won"` (written by the cave's battle).

## How it works

Crystal's Goldenrod Pokemon Center asks `special BattleTowerAction` with `BATTLETOWERACTION_GSBALL` when you step onto its door mat, and starts the receptionist's scene only on the answer `GS_BALL_AVAILABLE`. gen1recomp gives that answer only to a save converted from one that had it. The mod wraps that one special (permission `engine_internals`): for that one action, with the option on and the Hall of Fame entered, it answers `GS_BALL_AVAILABLE`; every other action, and every other case, goes to the engine as before. Nothing is written to the save.

The past's Route 22 is a map of the mod's own (`mod.content.maps:register`), filled once the game is up with the player's own Route 22: its blocks, tiles, colours, song and sign. The gate's door is walled up (a copy of its block, the door's cell made a wall), and there are no warps and no connections: Celebi brings the player and takes them back. Crystal has no sprite of Giovanni, so he wears the ROM's Rocket (the executives' sprite) in a black suit, painted over a palette slot no Rocket of Crystal's wears (one wrapped function, `Palettes.spritePalette`). The shrine's bg event in Ilex Forest runs the mod's script first, which jumps to Crystal's own unless the trip opens; one row after Crystal's `takeitem GS_BALL` tells the mod the ball was placed. The scene's object flags are 4950 to 4952.

## Tests

- `tests/gsball_test.lua` (no ROM): the decision, the numbers against gen1recomp's, the wrapped special in gen1recomp's own loader, the option, the manifest's conflict and the pack tag.
- `tests/past_test.lua` (no ROM): the trip's gate, the map copied with its door walled up, the objects, scripts, walks and lines (each fits Crystal's text box), Giovanni's palette slot and colours, the shrine's hook.
- `tests/drivers/gsball.lua` (your own Crystal ROM): `CRYSTAL_ROM=<rom> tools/driver.sh mods/gleaming_celebi/tests/drivers/gsball.lua` walks the whole event in the real game.
- `tests/drivers/past.lua` (your own Crystal ROM): the shrine with and without Celebi first, the option off, NO and YES, the whole scene, the way back and a second trip. With `DRIVER_MODS="gleaming_celebi gleaming_rivals"`, Kris comes along.
