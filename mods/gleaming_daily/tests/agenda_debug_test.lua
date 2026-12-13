-- Gleaming Daily PR 9 (docs/dev/events-plan.md): the entries in Gleaming
-- Agenda's registry (src/Agenda.lua) and the Daily tab of the debug menu
-- (src/Debug.lua), against small fakes of both mods' APIs (a mod's tests
-- never use another mod's folder) and of main.lua's readers.
--
-- No ROM.  The real game is the driver's (tests/drivers/agenda.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Agenda = require("mods.gleaming_daily.src.Agenda")
local Debug = require("mods.gleaming_daily.src.Debug")
local Missions = require("mods.gleaming_daily.src.Missions")
local Market = require("mods.gleaming_daily.src.Market")

-- ------------------------------------------------------------ the fakes

local function fakeAgenda()
  local a = { API = 1, entries = {}, order = {} }
  function a.add(spec)
    a.entries[spec.id] = spec
    a.order[#a.order + 1] = spec.id
    return true
  end
  return a
end

local ctx = {
  place = function(map) return ({ ROUTE_29 = "Route 29", ROUTE_30 = "Route 30", ROUTE_31 = "Route 31",
    ROUTE_32 = "Route 32", ROUTE_33 = "Route 33" })[map] end,
  species = function(id) return ({ SNORLAX = "Snorlax", PINECO = "Pineco" })[id] end,
}

local state
local function reset()
  state = {
    day = 42, told = true, alphaGone = false, wandererDone = false, redBeaten = true,
    gift = true, giftWaiting = true, open = true,
    outbreak = { day = 42, species = "SNORLAX", map = "ROUTE_29" },
    weather = { ROUTE_30 = "rain", ROUTE_31 = "sun", ROUTE_32 = "rain" },
    alpha = { day = 42, species = "PINECO", level = 20, map = "ROUTE_33", x = 5, y = 6 },
    wanderer = { map = "ROUTE_32", x = 3, y = 4, classRow = { class = "SAGE" } },
    challenger = { map = "INDIGO_PLATEAU_POKECENTER_1F", x = 6, y = 4, streak = 3 },
    record = { streak = 3, best = 7 },
    missions = { rows = {
      { kind = "trainers", n = 3 }, { kind = "steps", n = 500 }, { kind = "catch", n = 2, done = true },
    } },
    counts = { trainers = 1, steps = 500, catch = 0 },
    market = { rows = { { item = "FIRE_STONE" }, { item = "PP_UP" } }, sold = { PP_UP = true } },
    calls = {},
  }
end
reset()

local d = {
  Missions = Missions, Market = Market,
  today = function() return state.day end,
  outbreak = function() return state.outbreak end,
  outbreakTold = function() return state.told end,
  weather = function() return state.weather end,
  alpha = function() return state.alpha end,
  alphaGone = function() return state.alphaGone end,
  wanderer = function() return state.wanderer end,
  wandererDone = function() return state.wandererDone end,
  challenger = function() return state.challenger end,
  challengerRecord = function() return state.record end,
  redBeaten = function() return state.redBeaten end,
  missions = function() return state.missions end,
  missionProgress = function(row) return state.counts[row.kind] or 0 end,
  market = function() return state.market end,
  marketOpen = function() return state.open end,
  giftOn = function() return state.gift end,
  giftWaiting = function() return state.giftWaiting end,
  className = function(id) return id == "SAGE" and "SAGE" or tostring(id) end,
  itemName = function(id) return (id:gsub("_", " ")) end,
  groundCell = function() return { x = 2, y = 2 } end,
  alphaAgain = function() state.calls[#state.calls + 1] = "alphaAgain" end,
  wandererAgain = function() state.calls[#state.calls + 1] = "wandererAgain" end,
  setRedBeaten = function(v) state.redBeaten = v end,
  addStreak = function(n) state.record.streak = state.record.streak + n end,
  challengerAgain = function() state.calls[#state.calls + 1] = "challengerAgain" end,
  finishMissions = function() state.calls[#state.calls + 1] = "finishMissions" end,
  restock = function() state.market.sold = {} end,
  giftAgain = function() state.giftWaiting = true end,
}

-- ------------------------------------------------------------ registering

T.check(not Agenda.register(nil, d), "no agenda, nothing added")
T.check(not Agenda.register({ API = 2, add = function() end }, d), "another API, nothing added")
local a = fakeAgenda()
T.check(Agenda.register(a, d), "the agenda answers")
for _, id in ipairs({ "today", "best", "marks", "news", "call_wanderer", "call_challenger", "call_market" }) do
  T.check(a.entries["gleaming_daily." .. id], id .. " added")
end
for i = 1, #Agenda.GUIDE do T.check(a.entries["gleaming_daily.guide" .. i], "guide " .. i .. " added") end
for _, id in ipairs(a.order) do
  T.check(id:find("^gleaming_daily%.") ~= nil, id .. ": the mod's own id")
  local e = a.entries[id]
  T.check(({ row = true, mark = true, news = true, guide = true, call = true })[e.kind], id .. ": a kind")
end

-- ------------------------------------------------------------ texts fit

-- 18 glyphs a line (the text box's width).
local function fits(text, label)
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    local glyphs = line:gsub("\195\169", "e"):gsub("\194\165", "Y")
    T.check(#glyphs <= 18, ("%s: %q fits 18"):format(label, line))
  end
end
for _, g in ipairs(Agenda.GUIDE) do
  T.check(type(g[1]) == "string" and #g[2] > 0, g[1] .. ": a title and pages")
  for _, page in ipairs(g[2]) do fits(page, g[1]) end
end
for name, lines in pairs(Agenda.CALLS) do
  for _, line in ipairs(lines) do fits(line, "call " .. name) end
end

-- ------------------------------------------------------------ today

local rows = a.entries["gleaming_daily.today"].rows(ctx)
local byTitle = {}
for _, r in ipairs(rows) do
  byTitle[r.title] = r
  T.check(type(r.title) == "string" and r.icon, "a row has a title and an icon")
end
T.eq(rows[1].title, "Outbreak", "the outbreak first")
T.eq(byTitle.Outbreak.detail, "Snorlax - Route 29", "the outbreak's species and route")
T.eq(byTitle.Outbreak.map, "ROUTE_29", "A opens its route")
T.same(byTitle.Rain.names, { "Route 30", "Route 32" }, "two routes with rain")
T.same(byTitle.Sunlight.names, { "Route 31" }, "one with sun")
T.eq(byTitle.Alpha.detail, "Pineco Lv20 - Route 33", "the alpha")
T.eq(byTitle.Alpha.done, nil, "the alpha still waits")
T.eq(byTitle.Wanderer.detail, "Sage - Route 32", "the wanderer, in mixed case")
T.eq(Agenda.mixed("Catch GRASS"), "Catch Grass", "a type in mixed case")
T.eq(Agenda.mixed("COOLTRAINER_M"), "Cooltrainer m", "underscores out")
T.eq(byTitle.Challenger.detail, "Streak 3", "the challenger's streak")
local stars = 0
for _, r in ipairs(rows) do
  if r.icon == "star" then
    stars = stars + 1
    T.check(r.progress and r.progress[2] > 0, r.title .. ": a bar")
  end
end
T.eq(stars, 3, "three missions")
T.same(byTitle.Market.names, { "FIRE STONE" }, "what is left at the market")
T.eq(byTitle["Mystery Gift"].detail, "Your room's PC", "the gift waits")

state.told, state.alphaGone, state.wandererDone, state.giftWaiting = false, true, true, false
state.market.sold.FIRE_STONE = true
rows = Agenda.today(ctx, d)
byTitle = {}
for _, r in ipairs(rows) do byTitle[r.title] = r end
T.eq(byTitle.Outbreak, nil, "no outbreak before Oak tells it")
T.eq(byTitle.Alpha.done, true, "a gone alpha, ticked")
T.eq(byTitle.Wanderer.done, true, "a beaten wanderer, ticked")
T.eq(byTitle.Market.done, true, "a sold-out market, ticked")
T.eq(byTitle["Mystery Gift"].detail, "Taken today", "the gift taken")
state.open, state.gift = false, false
state.alpha, state.wanderer, state.challenger, state.missions = nil, nil, nil, nil
rows = Agenda.today(ctx, d)
for _, r in ipairs(rows) do
  T.check(r.icon == "rain" or r.icon == "sun", r.title .. ": only the weather on a quiet day")
end
reset()

-- ------------------------------------------------------------ you, marks, news

local best = a.entries["gleaming_daily.best"].rows(ctx)
T.eq(best and best.count, 7, "the best streak on the You page")
state.redBeaten = false
T.eq(a.entries["gleaming_daily.best"].rows(ctx), nil, "no best before Red")
reset()

local marks = a.entries["gleaming_daily.marks"].marks(ctx)
local icons = {}
for _, m in ipairs(marks) do icons[m.map] = m.icon end
T.eq(icons.ROUTE_29, "outbreak", "the outbreak's mark")
T.eq(icons.ROUTE_30, "rain", "a rain mark")
T.eq(icons.ROUTE_31, "sun", "a sun mark")
T.eq(icons.ROUTE_33, "alpha", "the alpha's mark")
T.eq(icons.ROUTE_32, "wanderer", "the wanderer's mark (over the rain)")
state.alphaGone, state.told = true, false
icons = {}
for _, m in ipairs(Agenda.marks(ctx, d)) do icons[m.map] = m.icon end
T.eq(icons.ROUTE_33, nil, "no mark for a gone alpha")
T.eq(icons.ROUTE_29, nil, "no mark for an untold outbreak")
reset()

local news = a.entries["gleaming_daily.news"].lines(ctx)
T.eq(#news, 4, "the outbreak and three weather lines")
T.eq(news[1], "Snorlax are out\nin numbers on\vRoute 29!", "the outbreak's line")
T.eq(news[2], "Rain today on\nRoute 30.", "a rain line")
T.eq(news[3], "Sunshine today on\nRoute 31.", "a sun line")

-- ------------------------------------------------------------ calls

T.check(a.entries["gleaming_daily.call_wanderer"].when(ctx), "the wanderer's call once one waits")
state.wanderer, state.challenger = nil, nil
T.check(not a.entries["gleaming_daily.call_wanderer"].when(ctx), "no call before")
T.check(not a.entries["gleaming_daily.call_challenger"].when(ctx), "no challenger call before")
state.open = false
T.check(not a.entries["gleaming_daily.call_market"].when(ctx), "no market call while closed")
reset()

-- ------------------------------------------------------------ the debug tab

local api = { pages = {} }
function api.addPage(page) api.pages[page.id] = page return page end
Debug.register(api, d)
local page = api.pages.gleaming_daily
T.check(page and page.title == "Daily", "the Daily tab")
local said, touched, warps = {}, 0, {}
local world = { warpToMapId = function(_, map, x, y) warps[#warps + 1] = { map, x, y } end }
local dctx = {
  game = { world = world },
  say = function(text) said[#said + 1] = text end,
  touch = function() touched = touched + 1 end,
}
local byLabel = {}
for _, r in ipairs(page.rows(dctx)) do byLabel[r.label] = r end
local function value(label)
  local v = byLabel[label].value
  if type(v) == "function" then return v(dctx) end
  return v
end
T.eq(value("Day"), "42", "today's number")
T.eq(value("Outbreak"), "SNORLAX ROUTE_29", "the outbreak")
T.eq(value("Alpha"), "PINECO 20 ROUTE_33", "the alpha")
T.eq(value("Wanderer"), "SAGE ROUTE_32", "the wanderer")
T.eq(value("Red beaten"), "yes", "Red beaten")
T.eq(value("Challenger"), "streak 3  best 7", "the challenger's record")
T.eq(value("Missions"), "2 of 3 done", "two missions done")
T.eq(value("Market"), "1 of 2 left", "one left at the market")
T.eq(value("Gift again"), "waiting", "the gift waits")

byLabel.Alpha.action(dctx)
T.same(warps[1], { "ROUTE_33", 5, 8 }, "A goes two cells below the alpha")
byLabel.Wanderer.action(dctx)
T.same(warps[2], { "ROUTE_32", 3, 5 }, "a cell below the wanderer")
byLabel.Outbreak.action(dctx)
T.same(warps[3], { "ROUTE_29", 2, 2 }, "to the outbreak's grass")
byLabel["Red beaten"].action(dctx)
T.eq(state.redBeaten, false, "Red beaten switched off")
byLabel["Streak +5"].action(dctx)
T.eq(state.record.streak, 8, "five more defenses")
byLabel.Market.action(dctx)
T.eq(next(state.market.sold), nil, "restocked")
for _, label in ipairs({ "Alpha again", "Wanderer again", "Challenger again", "Missions" }) do
  byLabel[label].action(dctx)
end
T.same(state.calls, { "alphaAgain", "wandererAgain", "challengerAgain", "finishMissions" }, "the again rows")
T.check(touched >= 9, "every change backs the save up first")
state.alpha = nil
local before = #warps
byLabel.Alpha.action(dctx)
T.eq(#warps, before, "no alpha, no warp")
T.eq(said[#said], "Nothing today", "says so")
T.eq(value("Alpha"), "none", "no alpha shown as none")
reset()

T.finish("gleaming_daily agenda and debug")
