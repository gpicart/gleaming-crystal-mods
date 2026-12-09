-- Gleaming Clock PR 3 in the real game: the slow dusk on Route 29, Crystal
-- from the player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_clock \
--     tools/driver.sh mods/gleaming_clock/tests/drivers/dusk.lua [<Gmarc's Voxel Mod folder>]
--
-- With Gmarc's Gen 2 Voxel Mod given as an extra folder (unpacked from his
-- own Release, never committed), the same run in 3D.
--
-- Checks: at 17:20 no blend; at 17:45 and 17:56 the map is on a step of the
-- blend from day to night and its colours sit between the two; at 18:01 the
-- night's own colours; the player's room (pinned to the day's colours)
-- never blends.  Screenshots in SHOT_DIR (dusk-*.png).
local U = require("tests.drivers.util")
local Clock = require("src.core.gen2.Clock")
local Palettes = require("src.world.gen2.Palettes")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[dusk] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[dusk] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local loader = game.mods
  local voxel = loader.mods and loader.mods.gmarcs_gen2_voxel_mod
  local tag = "2d"
  if voxel and voxel.state == "loaded" then
    require("src.render.Pipelines").setLevel("voxel", 1)
    tag = "3d"
  end
  if not (game.save and game.world) then U.newGame(game) end
  U.wait(30)
  local world, save = game.world, game.save
  if not ok(world and world.map and save, "the Crystal world booted (%s)", tag) then return finish() end

  local function at(h, m)
    Clock.setTime(save, h, m)
    world.paletteClock = 1e9
    U.wait(20)
    world.paletteClock = 1e9
    U.wait(40)
    U.shot(game, ("%s/dusk-%s-%02d%02d.png"):format(out, tag, h, m))
    local set = Palettes.bgSet(world.palettes, world.map.def, world.daytime)
    return set and set[1] and set[1][1]
  end

  world:warpToMapId("ROUTE_29", 50, 8, "down")
  U.wait(120)
  local day = at(17, 20)
  ok(world.gleamingDuskStep == nil and world.daytime == "DAY", "17:20: the day's colours, no blend")
  local mid = at(17, 45)
  ok(world.gleamingDuskStep == "DAY>NITE:4", "17:45: step 4 of 8 from day to night (%s)",
    tostring(world.gleamingDuskStep))
  local late = at(17, 56)
  ok(world.gleamingDuskStep == "DAY>NITE:6", "17:56: step 6 (%s)", tostring(world.gleamingDuskStep))
  local night = at(18, 1)
  ok(world.gleamingDuskStep == nil and world.daytime == "NITE", "18:01: the night's own colours")
  local function between(c, a, b)
    for i = 1, 3 do
      local lo, hi = math.min(a[i], b[i]), math.max(a[i], b[i])
      if c[i] < lo or c[i] > hi then return false end
    end
    return true
  end
  ok(day and mid and late and night and between(mid, day, night) and between(late, mid, night)
    and (mid[1] ~= day[1] or mid[2] ~= day[2] or mid[3] ~= day[3]),
    "the colours move step by step from the day's to the night's")

  world:warpToMapId("PLAYERS_HOUSE_2F", 3, 3, "down")
  U.wait(120)
  at(17, 45)
  ok(world.gleamingDuskStep == nil, "the player's room (pinned colours) does not blend")
  finish()
end
