-- Gleaming Agenda PR 1 (docs/dev/events-plan.md): the registry other mods
-- add to, and the "today" rule.  Pure Lua, no ROM.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Registry = require("mods.gleaming_agenda.src.Registry")
local Day = require("mods.gleaming_agenda.src.Day")

-- ---------------------------------------------------------- adding

local logged = {}
local reg = Registry.new(function(msg) logged[#logged + 1] = msg end)
T.eq(Registry.API, 1, "the registry's API is 1")
local function bad(spec, label)
  local ok, why = reg:add(spec)
  T.check(ok == nil and type(why) == "string", label .. " is refused (" .. tostring(why) .. ")")
end
bad(nil, "nothing")
bad({ kind = "row", page = "today", rows = function() end }, "no id")
bad({ id = "x.a", kind = "party", rows = function() end }, "an unknown kind")
bad({ id = "x.a", kind = "row", page = "week", rows = function() end }, "a row on a page that is not one")
bad({ id = "x.a", kind = "row", page = "today" }, "a row source with no function")
bad({ id = "x.a", kind = "week", title = "A", days = { 7 } }, "a weekday past Saturday")
bad({ id = "x.a", kind = "week", title = "A", days = { 1 }, period = "evening" }, "a period Crystal has not")
bad({ id = "x.a", kind = "guide", title = "A" }, "a guide entry with no pages")
bad({ id = "x.a", kind = "call", when = function() end }, "a call with no lines")
bad({ id = "x.a", kind = "row", page = "you", rows = function() end, order = "first" },
  "an order that is not a number")
T.eq(#reg:list(), 0, "nothing was added")

-- ---------------------------------------------------------- rows

local ctx = { weekday = 3 }
T.check(reg:add({ id = "b.late", kind = "row", page = "today", order = 200,
  rows = function() return { title = "Late", icon = "star" } end }), "a source that answers one row")
T.check(reg:add({ id = "a.first", kind = "row", page = "today", order = 5,
  rows = function() return { { title = "One", done = true }, { title = "Two", count = 3, progress = { 1, 4 } },
    { title = "" }, "not a row" } end }), "a source that answers a list")
T.check(reg:add({ id = "a.you", kind = "row", page = "you",
  rows = function(c) return { title = "Weekday " .. c.weekday, names = { "Joey", "Wade" } } end }), "a You source")
T.check(reg:add({ id = "a.none", kind = "row", page = "today", rows = function() return nil end }),
  "a source with nothing")
local rows = reg:rows("today", ctx)
local titles = {}
for i, r in ipairs(rows) do titles[i] = r.title end
T.eq(table.concat(titles, ","), "One,Two,Late", "by order, then as added; rows with no title dropped")
T.eq(rows[1].icon, "note", "a row with no icon gets the note")
T.check(rows[1].done and not rows[2].done, "done only when said")
T.eq(rows[2].count, 3, "a count")
T.eq(rows[2].progress[2], 4, "a progress")
T.eq(rows[1].from, "a.first", "each row knows its source")
T.eq(reg:rows("you", ctx)[1].title, "Weekday 3", "the context reaches the source")
T.eq(#reg:rows("you", ctx)[1].names, 2, "a list of names")

-- Replacing keeps the place; removing takes it out.
T.check(reg:add({ id = "a.first", kind = "row", page = "today", order = 5,
  rows = function() return { title = "New" } end }), "the same id again")
T.eq(reg:rows("today", ctx)[1].title, "New", "replaced in place")
T.eq(#reg:list("row"), 4, "still four sources")
T.check(reg:remove("a.first") and not reg:remove("a.first"), "removed once")
T.eq(reg:rows("today", ctx)[1].title, "Late", "gone from the page")

-- A broken source is left out, logged once, the rest go on.
local calls = 0
reg:add({ id = "c.broken", kind = "row", page = "today", order = 1,
  rows = function() calls = calls + 1 error("boom") end })
T.eq(reg:rows("today", ctx)[1].title, "Late", "the broken source shows nothing")
reg:rows("today", ctx)
T.eq(calls, 1, "and is not asked again")
T.eq(#logged, 1, "logged once")
T.check(logged[1]:find("c.broken", 1, true) ~= nil, "naming the entry: " .. tostring(logged[1]))
reg:add({ id = "c.broken", kind = "row", page = "today", rows = function() return { title = "Fixed" } end })
T.check(#reg:rows("today", ctx) == 2, "adding it again gives it another chance")

-- ---------------------------------------------------------- the week

reg:add({ id = "w.a", kind = "week", icon = "ship", title = "Ship", days = { 1, 5 }, map = "OLIVINE_PORT" })
reg:add({ id = "w.b", kind = "week", title = "Secret", days = { 1 }, shown = function(c) return c.open == true end })
reg:add({ id = "w.c", kind = "week", title = "Night", days = { 1 }, period = "nite", order = 1 })
local mon = reg:week(1, {})
T.eq(#mon, 2, "Monday: the ship and the night thing, not the hidden one")
T.eq(mon[1].title .. "," .. mon[2].title, "Night,Ship", "in order")
T.eq(mon[1].period, "nite", "a period kept")
T.eq(#reg:week(1, { open = true }), 3, "shown once its check says so")
T.eq(#reg:week(2, {}), 0, "Tuesday: nothing")
T.eq(reg:week(5, {})[1].icon, "ship", "the icon kept")

-- ---------------------------------------------------------- guide, marks, news, calls

reg:add({ id = "g.a", kind = "guide", title = "Outbreaks", pages = { "One species a day." } })
reg:add({ id = "g.b", kind = "guide", title = "Later", pages = function() return { "x" } end,
  shown = function() return false end })
reg:add({ id = "g.c", kind = "guide", title = "Empty", pages = function() return {} end })
local guide = reg:guide({})
T.eq(#guide, 1, "the guide: only what may be read and has pages")
T.eq(guide[1].pages[1], "One species a day.", "its text")
reg:add({ id = "m.a", kind = "mark",
  marks = function() return { { map = "ROUTE_35", icon = "outbreak" }, { icon = "x" } } end })
local marks = reg:marks({})
T.eq(#marks, 1, "a mark needs a map")
T.eq(marks[1].map .. " " .. marks[1].icon .. " " .. marks[1].id, "ROUTE_35 outbreak m.a", "the mark")
reg:add({ id = "n.a", kind = "news", lines = function() return "Yanma on Route 35!" end })
reg:add({ id = "n.b", kind = "news", lines = function() return { "Rain on Route 32.", "" } end })
T.eq(table.concat(reg:news({}), "|"), "Yanma on Route 35!|Rain on Route 32.", "the news, one line or many")
reg:add({ id = "k.open", kind = "call", when = function(c) return c.badges >= 2 end, lines = { "Hi, it's Mom." } })
reg:add({ id = "k.later", kind = "call", when = function(c) return c.badges >= 8 end,
  lines = function() return { "Eight!" } end })
T.eq(#reg:calls({ badges = 1 }), 0, "no call before its time")
local due = reg:calls({ badges = 8 })
T.eq(#due, 2, "both due with eight badges")
T.eq(#reg:calls({ badges = 8 }, { ["k.open"] = true }), 1, "a call told is not due again")
T.eq(due[2].lines[1], "Eight!", "lines from a function")

-- ---------------------------------------------------------- today

T.eq(Day.civil(1970, 1, 1), 0, "day 0 is 1970-01-01")
T.eq(Day.civil(2026, 12, 9), 20796, "2026-12-09")
T.eq(Day.civil(2000, 3, 1) - Day.civil(2000, 2, 28), 2, "2000 was a leap year")
T.eq(Day.civil(1900 + 200, 3, 1) - Day.civil(2100, 2, 28), 1, "2100 is not")
T.eq(Day.today(nil, { year = 2026, month = 12, day = 9 }), 20796, "without the clock: the computer's date")
T.eq(Day.today({ day = function() return 41 end }, { year = 2026, month = 12, day = 9 }), 41, "with it: its counter")
T.eq(Day.today({ day = function() return nil end }, { year = 2026, month = 12, day = 9 }), 20796,
  "a clock with no save loaded: the date")
T.eq(Day.today({ day = function() error("x") end }, { year = 2026, month = 12, day = 9 }), 20796, "a failing clock")
T.eq(Day.period(4) .. Day.period(9) .. Day.period(10) .. Day.period(17) .. Day.period(18) .. Day.period(3),
  "mornmorndaydaynitenite", "Crystal's hours")

T.finish("gleaming_agenda registry")
