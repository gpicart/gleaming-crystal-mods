# Gleaming DexNav

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's DexNav for the original Pokemon Gold, Silver and Crystal: what lives where you stand, by way of meeting it. Needs Gleaming UI.

Part of the [Shiny & Pokedex Hunting Pack](../gleaming_pack_collector/README.md).

## The screen

- **START** has a DEXNAV row right after POKéDEX, once you have the Pokedex. With Gleaming Menus' phone it is the green DexNav icon.
- The screen shows the place you stand on, in a dark bar with the time of day (a yellow pill when it is now, grey for another time; only where the time matters), how many of the area's species you have caught ("3/9") and a Poke Ball.
- One line per way of meeting Pokemon, each with its tile: grass, a cave's mouth, floorboards, water, the Old, Good and Super Rods (brown, blue, red), a Headbutt tree, a Rock Smash rock. On the line, each species' icon (Crystal's party icon); a grey shape for one you have never seen; a small Poke Ball on the corner of one you have caught. A way with more than seven species goes on to a second line, and more than four lines scroll.
- Below, the picked species: its name in the game's font ("?????" when never seen), its levels, its share as a bar and a percent, and whether you caught it, saw it or not, with the way ("Caught. Grass, day").
- The arrows move between the species; A opens the picked one's card; SELECT shows the next time of day (morning, day, night); B goes back to START.
- A map with no wild Pokemon says so.

## The species card

- A on a species opens its card: the place and the way (a pill with the way's tile and name) in the dark bar, Crystal's front picture (a grey shape when never seen), the name ("?????" when never seen), the types ("???" when never seen), the levels and whether you caught it, saw it or not.
- With Gleaming Scaling's WILD SCALING raising it, a line in orange says which species it was raised from ("Scaled from Pidgey").
- **Where**: for the grass, a cave and the rods, one bar a time of day (morning, day, night; the time now in yellow) with its share; for the water, Headbutt and Rock Smash, one "All" bar.
- LEFT and RIGHT go to the way's other species; B goes back to the area, with the cursor on the species shown last.

## The call (DEXNAV CALL)

An option, ON by default. With it on, the card has a button at the bottom right: **A Call** starts a wild battle with that species, at a level of its range at the time now (with WILD SCALING, the raised level and species the card shows). START and the DexNav close first. It works by what is in front of you:

- **The grass, a cave's or a building's floor**: on foot, if the species comes out at this hour.
- **The water**: while surfing.
- **A rod**: surfing, or facing water, with the rod in the bag.
- **Headbutt**: facing a Headbutt tree, with a party Pokemon that knows it (or, with [Gleaming Comforts](../gleaming_comforts/README.md), its TREE MALLET in the bag). A tree Crystal makes rare calls only the rare species, any other tree the common ones.
- **Rock Smash**: facing a breakable rock, with a party Pokemon that knows it.

The tree is not shaken and the rock not smashed: the call goes straight to the battle. When a call cannot be made the button is grey and says why: "Face a tree!", "Face a rock!", "Face the water!", "Need Headbutt!", "Need Rock Smash!", "Not on this tree!", "Not this hour!", "Can't call here!" (the grass while surfing, the water on foot), "No one can fight!". With DEXNAV CALL OFF there is no button and the DexNav is a list only.

With [Gleaming Unlocks](../gleaming_unlocks/README.md) installed, the call waits for its NAV ANTENNA (the button says "Need Antenna!").

## The chain (DEXNAV CHAIN)

An option, ON by default. Beating or catching the same species in a row makes a chain:

- A wild battle against the chain's species that ends with a knock-out or a catch adds one. The same against another species starts a new chain of that one at 1. Any wild battle counts, not only the DexNav's calls.
- Running away, the wild Pokemon fleeing, a loss, or entering another map ends it.
- The next wild Pokemon of the chained species, when its battle starts, gets:
  - from 5: one DV at 15 (Attack, Defense, Speed or Special), from 10 two, from 20 three;
  - from 20: one of its egg moves, in place of its fourth move (or after its last);
  - 1 + count / 10 tries at a shiny (at most 8) instead of one. In Crystal a shiny is its DVs: a shiny keeps them, and only its Attack can go to 15. With Gleaming Shiny each extra try also takes SHINY ODDS' roll. Unown is left alone (its letter is its DVs). With Gleaming IVs the steps raise IVs to 31 instead (any of the six; the card's pills say IV), a shiny keeps its IVs, and Unown takes part too.
- On the area the chained species' cell has an orange chain mark, and the footer says "Chain x12". On its card the "Where" line shows "Chain x12" and four pills, 1 DV, 2 DV, 3 DV and Egg, lit as the count reaches them.

Gleaming's hidden ability step has no meaning in Crystal and is left out. With DEXNAV CHAIN OFF no battle counts and nothing changes.

With [Gleaming Unlocks](../gleaming_unlocks/README.md) installed, the chain waits for its NAV BOOSTER.

## Debug menu

With Gleaming Debug installed, the Mods page has a DexNav card: open the DexNav here or on any map with wild Pokemon, step the chain through 5, 10, 20, 30 and none, and fight a wild Pokemon of the chained species.

## What it knows

For any map, at a time of day, the ways of meeting Pokemon there, in this order:

- **The grass** (or **a cave's floor**, or **a building's floor** in the towers, by the map's kind) at that time of day: Crystal keeps three lists, morning, day and night.
- **The water**, surfing.
- **Each rod** (Old, Good, Super), on maps with water. A rod's last rows change between day and night, as in Crystal. The rods listed are the ones in the bag.
- **Headbutt**, on maps with trees. One tree in ten uses Crystal's rare list; the shares mix the two lists by how many battles each gives over all the trees.
- **Rock Smash**, on maps with rocks.

Each way has one row per species: its share of that way's Pokemon (Crystal's own: the grass slots' 30/30/20/10/5/4/1, the water's 60/30/10, the rods' chances out of 256, the trees' and rocks' percents), its lowest and highest level, and whether the Pokedex has it seen or caught. Each way also has its chance: of a battle a step, of a bite, of a battle on a tree or a rock.

- An active swarm shows: Route 35's Yanma, Dark Cave's Dunsparce, Route 32's Qwilfish and Route 44's Remoraid on the rods.
- The grass and the water are checked against the engine's own preview, so another mod that changes those tables (`encounter.table`) shows too.
- With Gleaming Wild's WILD on MIXED (Crystal), the grass and the water are its mixed table: Crystal's, Gold's and Silver's slots, each version a third of the share, at their own levels (Route 43 by day: Flaaffy, Girafarig, Mareep beside Crystal's own).
- With Gleaming Scaling's WILD SCALING on, the rows show the raised levels and the evolved species the battles will have (a Pidgey row becomes Pidgeotto at 39 to 40), with the table's species kept as the row's base.
- The roaming beasts, the Bug-Catching Contest and scripted battles are not on the DexNav.

## For other mods

    local dexnav = mod.find("gleaming_dexnav")
    local ex = dexnav and dexnav.exports
    if ex then
      for _, way in ipairs(ex.rows()) do           -- where the player stands, now
        print(way.way, way.chance)                  -- "land", 0.098
        for _, row in ipairs(way.rows) do
          print(row.species, row.share, row.min, row.max, row.seen, row.caught)
        end
      end
    end

- `ex.rows(mapId, opts)`: the ways of a map (default: where the player stands). `opts.daytime` is MORN, DAY or NITE (default: now); `opts.allRods` lists every rod, not only the bag's. Each way is `{ way, chance, rows }`, with `daytime` on the grass and the rods, `cave` on the grass and `item` on a rod. `way` is `land`, `surf`, `old`, `good`, `super`, `headbutt` or `rocksmash`. Each row is `{ species, share, min, max, bases, seen, caught }`.
- `ex.area(mapId)`: every species of the map over the three times of day and every way: the set, how many, how many caught.
- `ex.daytime()`: the time of day the wild tables use now.
- `ex.Rows`: the module that works it out, with no state (`Rows.forMap`).
- `ex.open(game, mapId)`: opens the area screen (default: where the player stands).
- `ex.callOn()`, `ex.Call`: DEXNAV CALL and the call's module (`Call.start(game, species, level)` starts a wild battle).
- `ex.chain()`: the chain now, `{ species, count, map }`, or nil (none, or DEXNAV CHAIN OFF); `ex.setChain(chain)`; `ex.chainOn()`; `ex.Chain` (the rules, pure).

## Gold and Silver

The mod runs on Pokemon Gold and Silver as on Crystal: the screen, the species card, DEXNAV CALL and DEXNAV CHAIN. What lives where is the game's own, read from the ROM, so Route 29's grass is Gold's or Silver's. Where this page says Crystal, read the game you play. Gleaming IVs and Gleaming Scaling run there too and are read as on Crystal; Gleaming Comforts runs there too, so its TREE MALLET answers a tree call as on Crystal Gleaming Unlocks runs there too, so DEXNAV CALL waits for the NAV ANTENNA and DEXNAV CHAIN for the NAV BOOSTER as on Crystal; Gleaming Debug is for Crystal only.

## Tests

    scripts/test.sh mods/gleaming_dexnav/tests/*_test.lua
    DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_scaling" \
      CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_dexnav/tests/drivers/rows.lua
    DRIVER_MODS="gleaming_ui gleaming_dexnav" tools/driver.sh mods/gleaming_dexnav/tests/drivers/area.lua
    DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_menus" tools/driver.sh mods/gleaming_dexnav/tests/drivers/area.lua
    DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_scaling" tools/driver.sh mods/gleaming_dexnav/tests/drivers/card.lua
    DRIVER_MODS="gleaming_ui gleaming_dexnav" tools/driver.sh mods/gleaming_dexnav/tests/drivers/call.lua
    DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_debug" tools/driver.sh mods/gleaming_dexnav/tests/drivers/chain.lua

The rows driver reads every map of Crystal at each time of day and checks the shares against the engine's own rolls (the preview for the grass and the water, all 256 values of every rod, every kind of tree), a swarm, the bag's rods, and WILD SCALING against the real `encounter.roll`.

The area driver opens the screen from START (Crystal's list, or the phone with Gleaming Menus), moves, changes the time and draws Route 29, Route 32, Union Cave, Ilex Forest and a house.

The card driver opens species' cards (seen, never seen, Headbutt, WILD SCALING). The call driver checks each reason a call is refused, in front of a tree and of water, and a called battle. The chain driver checks the marks, the end on another map, a called Pidgey's three DVs at 15 and egg move, and the count after a knock-out.

## Installing

From gen1recomp's mod manager, or download `gleaming_dexnav-<version>.zip` and `gleaming_ui-<version>.zip` from the repository's [latest Release](https://github.com/gpicart/gleaming-crystal-mods/releases/latest) and unzip them into gen1recomp's `mods/` folder. It needs your own Pokemon Gold, Silver or Crystal ROM, imported by gen1recomp, v0.4.7 or newer.

## License

GPLv3 with gen1recomp's Additional Terms; see the repository's [LICENSE.md](../../LICENSE.md) and [README](../../README.md).

## Plan

For developers, how it was designed: [docs/dev/dex-dexnav-box-plan.md](../../docs/dev/dex-dexnav-box-plan.md).
