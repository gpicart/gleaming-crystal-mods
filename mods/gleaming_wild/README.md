# Gleaming Wild

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gold's and Silver's wild Pokemon on the original Pokemon Crystal's maps, so the species Crystal left out can be caught without a trade.

Part of the [Shiny & Pokedex Hunting Pack](../gleaming_pack_collector/README.md).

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
- **The legends.** No Gen 2 game has Articuno, Zapdos, Moltres, Mewtwo or Mew in the wild. With all sixteen badges, ZAPDOS (Lv 50) waits by the POWER PLANT's door on Route 10, ARTICUNO (Lv 50) on the SEAFOAM ISLANDS' islet on Route 20 and MOLTRES (Lv 50) deep in VICTORY ROAD. Once RED is beaten (kept by this mod, or read from Gleaming Rivals, Rematch, Daily or Exp for a save that beat him before), MEWTWO (Lv 70) stands in the grass west of the NUGGET BRIDGE on Route 24 and MEW (Lv 65) on a lone platform out at sea on Route 21; both need Surf. Each is drawn with Crystal's own party icon in a colour of its own (Zapdos in a yellow object palette of the mod's own, number 14). Talk to it: its cry, then the battle. Only a catch takes it away for good; fainted or fled from, it is back the next time the map is entered. These five are not affected by WILD.

## The fossils

Crystal has no fossil and no trade, so Kabuto, Omanyte and Aerodactyl could not be had. Now each stone panel puzzle in the Ruins of Alph has its own:

- **A scientist in the research center**, in front of the machines on the north wall, revives them. Solve the Kabuto puzzle and he gives you a KABUTO from the DOME FOSSIL found in that chamber; the Omanyte puzzle gives an OMANYTE (HELIX FOSSIL), the Aerodactyl puzzle an AERODACTYL (OLD AMBER). The Ho-Oh puzzle has no fossil. One per talk; before any puzzle is solved he tells you where to look.
- **Their level follows your badges**: Lv 5 with none, 12 with two, 30 with seven, 57 with all sixteen (the house pen's levels in Gleaming House).
- **A gift like Crystal's**: your trainer ID, the nickname question, the Pokedex. With a full party it goes to the current box, as a catch does; with the box full too he keeps it until you make room.
- **Kris tells you.** The first time you walk outside the ruins, Kris calls (Gleaming Rivals, once her number is in your Pokegear) to say that a scientist gives a fossil to whoever solves a puzzle. Without her number Prof. Elm calls instead.
- What he has given is kept in this mod's part of the save.

## Options

This mod's page under START > MODS (or OPTIONS with Gleaming Menus, World page):

| Row | Values | What it does |
| --- | --- | --- |
| WILD | MIXED (default), CRYSTAL | MIXED: Crystal's, Gold's and Silver's tables, one in three each. CRYSTAL: Crystal's own tables only. |

## Where the tables come from

The player only has a Crystal ROM, so Gold's and Silver's tables come from the public disassembly ([pret/pokegold](https://github.com/pret/pokegold), `data/wild/*.asm`) and are kept as data in `src/Tables.lua`, written by `tools/wild_tables.py`. Only species, levels and rates: no graphics or code.

## Debug

With Gleaming Debug installed, START > DEBUG > Mods > Wild: the version the last encounter rolled, the puzzles solved (A solves the three), the fossils given (A forgets them and Kris's call) a warp in front of the scientist and, with the legends in, one row per legend (caught YES / NO) and Red beaten.

## For other mods

`mod.find("gleaming_wild").exports`: `on()` (MIXED in play), `tables([data])` (Gold's and Silver's tables in the engine's shape, `{ GOLD = { grass, water }, SILVER = {...} }`, the same tables every call), `last()` (the version the last encounter rolled: CRYSTAL, GOLD or SILVER), `union(encounters[, data])` (each map's three rows in one table, Crystal's first, for "who lives here" readers; the encounters themselves on CRYSTAL), `entries(tables, mapId, terrain, daytime[, data])` (the mixed table as the DexNav lists it; nil on CRYSTAL), `Mix`, `Legends` (the list and the plain functions of `src/Legends.lua`), `legends` (`env()`, `caught(key)`, `open(key)`, `setCaught(key, bool)` and `setRedBeaten(bool)` for a debug tab, `refresh()`), `redBeaten()`. On `encounter.roll` the mod sits at priority 100: links inside it read the picked table in `ctx.tables` and the version in `ctx.version`.

## Installing

From gen1recomp's mod manager, or download `gleaming_wild-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip it into gen1recomp's `mods/` folder. It needs your own Pokemon Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/wild-plan.md](../../docs/dev/wild-plan.md).
