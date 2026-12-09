-- Gleaming Clock PR 4 (docs/dev/events-plan.md): the Clock tab of the debug
-- menu and the AGENDA's entries, on small stand-ins for gleaming_debug's
-- and gleaming_agenda's APIs (a mod's tests never use another mod's
-- folder).  The real menu is the driver's (tests/drivers/debug_tab.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameClock = require("mods.gleaming_clock.src.GameClock")
local Debug = require("mods.gleaming_clock.src.Debug")
local Agenda = require("mods.gleaming_clock.src.Agenda")

GameClock.host = function() return 20000, 0 end
GameClock.length = function() return 72 end
GameClock.engine = { minutes = function() return 600 end, weekday = function() return 1 end }

-- ---------------------------------------------------------- the debug tab

local page
local touched, said = 0, nil
local api = {
  addPage = function(p) page = p return true end,
  number = function(spec) spec.onSet(17, nil) return true end,
}
T.check(Debug.register(api, { GameClock = GameClock, Dusk = { current = nil } }), "the tab is added")
T.eq(page.id .. "/" .. page.title, "gleaming_clock/Clock", "the Clock tab")
local save = {}
local game = { save = save, world = {} }
local ctx = { game = game, touch = function() touched = touched + 1 end, say = function(t) said = t end }
local rows = page.rows(ctx)
local byLabel = {}
for _, r in ipairs(rows) do byLabel[r.label] = r end
T.check(byLabel["Now"] and byLabel["Set the hour"] and byLabel["Next hour"] and byLabel["Next part"]
  and byLabel["Next day"] and byLabel["Dusk preview"], "the six rows")
GameClock.setTime(save, 10, 30)
T.check(byLabel["Now"].value(ctx):match("^%a%a%a 10:30  day %d+$"), "Now: " .. byLabel["Now"].value(ctx))
local day = GameClock.day(save)
byLabel["Next hour"].action(ctx)
T.check(GameClock.hour(save) == 11 and GameClock.minute(save) == 0, "Next hour: 11:00")
T.check(touched == 1 and said and said:find("11:00"), "it marks the save and says the time")
T.eq(game.world.paletteClock, 1e9, "and the world asks the clock again")
byLabel["Next part"].action(ctx)
T.eq(GameClock.hour(save), 18, "Next part from 11:00: night at 18:00")
byLabel["Next part"].action(ctx)
T.check(GameClock.hour(save) == 4 and GameClock.day(save) == day + 1, "from 18:00: morning, tomorrow")
byLabel["Next day"].action(ctx)
T.check(GameClock.hour(save) == 0 and GameClock.day(save) == day + 2, "Next day: midnight, a day on")
byLabel["Set the hour"].action(ctx)
T.check(GameClock.hour(save) == 17 and GameClock.day(save) == day + 2, "Set the hour: 17:00 the same day")
byLabel["Dusk preview"].action(ctx)
T.check(GameClock.hour(save) == 17 and GameClock.minute(save) == 45, "Dusk preview: 17:45")
local blank = { game = {}, touch = ctx.touch, say = function(t) said = t end }
byLabel["Next day"].action(blank)
T.eq(said, "No game", "no game: says so")
T.eq(Debug.nextPart(3) .. Debug.nextPart(9) .. Debug.nextPart(17) .. Debug.nextPart(20), "410184",
  "the next part of the day")

-- ---------------------------------------------------------- the agenda

local added = {}
local a = { API = 1, add = function(spec) added[spec.id] = spec return true end }
T.check(Agenda.register(a, function() return 72 end), "registered")
T.check(not Agenda.register({ API = 2, add = a.add }), "another API version: nothing")
local row = added["gleaming_clock.clock"]
T.check(row and row.kind == "row" and row.page == "today", "a Today row")
local r = row.rows({ hour = 15 })
T.eq(r.title .. " | " .. r.detail, "Clock | Night at 18:00 - 72 min days", "at 15:00")
T.eq(row.rows({ hour = 20 }).detail, "Morning at 4:00 - 72 min days", "at 20:00")
T.eq(Agenda.lengthText(180) .. ", " .. Agenda.lengthText(24) .. ", " .. Agenda.lengthText("pc"),
  "3 h days, 24 min days, PC clock", "DAY LENGTH in words")
local guide = added["gleaming_clock.guide"]
T.check(guide and guide.kind == "guide" and guide.title == "The clock" and #guide.pages == 4, "a GUIDE entry")
for i, p in ipairs(guide.pages) do
  for line in (p .. "\n"):gmatch("([^\n\v]*)[\n\v]") do
    T.check(#line <= 18, ("GUIDE page %d line fits Crystal's box (%q)"):format(i, line))
  end
end

T.finish("gleaming_clock debug and agenda")
