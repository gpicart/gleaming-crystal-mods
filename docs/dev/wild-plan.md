# Plan: every Pokemon obtainable in Crystal (Gold and Silver's wild Pokemon + the missing legends)

There is no trading in this game, so every species except the starters must
be obtainable somehow. Today, on the original Crystal with every mod of this
repository, eleven families can't be met: four that Gold and Silver have in
the wild, the three legendary birds, Mewtwo, Mew and the three fossils.

A new mod, `gleaming_wild`, adds Gold and Silver's wild Pokemon to Crystal's
maps (mixed, see 1) and gives the remaining legends and fossils a place.

| PR | What |
| --- | --- |
| 1 | `gleaming_wild`: Gold and Silver's grass and water tables, mixed with Crystal's at every encounter |
| 2 | Pokedex Area, DexNav, daily outbreaks and the randomizer see the mixed tables |
| 3 | Articuno, Zapdos and Moltres as one-time encounters in Kanto |
| 4 | Mewtwo and Mew after beating Red |
| 5 | The three fossils; debug tab; docs and closing |

## What was checked

- pret/pokecrystal and pret/pokegold `data/wild/*.asm` (pokegold holds both
  versions behind `IF DEF(_GOLD)` / `ELSE`). Every Gold/Silver grass map
  exists in Crystal (91 maps each).
- Families with no member caught, given or hatched in Crystal: MAREEP,
  MANKEY, VULPIX, GIRAFARIG, the Kanto starters, ARTICUNO, ZAPDOS, MOLTRES,
  MEWTWO, MEW, KABUTO, OMANYTE, AERODACTYL. Trade evolutions are already
  covered by `gleaming_comforts`' TRADE EVOS.
- Gold/Silver have, on Crystal maps: MAREEP (Gold routes 32, 42, 43; Silver
  43), FLAAFFY (42, 43), MANKEY and PRIMEAPE (Gold 42 and 9), VULPIX (Gold
  36, 37, 7, 8), GIRAFARIG (both, route 43). NIDORAN F/M are already in
  Crystal (National Park morning and day, and a swarm).
- Not wild in any Gen 2 game: the birds, Mewtwo, Mew and the fossils.
  `gleaming_house`'s garden pen already gives the Kanto starters (12 badges)
  and the fossils (16 badges), but the house is optional.
- One map and time of day holds up to 10 different species across the three
  versions (Route 35 morning), more than the 7 slots a table has. So the
  three tables can't be merged into one table; the mix happens per encounter.
- Engine seams (gen1recomp, `.upstream`): `encounter.roll` (World.lua, the
  wild pick, receives the tables; return a table to force a result),
  `encounter.table` (the preview `WorldAPI:effectiveEncounters` that
  DexNav reads, species weights only), `src/core/gen2/Nests.lua` `Nests.find`
  (the Pokedex Area, grass and water tables only).

## Decisions (owner's picks and recommended defaults)

- **Mix all three versions** (owner's pick): every map keeps Crystal's,
  Gold's and Silver's tables whole. Each wild encounter first picks one of
  the three tables, one in three each, then rolls its slot as that version
  does, with that version's levels and encounter rate. A species only Gold
  has on a map comes in a third of that map's encounters at Gold's slot
  odds.
- **Grass and water only.** Fishing, Headbutt, Rock Smash, swarms and the
  Bug-Catching Contest stay Crystal's (they are close across versions).
- **WILD option** (Other page of the options tree, World): MIXED (default) /
  CRYSTAL.
- The starters are out of scope (owner's goal: every Pokemon except
  starters).
- WILD SCALING (`gleaming_scaling`) still acts on the rolled Pokemon as
  today; `gleaming_wild` only picks which table rolls.
- Places for the legends and fossils (PRs 3-5) get a picture before any
  code (standing rule).

## 1. The mixed tables

- `src/Tables.lua`: Gold's and Silver's grass (7 slots per time of day,
  rates) and water (3 slots, rate) tables, as data in the engine's shape
  (`{ map, rates, slots = { MORN, DAY, NITE } }`), written once by
  `tools/wild_tables.py` from pokegold and committed (the player only has a
  Crystal ROM).
- `main.lua`: wrap `encounter.roll`; pick a version (Crystal, Gold, Silver)
  by the encounter's own random, and call the vanilla roll with
  `{ grass = picked, water = picked }` for that map; a map missing from a
  version falls back to Crystal's. The grass rate also comes from the
  picked version.
- Unit tests: the tables parse, the pick is one in three, a Gold-only
  species shows up on its map.

## 2. Everything that reads the tables

- Pokedex Area (`gleaming_dex` and Crystal's): wrap `Nests.find` to add the
  maps of Gold's and Silver's tables (MAREEP shows routes 32, 42 and 43).
- DexNav: `encounter.table` returns the three versions' weights averaged,
  so its rows and shares show the mixed table.
- `gleaming_daily` outbreaks/alphas and `gleaming_runs`' randomizer build
  their pools from `data.gen2Encounters`; `gleaming_wild` exports
  `tables(kind)` (the union) and those mods read it when it is installed.
- Driver: Route 43 shows Mareep, Flaaffy, Girafarig in the Area and DexNav;
  a hundred encounters there meet all three versions.

## 3. The three birds

- One-time encounters (`loadwildmon` + `startbattle`, level 50) in Kanto,
  open after 16 badges: Zapdos beside the Power Plant (Route 10), Articuno
  on the Seafoam islet (Route 20), Moltres deep in Victory Road (owner's
  OK on the pictures). Kept in the mod's save, not event flags; only a
  catch takes one away.
- A Lyra/Elm call or a GUIDE line hints where they are once they open.

## 4. Mewtwo and Mew

- Open after beating Red: Mewtwo Lv 70 in the grass west of the Nugget
  Bridge (Route 24), Mew Lv 65 on Route 21's empty sea platform, both by
  Surf. Cerulean's north-west plateau (where the cave was) and Cinnabar's
  north plateau look open but have no way in; every spot is checked by
  the driver's reach flood.

## 5. Fossils, debug and closing

- Done (owner's picks, 2026-12-15): a new scientist in the Ruins of Alph
  research center, (1, 2) in front of the machines, gives each fossil for
  its own puzzle (EVENT_SOLVED_KABUTO/OMANYTE/AERODACTYL_PUZZLE), one per
  talk, at the badges' level (the house pen's table, Lv 5 to 57); a full
  party sends it to the current box. The first steps outside the ruins
  ring Kris (Gleaming Rivals; else Prof. Elm) with the rumour. Independent
  of `gleaming_house`'s pen. `src/Fossils.lua`.
- `gleaming_debug` tab: WILD option, version picked last, open the legends'
  flags.
- README of the mod, root README, index listing
  (`docs/dev/index-listing/gleaming_wild/`), pack: Living Johto
  (`gleaming_pack_world`).

## Status

PR 1 (the mixed tables) merged (#364). PR 2 (the readers) in progress.
