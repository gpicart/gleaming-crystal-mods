# Gleaming House

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

A house of your own for the original Pokemon Crystal: bought in Goldenrod, standing in Cherrygrove City, laid out by you, with a yard behind it.

The plan is [docs/dev/house-plan.md](../../docs/dev/house-plan.md) (12 pull requests). In so far: the house on the town and its room.

## What it changes

- **The house on the town.** In Cherrygrove City's north-east clearing, where Crystal has a pond, stands a house with a fenced flower yard behind it. A sand path runs from its door down to the way to Route 29, with a sign beside it. Until you buy it the sign reads FOR SALE and the door is locked; once it is yours the sign carries your name. The trees round the clearing stay.
- **The room.** Behind the door, a room of 12 by 8 cells made with the tiles of your bedroom in New Bark Town: a bed, your PC and radio (the bedroom's own: the same item storage, mail box and DECORATION), a TV shelf, a table, a plant, stairs down and a red rug at the way out. The bed asks "Take a rest?" and heals your party; with Gleaming Clock installed it then asks "Sleep until..." like your bed at home. The stairs lead to a basement that is still empty. A save made in the room continues there.
- **HOUSE** (OPTIONS, on by default). Off, Cherrygrove is as Crystal made it, pond included. A house you bought stays bought, with all in it, and comes back when you turn it on again.

## Installing

From gen1recomp's mod manager, or download `gleaming_house-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp.

## Compatibility

- Pokemon Crystal only, gen1recomp v0.4.7 or newer.
- The house changes six blocks of `CHERRYGROVE_CITY` (blocks (17,0) to (18,2)) and adds a sign, a locked door's text and, once the house is owned, a warp. It only does so when those blocks are Crystal's own: a mod that already changed that corner of Cherrygrove is left alone and the house is not put. Two of the blocks (the fenced yard) and a copy of the house's front with its door shut are added to `TILESET_JOHTO` after Crystal's 128, made from Crystal's own tiles at run time.
- The room is a map of the mod's own (`GLEAMING_HOUSE_1F`, registered through the engine's maps registry) in Cherrygrove's map group (26), number 110: Gleaming House numbers its maps 110 to 119 there. It uses `TILESET_PLAYERS_ROOM`; its rug and its shut stairs are two blocks added to that tileset after Crystal's 128, made from Crystal's carpet and stairs. The PC and the radio call the bedroom's own scripts. A save made in the room and loaded without the mod continues at home, as gen1recomp does for any map it no longer knows.
- A wrap of `World.setMap` (`src/world/gen2/World.lua`, permission `engine_internals`) puts the lot as the save says before each map is built.
- Nothing of the ROM is shipped: every block is taken from your own game.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).
