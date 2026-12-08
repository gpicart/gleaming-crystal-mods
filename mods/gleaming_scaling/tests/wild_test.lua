-- Gleaming Scaling PR 3 (docs/dev/ai-scaling-difficulty-plan.md): WILD
-- SCALING.  The rules on their own, then the mod loaded by gen1recomp's own
-- loader (tests/modkit) with its hooks called through the engine's real
-- hook chain and its two engine patches called as the engine calls them.
--
-- No ROM: the few Crystal records the mod reads are typed below, in the
-- shape gen1recomp's import writes them.  The real game is the driver's
-- (tests/drivers/scaling.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Runtime = require("src.mods.Runtime")
local Mon = require("src.battle.gen2.Mon")
local Encounter = require("src.battle.gen2.Encounter")
local World = require("src.world.gen2.World")
local Scaling = require("mods.gleaming_scaling.src.Scaling")

local MOD = "mods/gleaming_scaling"

-- ---------------------------------------------------------- the rules

T.eq(Scaling.wildLevel(3, 3, 50), 40, "a table's highest goes to reference - 10")
T.eq(Scaling.wildLevel(2, 3, 50), 39, "every slot by the same amount")
T.eq(Scaling.wildLevel(30, 30, 35), 30, "never down (30 is above 35 - 10)")
T.eq(Scaling.wildLevel(5, 5, 100), 90, "reference 100: 90")
T.eq(Scaling.wildLevel(3, 3, 0), 3, "no party: Crystal's level")
T.eq(Scaling.highest({ { level = 2 }, { level = 4, day = { level = 7 } } }), 7,
  "a table's highest reads the rods' day/night rows too")
T.check(Scaling.isRareSlot("grass", 4) and Scaling.isRareSlot("grass", 7) and not Scaling.isRareSlot("grass", 3),
  "grass: slots 4 to 7 are rare")
T.check(Scaling.isRareSlot("water", 3) and not Scaling.isRareSlot("water", 2), "water: the third slot is rare")
do
  local list = { { species = "MAGIKARP" }, { species = "GOLDEEN" }, { species = "MAGIKARP" },
    { species = "X", day = { species = "GOLDEEN" }, nite = { species = "STARYU" } } }
  T.check(Scaling.isLastEntry(list, "STARYU", true), "the night's last entry of a rod's list is rare")
  T.check(not Scaling.isLastEntry(list, "GOLDEEN", false), "not when an earlier entry is the same species")
end
T.check(Scaling.isScripted("GYARADOS", 30) and Scaling.isScripted("HO_OH", 60) and Scaling.isScripted("VOLTORB", 23),
  "the red Gyarados, Ho-Oh and the Hideout's Voltorb are scripted rows")
T.check(not Scaling.isScripted("RATTATA", 5), "the catching tutorial's Rattata is not")
T.check(not Scaling.isScripted("GYARADOS", 20), "another level of a scripted species is not")
T.eq(Scaling.contestTop({ { chance = 20, min = 7, max = 18 }, { chance = 10, min = 9, max = 13 },
  { chance = 0xff, min = 30, max = 40 } }), 18, "the contest's top: its ranges' highest, the unused last row left out")

-- ---------------------------------------------------------- the records

local function L(level, into) return { method = "EVOLVE_LEVEL", level = level, into = into } end
local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.TACKLE = { id = "TACKLE", index = 33, name = "TACKLE", type = "NORMAL", power = 35,
    accuracy = 95, accuracyRaw = 242, pp = 35, effect = "EFFECT_NORMAL_HIT", effectChance = 0, effectChanceRaw = 0 }
  local index = 0
  local function species(id, evolutions)
    index = index + 1
    data.pokemon[id] = { id = id, name = id, index = index, types = { "WATER", "WATER" },
      growthRate = "MEDIUM_FAST",
      baseStats = { hp = 40, attack = 40, defense = 40, speed = 40, specialAttack = 40, specialDefense = 40 },
      levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = evolutions or {} }
  end
  species("PIDGEY", { L(18, "PIDGEOTTO") }); species("PIDGEOTTO", { L(36, "PIDGEOT") }); species("PIDGEOT")
  species("CHINCHOU", { L(27, "LANTURN") }); species("LANTURN")
  species("KRABBY", { L(28, "KINGLER") }); species("KINGLER")
  species("SHUCKLE"); species("GYARADOS"); species("RATTATA"); species("CATERPIE", { L(7, "METAPOD") })
  species("METAPOD", { L(10, "BUTTERFREE") }); species("BUTTERFREE")
  species("MAGIKARP", { L(20, "GYARADOS") })
  data.gen2Encounters = { bugContest = { { species = "CATERPIE", min = 7, max = 18, chance = 20 } } }
  return data
end

local data = crystalData()
local encounters = {
  grass = { ROUTE_29 = { slots = { DAY = {
    { species = "PIDGEY", level = 2 }, { species = "PIDGEY", level = 2 }, { species = "PIDGEY", level = 3 },
    { species = "PIDGEY", level = 3 }, { species = "PIDGEY", level = 2 }, { species = "PIDGEY", level = 3 },
    { species = "PIDGEY", level = 3 } } } } },
  water = { ROUTE_41 = { slots = { { species = "CHINCHOU", level = 20 }, { species = "CHINCHOU", level = 20 },
    { species = "CHINCHOU", level = 22 } } } },
  treeSets = { TREEMON_SET_ROUTE = {
    common = { { species = "CATERPIE", level = 10, chance = 50 }, { species = "METAPOD", level = 10, chance = 50 },
      { species = "PIDGEY", level = 10, chance = 0 } },
    rare = { { species = "CATERPIE", level = 10, chance = 100 } } },
    TREEMON_SET_ROCK = { common = { { species = "KRABBY", level = 15, chance = 90 },
      { species = "SHUCKLE", level = 15, chance = 10 } } } },
  trees = { ROUTE_29 = "TREEMON_SET_ROUTE" },
  rocks = { ROUTE_40 = "TREEMON_SET_ROCK" },
}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_scaling
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_scaling
T.eq(exports.wild(), false, "WILD SCALING is OFF by default")

local function setOption(key, value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_scaling = run.loader.modOptions.gleaming_scaling or {}
  run.loader.modOptions.gleaming_scaling[key] = value
end

local save = { party = {}, boxes = {} }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })
save.party = { Mon.new(data, "PIDGEOTTO", 50), Mon.new(data, "PIDGEOTTO", 50), Mon.new(data, "PIDGEOTTO", 50) }

-- A step's roll, as World:rollEncounter makes it: slot `slot` of the table.
local function grass(slot, kind)
  local ctx = { mapId = "ROUTE_29", terrain = "grass", kind = kind or "wild", daytime = "DAY",
    tables = encounters, data = data }
  return Runtime.call("encounter.roll", function(tables, c)
    local row = tables.grass[c.mapId].slots.DAY[slot]
    return { species = row.species, level = row.level, slot = slot }
  end, encounters, ctx)
end
local function water(slot)
  local ctx = { mapId = "ROUTE_41", terrain = "water", kind = "wild", daytime = "DAY",
    tables = encounters, data = data }
  return Runtime.call("encounter.roll", function(tables, c)
    local row = tables.water[c.mapId].slots[slot]
    return { species = row.species, level = row.level, slot = slot }
  end, encounters, ctx)
end

do
  local enc = grass(3)
  T.eq(enc.level, 3, "OFF: Crystal's level")
  T.eq(enc.species, "PIDGEY", "and species")
end

setOption("wildScaling", true)
T.eq(exports.wild(), true, "WILD SCALING ON")
do
  local enc = grass(3)
  T.eq(enc.level, 40, "ON: the table's highest (3) to reference - 10 (50 -> 40)")
  T.eq(enc.species, "PIDGEOTTO", "a common slot evolves 10 levels late: Pidgeotto (18 + 10), not Pidgeot")
  local low = grass(1)
  T.eq(low.level, 39, "a level-2 slot by the same amount")
  local rare = grass(7)
  T.eq(rare.species, "PIDGEOT", "a rare slot evolves at its level: Pidgeot at 40")
  T.eq(grass(3, "sweet_scent").level, 40, "Sweet Scent's roll too")
  T.eq(grass(3, "script").level, 40, "and a script's randomwildmon")
end
do
  local common, rare = water(1), water(3)
  T.eq(common.level .. "," .. rare.level, "38,40", "water: the table's highest (22) to 40")
  T.eq(common.species, "LANTURN", "a common Chinchou at 38: Lanturn (27 + 10)")
  T.eq(rare.species, "LANTURN", "the rare slot too")
end
do
  save.party = { Mon.new(data, "PIDGEOTTO", 40), Mon.new(data, "PIDGEOTTO", 40), Mon.new(data, "PIDGEOTTO", 40) }
  local c = water(1)
  T.eq(c.level .. " " .. c.species, "28 CHINCHOU", "a common Chinchou at 28 stays one (Lanturn from 37)")
  local r = water(3)
  T.eq(r.level .. " " .. r.species, "30 LANTURN", "a rare one at 30 is a Lanturn")
  save.party = { Mon.new(data, "PIDGEOTTO", 50), Mon.new(data, "PIDGEOTTO", 50), Mon.new(data, "PIDGEOTTO", 50) }
end

-- The contest: from the top of its ranges, never evolved.
do
  local enc = Runtime.call("encounter.roll", function() return { species = "CATERPIE", level = 12 } end,
    nil, { mapId = "NATIONAL_PARK_BUG_CONTEST", terrain = "grass", kind = "contest", data = data })
  T.eq(enc.level, 34, "the contest's Caterpie 12 goes up with the top of its range (18 -> 40)")
  T.eq(enc.species, "CATERPIE", "and stays a Caterpie")
end

-- The rods: the rod's list.
do
  local list = { { species = "MAGIKARP", level = 10, chance = 179 }, { species = "MAGIKARP", level = 10, chance = 255,
    day = { species = "MAGIKARP", level = 10 }, nite = { species = "CHINCHOU", level = 10 } } }
  local group = { old = list, good = list, super = list }
  local enc = Runtime.call("encounter.fishing", function() return { species = "MAGIKARP", level = 10 } end,
    "OLD_ROD", "ROUTE_41", group, { tod = "DAY", daytime = "DAY" })
  T.eq(enc.level, 40, "a rod's bite: its list's highest (10) to 40")
  T.eq(enc.species, "GYARADOS", "a common Magikarp at 40 is a Gyarados (20 + 10)")
end

-- The scripted wild battles: the level handed down for the command only.
do
  local cmd = { op = "loadwildmon", species = data.pokemon.GYARADOS.index, level = 30, args = {} }
  local seen
  Runtime.call("script.command", function(_, _, _, row) seen = row.level end, {}, "loadwildmon", {}, cmd)
  T.eq(seen, 40, "the red Gyarados 30 is fought at 40")
  T.eq(cmd.level, 30, "and the script keeps Crystal's level")
  local tutorial = { op = "loadwildmon", species = data.pokemon.RATTATA.index, level = 5, args = {} }
  Runtime.call("script.command", function(_, _, _, row) seen = row.level end, {}, "loadwildmon", {}, tutorial)
  T.eq(seen, 5, "the catching tutorial's Rattata is not raised")
end

-- Headbutt: the tree's lists (Encounter.treeSlot, as World:tryHeadbutt calls it).
do
  local function rolls(values)
    local i = 0
    return function() i = i + 1 return values[i] or 0 end
  end
  -- A bad score reads the common list; the first roll under the gate, the
  -- second picks the slot.
  local roll = Encounter.treeSlot(encounters, "ROUTE_29", 0, 0, rolls({ 0, 60 }), { otId = 0 })
  T.check(roll ~= nil, "a tree's roll")
  if roll then
    T.eq(roll.level, 40, "a tree's Pokemon: its lists' highest (10) to 40")
    T.eq(roll.species, "BUTTERFREE", "a common Metapod at 40 is a Butterfree (10 + 10)")
  end
  setOption("wildScaling", false)
  local off = Encounter.treeSlot(encounters, "ROUTE_29", 0, 0, rolls({ 0, 60 }), { otId = 0 })
  T.eq(off and off.level, 10, "OFF: the tree's level")
  setOption("wildScaling", true)
end

-- Rock Smash: the rock's list (World:rockMonEncounter).
do
  local world = setmetatable({ game = { data = data, save = save }, map = { id = "ROUTE_40" },
    encounters = encounters }, { __index = World })
  local values = { 0, 0 }
  local i = 0
  world.rockmonRandom = function() i = i + 1 return values[i] or 0 end
  local index = world:rockMonEncounter()
  T.eq(world.tempWildMon and world.tempWildMon.level, 40, "a rock's Krabby 15 goes to 40")
  T.eq(index, data.pokemon.KINGLER.index, "a common Krabby at 40 is a Kingler (28 + 10), by its index")
  T.eq(world.tempWildMon and world.tempWildMon.species, data.pokemon.KINGLER.index, "and the battle reads it")
end

run.release()
T.finish("gleaming_scaling wild")
