-- Gleaming Wild PR 1 (docs/dev/wild-plan.md): Gold's and Silver's tables
-- mixed with Crystal's.  The written tables, the pick and the view on typed
-- tables, then the mod loaded by gen1recomp's loader with the real
-- `encounter.roll` chain rolling the engine's own Encounter.grassSlot.
--
-- No ROM: Crystal's rows are typed below in the shape gen1recomp's import
-- writes them.  The real game is the driver's (tests/drivers/mix.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Runtime = require("src.mods.Runtime")
local Encounter = require("src.battle.gen2.Encounter")
local Mix = require("mods.gleaming_wild.src.Mix")
local Tables = require("mods.gleaming_wild.src.Tables")

local MOD = "mods/gleaming_wild"

-- ---------------------------------------------------------- the written tables

local built = Mix.build(Tables)
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
T.eq(count(built.GOLD.grass), 91, "Gold: 91 grass maps")
T.eq(count(built.SILVER.grass), 91, "Silver: 91 grass maps")
T.eq(count(built.GOLD.water), 62, "Gold: 62 water maps")
for _, version in ipairs({ "GOLD", "SILVER" }) do
  for map, entry in pairs(built[version].grass) do
    for _, time in ipairs(Mix.TIMES) do
      if #entry.slots[time] ~= 7 then T.check(false, version .. " " .. map .. " " .. time .. ": seven slots") end
    end
  end
  for map, entry in pairs(built[version].water) do
    if #entry.slots ~= 3 then T.check(false, version .. " " .. map .. ": three water slots") end
  end
end

local function has(version, map, species, terrain)
  local entry = built[version][terrain or "grass"][map]
  if not entry then return false end
  local lists = entry.rates and entry.slots or { entry.slots }
  if entry.rates then lists = { entry.slots.MORN, entry.slots.DAY, entry.slots.NITE } end
  for _, list in ipairs(lists) do
    for _, slot in ipairs(list) do if slot.species == species then return true end end
  end
  return false
end
-- The families Crystal has nowhere (docs/dev/wild-plan.md, "What was checked").
T.check(has("GOLD", "ROUTE_32", "MAREEP") and has("GOLD", "ROUTE_42", "MAREEP")
  and has("GOLD", "ROUTE_43", "MAREEP") and has("SILVER", "ROUTE_43", "MAREEP"), "Mareep: Gold 32/42/43, Silver 43")
T.check(has("GOLD", "ROUTE_43", "FLAAFFY") and has("SILVER", "ROUTE_43", "FLAAFFY"), "Flaaffy on Route 43")
T.check(has("GOLD", "ROUTE_42", "MANKEY") and has("GOLD", "ROUTE_9", "PRIMEAPE"), "Mankey and Primeape (Gold)")
T.check(has("SILVER", "ROUTE_36", "VULPIX") and has("SILVER", "ROUTE_7", "VULPIX"), "Vulpix (Silver)")
T.check(has("GOLD", "ROUTE_43", "GIRAFARIG") and has("SILVER", "ROUTE_43", "GIRAFARIG"), "Girafarig on Route 43")
T.check(not has("GOLD", "ROUTE_36", "VULPIX") and has("GOLD", "ROUTE_36", "GROWLITHE"),
  "Gold's Route 36 has Growlithe, not Vulpix")
T.eq(built.GOLD.grass.ROUTE_29.rates.DAY, 25, "10 percent is the ROM's 25 out of 256")
T.eq(built.GOLD.grass.ROUTE_29.slots.MORN[1].level, 2, "Route 29's first morning slot is level 2")

-- A species the game's data lacks leaves its slot empty.
do
  local b = Mix.build({ GOLD = { grass = { X = { rates = { 1, 2, 3 }, MORN = "3 PIDGEY 4 MISSINGNO" } } } },
    { PIDGEY = {} })
  local slots = b.GOLD.grass.X.slots.MORN
  T.check(slots[1].species == "PIDGEY" and slots[2].species == nil and #slots == 2, "an unknown species, an empty slot")
end

-- ---------------------------------------------------------- the pick and the view

do
  local seen, n = {}, 3000
  math.randomseed(7)
  for _ = 1, n do
    local v = Mix.pick(math.random)
    seen[v] = (seen[v] or 0) + 1
  end
  for _, v in ipairs(Mix.VERSIONS) do
    T.check((seen[v] or 0) > n / 3 - 150 and (seen[v] or 0) < n / 3 + 150,
      ("%s picked %d of %d"):format(v, seen[v] or 0, n))
  end
  T.eq(Mix.pick(function() return 9 end), "CRYSTAL", "a bad answer reads Crystal")
end

local function grassRow(map, species, level)
  local slots = {}
  for _, tod in ipairs(Mix.TIMES) do
    local list = {}
    for i = 1, 7 do list[i] = { species = species, level = level } end
    slots[tod] = list
  end
  return { map = map, rates = { MORN = 25, DAY = 25, NITE = 25 }, slots = slots }
end

local crystal = {
  grass = { ROUTE_43 = grassRow("ROUTE_43", "SENTRET", 15), ROUTE_29 = grassRow("ROUTE_29", "PIDGEY", 2),
    GLEAMING_ONLY = grassRow("GLEAMING_ONLY", "PIDGEY", 2) },
  water = { ROUTE_43 = { map = "ROUTE_43", rate = 10, slots = { { species = "POLIWAG", level = 20 },
    { species = "POLIWAG", level = 20 }, { species = "POLIWAG", level = 20 } } } },
  fishGroups = { SHORE = {} },
}

do
  local v = Mix.view(crystal, crystal, built, "GOLD", "ROUTE_43", "grass")
  T.check(v ~= crystal and v.grass.ROUTE_43 == built.GOLD.grass.ROUTE_43, "Gold picked: Gold's Route 43 row")
  T.check(v.grass.ROUTE_29 == crystal.grass.ROUTE_29 and v.water == crystal.water
    and v.fishGroups == crystal.fishGroups, "the rest is Crystal's own")
  T.check(crystal.grass.ROUTE_43.slots.DAY[1].species == "SENTRET", "Crystal's data is never written")
  T.eq(Mix.view(crystal, crystal, built, "CRYSTAL", "ROUTE_43", "grass"), crystal, "Crystal picked: unchanged")
  T.eq(Mix.view(crystal, crystal, built, "GOLD", "GLEAMING_ONLY", "grass"), crystal, "no Gold row: Crystal's")
  v = Mix.view(crystal, crystal, built, "SILVER", "ROUTE_43", "water")
  T.check(v.water.ROUTE_43 == built.SILVER.water.ROUTE_43 and v.grass == crystal.grass,
    "the water swaps only the water")
  -- A swarm (Crystal's Swarm.tables) put another row in: it stays.
  local swarm = { grass = { ROUTE_43 = grassRow("ROUTE_43", "YANMA", 10) }, water = crystal.water }
  T.eq(Mix.view(swarm, crystal, built, "GOLD", "ROUTE_43", "grass"), swarm, "a swarm keeps its table")
end

T.check(Mix.mixes({ kind = "wild", terrain = "grass", mapId = "ROUTE_43" }), "a step in the grass mixes")
T.check(Mix.mixes({ kind = "sweet_scent", terrain = "water", mapId = "ROUTE_43" }), "Sweet Scent on water too")
T.check(not Mix.mixes({ kind = "contest", terrain = "grass", mapId = "NATIONAL_PARK_BUG_CONTEST" }),
  "the Bug-Catching Contest keeps its list")
T.check(not Mix.mixes(nil), "no ctx, no mix")

-- Every species Gold or Silver adds over these few Crystal rows.
T.check(Mix.species(built, "GOLD").MAREEP and Mix.species(built, "SILVER").GIRAFARIG, "the species sets")

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_wild
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_wild
local pokemon = setmetatable({}, { __index = function() return {} end })
local data = { gen2Encounters = crystal, pokemon = pokemon }
loader.events:emit("game.ready", { game = { save = { party = {} }, data = data } })

local function vanilla(t, ctx) return Encounter.grassSlot(t, ctx.mapId, ctx.daytime, nil) end
local function roll(r, mapId, kind, terrain, tables)
  local ctx = { kind = kind or "wild", terrain = terrain or "grass", mapId = mapId or "ROUTE_43", daytime = "DAY",
    rng = function() return r end, data = data }
  local enc = Runtime.call("encounter.roll", terrain == "water"
    and function(t, c) return Encounter.waterSlot(t, c.mapId, nil) end or vanilla, tables or crystal, ctx)
  return enc, ctx
end

T.check(exports.on(), "MIXED by default")
local enc = roll(1)
T.eq(enc and enc.species, "SENTRET", "Crystal picked: Crystal's Sentret")
T.eq(exports.last(), "CRYSTAL", "the last pick")
local ctx
enc, ctx = roll(2)
local goldDay = {}
for _, slot in ipairs(built.GOLD.grass.ROUTE_43.slots.DAY) do goldDay[slot.species] = true end
T.check(enc and goldDay[enc.species],
  "Gold picked: a species of Gold's Route 43 day (" .. tostring(enc and enc.species) .. ")")
T.eq(ctx.version, "GOLD", "ctx.version says which")
T.eq(ctx.tables.grass.ROUTE_43, exports.tables().GOLD.grass.ROUTE_43, "ctx.tables is the picked version's")
enc = roll(3, "ROUTE_43", "wild", "water")
T.check(enc and enc.species ~= "POLIWAG",
  "Silver picked on the water: Silver's water (" .. tostring(enc and enc.species) .. ")")
T.eq(roll(2, "ROUTE_43", "contest").species, "SENTRET", "the contest is never mixed")

-- A link at priority 0 (Gleaming Scaling's) reads the picked table.
do
  local seen
  local unhook = loader.hooks:wrap("encounter.roll", function(nextFn, t, c)
    seen = c.tables and c.tables.grass.ROUTE_43
    return nextFn(t, c)
  end, 0)
  roll(2)
  T.eq(seen, exports.tables().GOLD.grass.ROUTE_43, "a link at priority 0 sees Gold's row")
  unhook()
end

-- Mareep turns up on Route 43 in a few hundred encounters, Gold's or Silver's.
do
  local met, versions = {}, {}
  math.randomseed(11)
  for _ = 1, 600 do
    local c = { kind = "wild", terrain = "grass", mapId = "ROUTE_43", daytime = "MORN", rng = math.random, data = data }
    local e = Runtime.call("encounter.roll", vanilla, crystal, c)
    if e then met[e.species] = true end
    versions[c.version] = true
  end
  T.check(met.MAREEP and met.GIRAFARIG and met.SENTRET, "600 steps on Route 43 meet Mareep, Girafarig and Sentret")
  T.check(versions.CRYSTAL and versions.GOLD and versions.SILVER, "all three versions rolled")
end

loader.modOptions.gleaming_wild = { wild = "crystal" }
T.check(not exports.on(), "CRYSTAL: off")
T.eq(roll(2).species, "SENTRET", "CRYSTAL: Crystal's table every time")
loader.modOptions.gleaming_wild = nil

-- Gleaming Runs' randomizer on: the mix stays off.
loader.mods.gleaming_runs = { enabled = true, manifest = { version = "1.0.0" } }
loader.exports.gleaming_runs = { rules = function() return { randomizer = "wild", seed = 5 } end }
T.check(not exports.on(), "the randomizer on: no mix")
T.eq(roll(2).species, "SENTRET", "the randomizer on: Crystal's (randomized) table")
loader.exports.gleaming_runs = { rules = function() return { randomizer = "off" } end }
T.check(exports.on(), "the randomizer off: the mix again")

T.finish("gleaming_wild mix")
