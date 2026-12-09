-- Gleaming Party PR 4 (docs/dev/ui-plan.md): the move screens' view and
-- draw list (learn, deleter, pp, reminder) and which mode each engine list
-- gets.
--
-- gleaming_ui's kit is a small fake (tests/FakeKit.lua); the real screens
-- are the driver's (tests/drivers/moves.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_party.tests.FakeKit")
local MovesView = require("mods.gleaming_party.src.MovesView")
local MovesScreen = require("mods.gleaming_party.src.MovesScreen")
local Patch = require("mods.gleaming_party.src.Patch")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end

local data = {
  moves = {
    TACKLE = { name = "TACKLE", type = "NORMAL", power = 35, accuracy = 95, pp = 35,
      description = "A full-body<NEXT>charge." },
    LEER = { name = "LEER", type = "NORMAL", power = 0, accuracy = 100, pp = 30, description = "Lowers DEFENSE." },
    EMBER = { name = "EMBER", type = "FIRE", power = 40, accuracy = 100, pp = 25, description = "May burn." },
    SWIFT = { name = "SWIFT", type = "NORMAL", power = 60, accuracy = 100, pp = 20, effect = "EFFECT_ALWAYS_HIT" },
  },
}
local mon = { species = "QUILAVA", nickname = "QUILAVA", level = 20 }
local known = { { id = "TACKLE", pp = 10 }, { id = "LEER", pp = 30 } }

-- ------------------------------------------------------------ the view

do
  local view = MovesScreen.view(data, { mode = "learn", mon = mon, list = known, cursor = 2, newMove = "EMBER" })
  T.eq(view.nickname .. "/" .. view.level, "Quilava/20", "the name in mixed case and the level")
  T.eq(#view.moves, 4, "four slots")
  T.eq(view.moves[3], false, "an empty slot")
  T.eq(view.moves[1].pp .. "/" .. view.moves[1].name, "10/Tackle", "a known move keeps its PP")
  T.eq(view.newMove.id .. "/" .. view.newMove.pp .. "/" .. view.newMove.maxPp, "EMBER/25/25", "the new move, PP full")
  local reminder = MovesScreen.view(data, { mode = "reminder", mon = mon, list = { "TACKLE", "LEER", "EMBER", "SWIFT",
    "TACKLE", "LEER" }, cursor = 3, offset = 1 })
  T.eq(#reminder.moves, 6, "the reminder keeps the whole list")
  T.eq(reminder.moves[4].accuracy, nil, "a move that never misses")
end

-- ------------------------------------------------------------ the draw list

do
  local view = MovesScreen.view(data, { mode = "learn", mon = mon, list = known, cursor = 2, newMove = "EMBER" })
  local list = MovesView.layout(kit, view)
  T.check(find(list, function(d) return d.tile == "Learn" end), "learn: the green tile")
  T.check(find(list, function(d) return d.small == "Forget which?" end), "learn: the prompt")
  T.check(find(list, function(d) return d.new end) and find(list, function(d) return d.plus end),
    "learn: the new move's green row with a +")
  T.check(find(list, function(d) return d.call == "text" and d.text == "Ember" end), "learn: the new move's name")
  T.check(find(list, function(d) return d.row == 2 end), "learn: the cursor's row lit")
  T.check(find(list, function(d) return d.small == "Lowers DEFENSE." end), "learn: the picked move's description")

  view.mode = "deleter"
  list = MovesView.layout(kit, view)
  T.check(find(list, function(d) return d.tile == "Forget" end), "deleter: the red tile")
  T.check(find(list, function(d) return d.small == "A Forget" end), "deleter: the hint")
  T.check(not find(list, function(d) return d.new end), "deleter: no new move")

  view.mode = "pp"
  list = MovesView.layout(kit, view)
  T.check(find(list, function(d) return d.tile == "PP" end)
    and find(list, function(d) return d.small == "A Restore" end),
    "pp: the tile and the hint")

  local reminder = MovesScreen.view(data, { mode = "reminder", mon = mon, list = { "TACKLE", "LEER", "EMBER", "SWIFT",
    "TACKLE", "LEER", "EMBER" }, cursor = 3, offset = 1 })
  list = MovesView.layout(kit, reminder)
  T.check(find(list, function(d) return d.small == "3/7" end), "reminder: the counter")
  T.eq(count(list, function(d) return d.call == "text" end), 5, "reminder: five rows")
  T.check(find(list, function(d) return d.small == "PP 25" end), "reminder: the full PP")
  T.check(find(list, function(d) return d.arrow == "up" end) and find(list, function(d) return d.arrow == "down" end),
    "reminder: arrows both ways")
  T.check(find(list, function(d) return d.row == 2 end), "reminder: the cursor in view")
  reminder.offset = 0
  list = MovesView.layout(kit, reminder)
  T.check(not find(list, function(d) return d.arrow == "up" end), "reminder at the top: no up arrow")
end

-- ------------------------------------------------------------ the modes

do
  local MoveDeleter = setmetatable({}, { __index = require("src.ui.gen2.MoveDeleter") })
  MoveDeleter.new = function(_, opts)
    return { forget = opts.layout == "forget", mon = opts.mon, list = {}, row = 1 }
  end
  MoveDeleter.draw = function() end
  package.loaded["src.ui.gen2.MoveDeleter"] = MoveDeleter
  local ForgetMoveList = { draw = function() end }
  package.loaded["src.ui.gen2.ForgetMoveList"] = ForgetMoveList
  local World = { chooseMoveToDelete = function(_, m) return MoveDeleter.new(nil, { mon = m }) end }
  package.loaded["src.world.gen2.World"] = World
  local Game2 = { learnMoveOn = function(_, m, _, onDone)
    local list = MoveDeleter.new(nil, { mon = m, layout = "forget" })
    onDone(true)
    return list
  end }
  package.loaded["src.core.Game2"] = Game2
  package.loaded["src.ui.gen2.BattleState"] = {}
  MovesScreen.install(Patch, kit, function() return true end, nil, nil)
  T.eq(World:chooseMoveToDelete(mon).gleamingMode, "deleter", "the Move Deleter's list: deleter")
  local learned
  local forget = Game2:learnMoveOn(mon, "EMBER", function(done) learned = done end)
  T.eq(forget.gleamingMode .. "/" .. tostring(forget.gleamingNew), "learn/EMBER", "a fifth move: learn, with the move")
  T.eq(learned, true, "the caller's onDone still runs")
  T.eq(MovesScreen.learning, nil, "learning is cleared once done")
  local pp = MoveDeleter.new(nil, { mon = mon })
  T.eq(pp.gleamingMode, "pp", "any other list: pp")
  T.eq(pp.isOpaque, true, "drawn over the whole screen")
end

T.finish("gleaming_party moves")
