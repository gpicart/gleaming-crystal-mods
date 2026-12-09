-- Gleaming Clock PR 3 (docs/dev/events-plan.md): the slow dusk.  The
-- windows and steps on their own, then the three wrappers on stand-in
-- engine tables (World, Palettes).  The real game, flat and with Gmarc's
-- Gen 2 Voxel Mod, is the driver's (tests/drivers/dusk.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Dusk = require("mods.gleaming_clock.src.Dusk")
local Patch = require("mods.gleaming_clock.src.Patch")

local function daytime(h)
  h = h % 24
  if h < 4 or h >= 18 then return "NITE" elseif h < 10 then return "MORN" end
  return "DAY"
end

T.eq(Dusk.at(17, 20, daytime), nil, "17:20: no blend (outside the half hour)")
T.eq(Dusk.at(17, 31, daytime), nil, "17:31: the first step looks the same, no blend")
local b = Dusk.at(17, 45, daytime)
T.check(b and b.from == "DAY" and b.to == "NITE" and b.step == 4 and b.t == 0.5, "17:45: day to night, half way")
b = Dusk.at(17, 59, daytime)
T.check(b and b.step == 7, "17:59: step 7 of 8")
T.eq(Dusk.at(18, 0, daytime), nil, "18:00: the night's own colours")
b = Dusk.at(3, 50, daytime)
T.check(b and b.from == "NITE" and b.to == "MORN", "3:50: night to morning")
b = Dusk.at(9, 40, daytime)
T.check(b and b.from == "MORN" and b.to == "DAY", "9:40: morning to day")
T.eq(Dusk.at(12, 0, daytime), nil, "noon: nothing")

T.check(Dusk.follows({}) and Dusk.follows({ palette = "PALETTE_AUTO" }), "a map that follows the clock")
T.check(not Dusk.follows({ palette = "PALETTE_DAY" }), "a pinned interior does not")
T.check(not Dusk.follows(nil), "no map, no blend")

local mixed = Dusk.lerpSet({ { { 0, 0, 0 }, { 200, 100, 50 } } }, { { { 100, 50, 10 }, { 0, 100, 250 } } }, 0.5)
T.check(mixed[1][1][1] == 50 and mixed[1][1][2] == 25 and mixed[1][1][3] == 5 and mixed[1][2][1] == 100
  and mixed[1][2][3] == 150, "colours mixed by t")

-- The wrappers on stand-ins.
local SETS = { DAY = { { { 200, 200, 200 } } }, NITE = { { { 0, 0, 100 } } } }
local Palettes = {
  clockDaytime = daytime,
  bgSet = function(_, _, d) return SETS[d] end,
}
local applied = 0
local World = {
  applyPalettes = function() applied = applied + 1 return false end,
  mapCacheKey = function(_, id) return id .. "|DAY" end,
}
T.check(Dusk.install(Patch, { World = World, Palettes = Palettes }), "installed")
T.check(not Dusk.install(Patch, { World = World, Palettes = Palettes }), "once")
local h, m = 17, 20
local route = { palette = "PALETTE_AUTO" }
local world = { map = { def = route }, maps = { R29 = route, HOUSE = { palette = "PALETTE_DAY" } },
  hour = function() return h end, minute = function() return m end }
T.eq(World.applyPalettes(world), false, "17:20: nothing changes")
T.eq(Palettes.bgSet(nil, route, "DAY")[1][1][1], 200, "the day's own colours")
m = 45
T.eq(World.applyPalettes(world), true, "17:45: a step: the map is baked again")
T.eq(World.applyPalettes(world), false, "the same step: nothing")
T.eq(Palettes.bgSet(nil, route, "DAY")[1][1][1], 100, "the colours half way to the night's")
T.eq(Palettes.bgSet(nil, { palette = "PALETTE_DAY" }, "DAY")[1][1][1], 200, "an interior keeps the day's")
T.eq(World.mapCacheKey(world, "R29"), "R29|DAY|dusk:DAY>NITE:4", "each step its own bake")
T.eq(World.mapCacheKey(world, "HOUSE"), "HOUSE|DAY", "an interior's bake is the period's")
world.clockHour = 17
T.eq(World.applyPalettes(world), true, "a driver's pinned hour: the blend goes")
T.eq(Palettes.bgSet(nil, route, "DAY")[1][1][1], 200, "and the colours are the period's")
world.clockHour = nil
h, m = 18, 0
World.applyPalettes(world)
T.eq(World.mapCacheKey(world, "R29"), "R29|DAY", "at the hour, the period's own bake")
T.eq(applied, 5, "the game's own applyPalettes runs every time")

T.finish("gleaming_clock dusk")
