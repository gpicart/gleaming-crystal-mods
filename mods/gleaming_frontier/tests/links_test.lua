-- Gleaming Frontier PRs 8 and 9 (docs/dev/frontier-plan.md): the rows on
-- Gleaming Records (src/Records.lua), the entries in Gleaming Agenda's
-- registry (src/Agenda.lua) and the Frontier tab of the debug menu
-- (src/Debug.lua), against small fakes of those mods' APIs (a mod's tests
-- never use another mod's folder) and of main.lua's readers.
--
-- No ROM.  The real game is the driver's (tests/drivers/links.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Records = require("mods.gleaming_frontier.src.Records")
local Agenda = require("mods.gleaming_frontier.src.Agenda")
local Debug = require("mods.gleaming_frontier.src.Debug")
local Run = require("mods.gleaming_frontier.src.Run")
local Bosses = require("mods.gleaming_frontier.src.Bosses")
local Hall = require("mods.gleaming_frontier.src.annex.Hall")
local Arcade = require("mods.gleaming_frontier.src.annex.Arcade")
local R = Run.R
local Cup = require("mods.gleaming_frontier.src.cup.Cup")
local Steward = require("mods.gleaming_frontier.src.cup.Steward")

-- ------------------------------------------------------------ the fakes

local state
local function reset()
  state = { bp = 120, run = {}, hall = Hall.state({}), arcade = Arcade.state({}), sail = false, kris = false,
    warps = {}, cupStore = {}, cupOpen = false, cupRule = nil, cupRival = nil }
  R.state(state.run)
end
reset()

local d = {
  R = R, Bosses = Bosses, Hall = Hall, Arcade = Arcade,
  MAX_BP = 9999, MAX_ARCADE = Arcade.MAX_STREAK,
  LOBBY = Run.LOBBY, HALL = Run.HALL, AT = Run.AT,
  count = function() return state.bp end,
  setCount = function(n) state.bp = n end,
  run = function() return R.state(state.run) end,
  hall = function() return Hall.state(state.hall) end,
  arcade = function() return Arcade.state(state.arcade) end,
  saveHall = function(s) state.hall = s end,
  saveArcade = function(s) state.arcade = s end,
  types = function() return Hall.types(false) end,
  hasKris = function() return state.kris end,
  canSail = function() return state.sail end,
  warp = function(map, x, y) state.warps[#state.warps + 1] = { map, x, y } end,
}
-- The weekly cup's exports (src/cup/Install.lua) on a fake store.
local CUP_DAY = Cup.civilDays(2026, 12, 14)
local cupStore = { get = function(_, k) return state.cupStore[k] end,
  set = function(_, k, v) state.cupStore[k] = v end }
d.cup = {
  Cup = Cup, Steward = Steward,
  day = function() return CUP_DAY end,
  open = function() return state.cupOpen end,
  record = function() return Cup.record(cupStore) end,
  rule = function() return state.cupRule or Cup.rule(CUP_DAY) end,
  debug = {
    debugRule = function() return state.cupRule end,
    setRule = function(r) state.cupRule = r end,
    debugRival = function() return state.cupRival end,
    setRival = function(v) state.cupRival = v end,
    rivalIn = function() return state.cupRival == true end,
    clearEntry = function()
      local r = Cup.record(cupStore)
      r.week = nil
      Cup.save(cupStore, r)
    end,
  },
}

-- ------------------------------------------------------------ records

do
  local rows = {}
  local r = { register = function(row) rows[#rows + 1] = row return true end }
  T.eq(Records.register(nil, d), 0, "no records mod, no rows")
  T.eq(Records.register(r, d), 4, "four rows")
  for _, row in ipairs(rows) do
    T.check(row.key:find("^gleaming_frontier%.") ~= nil, row.key .. ": the mod's own key")
    T.check(#row.label <= 12, row.label .. ": fits the RECORDS page beside a number")
    T.eq(row.value(), "0", row.label .. ": 0 before anything")
  end
  local s = d.run()
  s.best = 7
  state.hall.record = 12
  state.arcade.record = 5
  T.eq(rows[1].value(), "7", "the tower's best floor")
  T.eq(rows[2].value(), "12", "the Hall's best streak")
  T.eq(rows[3].value(), "5", "the Arcade's best streak")
  Cup.won(cupStore, "LITTLE")
  T.eq(rows[4].value(), "1", "the cups won")
  reset()
end

-- ------------------------------------------------------------ agenda

local function fakeAgenda()
  local a = { API = 1, entries = {}, order = {} }
  function a.add(spec)
    a.entries[spec.id] = spec
    a.order[#a.order + 1] = spec.id
    return true
  end
  return a
end

T.check(not Agenda.register(nil, d), "no agenda, nothing added")
T.check(not Agenda.register({ API = 2, add = function() end }, d), "another API, nothing added")
local a = fakeAgenda()
T.check(Agenda.register(a, d), "the agenda answers")
for _, id in ipairs({ "today", "you", "call_isle" }) do
  T.check(a.entries["gleaming_frontier." .. id], id .. " added")
end
for i = 1, #Agenda.GUIDE do T.check(a.entries["gleaming_frontier.guide" .. i], "guide " .. i .. " added") end

-- 18 glyphs a line (the text box's width).
local function fits(text, label)
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    local glyphs = line:gsub("\195\169", "e")
    T.check(#glyphs <= 18, ("%s: %q fits 18"):format(label, line))
  end
end
for _, g in ipairs(Agenda.GUIDE) do
  T.check(type(g[1]) == "string" and #g[2] > 0, g[1] .. ": a title and pages")
  for _, page in ipairs(g[2]) do fits(page, g[1]) end
end
for _, line in ipairs(Agenda.CALL) do fits(line, "the call") end

do
  local today = a.entries["gleaming_frontier.today"]
  T.eq(#today.rows({}), 0, "nothing saved, nothing today")
  R.start(state.run, false, 99)
  local s = d.run()
  s.floor, s.bp = 4, 12
  state.hall.active = { battle = 3 }
  state.arcade.active = { battle = 5 }
  local rows = today.rows({})
  T.eq(#rows, 3, "a run, a Hall and an Arcade challenge")
  T.eq(rows[1].title, "Trial Isle run", "the run first")
  T.eq(rows[1].detail, "Floor 4 - 12 BP", "its floor and points")
  T.eq(rows[1].map, "GLEAMING_TRIAL_ISLE", "A opens the island")
  T.same(rows[2].progress, { 3, Hall.BATTLES }, "the Hall's battles")
  T.same(rows[3].progress, { 5, Arcade.BATTLES }, "the Arcade's battles")
  for _, r in ipairs(rows) do T.check(r.icon and r.title, r.title .. ": an icon") end
  reset()
end

do
  local you = a.entries["gleaming_frontier.you"]
  local rows = you.rows({})
  T.eq(#rows, 1, "the BP alone before any record")
  T.eq(rows[1].count, 120, "the BP count")
  d.run().best = 10
  state.hall.record, state.arcade.record = 4, 21
  rows = you.rows({})
  T.eq(#rows, 4, "and the three records")
  T.eq(rows[2].count, 10, "the best floor")
  T.eq(rows[3].count, 4, "the Hall's best streak")
  T.eq(rows[4].count, 21, "the Arcade's best streak")
  reset()
end

do
  local call = a.entries["gleaming_frontier.call_isle"]
  T.check(not call.when({}), "no call before the fourth badge")
  state.sail = true
  T.check(call.when({}), "the call once the sailor sails")
  reset()
end

-- ------------------------------------------------------------ debug

local api = { pages = {} }
local opened = {}
function api.addPage(page) api.pages[page.id] = page return page end
function api.number(opts) opened[#opened + 1] = { kind = "number", opts = opts } return true end
function api.list(opts) opened[#opened + 1] = { kind = "list", opts = opts } return true end
Debug.register(api, d)
local page = api.pages.gleaming_frontier
T.check(page and page.title == "Frontier", "the Frontier tab")
local said, touched = {}, 0
local dctx = {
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
local function lastOpened() return opened[#opened].opts end
local function pick(label)
  local o = lastOpened()
  for _, row in ipairs(o.rows) do
    if row.label == label then return o.onPick(row, dctx) end
  end
  error("no row " .. label)
end

T.eq(value("BP"), "120", "the BP")
byLabel.BP.action(dctx)
lastOpened().onSet(500, dctx)
T.eq(state.bp, 500, "the BP set")

byLabel["To Trial Isle"].action(dctx)
T.same(state.warps[1], { Run.LOBBY, Run.AT.lobbyLanding[1], Run.AT.lobbyLanding[2] }, "to the tower's lobby")

T.eq(value("Run floor"), "no run", "no run")
local n = #opened
byLabel["Run floor"].action(dctx)
T.eq(#opened, n, "no floor page without a run")
T.eq(said[#said], "Start a run first", "says so")

R.start(state.run, true, 4242)
T.eq(value("Run floor"), "1  0 BP", "a run on floor 1")
byLabel["Run floor"].action(dctx)
lastOpened().onSet(7, dctx)
local s = d.run()
T.eq(s.floor, 7, "jumped to floor 7")
T.eq(s.best, 7, "the best floor follows")
T.eq(#s.doors, 3, "floor 7's three doors")
T.same(state.warps[#state.warps], { Run.HALL, Run.AT.hallLanding[1], Run.AT.hallLanding[2] }, "to the hallway")

byLabel.Doors.action(dctx)
pick("???")
T.same(s.doors, { "mystery", "mystery", "mystery" }, "three ??? doors")
T.eq(value("Doors"), "??? ??? ???", "shown")
byLabel["??? holds"].action(dctx)
pick("VENDOR")
T.eq(s.debugMystery, "vendor", "a ??? holds the vendor")
local plan = Run.roomPlan({}, s, "mystery", 2)
T.eq(plan.kind, "vendor", "the room plan takes the pick")
T.check(plan.mystery, "still a ??? room")
byLabel["??? holds"].action(dctx)
pick("ROLLED")
T.eq(s.debugMystery, nil, "rolled again")

byLabel.Boss.action(dctx)
pick("PRYCE  F5")
T.eq(s.floor, 5, "a leader: floor 5")
T.same(s.doors, { "boss" }, "the boss's door")
T.eq(value("Boss"), "PRYCE", "the pick shown")
T.eq(Run.bossOf({}, s).key, "PRYCE", "the run's boss is the pick")
byLabel.Doors.action(dctx)
T.eq(said[#said], "A boss floor", "no doors to pick on a boss floor")
byLabel.Boss.action(dctx)
pick("LANCE  F10")
T.eq(s.floor, 10, "a final boss: floor 10")
T.eq(Run.bossOf({}, s).key, "LANCE", "Lance")
local sawKris = false
for _, row in ipairs(lastOpened().rows) do if row.key == "KRIS" then sawKris = true end end
T.check(not sawKris, "no Kris without Gleaming Rivals")
R.start(state.run, true, 1)
T.eq(d.run().debugBoss, nil, "a new run forgets the picks")

d.run().wins = 3
byLabel["Tower records"].action(dctx)
T.eq(d.run().wins, 0, "records cleared")

byLabel["Hall rank"].action(dctx)
pick("FIRE")
lastOpened().onSet(6, dctx)
T.eq(Hall.rank(state.hall, "FIRE"), 6, "FIRE at rank 6")
T.eq(value("Hall rank"), "1 types ranked", "one type ranked")

byLabel["Hall streak"].action(dctx)
lastOpened().onSet(30, dctx)
T.eq(state.hall.streak, 30, "the Hall's streak")
T.eq(state.hall.record, 30, "its record follows")
byLabel["Arcade streak"].action(dctx)
lastOpened().onSet(14, dctx)
T.eq(state.arcade.streak, 14, "the Arcade's streak")
T.eq(value("Arcade streak"), "14  best 14", "shown")
T.check(touched >= 10, "every change backs the save up first")

-- The weekly cup's rows.
do
  T.eq(value("Cup rule"), Cup.NAMES[Cup.rule(CUP_DAY)] .. " (week)", "the week's rule")
  byLabel["Cup rule"].action(dctx)
  pick("INVERSE")
  T.eq(state.cupRule, "INVERSE", "a rule picked")
  T.eq(value("Cup rule"), "INVERSE", "shown without (week)")
  byLabel["Cup rival"].action(dctx)
  pick("IN")
  T.eq(state.cupRival, true, "the rival forced in")
  Cup.enter(cupStore, CUP_DAY)
  T.eq(value("Cup entry"), "spent", "the entry spent")
  byLabel["Cup entry"].action(dctx)
  T.eq(value("Cup entry"), "free", "and freed")
  -- The AGENDA's row: after the Hall of Fame, until entered.
  local cupRow = function()
    for _, r in ipairs(Agenda.today({}, d)) do if r.title == "Weekly Cup" then return r end end
  end
  state.cupOpen = false
  T.check(cupRow() == nil, "no cup row before the Hall of Fame")
  state.cupOpen = true
  T.eq(cupRow().detail, "INVERSE rule", "the week's rule on Today")
  Cup.enter(cupStore, CUP_DAY)
  T.check(cupRow() == nil, "gone once entered")
  reset()
end

T.finish("gleaming_frontier records, agenda and debug")
