-- Gleaming Agenda PR 1 (docs/dev/events-plan.md): Crystal's weekly life as
-- AGENDA entries, read through a context built from a small save typed
-- below, then main.lua run with a stand-in for the loader's `mod`.
--
-- No ROM: that the weekdays are the game's own is the driver's job
-- (tests/drivers/week.lua walks the real scripts).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Registry = require("mods.gleaming_agenda.src.Registry")
local Crystal = require("mods.gleaming_agenda.src.Crystal")
local Context = require("mods.gleaming_agenda.src.Context")

-- ---------------------------------------------------------- the table

local ids, days = {}, {}
for _, e in ipairs(Crystal.WEEK) do
  T.check(not ids[e.id], "one entry per id: " .. e.id)
  ids[e.id] = true
  T.check(type(e.check) == "table" and type(e.check.map) == "string", e.id .. " says where the game decides it")
  T.check((e.check.appear ~= nil) ~= (e.check.branch ~= nil), e.id .. ": an object or a branch, not both")
  T.check(type(e.shown) == "function", e.id .. " waits for something")
  for _, d in ipairs(e.days) do days[d] = (days[d] or 0) + 1 end
end
for d = 0, 6 do T.check((days[d] or 0) > 0, "every weekday has something: " .. d) end
T.eq(#Crystal.WEEK, 19, "nineteen weekly things")

-- ---------------------------------------------------------- the context

local EVENTS = { "EVENT_MET_MONICA_OF_MONDAY", "EVENT_GOT_HM03_SURF", "EVENT_BEAT_ELITE_FOUR",
  "EVENT_GAVE_KURT_RED_APRICORN", "EVENT_GAVE_KURT_BLU_APRICORN", "EVENT_BEAT_RIVAL_IN_MT_MOON" }
local ENGINE_FLAGS = { "ENGINE_DAILY_BUG_CONTEST", "ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON",
  "ENGINE_LUCKY_NUMBER_SHOW", "ENGINE_KURT_MAKING_BALLS", "ENGINE_JOEY_READY_FOR_REMATCH",
  "ENGINE_WADE_READY_FOR_REMATCH", "ENGINE_BEVERLY_HAS_NUGGET", "ENGINE_DAY_CARE_MAN_HAS_EGG",
  "ENGINE_TULLY_HAS_WATER_STONE", "ENGINE_MT_MOON_SQUARE_CLEFAIRY", "ENGINE_BUENAS_PASSWORD",
  "ENGINE_BUENAS_PASSWORD_2", "ENGINE_FLYPOINT_INDIGO_PLATEAU" }
local live = {}
local world = { events = { get = function(_, id) return live[id] == true end }, map = { id = "ROUTE_40" } }
local save = { engineFlags = {}, inventory = { S_S_TICKET = 1 }, luckyNumber = 1234, dayCare = { hasEgg = true } }
local data = {
  gen2Constants = { eventFlagOrder = EVENTS, engineFlagOrder = ENGINE_FLAGS },
  gen2Maps = { ROUTE_40 = { landmark = 1 }, NATIONAL_PARK = { landmark = 2 }, ROUTE_35 = { landmark = 3 } },
  gen2Landmarks = { order = { "LANDMARK_SPECIAL", "LANDMARK_ROUTE_40", "LANDMARK_NATIONAL_PARK", "LANDMARK_ROUTE_35" },
    landmarks = { LANDMARK_ROUTE_40 = { name = "ROUTE 40" }, LANDMARK_NATIONAL_PARK = { name = "NATIONAL\nPARK" },
      LANDMARK_ROUTE_35 = { name = "ROUTE 35" } } },
  pokemon = { YANMA = { name = "YANMA" } },
}
local function setEvent(name) live[Context.ids(EVENTS)[name]] = true end
local function setFlag(name) save.engineFlags[Context.ids(ENGINE_FLAGS)[name]] = true end
local clockNow = { hour = 10, minute = 5, weekday = 1 }
local FakeClock = {
  hour = function() return clockNow.hour end, minute = function() return clockNow.minute end,
  weekday = function() return clockNow.weekday end,
}
local game = { save = save, data = data, world = world }
local function ctx(visited)
  return Context.build({ game = game, Clock = FakeClock, visited = visited or {},
    now = { year = 2026, month = 12, day = 9 } })
end

local c = ctx()
T.eq(c.weekday .. " " .. c.hour .. " " .. c.period, "1 10 day", "the game's clock")
T.eq(c.day, 20796, "today without Gleaming Clock: the computer's date")
T.check(not c.event("EVENT_MET_MONICA_OF_MONDAY"), "an event not set")
setEvent("EVENT_MET_MONICA_OF_MONDAY")
T.check(c.event("EVENT_MET_MONICA_OF_MONDAY"), "set: read from the running world")
T.check(not c.event("EVENT_NO_SUCH_THING"), "an event Crystal has not")
T.check(c.item("S_S_TICKET") and not c.item("BICYCLE"), "the bag")
T.check(c.visited("ROUTE_40") and not c.visited("ROUTE_41"), "where the player stands counts as visited")
T.eq(c.place("NATIONAL_PARK"), "National Park", "a landmark's name, mixed case")
T.eq(c.place("ROUTE_36_NATIONAL_PARK_GATE"), "Route 36 National Park Gate", "a map with no landmark: its id")
T.eq(Context.titleCase("MT.MOON SQUARE"), "Mt.Moon Square", "a word with a dot")
T.eq(Context.titleCase("UNION CAVE B2F"), "Union Cave B2F", "a floor")
T.eq(c.species("YANMA"), "Yanma", "a species, mixed case")
local resting = Context.build({ game = { save = { events = { [0] = 2 } }, data = data }, Clock = FakeClock })
T.check(resting.event("EVENT_GOT_HM03_SURF") and not resting.event("EVENT_MET_MONICA_OF_MONDAY"),
  "with no world, the save's bitfield")

-- ---------------------------------------------------------- Today

local function titles(rows)
  local out = {}
  for i, r in ipairs(rows) do out[i] = r.title .. (r.detail and (": " .. r.detail) or "") .. (r.done and " *" or "") end
  return table.concat(out, "|")
end
-- Monday 10 AM: Monica (met), the ship (ticket), the lucky number; not the
-- Clefairy (night, and before the League), not the Underground (not seen).
T.eq(titles(Crystal.today(ctx())), "Monica: Route 40|S.S. Aqua: Olivine Port|Lucky Number: No. 01234",
  "Monday's Today page")
setEvent("EVENT_BEAT_ELITE_FOUR")
setFlag("ENGINE_LUCKY_NUMBER_SHOW")
T.eq(titles(Crystal.today(ctx({ GOLDENROD_UNDERGROUND = true }))),
  "Monica: Route 40|Clefairy dance: Mount Moon Square - Night|Bargains: Goldenrod Underground - Morning"
  .. "|S.S. Aqua: Olivine Port|Lucky Number: No. 01234 *",
  "after the League, the Underground seen, the number checked")
clockNow.weekday = 2
setFlag("ENGINE_DAILY_BUG_CONTEST")
setFlag("ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON")
local Swarm = {
  mapId = function(_, kind) return kind == "YANMA" and "ROUTE_35" or nil end,
  fishing = function() return 1 end,
}
local tue = Crystal.today(ctx({ GOLDENROD_UNDERGROUND = true }), { Swarm = Swarm })
T.eq(titles(tue), "Bug Contest: National Park *|Haircut: Goldenrod Underground|Swarm: Yanma - Route 35"
  .. "|Swarm: Qwilfish - Route 32|Sale: Dept. Store roof|Lucky Number: No. 01234 *",
  "Tuesday: the contest (entered), a barber, two swarms, the sale")
T.eq(tue[3].map, "ROUTE_35", "the swarm's route for the map")
T.eq(tue[1].map, "NATIONAL_PARK", "the contest's place")
local Buena = {
  captured = function() return { kind = "mon" }, 0 end,
  word = function() return "SKARMORY" end,
}
setFlag("ENGINE_BUENAS_PASSWORD")
local withBuena = Crystal.today(ctx({ RADIO_TOWER_2F = true }), { Buena = Buena })
T.eq(withBuena[#withBuena].detail, "Password: Skarmory", "Buena's password once heard today")
setFlag("ENGINE_BUENAS_PASSWORD_2")
T.check(Crystal.today(ctx({ RADIO_TOWER_2F = true }), { Buena = Buena })[#withBuena].done, "and done once played")

-- ---------------------------------------------------------- You

local you = Crystal.you(ctx())
T.eq(#you, 1, "only the Day-Care's Egg so far")
setFlag("ENGINE_JOEY_READY_FOR_REMATCH")
setFlag("ENGINE_WADE_READY_FOR_REMATCH")
setFlag("ENGINE_BEVERLY_HAS_NUGGET")
setFlag("ENGINE_DAY_CARE_MAN_HAS_EGG")
setEvent("EVENT_GAVE_KURT_BLU_APRICORN")
setFlag("ENGINE_KURT_MAKING_BALLS")
you = Crystal.you(ctx())
T.eq(titles(you), "Rematch|Gifts|Kurt: Ball ready tomorrow|Day-Care: An Egg is waiting", "You's rows")
T.eq(table.concat(you[1].names, ","), "Joey,Wade", "who wants a rematch")
T.eq(you[1].count, 2, "counted")
T.eq(you[2].names[1], "Beverly (Nugget)", "who keeps a gift, and which")
save.engineFlags[Context.ids(ENGINE_FLAGS).ENGINE_KURT_MAKING_BALLS] = nil
T.eq(Crystal.you(ctx())[3].detail, "Ball ready", "the next day, the Ball is ready")

-- ---------------------------------------------------------- in the registry

local reg = Registry.new()
Crystal.register(reg, { Swarm = Swarm })
T.eq(#reg:list("week"), #Crystal.WEEK, "every weekly thing registered")
T.eq(#reg:rows("today", ctx()), #Crystal.today(ctx(), { Swarm = Swarm }), "Today through the registry")
local mondays = reg:week(1, ctx())
local names = {}
for i, l in ipairs(mondays) do names[i] = l.title end
T.eq(table.concat(names, ","), "Monica,Clefairy dance,S.S. Aqua", "Monday on the week page (Underground not seen)")

-- ---------------------------------------------------------- main.lua

do
  local handlers, store = {}, {}
  local mod = {
    path = "mods/gleaming_agenda",
    exports = {},
    events = { on = function(_, name, fn) handlers[name] = fn end },
    log = { warn = function() end },
    save = { get = function(_, k) return store[k] end, set = function(_, k, v) store[k] = v end },
    find = function(first, second)
      local id = second or first
      if id == "gleaming_clock" then return { exports = { day = function() return 7 end } } end
      return nil
    end,
  }
  local main = dofile("mods/gleaming_agenda/main.lua")
  main(mod)
  local ex = mod.exports
  T.eq(ex.API, 1, "the registry's API exported")
  handlers["game.ready"]({ game = game })
  T.eq(ex.today(), 7, "with Gleaming Clock, today is its counter")
  T.eq(ex.context().day, 7, "and the context's")
  handlers["map.entered"]({ mapId = "GOLDENROD_UNDERGROUND" })
  T.check(store.visited.GOLDENROD_UNDERGROUND, "a map entered is kept in the mod's save data")
  T.check(ex.add({ id = "other_mod.thing", kind = "row", page = "you",
    rows = function() return { title = "Thing" } end }), "another mod adds a row")
  local got = ex.rows("you")
  T.eq(got[#got].title, "Thing", "after Crystal's own")
  T.check(#ex.week(2) > 0, "the week through the exports")
  T.check(ex.remove("other_mod.thing"), "and takes it out")
  local ok, why = ex.add({ id = "bad" })
  T.check(not ok and why, "a bad spec answered with why")
end

T.finish("gleaming_agenda crystal")
