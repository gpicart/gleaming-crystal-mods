# Gleaming Celebi

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Celebi's event for the original Pokemon Crystal, with the trip to the past that HeartGold and SoulSilver added: the GS Ball, Kurt, the Ilex Forest shrine, Celebi, and then a journey three years back to see Giovanni leave Team Rocket and to fight him.

**In progress.** The plan is [docs/dev/celebi-plan.md](../../docs/dev/celebi-plan.md) (5 pull requests). This one is the first: the mod and the GS Ball. Celebi's descent, the trip to the past, Giovanni and the hints follow.

Part of [Gleaming Pack: Living Johto](../gleaming_pack_world/README.md).

## What changes, said plainly

- **The GS Ball comes back.** Crystal carries a whole GS Ball event, but outside Japan it was never switched on: only the Mobile System GB, and later the 3DS Virtual Console, told the game to start it. With this mod, once you have entered the Hall of Fame, the receptionist in Goldenrod's Pokemon Center calls you back as you step onto the door mat to leave, and gives you the GS Ball, with Crystal's own lines.
- **From there it is Crystal's own event**, untouched: Kurt in Azalea Town takes the ball and studies it for a day; the next time you come, he waits outside his house, gives it back and says the forest is restless; placed in the Ilex Forest shrine, it wakes Celebi, level 30. Catch it or not, the ball is used once.
- **Before the Hall of Fame, nothing changes.** The receptionist stays silent as in Crystal.
- **A save converted from the 3DS Virtual Console**, which already had the event switched on, plays as it did.

## Options

This mod's page under START > MODS (or OPTIONS with Gleaming Menus):

| Row | Values | What it does |
| --- | --- | --- |
| CELEBI EVENT | ON (default), OFF | Off, the receptionist never offers the ball, as in Crystal. A ball already given stays yours, and Kurt and the shrine keep working: they are Crystal's own. |

## Works with

- **Not with Gmarc's Celebi Time Travel** (`gmarcs_gen2_celebi_time_travel`), which tells the same story its own way: the manifest declares the conflict, and the launcher will not run the two together.

## Games

Pokemon Crystal only. Gold and Silver have no GS Ball event in the game to switch on.

## For other mods

`mod.find("gleaming_celebi").exports`:

- `enabled()`: whether CELEBI EVENT is on.
- `gsBallOpen([save])`: whether the receptionist offers the ball now (the option on and the Hall of Fame entered). Whether the ball was already given is Crystal's own event flag, `EVENT_GOT_GS_BALL_FROM_GOLDENROD_POKEMON_CENTER`.
- `GsBall`: the decision itself (`src/GsBall.lua`).

## How it works

Crystal's Goldenrod Pokemon Center asks `special BattleTowerAction` with `BATTLETOWERACTION_GSBALL` when you step onto its door mat, and starts the receptionist's scene only on the answer `GS_BALL_AVAILABLE`. gen1recomp gives that answer only to a save converted from one that had it. The mod wraps that one special (permission `engine_internals`): for that one action, with the option on and the Hall of Fame entered, it answers `GS_BALL_AVAILABLE`; every other action, and every other case, goes to the engine as before. Nothing is written to the save.

## Tests

- `tests/gsball_test.lua` (no ROM): the decision, the numbers against gen1recomp's, the wrapped special in gen1recomp's own loader, the option, the manifest's conflict and the pack tag.
- `tests/drivers/gsball.lua` (your own Crystal ROM): `CRYSTAL_ROM=<rom> tools/driver.sh mods/gleaming_celebi/tests/drivers/gsball.lua` walks the whole event in the real game.
