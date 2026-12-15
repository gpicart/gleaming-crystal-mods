-- Gleaming Daily PR 2 (docs/dev/events-plan.md): the day's outbreak.  The
-- rule on typed wild tables, then the mod loaded by gen1recomp's loader with
-- the real `encounter.roll` chain and the real radio's printLine.
--
-- No ROM: the few routes and species are typed below in the shape
-- gen1recomp's import writes them.  The real game is the driver's
-- (tests/drivers/outbreak.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Runtime = require("src.mods.Runtime")
local Outbreak = require("mods.gleaming_daily.src.Outbreak")

local MOD = "mods/gleaming_daily"

local function grassRow(map, species, level)
  local slots = {}
  for _, tod in ipairs({ "MORN", "DAY", "NITE" }) do
    local list = {}
    for i = 1, 7 do list[i] = { species = species[i] or species[1], level = level + (i > 5 and 1 or 0) } end
    slots[tod] = list
  end
  return { map = map, rates = { MORN = 25, DAY = 25, NITE = 25 }, slots = slots }
end

local encounters = {
  grass = {
    ROUTE_29 = grassRow("ROUTE_29", { "PIDGEY", "SENTRET", "RATTATA" }, 3),
    ROUTE_30 = grassRow("ROUTE_30", { "CATERPIE", "WEEDLE", "LEDYBA" }, 4),
    ROUTE_45 = grassRow("ROUTE_45", { "GLIGAR", "PHANPY", "DONPHAN", "TEDDIURSA" }, 25),
    ROUTE_1 = grassRow("ROUTE_1", { "PIDGEY", "RATTATA" }, 2),
    DARK_CAVE_VIOLET_ENTRANCE = grassRow("DARK_CAVE_VIOLET_ENTRANCE", { "ZUBAT", "GEODUDE" }, 3),
  },
  water = { ROUTE_30 = { map = "ROUTE_30", rate = 10, slots = { { species = "POLIWAG", level = 20 } } } },
  fishGroups = { SHORE = { old = { { chance = 100, species = "MAGIKARP", level = 10 } } } },
  treeSets = { TREEMON_SET_CITY = { { chance = 50, species = "SPEAROW", level = 10 } } },
}
local pokemon = {}
for _, id in ipairs({ "PIDGEY", "SENTRET", "RATTATA", "CATERPIE", "WEEDLE", "LEDYBA", "GLIGAR", "PHANPY",
    "DONPHAN", "TEDDIURSA", "ZUBAT", "GEODUDE", "POLIWAG", "MAGIKARP", "SPEAROW" }) do
  pokemon[id] = { id = id, name = id, eggGroups = { "EGG_GROUND", "EGG_GROUND" } }
end
encounters.grass.ROUTE_45.slots.DAY[7] = { species = "UNOWN", level = 30 }
pokemon.UNOWN = { id = "UNOWN", name = "UNOWN", eggGroups = { "EGG_NONE", "EGG_NONE" } }

-- ---------------------------------------------------------- the pools

local pools = Outbreak.build(encounters, pokemon)
T.eq(table.concat(pools.johto, ","), "ROUTE_29,ROUTE_30,ROUTE_45", "Johto's routes with grass")
T.eq(table.concat(pools.kanto, ","), "ROUTE_1", "Kanto's")
T.eq(Outbreak.region("ROUTE_26"), "johto", "Route 26 is Johto's")
T.eq(Outbreak.region("ROUTE_28"), "kanto", "Route 28 is Kanto's")
T.eq(Outbreak.region("VIOLET_CITY"), nil, "a town is no route")
T.eq(pools.level.ROUTE_45, 25, "the third slot's level")
T.eq(pools.minLevel.MAGIKARP, 10, "a rod's level counts")
T.eq(pools.minLevel.PIDGEY, 2, "the lowest level anywhere")
do
  local has = {}
  for _, s in ipairs(pools.species) do has[s] = true end
  T.check(not has.UNOWN, "no-eggs species (Unown, the legendaries, the babies) never break out")
  T.check(has.SPEAROW and has.ZUBAT, "trees and caves give species too")
  T.check(not has.MAGIKARP and not has.POLIWAG, "a water or rod species never breaks out in the grass")
end
T.check(pools.onRoute.ROUTE_30.POLIWAG, "a route's water counts as living there")

-- ---------------------------------------------------------- the pick

do
  local routes, kanto = {}, 0
  for day = 1, 300 do
    local o = Outbreak.pick(pools, day, 12345, false)
    T.check(o ~= nil, "day " .. day .. " has an outbreak")
    if o then
      routes[o.map] = true
      if pools.onRoute[o.map][o.species] then T.check(false, "day " .. day .. ": a species that lives there") end
      if pools.minLevel[o.species] > pools.level[o.map] + 10 then
        T.check(false, ("day %d: %s first met at %d on a level %d route"):format(day, o.species,
          pools.minLevel[o.species], pools.level[o.map]))
      end
    end
    local k = Outbreak.pick(pools, day, 12345, true)
    if k and k.map == "ROUTE_1" then kanto = kanto + 1 end
  end
  T.check(routes.ROUTE_29 and routes.ROUTE_30 and routes.ROUTE_45, "every Johto route gets its days")
  T.check(not routes.ROUTE_1, "no Kanto route before the Hall of Fame")
  T.check(kanto > 30, ("Kanto's route after it (%d of 300 days)"):format(kanto))
end
T.eq(Outbreak.pick(pools, 7, 1).species, Outbreak.pick(pools, 7, 1).species, "the same day, the same outbreak")
T.eq(Outbreak.pick(nil, 7, 1), nil, "no pools, no outbreak")

-- ---------------------------------------------------------- evolved species

-- A player met a wild Arbok at level 3 on Route 29: Arbok is met at level 10
-- on Routes 3 and 4, inside the ten-level span, but no Ekans is an Arbok
-- before level 22.
do
  local enc = {
    grass = {
      ROUTE_29 = grassRow("ROUTE_29", { "PIDGEY", "SENTRET", "RATTATA" }, 3),
      ROUTE_3 = grassRow("ROUTE_3", { "EKANS", "ARBOK", "SPEAROW", "PICHU", "PIKACHU" }, 10),
    },
  }
  local mons = {}
  for _, id in ipairs({ "PIDGEY", "SENTRET", "RATTATA", "EKANS", "ARBOK", "SPEAROW", "PIKACHU" }) do
    mons[id] = { id = id, name = id, eggGroups = { "EGG_GROUND", "EGG_GROUND" } }
  end
  mons.PICHU = { id = "PICHU", name = "PICHU", eggGroups = { "EGG_NONE", "EGG_NONE" },
    evolutions = { { method = "EVOLVE_HAPPINESS", into = "PIKACHU" } } }
  mons.EKANS.evolutions = { { method = "EVOLVE_LEVEL", level = 22, into = "ARBOK" } }
  local p = Outbreak.build(enc, mons)
  T.eq(p.reach.ARBOK, 22, "Arbok is reached at 22")
  T.eq(p.reach.EKANS, 0, "a first stage at any level")
  T.eq(p.reach.PIKACHU, 0, "Pikachu by friendship from a baby: any level")
  T.eq(p.floor.ROUTE_29, 3, "the third slot's lowest level")
  local seen = {}
  for day = 1, 400 do
    local o = Outbreak.pick(p, day, 777, true)
    if o and o.map == "ROUTE_29" then seen[o.species] = true end
  end
  T.check(not seen.ARBOK, "no Arbok at level 3 on Route 29")
  T.check(seen.EKANS and seen.PIKACHU, "Ekans and Pikachu still break out there")
end

-- ---------------------------------------------------------- the roll

do
  local o = { map = "ROUTE_29", species = "GEODUDE", day = 1 }
  local ctx = { kind = "wild", terrain = "grass", mapId = "ROUTE_29" }
  local enc, hit = Outbreak.apply({ species = "RATTATA", level = 3, slot = 3 }, ctx, o)
  T.check(hit and enc.species == "GEODUDE" and enc.level == 3, "the third slot is the outbreak, at its level")
  enc, hit = Outbreak.apply({ species = "PIDGEY", level = 3, slot = 1 }, ctx, o)
  T.check(not hit and enc.species == "PIDGEY", "the other slots are Crystal's")
  hit = select(2, Outbreak.apply({ species = "RATTATA", level = 3, slot = 3 },
    { kind = "wild", terrain = "water", mapId = "ROUTE_29" }, o))
  T.check(not hit, "the water is not the grass")
  hit = select(2, Outbreak.apply({ species = "RATTATA", level = 3, slot = 3 },
    { kind = "contest", terrain = "grass", mapId = "ROUTE_29" }, o))
  T.check(not hit, "the Bug-Catching Contest keeps its bugs")
  hit = select(2, Outbreak.apply({ species = "RATTATA", level = 3, slot = 3 },
    { kind = "sweet_scent", terrain = "grass", mapId = "ROUTE_29" }, o))
  T.check(hit, "Sweet Scent finds it too")
  hit = select(2, Outbreak.apply({ species = "RATTATA", level = 3, slot = 3 },
    { kind = "wild", terrain = "grass", mapId = "ROUTE_30" }, o))
  T.check(not hit, "another route is Crystal's")
end

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_daily
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_daily
loader.mods.gleaming_clock = { enabled = true, manifest = { version = "1.0.0" } }
loader.exports.gleaming_clock = { day = function() return 900 end }
local save = { player = { id = 31337 }, party = {} }
local data = { gen2Encounters = encounters, pokemon = pokemon }
loader.events:emit("game.ready", { game = { save = save, data = data } })

local o = exports.outbreak()
T.check(o ~= nil, "an outbreak today")
local expect = Outbreak.pick(Outbreak.build(encounters, pokemon), 900, 31337, false)
T.eq(o and (o.map .. ":" .. o.species), expect.map .. ":" .. expect.species, "the day's and the trainer's")

local function roll(slot, mapId, kind)
  return Runtime.call("encounter.roll", function() return { species = "RATTATA", level = 3, slot = slot } end,
    encounters, { kind = kind or "wild", terrain = "grass", mapId = mapId or o.map, daytime = "DAY" })
end
T.eq(roll(3).species, o.species, "through the real hook: the third slot meets the outbreak")
T.eq(roll(2).species, "RATTATA", "the second slot is Crystal's")
local other = o.map == "ROUTE_29" and "ROUTE_30" or "ROUTE_29"
T.eq(roll(3, other).species, "RATTATA", "another route is Crystal's")

-- Gleaming Scaling's link (priority 0) is outside ours: it sees the
-- outbreak's species to raise and evolve.
do
  local seen
  local unhook = loader.hooks:wrap("encounter.roll", function(nextFn, t, ctx)
    local enc = nextFn(t, ctx)
    seen = enc and enc.species
    return enc
  end, 0)
  roll(3)
  T.eq(seen, o.species, "a link at priority 0 (Gleaming Scaling's) sees the outbreak's species")
  unhook()
end

loader.modOptions.gleaming_daily = { outbreak = false }
T.eq(exports.outbreak(), nil, "OUTBREAK OFF: no outbreak")
T.eq(roll(3).species, "RATTATA", "OUTBREAK OFF: Crystal's slot")
loader.modOptions.gleaming_daily = nil

-- Gleaming Wild's WILD on MIXED: the pools read its union, so today's
-- outbreak is never a species Gold or Silver already have on that route.
do
  local before = exports.outbreak()
  local function union(enc)
    local view = {}
    for k, v in pairs(enc) do view[k] = v end
    view.grass = {}
    for m, row in pairs(enc.grass) do view.grass[m] = row end
    view.grass[before.map] = grassRow(before.map, { before.species }, 3)
    return view
  end
  local wildOn = true
  loader.mods.gleaming_wild = { enabled = true, manifest = { version = "1.0.0" } }
  loader.exports.gleaming_wild = { on = function() return wildOn end, union = union }
  local after = exports.outbreak()
  T.check(after and not (after.map == before.map and after.species == before.species),
    "MIXED: not a species the route already has in Gold or Silver")
  wildOn = false
  local back = exports.outbreak()
  T.eq(back and (back.map .. ":" .. back.species), before.map .. ":" .. before.species,
    "CRYSTAL: Crystal's pools again")
  loader.exports.gleaming_wild, loader.mods.gleaming_wild = nil, nil
end

-- Oak's Pokemon Talk, through the radio's real printLine.
local Pokegear = require("src.ui.gen2.Pokegear")
local Radio = Pokegear.Radio
local function radio()
  local R = Radio.new({ data = { mapLandmark = { [o.map] = 7, ROUTE_29 = 7, ROUTE_30 = 8, ROUTE_45 = 9 } } })
  R.vars.species = "RATTATA"
  R.vars.landmark = 3
  return R
end
local R = radio()
R:printLine("OAK: RATTATA", "OAKS_POKEMON_TALK_5")
T.eq(R.top, "OAK: " .. o.species, "Oak names the outbreak")
T.eq(R.vars.species, o.species, "Mary's line will name it too")
T.eq(R.vars.landmark, 7, "and the place is the outbreak's route")
T.check(exports.outbreakTold(), "told today")
R = radio()
R:printLine("OAK: RATTATA", "OAKS_POKEMON_TALK_5")
T.eq(R.top, "OAK: RATTATA", "once a day: the next show is Crystal's")
R:printLine("OAK: RATTATA", "OAKS_POKEMON_TALK_6")
T.eq(R.bottom, "OAK: RATTATA", "other lines are never touched")

loader.exports.gleaming_clock.day = function() return 901 end
T.check(not exports.outbreakTold(), "a new day: not told yet")
R = radio()
R:printLine("OAK: RATTATA", "OAKS_POKEMON_TALK_5")
T.eq(R.top, "OAK: " .. exports.outbreak().species, "the next day Oak tells the new one")

T.finish("gleaming_daily outbreak")
