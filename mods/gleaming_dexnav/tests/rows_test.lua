-- Gleaming DexNav PR 1 (docs/dev/dex-dexnav-box-plan.md): the rows of a
-- map by way of meeting, from wild tables typed below in the shape
-- gen1recomp's import writes Crystal's (data.gen2Encounters), then
-- main.lua run with a small stand-in for the loader's `mod`.
--
-- No ROM: the real tables are the driver's (tests/drivers/rows.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Rows = require("mods.gleaming_dexnav.src.Rows")
local Scaled = require("mods.gleaming_dexnav.src.Scaled")

local function near(a, b, label) T.check(math.abs((a or -1) - b) < 1e-6, label .. " (" .. tostring(a) .. ")") end
local function S(species, level) return { species = species, level = level } end
local function byWay(ways)
  local out = {}
  for _, w in ipairs(ways) do out[w.way] = w end
  return out
end
local function row(way, species)
  for _, r in ipairs(way and way.rows or {}) do if r.species == species then return r end end
  return nil
end

-- Route 29's grass, Crystal's: Pidgey and Sentret by day, Hoothoot and
-- Rattata by night.
local enc = {
  grass = {
    ROUTE_29 = { map = "ROUTE_29", rates = { MORN = 25, DAY = 25, NITE = 25 }, slots = {
      MORN = { S("PIDGEY", 2), S("SENTRET", 2), S("PIDGEY", 3), S("SENTRET", 3), S("RATTATA", 2), S("HOPPIP",
        3), S("HOPPIP", 3) },
      DAY = { S("PIDGEY", 2), S("SENTRET", 2), S("PIDGEY", 3), S("SENTRET", 3), S("RATTATA", 2), S("HOPPIP",
        3), S("HOPPIP", 3) },
      NITE = { S("HOOTHOOT", 2), S("RATTATA", 2), S("HOOTHOOT", 3), S("RATTATA", 3), S("RATTATA", 2),
        S("HOOTHOOT", 3), S("HOOTHOOT", 3) },
    } },
    UNION_CAVE_1F = { rates = { MORN = 10, DAY = 10, NITE = 10 }, slots = {
      MORN = { S("GEODUDE", 6), S("SANDSHREW", 4), S("ZUBAT", 5), S("GEODUDE", 4), S("RATTATA", 6), S("ONIX",
        6), S("ONIX", 8) },
      DAY = { S("GEODUDE", 6), S("SANDSHREW", 4), S("ZUBAT", 5), S("GEODUDE", 4), S("RATTATA", 6), S("ONIX",
        6), S("ONIX", 8) },
      NITE = { S("GEODUDE", 6), S("RATTATA", 4), S("ZUBAT", 5), S("GEODUDE", 4), S("RATTATA", 6), S("ONIX",
        6), S("ONIX", 8) },
    } },
  },
  water = {
    ROUTE_41 = { rate = 10, slots = { S("TENTACOOL", 20), S("TENTACRUEL", 20), S("MANTINE", 20) } },
  },
  fishGroups = {
    FISHGROUP_OCEAN = { chance = 128,
      old = { { chance = 179, species = "MAGIKARP", level = 10 }, { chance = 230, species = "MAGIKARP", level = 10 },
        { chance = 255, species = "TENTACOOL", level = 10 } },
      good = { { chance = 89, species = "MAGIKARP", level = 20 }, { chance = 178, species = "TENTACOOL", level = 20 },
        { chance = 230, species = "CHINCHOU", level = 20 }, { chance = 255, timeGroup = 1, species = "SHELLDER" } },
      super = { { chance = 102, species = "CHINCHOU", level = 40 }, { chance = 255, species = "LANTURN", level = 40 } },
    },
  },
  timeFishGroups = { [1] = { day = S("SHELLDER", 20), nite = S("CHINCHOU", 20) } },
  treeSets = {
    TREEMON_SET_ROUTE = {
      common = { { chance = 50, species = "HOOTHOOT", level = 10 }, { chance = 15, species = "SPEAROW", level = 10 },
        { chance = 15, species = "HOOTHOOT", level = 10 }, { chance = 10, species = "EKANS", level = 10 },
        { chance = 5, species = "AIPOM", level = 10 }, { chance = 5, species = "AIPOM", level = 10 } },
      rare = { { chance = 50, species = "HOOTHOOT", level = 10 }, { chance = 15, species = "SPEAROW", level = 10 },
        { chance = 15, species = "SPEAROW", level = 10 }, { chance = 10, species = "AIPOM", level = 10 },
        { chance = 5, species = "AIPOM", level = 10 }, { chance = 5, species = "HERACROSS", level = 10 } },
    },
    TREEMON_SET_ROCK = { common = { { chance = 90, species = "KRABBY", level = 15 }, { chance = 10,
      species = "SHUCKLE", level = 15 } } },
  },
  trees = { ROUTE_29 = "TREEMON_SET_ROUTE", ROUTE_41 = "TREEMON_SET_NONE" },
  rocks = { ROUTE_41 = "TREEMON_SET_ROCK" },
}
local maps = {
  ROUTE_29 = { id = "ROUTE_29", environment = "ROUTE", fishGroup = "FISHGROUP_SHORE" },
  ROUTE_41 = { id = "ROUTE_41", environment = "ROUTE", fishGroup = "FISHGROUP_OCEAN" },
  UNION_CAVE_1F = { id = "UNION_CAVE_1F", environment = "CAVE", fishGroup = "FISHGROUP_LAKE" },
}

-- ---------------------------------------------------------- the entries

do
  local e, chance = Rows.grassEntries(enc, "ROUTE_29", "DAY")
  T.eq(#e, 7, "grass: one entry per slot")
  near(chance, 25 / 256, "grass: the time's rate out of 256")
  near(e[1].share + e[3].share, 0.5, "Pidgey's two slots are 30 + 20")
  near(e[7].share, 0.01, "the last slot is 1%")
  T.eq(Rows.grassEntries(enc, "ROUTE_29", "DARK")[1].species, "HOOTHOOT", "DARK reads the night's list")
  T.eq(Rows.grassEntries(enc, "ROUTE_30", "DAY"), nil, "no grass, no entries")
end
do
  local e = Rows.waterEntries(enc, "ROUTE_41")
  near(e[1].share, 0.6, "water: 60")
  near(e[3].share, 0.1, "water: 10")
end
do
  local e, chance = Rows.fishEntries(enc, "FISHGROUP_OCEAN", "old", "DAY")
  near(chance, 0.5, "a rod's bite chance: the group's out of 256")
  near(e[1].share + e[2].share, 230 / 255, "the old rod's Magikarp rows")
  near(e[3].share, 25 / 255, "Tentacool, the rest")
  local day = Rows.fishEntries(enc, "FISHGROUP_OCEAN", "good", "DAY")
  local nite = Rows.fishEntries(enc, "FISHGROUP_OCEAN", "good", "NITE")
  T.eq(day[4].species, "SHELLDER", "a time group's row by day")
  T.eq(nite[4].species, "CHINCHOU", "and by night")
  T.eq(nite[4].level, 20, "with its own level")
end
do
  local e, chance = Rows.treeEntries(enc, "ROUTE_29")
  near(chance, 0.33, "a Headbutt on a tree, over all the trees: 33%")
  local total, hera = 0, 0
  for _, x in ipairs(e) do
    total = total + x.share
    if x.species == "HERACROSS" then hera = hera + x.share end
  end
  near(total, 1, "the trees' shares add up")
  near(hera, 0.08 / 0.33 * 0.05, "Heracross: 5% of the rare trees' battles")
  T.eq(Rows.treeEntries(enc, "ROUTE_41"), nil, "TREEMON_SET_NONE: no trees")
  local rocks, rockChance = Rows.rockEntries(enc, "ROUTE_41")
  near(rockChance, 0.4, "a rock: four in ten")
  near(rocks[2].share, 0.1, "Shuckle 10%")
end

-- ------------------------------------------------------- the engine's say

do
  local e = Rows.grassEntries(enc, "ROUTE_29", "DAY")
  local same = Rows.reweigh(e, { PIDGEY = 50, SENTRET = 40, RATTATA = 5, HOPPIP = 5 })
  T.check(same == e, "the engine's own distribution leaves the entries alone")
  local changed = Rows.reweigh(e, { PIDGEY = 50, SENTRET = 40, MAREEP = 10 })
  local rows = Rows.group(changed)
  local by = {}
  for _, r in ipairs(rows) do by[r.species] = r end
  T.check(by.RATTATA == nil and by.HOPPIP == nil, "a species another mod drops goes")
  near(by.MAREEP and by.MAREEP.share, 0.1, "one it adds comes with its share")
  T.eq(by.MAREEP and by.MAREEP.min, nil, "and no level")
  near(by.PIDGEY.share, 0.5, "the rest take the new shares")
  T.eq(by.PIDGEY.min .. "-" .. by.PIDGEY.max, "2-3", "and keep their levels")
end

-- ------------------------------------------------------------- the rows

do
  local dex = { seen = { PIDGEY = true, SENTRET = true }, caught = { PIDGEY = true } }
  local ways = Rows.forMap({ mapId = "ROUTE_29", map = maps.ROUTE_29, encounters = enc, daytime = "DAY", dex = dex })
  local w = byWay(ways)
  T.eq(#ways, 2, "Route 29: the grass and the trees (no water, so no rods)")
  T.eq(ways[1].way, "land", "the grass first")
  T.eq(w.land.cave, false, "a route's grass is grass")
  T.eq(w.land.daytime, "DAY", "at the time asked")
  T.eq(w.land.rows[1].species, "PIDGEY", "rows by share, the largest first")
  near(w.land.rows[1].share, 0.5, "Pidgey 50%")
  T.eq(w.land.rows[1].min .. "-" .. w.land.rows[1].max, "2-3", "Pidgey's levels")
  T.check(w.land.rows[1].caught and w.land.rows[1].seen, "Pidgey caught")
  T.check(row(w.land, "SENTRET").seen and not row(w.land, "SENTRET").caught, "Sentret seen")
  T.check(not row(w.land, "HOPPIP").seen, "Hoppip not seen")
  T.eq(w.headbutt.rows[1].species, "HOOTHOOT", "the trees: Hoothoot first")
  local night = byWay(Rows.forMap({ mapId = "ROUTE_29", map = maps.ROUTE_29, encounters = enc, daytime = "NITE" }))
  T.eq(night.land.rows[1].species, "HOOTHOOT", "by night: Hoothoot")
end
do
  local cave = byWay(Rows.forMap({ mapId = "UNION_CAVE_1F", map = maps.UNION_CAVE_1F, encounters = enc,
    daytime = "MORN" }))
  T.eq(cave.land.cave, true, "a cave's floor says so")
  T.eq(cave.land.land, "cave", "its land: cave")
  T.eq(Rows.landKind({ environment = "CAVE", tileset = "TILESET_FOREST" }), "grass", "Ilex Forest (CAVE) is grass")
  T.eq(Rows.landKind({ environment = "DUNGEON" }), "floor", "a tower's floor")
  T.eq(row(cave.land, "ONIX").min .. "-" .. row(cave.land, "ONIX").max, "6-8", "Onix 6 to 8")
end
do
  local input = { mapId = "ROUTE_41", map = maps.ROUTE_41, encounters = enc, daytime = "NITE" }
  local all = Rows.forMap(input)
  local order = {}
  for _, w in ipairs(all) do order[#order + 1] = w.way end
  T.eq(table.concat(order, " "), "surf old good super rocksmash", "Route 41: water, three rods, rocks, in order")
  T.eq(byWay(all).good.daytime, "NITE", "a rod's time")
  near(row(byWay(all).good, "CHINCHOU").share, (255 - 178) / 255, "the good rod's Chinchou by night: two rows")
  input.rods = { OLD_ROD = true }
  local some = byWay(Rows.forMap(input))
  T.check(some.old and not some.good and not some.super, "only the rods in the bag")
  input.rods, input.fishGroup = nil, "FISHGROUP_NONE"
  T.check(not byWay(Rows.forMap(input)).old, "a map with no fish group has no rods")
end
do
  local all, n = Rows.areaSpecies({ mapId = "ROUTE_29", map = maps.ROUTE_29, encounters = enc, rods = {} })
  T.eq(n, 9, "Route 29's area: 9 species over the day and every way")
  T.check(all.HOOTHOOT and all.HERACROSS and all.EKANS, "night's and the trees' included")
end
do
  -- A swarm's table in place of the map's (Roamers.Swarm.tables' view).
  local view = { grass = { ROUTE_29 = { rates = { DAY = 25 }, slots = { DAY = { S("DUNSPARCE", 2) } } } } }
  local w = byWay(Rows.forMap({ mapId = "ROUTE_29", map = maps.ROUTE_29, encounters = enc, tables = view,
    daytime = "DAY" }))
  T.eq(w.land.rows[1].species, "DUNSPARCE", "a swarm's table is read when handed in")
  T.check(w.headbutt ~= nil, "the trees still from the game's tables")
end

do
  -- Gleaming Wild's mixed table in place of the grass and the water.
  local list = { S("MAREEP", 15) }
  local w = byWay(Rows.forMap({ mapId = "ROUTE_29", map = maps.ROUTE_29, encounters = enc, daytime = "DAY",
    preview = function() return { PIDGEY = 1 } end,
    mixed = function(_, _, terrain)
      if terrain ~= "grass" then return nil end
      return { { species = "PIDGEY", level = 3, share = 2 / 3, slot = 1 },
        { species = "MAREEP", level = 15, share = 1 / 3, slot = 1, list = list } }, 0.1, {}
    end }))
  near(row(w.land, "MAREEP").share, 1 / 3, "the mixed table's Mareep, its share kept (no preview)")
  T.eq(row(w.land, "MAREEP").min, 15, "at its level")
  near(w.land.chance, 0.1, "the mixed table's chance")
  T.check(w.headbutt ~= nil, "the trees are Crystal's")
end

-- ---------------------------------------------------------- WILD SCALING

do
  -- A stand-in for gleaming_scaling's exported module, with its rules'
  -- shape: the table's highest to reference - 10, a rare entry evolves.
  local calls = {}
  local Fake = {
    highest = function(list)
      local top = 0
      for _, s in pairs(list or {}) do if type(s) == "table" then top = math.max(top, s.level or 0) end end
      return top
    end,
    isRareSlot = function(terrain, i) return terrain == "water" and i >= 3 or terrain == "grass" and i >= 4 end,
    isLastEntry = function(list, species) return list[#list] and list[#list].species == species or false end,
    raiseRoll = function(roll, top, common, env)
      calls[#calls + 1] = { top = top, common = common, mapId = env.mapId }
      roll.level = roll.level + (env.reference - 10 - top)
      if not common and roll.species == "HOPPIP" then roll.species = "SKIPLOOM" end
      return true
    end,
  }
  T.eq(Scaled.new(Fake, 0, {}), nil, "no team: nothing to scale")
  local scale = Scaled.new(Fake, 40, {})
  local w = byWay(Rows.forMap({ mapId = "ROUTE_29", map = maps.ROUTE_29, encounters = enc, daytime = "DAY",
    scale = scale }))
  T.eq(row(w.land, "PIDGEY").min .. "-" .. row(w.land, "PIDGEY").max, "29-30", "Pidgey raised by the table's highest")
  T.check(row(w.land, "SKIPLOOM") and not row(w.land, "HOPPIP"), "a rare slot's evolution shows as its own row")
  T.eq(row(w.land, "SKIPLOOM").bases[1], "HOPPIP", "with the table's species as its base")
  T.eq(calls[1].top, 3, "the grass's highest")
  T.eq(calls[1].mapId, "ROUTE_29", "the map seeds the evolution")
  calls = {}
  Rows.forMap({ mapId = "ROUTE_29", map = maps.ROUTE_29, encounters = enc, daytime = "DAY", scale = scale })
  local last = calls[#calls]
  T.eq(last.top, 10, "the trees: both lists' highest")
end

-- --------------------------------------------------------------- main.lua

do
  local handlers = {}
  local worldCalls = {}
  local mod = {
    path = "mods/gleaming_dexnav",
    exports = {},
    events = { on = function(_, name, fn) handlers[name] = fn end },
    hooks = { wrap = function() end },
    log = { warn = function() end },
    options = { define = function() end, get = function() return nil end },
    find = function() return nil end,
    world = {
      effectiveEncounters = function(_, mapId, terrain, opts)
        worldCalls[#worldCalls + 1] = mapId .. " " .. terrain .. " " .. tostring(opts and opts.daytime)
        return nil, "no preview"
      end,
    },
  }
  local main = dofile("mods/gleaming_dexnav/main.lua")
  main(mod)
  local save = { inventory = { GOOD_ROD = 1 }, pokedex = { seen = {}, caught = { TENTACOOL = true } } }
  local game = { data = { gen2Encounters = enc, gen2Maps = maps }, save = save,
    world = { tod = "NITE", map = { id = "ROUTE_41" } } }
  handlers["game.ready"]({ game = game })
  local ways = mod.exports.rows()
  local w = byWay(ways)
  T.check(w.surf and w.good and not w.old and not w.super, "where the player stands, with the bag's rods")
  T.eq(w.good.daytime, "NITE", "at the overworld's time of day")
  T.check(row(w.surf, "TENTACOOL").caught, "caught from the save's Pokedex")
  T.eq(worldCalls[1], "ROUTE_41 water NITE", "the engine's preview asked for the water")
  local _, n, caught = mod.exports.area("ROUTE_41")
  T.eq(n, 9, "Route 41's area: every rod and both times count")
  T.eq(caught, 1, "one of them caught")
  T.eq(#mod.exports.rows("NOWHERE"), 0, "a map with nothing")
end

T.finish("gleaming_dexnav rows")
