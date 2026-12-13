-- Gleaming Rockets PR 1 (docs/dev/events-plan.md): "today", the places and
-- the rotation, then the mod's own main.lua with a world whose event flags
-- are Crystal's (gen1recomp's Crystal manifest, no ROM).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = dofile(ENGINE .. "/src/link/Json.lua")
local Events = require("src.world.gen2.Events")
local FlagIds = require("src.core.gen2.FlagIds")
local Day = require("mods.gleaming_rockets.src.Day")
local Places = require("mods.gleaming_rockets.src.Places")
local Rotation = require("mods.gleaming_rockets.src.Rotation")

local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "rb"))
local manifest = Json.decode(f:read("*a"), 64 * 1024 * 1024)
f:close()
local constants = manifest.constants

-- ---------------------------------------------------------- the places

do
  local maps = {}
  for _, id in ipairs(constants.mapOrder) do maps[id] = true end
  local ids = FlagIds.events(constants)
  T.check(type(ids[Places.START_EVENT]) == "number", "the start event is one of Crystal's flags")
  local johto, kanto, seen = 0, 0, {}
  for _, place in ipairs(Places.LIST) do
    T.check(not seen[place.id], "place id " .. place.id .. " is used once")
    seen[place.id] = true
    for _, m in ipairs(place.maps) do T.check(maps[m] == true, place.id .. ": " .. m .. " is a Crystal map") end
    if place.event then
      T.check(type(ids[place.event]) == "number", place.id .. ": " .. place.event .. " is a Crystal flag")
    end
    if place.kanto then kanto = kanto + 1 else johto = johto + 1 end
  end
  T.eq(johto, 5, "five Johto places (the plan's decision 10)")
  T.eq(kanto, 3, "three Kanto places after the Hall of Fame")
  T.eq(Places.at("RADIO_TOWER_3F").id, "radio_tower", "a map finds its place")
  T.eq(Places.at("ROUTE_29"), nil, "a map of no place")
  local n = #Places.eligible({ kanto = false, event = function() return false end })
  T.eq(n, 3, "story not done: the Underground, the Radio Tower and Union Cave")
  n = #Places.eligible({ kanto = false, event = function() return true end })
  T.eq(n, 5, "Johto's five once the Well and the Hideout are cleared")
  n = #Places.eligible({ kanto = true, event = function(e) return e ~= "EVENT_RESTORED_POWER_TO_KANTO" end })
  T.eq(n, 7, "Kanto's open after the Hall of Fame, the Power Plant once the power is back")
end

-- ---------------------------------------------------------- the day

T.eq(Day.today({ day = function() return 812 end }), 812, "Gleaming Clock's day when it answers")
T.eq(Day.today({ day = function() return nil end }, function() return 20000 end), 20000,
  "the computer's date while the clock has no save")
T.eq(Day.today(nil, function() return 20001 end), 20001, "the computer's date without the clock")
T.eq(Day.today({ day = function() error("boom") end }, function() return 5 end), 5, "a clock that fails is skipped")
local d1 = Day.pc({ year = 2026, month = 12, day = 9 })
T.eq(Day.pc({ year = 2026, month = 12, day = 10 }) - d1, 1, "the next date is the next day")
T.eq(Day.pc({ year = 2027, month = 1, day = 1 }) - d1, 23, "across the year")

-- ---------------------------------------------------------- the rotation

T.eq(Rotation.hash(1, 2, 3), Rotation.hash(1, 2, 3), "the hash is the same each time")
T.check(Rotation.hash(1, 2, 3) ~= Rotation.hash(1, 2, 4), "and changes with its input")
T.eq(Rotation.hash(4000000000, 65535, 99), Rotation.hash(4000000000, 65535, 99), "large values stay exact")
T.eq(Rotation.period(0), 0, "days 0-2 are period 0")
T.eq(Rotation.period(2), 0, "")
T.eq(Rotation.period(3), 1, "day 3 starts period 1")
T.eq(Rotation.daysLeft(3), 3, "three days on the first day")
T.eq(Rotation.daysLeft(5), 1, "one on the last")

local ALL = { kanto = true, event = function() return true end }
local function walk(trainerId, from, to, ctx)
  local rec, seq = nil, {}
  for day = from, to do
    local c = { day = day, trainerId = trainerId, started = true, kanto = ctx.kanto, event = ctx.event }
    local heist
    heist, rec = Rotation.today(c, rec)
    seq[#seq + 1] = heist and heist.place.id or "-"
  end
  return seq
end

for _, tid in ipairs({ 0, 1, 12345, 65535, 31337 }) do
  local seq = walk(tid, 0, 3 * 296 - 1, ALL)
  local count, repeats = {}, 0
  for p = 1, 296 do
    local id = seq[(p - 1) * 3 + 1]
    T.check(seq[(p - 1) * 3 + 2] == id and seq[(p - 1) * 3 + 3] == id, "a place holds its three days")
    count[id] = (count[id] or 0) + 1
    if p > 1 and seq[(p - 2) * 3 + 1] == id then repeats = repeats + 1 end
  end
  T.eq(repeats, 0, "trainer " .. tid .. ": never the same place twice in a row")
  for _, place in ipairs(Places.LIST) do
    T.eq(count[place.id], 37, "trainer " .. tid .. ": " .. place.id .. " once per block of eight")
  end
end
T.check(table.concat(walk(1, 0, 60, ALL), ",") ~= table.concat(walk(2, 0, 60, ALL), ","),
  "two trainers see different heists")

-- The day the Hall of Fame opens Kanto: still never twice in a row.
for _, tid in ipairs({ 3, 77, 4242, 60000 }) do
  local rec, last, repeats = nil, nil, 0
  for day = 0, 3 * 200 - 1, 3 do
    local c = { day = day, trainerId = tid, started = true, kanto = day >= 3 * 37,
      event = function() return true end }
    local heist
    heist, rec = Rotation.today(c, rec)
    if heist.place.id == last then repeats = repeats + 1 end
    last = heist.place.id
  end
  T.eq(repeats, 0, "trainer " .. tid .. ": no repeat when Kanto opens")
end

-- Nothing before the Radio Tower is free.
do
  local heist, rec = Rotation.today({ day = 10, trainerId = 1, started = false }, nil)
  T.eq(heist, nil, "no heist before the Radio Tower is free")
  T.eq(rec, nil, "and no record")
end

-- A reload: the same record (or none) gives the same heist.
do
  local c = { day = 30, trainerId = 99, started = true, kanto = true, event = function() return true end }
  local a = Rotation.today(c, nil)
  local b = Rotation.today(c, nil)
  T.eq(a.place.id, b.place.id, "a reload gives the same place")
  local _, rec = Rotation.today(c, nil)
  local again, same = Rotation.today(c, rec)
  T.check(same == rec and again.record == rec, "the period's record is kept, not rebuilt")
end

-- The squad: three grunts, then the executive, who ends it.
do
  local c = { day = 30, trainerId = 99, started = true, kanto = true, event = function() return true end }
  local _, rec = Rotation.today(c, nil)
  T.eq(#Rotation.standing(rec), 4, "four standing")
  T.check(not Rotation.beat(rec, 4), "the executive cannot fall before the grunts")
  T.check(Rotation.beat(rec, 2), "a grunt beaten")
  T.check(Rotation.beat(rec, 1) and Rotation.beat(rec, 3), "the other two")
  T.eq(table.concat(Rotation.standing(rec), ","), "4", "the executive left")
  T.check(Rotation.beat(rec, 4), "the executive beaten")
  T.check(rec.done, "the heist is over")
  T.check(not Rotation.beat(rec, 1), "nothing counts once it is over")
  local heist = Rotation.today(c, rec)
  T.check(heist.done and heist.place.id == rec.place, "the rest of the period: the place, done")
  c.day = 31
  heist = Rotation.today(c, rec)
  T.check(heist.done, "still done the next day of the period")
  c.day = 33
  local nextHeist, nextRec = Rotation.today(c, rec)
  T.check(not nextHeist.done and nextRec.period == 11, "the next period starts a new heist")
  T.check(nextRec.place ~= rec.place, "somewhere else")
  -- A record whose beaten list came back from JSON with string keys.
  local loaded = { period = 11, place = nextRec.place, beaten = { ["1"] = true }, done = false }
  T.eq(table.concat(Rotation.standing(loaded), ","), "2,3,4", "a reloaded record's beaten slots")
end

-- At the end of its days a squad stays while the player is in its place.
do
  local c = { day = 29, trainerId = 99, started = true, kanto = true, event = function() return true end }
  local heist, rec = Rotation.today(c, nil)
  local place = heist.place
  c.day = 30
  c.mapId = place.maps[#place.maps]
  local kept, same = Rotation.today(c, rec)
  T.check(kept.carried and kept.place == place and same == rec, "midnight in the place: the squad stays")
  c.mapId = "ROUTE_29"
  local moved, newRec = Rotation.today(c, rec)
  T.check(not moved.carried and newRec.period == 10, "out of it: the next heist starts")
  c.mapId = place.maps[1]
  local back = Rotation.today(c, newRec)
  T.check(not back.carried, "coming back does not bring the old squad back")
  -- A beaten squad does not stay.
  rec.done = true
  local gone = Rotation.today({ day = 30, trainerId = 99, started = true, kanto = true,
    event = function() return true end, mapId = place.maps[1] }, rec)
  T.check(not gone.carried, "a squad driven out does not stay")
  -- Two periods later, it is gone even in the place.
  rec.done = false
  local later = Rotation.today({ day = 33, trainerId = 99, started = true, kanto = true,
    event = function() return true end, mapId = place.maps[1] }, rec)
  T.check(not later.carried, "one more period at most")
end

-- ---------------------------------------------------------- main.lua

do
  local handlers, options, stored = {}, {}, {}
  local mod = {
    path = "mods/gleaming_rockets",
    exports = {},
    events = { on = function(_, name, fn) handlers[name] = fn end },
    options = {
      define = function(_, rows) options.rows = rows end,
      get = function(_, key) return options[key] end,
    },
    save = {
      get = function(_, key) return stored[key] end,
      set = function(_, key, value) stored[key] = value end,
    },
    find = function() return nil end,
    commands = { register = function() end },
    hooks = { wrap = function() end },
  }
  dofile("mods/gleaming_rockets/main.lua")(mod)
  T.eq(options.rows[1].label, "ROCKET HEISTS", "the option row")
  T.eq(options.rows[1].default, true, "ON by default")
  local ex = mod.exports
  T.eq(ex.today(), nil, "no save loaded: no heist")

  local ids = FlagIds.events(constants)
  local events = Events.new()
  local game = {
    data = { gen2Constants = constants },
    save = { player = { id = 4321 } },
    world = { events = events, map = { id = "ROUTE_29" } },
  }
  handlers["game.ready"]({ game = game })
  T.eq(ex.today(), nil, "Radio Tower not free yet: no heist")
  events:set(ids.EVENT_CLEARED_RADIO_TOWER, true)
  local heist = ex.today()
  T.check(heist ~= nil and not heist.place.kanto, "the tower free: a Johto heist")
  T.check(heist.place.id ~= "slowpoke_well" and heist.place.id ~= "hideout",
    "never a place whose story is not done (" .. heist.place.id .. ")")
  T.eq(stored.heist and stored.heist.place, heist.place.id, "the period's record is in the save data")
  T.check(ex.beat(1) and stored.heist.beaten[1] == true, "beat() writes the save data")

  -- Gleaming Clock's day when it is installed.
  mod.find = function(id)
    if id == "gleaming_clock" then return { exports = { day = function() return 3 * 1000 end } } end
  end
  local clocked = ex.today()
  T.eq(clocked.period, 1000, "the period follows the clock's day")
  T.eq(clocked.daysLeft, 3, "its first day")

  options.heists = false
  T.eq(ex.today(), nil, "ROCKET HEISTS OFF: no heist")
  options.heists = true
  handlers["map.entered"]({ mapId = "ROUTE_29" })
  T.eq(stored.heist.period, 1000, "entering a map settles the record")
end

-- The real loader takes the mod.
do
  local run = T.sdk.loadMods({ "mods/gleaming_rockets" }, { data = {}, generation = 2 })
  local entry = run.mods.gleaming_rockets
  T.check(entry ~= nil and entry.state == "loaded", "the mod loads (" .. tostring(entry and entry.error) .. ")")
  local ex = run.loader.exports.gleaming_rockets
  T.check(ex and type(ex.today) == "function", "its exports are there")
end

T.finish("gleaming_rockets rotation")
