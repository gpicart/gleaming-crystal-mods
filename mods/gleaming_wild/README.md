# Gleaming Wild

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gold's and Silver's wild Pokemon on the original Pokemon Crystal's maps, so the species Crystal left out can be caught without a trade.

Version 1.0.0. The plan is [docs/dev/wild-plan.md](../../docs/dev/wild-plan.md).

Part of [Gleaming Pack: Living Johto](../gleaming_pack_world/README.md).

## What changes, said plainly

- **Three tables per map.** Crystal, Gold and Silver each have their own list of wild Pokemon for a route, a cave or a stretch of water. With WILD on MIXED, every wild encounter there first picks one of the three, one in three each, and then rolls it the way the game rolls its own: that version's slots, odds and levels. A Pokemon only Gold has on a route turns up in a third of that route's encounters, at Gold's odds.
- **What it brings.** Crystal has no wild Mareep, Flaaffy, Mankey, Primeape, Vulpix or Girafarig, and no Beedrill to meet. Now: Mareep and Flaaffy on routes 32, 42 and 43, Girafarig on Route 43, Mankey and Primeape on Route 42 and Route 9 (Gold's), Vulpix on routes 36, 37, 7 and 8 (Silver's) and Beedrill on Route 2 (Silver's). Crystal's own Pokemon stay where they are.
- **The grass, caves and water only.** Fishing, Headbutt, Rock Smash, the swarms and the Bug-Catching Contest stay Crystal's. During a swarm the swarm's route keeps its swarm. SWEET SCENT and the scripts' random wild Pokemon follow the mix.
- **The encounter rate stays Crystal's.** The three versions only differ on four maps (Route 39 at night, Tohjo Falls, and the water of the Slowpoke Well and the Lake of Rage).
- **Other mods see the rolled table.** WILD SCALING (Gleaming Scaling), the day's outbreak (Gleaming Daily) and Magnet Pull or Static (Gleaming Abilities) act on the table that was picked, as on Crystal's.
- **The Pokedex knows.** Its AREA page (Crystal's own Pokedex and Gleaming Dex alike) and the Pokegear map's nests show the routes of all three versions: Mareep on routes 32, 42 and 43.
- **The DexNav knows** (Gleaming DexNav): the grass and the water list the mixed table, each version's slots a third of their own share, with their levels.
- **Daily events know** (Gleaming Daily): the day's outbreak and alpha never pick a Pokemon that already lives on the route in Gold or Silver.
- **The randomizer too** (Gleaming Runs, WILD or ALL): Gold's and Silver's tables are reshuffled with the run's seed like Crystal's.
- Switching WILD to CRYSTAL puts all of these back on Crystal's tables.

## Options

This mod's page under START > MODS (or OPTIONS with Gleaming Menus, World page):

| Row | Values | What it does |
| --- | --- | --- |
| WILD | MIXED (default), CRYSTAL | MIXED: Crystal's, Gold's and Silver's tables, one in three each. CRYSTAL: Crystal's own tables only. |

## Where the tables come from

The player only has a Crystal ROM, so Gold's and Silver's tables come from the public disassembly ([pret/pokegold](https://github.com/pret/pokegold), `data/wild/*.asm`) and are kept as data in `src/Tables.lua`, written by `tools/wild_tables.py`. Only species, levels and rates: no graphics or code.

## For other mods

`mod.find("gleaming_wild").exports`: `on()` (MIXED in play), `tables([data])` (Gold's and Silver's tables in the engine's shape, `{ GOLD = { grass, water }, SILVER = {...} }`, the same tables every call), `last()` (the version the last encounter rolled: CRYSTAL, GOLD or SILVER), `union(encounters[, data])` (each map's three rows in one table, Crystal's first, for "who lives here" readers; the encounters themselves on CRYSTAL), `entries(tables, mapId, terrain, daytime[, data])` (the mixed table as the DexNav lists it; nil on CRYSTAL), `Mix`. On `encounter.roll` the mod sits at priority 100: links inside it read the picked table in `ctx.tables` and the version in `ctx.version`.
