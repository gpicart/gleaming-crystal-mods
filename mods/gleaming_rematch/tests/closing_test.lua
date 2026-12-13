-- Gleaming Rematch PR 3 (docs/dev/events-plan.md): the entries in Gleaming
-- Agenda's registry and the Gleaming Debug tab, with stand-ins for both
-- mods (tests/fixtures), the mod loaded by gen1recomp's own loader.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
love = love or require("tests.love_stub")
local Agenda = require("mods.gleaming_rematch.src.Agenda")
local Debug = require("mods.gleaming_rematch.src.Debug")
local Leaders = require("mods.gleaming_rematch.src.Leaders")

local MOD = "mods/gleaming_rematch"

-- ---------------------------------------------------------- pure

T.eq(Agenda.name("LT_SURGE"), "Lt. Surge", "Lt. Surge's name")
T.eq(Agenda.name("FALKNER"), "Falkner", "a leader's name in mixed case")
T.eq(Agenda.row({ open = false, list = Leaders.LIST }), nil, "no row before the rematches open")
do
  local r = Agenda.row({ open = true, list = Leaders.LIST, days = { FALKNER = 5, BUGSY = 4 },
    ever = { FALKNER = true, BUGSY = true }, today = 5 })
  T.eq(r.title .. "/" .. r.icon, "Gym leaders/swords", "the row's title and icon")
  T.eq(#r.names, 15, "fifteen ready today")
  T.eq(r.names[1], "Bugsy", "Falkner done, Bugsy first")
  T.eq(r.progress[1] .. "/" .. r.progress[2], "2/16", "two beaten at least once")
  T.check(not r.done, "not done")
  local days = {}
  for _, row in ipairs(Leaders.LIST) do days[row[1]] = 9 end
  r = Agenda.row({ open = true, list = Leaders.LIST, days = days, ever = {}, today = 9 })
  T.check(r.done and r.detail == "All beaten today" and r.names == nil, "all done today: a tick")
end
T.eq(Debug.stateText(false, true), "Off", "row OFF")
T.eq(Debug.stateText(true, false), "After Red", "before Red")
T.eq(Debug.stateText(true, true), "Open", "open")
T.eq(Debug.leaderText("BROCK", { BROCK = 3 }, { BROCK = true }, 3), "Done today", "done today")
T.eq(Debug.leaderText("BROCK", { BROCK = 2 }, { BROCK = true }, 3), "Ready", "beaten another day")
T.eq(Debug.leaderText("BROCK", {}, {}, 3), "Never", "never beaten")

-- ---------------------------------------------------------- loaded

local function fresh()
  local data = T.fixtures.fresh()
  data.trainers = { classes = {
    FALKNER = { index = 1, name = "FALKNER", trainers = { { id = "FALKNER1", name = "FALKNER", party = {} } } },
  } }
  return data
end

do
  local data = fresh()
  local run = T.sdk.loadMods({ MOD, MOD .. "/tests/fixtures/gleaming_agenda", MOD .. "/tests/fixtures/gleaming_debug" },
    { data = data, generation = 2 })
  local l = run.loader
  l.events:emit("game.ready", { game = { data = data, save = {} } })
  local specs = l.exports.gleaming_agenda.specs
  local row, guide, call = specs["gleaming_rematch.leaders"], specs["gleaming_rematch.guide"],
    specs["gleaming_rematch.call"]
  T.check(row and row.kind == "row" and row.page == "you", "a row on the You page")
  T.check(guide and guide.kind == "guide" and guide.title == "Rematches" and #guide.pages == 3, "a GUIDE entry")
  T.check(call and call.kind == "call" and #call.lines == 2, "a call")
  T.eq(row.rows(), nil, "before Red: no row")
  T.check(not call.when(), "before Red: no call")

  local page = l.exports.gleaming_debug.pages.gleaming_rematch
  T.check(page and page.title == "Rematch", "a Rematch tab")
  local rows = {}
  for _, r in ipairs(page and page.rows or {}) do rows[r.label] = r end
  T.eq(rows["Gym rematches"].value(), "After Red", "tab: closed before Red")
  local said
  local ctx = { touch = function() end, say = function(s) said = s end }
  rows["Red beaten"].action(ctx)
  T.eq(said, "Red beaten: leaders open", "Red beaten flipped")
  T.eq(rows["Gym rematches"].value(), "Open", "tab: open")
  T.check(call.when(), "the call is due")
  local r = row.rows()
  T.eq(r and #r.names, 16, "the row: every leader ready")
  T.check(rows.Today.value():find("PC$") ~= nil, "today from the PC: " .. rows.Today.value())

  l.content.commands:get(Leaders.WON)({}, "FALKNER")
  T.eq(#row.rows().names, 15, "Falkner beaten: fifteen ready")
  T.eq(rows.Leaders.value(), "15 ready", "tab: fifteen ready")
  rows.Leaders.action(ctx)
  local list = l.exports.gleaming_debug.lists[1]
  local lr = list and list.rows() or {}
  T.eq(lr[1].label .. "/" .. lr[1].value, "Falkner/Done today", "the list: Falkner done today")
  T.eq(lr[2].value, "Never", "Bugsy never beaten")
  list.onPick(lr[1], ctx)
  local b = l.exports.gleaming_debug.battles[1]
  T.eq(b and (b.trainer.class .. "/" .. b.trainer.member), "FALKNER/2", "A: a test battle with his second team")
  list.onPick(lr[2], ctx)
  T.eq(said, "No second team", "a leader the roster lacks says so")
  rows["Reset today"].action(ctx)
  T.eq(#row.rows().names, 16, "reset: every leader ready again")
  T.eq(row.rows().progress[1], 1, "Falkner still counts as beaten once")
  run.release()
end

do
  -- Alone: nothing asked of the two mods, nothing fails.
  local data = fresh()
  local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
  run.loader.events:emit("game.ready", { game = { data = data, save = {} } })
  T.eq(run.mods.gleaming_rematch.state, "loaded", "alone: loaded and ready")
  run.release()
end

-- Gleaming Frontier: the win pays 2 BP through PAY_BP, after WON.
do
  local function find(rows, verb)
    for i, r in ipairs(rows) do if r.op == "modcommand" and r.verb == verb then return i, r end end
  end
  local rows = Leaders.script("FALKNER", 1, 99, false, Leaders.BP)
  local won = find(rows, Leaders.WON)
  local at, pay = find(rows, Leaders.PAY_BP)
  T.check(at and won and at > won, "the points come after the win is marked")
  T.eq(pay and pay.args[1], 2, "2 BP")
  T.eq(rows[at - 1].op, "opentext", "in a text box")
  T.check(find(Leaders.script("FALKNER", 1, 99, false) , Leaders.PAY_BP) == nil, "no points without the mod")
  T.check(find(Leaders.script("FALKNER", 1, 99, true, 2), Leaders.PAY_BP) == nil, "none when fought today")
end

T.finish("gleaming_rematch_closing")
