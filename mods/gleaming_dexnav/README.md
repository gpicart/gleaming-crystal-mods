# Gleaming DexNav

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Gleaming Crystal's DexNav for the original Pokemon Crystal: what lives where you stand, by way of meeting it. Needs Gleaming UI.

The plan is [docs/dev/dex-dexnav-box-plan.md](../../docs/dev/dex-dexnav-box-plan.md) (gleaming_dexnav, 5 pull requests). In progress: the data is in (pull request 1); the screen, the START row, the species card, the call and the chain come next. Nothing shows in the game yet.

## What it knows

For any map, at a time of day, the ways of meeting Pokemon there, in this order:

- **The grass** (or **a cave's floor**, by the map's kind) at that time of day: Crystal keeps three lists, morning, day and night.
- **The water**, surfing.
- **Each rod** (Old, Good, Super), on maps with water. A rod's last rows change between day and night, as in Crystal. The rods listed are the ones in the bag.
- **Headbutt**, on maps with trees. One tree in ten uses Crystal's rare list; the shares mix the two lists by how many battles each gives over all the trees.
- **Rock Smash**, on maps with rocks.

Each way has one row per species: its share of that way's Pokemon (Crystal's own: the grass slots' 30/30/20/10/5/4/1, the water's 60/30/10, the rods' chances out of 256, the trees' and rocks' percents), its lowest and highest level, and whether the Pokedex has it seen or caught. Each way also has its chance: of a battle a step, of a bite, of a battle on a tree or a rock.

- An active swarm shows: Route 35's Yanma, Dark Cave's Dunsparce, Route 32's Qwilfish and Route 44's Remoraid on the rods.
- The grass and the water are checked against the engine's own preview, so another mod that changes those tables (`encounter.table`) shows too.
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

## Tests

    scripts/test.sh mods/gleaming_dexnav/tests/rows_test.lua
    DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_scaling" \
      CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_dexnav/tests/drivers/rows.lua

The driver reads every map of Crystal at each time of day and checks the shares against the engine's own rolls (the preview for the grass and the water, all 256 values of every rod, every kind of tree), a swarm, the bag's rods, and WILD SCALING against the real `encounter.roll`.
