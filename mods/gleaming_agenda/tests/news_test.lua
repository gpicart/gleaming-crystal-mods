-- Gleaming Agenda PR 7 (docs/dev/events-plan.md): the news station's rows
-- and show (src/News.lua) and the debug tab (src/Debug.lua).  Pure Lua,
-- no ROM; the real ones are the drivers' (tests/drivers/news.lua, debug.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local News = require("mods.gleaming_agenda.src.News")
local Debug = require("mods.gleaming_agenda.src.Debug")

do
  local lines = { "Rain today on\nRoute 32.", "Team Rocket has been seen at the Slowpoke Well! Stay away!" }
  local rows = News.rows(lines, 3, "morn")
  T.eq(rows[1], "GLEAMING NEWS!", "the station's call first")
  T.eq(rows[2], "Wednesday morning.", "then the day")
  T.eq(rows[3] .. "|" .. rows[4], "Rain today on|Route 32.", "a broken line keeps its breaks")
  for _, r in ipairs(rows) do T.check(#r <= 18, "18 columns: " .. r) end
  T.check(#rows >= 8, "the long line wrapped over rows (" .. #rows .. ")")
  local empty = News.rows({}, 0, "nite")
  T.eq(empty[2], "Sunday night.", "Sunday night")
  T.eq(empty[3], News.NOTHING[1], "nothing new: says so")
end

do
  local rounds = 0
  local show = News.new(function()
    rounds = rounds + 1
    return { "A", "B", "C" }
  end)
  T.eq(show.bottom, "A", "the first row at once")
  T.eq(show.top, "", "on a clean box")
  for _ = 1, News.FRAMES + 1 do show:step() end
  T.eq(show.top .. show.bottom, "AB", "the bottom row moves up")
  for _ = 1, 2 * (News.FRAMES + 1) do show:step() end
  T.eq(show.top .. show.bottom, "A", "a new round on a clean box")
  T.eq(rounds, 2, "the rows fetched again each round")
  T.eq(show.music, News.SONG, "Oak's talk's song")
  T.eq(show.stationName, "GLEAMING NEWS", "the name")
end

do
  T.eq(Debug.callText("a", { a = true }, {}), "told", "told")
  T.eq(Debug.callText("a", {}, { a = true }), "due", "due")
  T.eq(Debug.callText("a", {}, {}), "later", "later")
  local page, listed, rang, again
  Debug.register({ addPage = function(p) page = p end, list = function(o) listed = o end }, {
    today = function() return "Monday" end, rows = function() return {} end, guide = function() return { 1, 2 } end,
    news = function() return { "x" } end, caller = function() return "Kris, held" end,
    calls = function() return { { id = "m.call" } } end, told = function() return {} end,
    due = function() return { ["m.call"] = true } end,
    ringNow = function(id) rang = id return true end, again = function() again = true end,
  })
  local by = {}
  for _, r in ipairs(page.rows()) do by[r.label] = r end
  T.eq(by.Guide.value(), "2 entries", "the GUIDE's count")
  T.eq(by.News.value(), "1 lines", "the news' count")
  local ctx = { touch = function() end, say = function() end }
  by.Calls.action(ctx)
  T.eq(listed.rows()[1].value, "due", "a due call")
  listed.onPick(listed.rows()[1], ctx)
  T.eq(rang, "m.call", "A rings it")
  by["Calls again"].action(ctx)
  T.check(again, "calls again")
end

T.finish("gleaming_agenda news")
