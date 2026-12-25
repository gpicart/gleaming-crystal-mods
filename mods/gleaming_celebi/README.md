# Gleaming Celebi

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Celebi's event for the original Pokemon Crystal, with the trip to the past that HeartGold and SoulSilver added: the GS Ball, Kurt, the Ilex Forest shrine, Celebi, and then a journey three years back to see Giovanni leave Team Rocket and to fight him.

Part of the [Shiny & Pokedex Hunting Pack](../gleaming_pack_collector/README.md).

## What changes, said plainly

- **The GS Ball comes back.** Crystal carries a whole GS Ball event, but outside Japan it was never switched on: only the Mobile System GB, and later the 3DS Virtual Console, told the game to start it. With this mod, once you have entered the Hall of Fame, the receptionist in Goldenrod's Pokemon Center calls you back as you step onto the door mat to leave, and gives you the GS Ball, with Crystal's own lines.
- **From there it is Crystal's own event**, untouched: Kurt in Azalea Town takes the ball and studies it for a day; the next time you come, he waits outside his house, gives it back and says the forest is restless; placed in the Ilex Forest shrine, it wakes Celebi, level 30. Catch it or not, the ball is used once.
- **Celebi comes down.** When the ball is placed, Celebi flies in from above the screen and circles down around you in a narrowing spiral, flapping, until it hovers beside you; then the battle. This is Crystal's own animation (320 frames), which gen1recomp skipped. It is drawn over the map in 2D and over the 3D view alike. Celebi's drawing is Crystal's own: import your Crystal ROM once on this mod's page (see [Celebi's drawing](#celebis-drawing)); without it the shrine goes straight to the battle, as before.
- **The shrine again: Route 22, three years ago.** Once the ball has been placed in the shrine, come back with a Celebi leading your party (yours from the shrine, or any other) and read the shrine: Celebi glows and asks to take you somewhere. Say yes and the screen goes white: you are on Route 22, in front of the League gate, three years ago. Giovanni is telling a red-haired boy that Team Rocket is finished after his loss to a child, and that he will grow strong again alone. He walks off towards Viridian, stopping by you for a moment; the boy runs into you on his way after him. Then Celebi glows again and takes you on.
- **The cave under Tohjo Falls.** A small cave room, Crystal's own cave tiles, with Tohjo Falls' sign and no way out by foot. A man in black stands with his back to you by a crackling radio: his executives calling their BOSS from Goldenrod's Radio Tower. He turns, sees in you the child who beat him, and battles: Giovanni, with Nidoking 42, Murkrow 43, Nidoqueen 46 and Kangaskhan 40. Win, and he will not answer the call: Celebi takes you back to the shrine and the trip is over for good. Lose, and he sends you away: back at the shrine, your party healed, and you can make the trip again. Crystal has no radio sprite: the radio is the one on your bedroom floor, its tiles copied from your own game's pictures when it is first drawn.
- **With Gleaming Rivals, Kris (or Chris) comes along**, wonders who that boy was and, after the win, says you changed the past. Without it, you go alone.
- **Before the Hall of Fame, nothing changes.** The receptionist stays silent as in Crystal.
- **Hints, with the other Gleaming mods.** With Gleaming Agenda, the AGENDA's GUIDE gets a *Celebi* entry from the Hall of Fame on (the receptionist, Kurt, the shrine) and *The shrine again* once you have a Celebi; with Gleaming Rivals too, Kris calls twice: once after the Hall of Fame, while the receptionist still has the ball, and once when you have a Celebi and have not tried the trip yet. With Gleaming Records, RECORDS 2 gets a CELEBI mark (Giovanni beaten in the past), and while CELEBI EVENT is on the POKéDEX mark and COMPLETION's POKéDEX row ask for Celebi too (Mew stays out). Without those mods, nothing of this shows.
- **A save converted from the 3DS Virtual Console**, which already had the event switched on, plays as it did.

## Options

This mod's page under START > MODS (or OPTIONS with Gleaming Menus):

| Row | Values | What it does |
| --- | --- | --- |
| CELEBI EVENT | ON (default), OFF | Off, the receptionist never offers the ball, as in Crystal, Celebi does not come down at the shrine, and the shrine never sends anyone to the past. A ball already given stays yours, and Kurt and the shrine keep working: they are Crystal's own. |

## Celebi's drawing

gen1recomp does not take Celebi's little flying drawing out of the ROM, and a mod cannot read the game's ROM on its own. So the mod asks for it as an **optional import**: in the launcher's mod page, Gleaming Celebi lists "Pokemon Crystal ROM"; pick the same Crystal 1.1 file you play (USA or Europe; the launcher checks it). Only the 256 bytes of the drawing are read. The file stays in the mod's own folder and is never shared. Without it, everything else works.

## Works with

- **Gleaming Agenda** and **Gleaming Rivals**: the two GUIDE entries and Kris's two calls.
- **Gleaming Records**: the CELEBI mark and Celebi counted in the Pokedex.
- **Gleaming Debug** (a development tool): a Celebi card on its Mods page: *Event now* (the step you are at), *Jump to* (sets the save as the event stands at a step: the flags, the GS Ball, a Celebi in the party), *Trip* (none, lost, won), *Go to* (the receptionist, Kurt's door, the Tohjo cave, the shrine) and *Ring a call* (Kris's two calls now).
- **Gleaming Difficulty**, **Gleaming Abilities** and **Gleaming Scaling**: Giovanni is a boss. On HARD and ULTRA his team has a set of its own (Nidoking Sludge Bomb, Murkrow Drill Peck, Haze and Toxic, Nidoqueen and Kangaskhan Curse) and abilities (Sheer Force on both Nidos, Prankster, Scrappy); his levels go up with LEVEL SCALING as any boss's.
- None of these is named in the manifest: the mod looks for them once the game is ready.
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
- `cave`: `{ id, group, map }` of the cave under Tohjo Falls (`CELEBI_TOHJO_CAVE`, group 23, map 121), or nil when it could not be registered. `Cave`, `Giovanni`: the room and the scene (`src/Cave.lua`), and the trainer class `GIOVANNI` (number 244, member `GIOVANNI1`, `src/Giovanni.lua`).
- `store()`: the mod's save. `placed` is true once the mod heard the shrine's ball placed; `trip` is nil, `"lost"` or `"won"` (written by the cave's battle).
- `descent()`: the descent on screen (`src/Show.lua`): `active()`, and `stats` (`started`, `finished`, `drawn`).
- `stage([save])`: where the player stands in the event (`src/Progress.lua`): `off`, `wait` (before the Hall of Fame), `ball` (the receptionist has it), `kurt`, `shrine`, `gone` (Celebi met, not caught), `again` (a Celebi caught) or `done` (the trip won). `facts([save])` gives what it is read from.
- `trip()` / `setTrip(value)`: the trip's outcome, kept in the mod's own save: `nil`, `"lost"` or `"won"`.
- `debugJump(stage)`: sets the save as the event stands at a stage, as the debug menu's *Jump to* does (for drivers).

## How it works

Crystal's Goldenrod Pokemon Center asks `special BattleTowerAction` with `BATTLETOWERACTION_GSBALL` when you step onto its door mat, and starts the receptionist's scene only on the answer `GS_BALL_AVAILABLE`. gen1recomp gives that answer only to a save converted from one that had it. The mod wraps that one special (permission `engine_internals`): for that one action, with the option on and the Hall of Fame entered, it answers `GS_BALL_AVAILABLE`; every other action, and every other case, goes to the engine as before. Nothing is written to the save.

Celebi's descent: gen1recomp's `special CelebiShrineEvent` only sets the battle type. The mod wraps it (`engine_internals`): the engine's part runs first, then the script waits 320 frames while `src/Descent.lua` moves Celebi exactly as `UpdateCelebiPosition` in Crystal's `engine/events/celebi.asm` does (8-bit coordinates, the cosine table, the amplitude shrinking from $80 to $3a, the far side of the circle rising), and `src/Show.lua` draws it on `render.hud` in the overworld palette `PAL_OW_GREEN` for the hour. The clock is the map-name sign's 60 Hz frame, which runs while the script holds the world. The drawing (`SpecialCelebiGFX`, 16 tiles of 2bpp at $499a2 in Crystal 1.1) is decoded by `src/Art.lua` from the optional import.

The past's Route 22 is a map of the mod's own (`mod.content.maps:register`), filled once the game is up with the player's own Route 22: its blocks, tiles, colours, song and sign. The gate's door is walled up (a copy of its block, the door's cell made a wall), and there are no warps and no connections: Celebi brings the player and takes them back. Crystal has no sprite of Giovanni, so he wears the ROM's Rocket (the executives' sprite) in a black suit, painted over a palette slot no Rocket of Crystal's wears (one wrapped function, `Palettes.spritePalette`). The shrine's bg event in Ilex Forest runs the mod's script first, which jumps to Crystal's own unless the trip opens; one row after Crystal's `takeitem GS_BALL` tells the mod the ball was placed. The scene's object flags are 4950 to 4952.

The cave is a second map of the mod's own, eight blocks by five of Crystal's `TILESET_CAVE`, with Tohjo Falls' colours, sign and kind of place, and the Lake of Rage's Rocket radio signal as its song. The last rows of the past's script warp the player there and jump to the cave's scene, so the trip is one script from the shrine to the shrine. Giovanni is a trainer class of the mod's own (`mod.content.trainers`), number 244, past Gleaming Rivals' 240 to 243, with the Rocket executive's battle picture and colours; the battle is `BATTLETYPE_CANLOSE`, so a loss is no blackout. The outcome is read right after `startbattle` and written to the mod's save (`trip`). The radio's sprite (`SPRITE_GLEAMING_CELEBI_RADIO`, a copy of the Pokedex's still-sprite record) has a sheet made with `Assets.compose` from `TILESET_PLAYERS_ROOM`'s tiles 66, 67, 82 and 83 in the player's own extracted pictures; nothing of the ROM is in the mod. The cave's object flags are 4953 and 4954.

## Tests

- `tests/gsball_test.lua` (no ROM): the decision, the numbers against gen1recomp's, the wrapped special in gen1recomp's own loader, the option, the manifest's conflict and the pack tag.
- `tests/past_test.lua` (no ROM): the trip's gate, the map copied with its door walled up, the objects, scripts, walks and lines (each fits Crystal's text box), Giovanni's palette slot and colours, the shrine's hook.
- `tests/descent_test.lua` (no ROM): the movement against Crystal's (start, spiral, where it hovers, facing, drawings), the 2bpp layout, the special waiting only with a drawing and the option on, the optional import.
- `tests/drivers/descent.lua` (your own Crystal ROM, copied to `mods/gleaming_celebi/baseroms/crystal.gbc` as the import leaves it, and `CELEBI_IMPORT=1`): the ball placed, Celebi drawn for 320 frames before the battle with Celebi 30; without the import or with the option off, straight to the battle.
- `tests/hints_test.lua` (no ROM): the stages, the GUIDE entries and calls on a stand-in of Gleaming Agenda's registry, the RECORDS mark and Celebi counted, the debug jumps and rows, the exports in gen1recomp's loader.
- `tests/drivers/hints.lua` (your own Crystal ROM, with Gleaming Agenda, Rivals and Records): the GUIDE entry in the Pokegear, both of Kris's calls in the game, the receptionist moving the stage on, the CELEBI mark and COMPLETION's count.
- `tests/drivers/gsball.lua` (your own Crystal ROM): `CRYSTAL_ROM=<rom> tools/driver.sh mods/gleaming_celebi/tests/drivers/gsball.lua` walks the whole event in the real game.
- `tests/drivers/past.lua` (your own Crystal ROM): the shrine with and without Celebi first, the option off, NO and YES, the whole scene, the cave's battle won at once, the way back and a second trip. With `DRIVER_MODS="gleaming_celebi gleaming_rivals"`, Kris comes along.
- `tests/cave_test.lua` (no ROM): the room's blocks and cells, every line fits, the scene's scripts (the battle can be lost, the outcome read right after it, a loss heals, the way home), Route 22 going on to the cave, the radio's sheet and record, Giovanni's class, team, HARD set and abilities, the cave registered in gen1recomp's loader.
- `tests/drivers/cave.lua` (your own Crystal ROM): the cave, the radio's sheet, Giovanni's class and picture, the trip lost (back at the shrine healed, the trip open) and won (the trip shut, stage `done`). With Gleaming Rivals, Kris speaks after the win.

## Installing

From gen1recomp's mod manager, or download `gleaming_celebi-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/celebi-plan.md](../../docs/dev/celebi-plan.md).
