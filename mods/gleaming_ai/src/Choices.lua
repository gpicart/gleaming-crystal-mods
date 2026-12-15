-- The two hooks of PR 3 (src/Clauses.lua and src/Switches.lua say what
-- they decide).  They run inside PR 2's (src/Moves.lua): by the time they
-- are called the moves that cannot work are already out of the list and a
-- Pokemon with nothing that works has already been switched.
--
-- battle.enemy_action: a knock-out in hand is taken; otherwise the moves
-- that are not for now are taken out of the list Crystal's AI scores (or
-- picks from at random, for a class with no AI flags).  When that would
-- leave nothing the list stays as PR 2 left it.
--
-- battle.enemy_switch_or_item: Crystal's switch and item, with PR 3's
-- guards in front.
local BASE = (...):gsub("%.Choices$", "")
local Works = require(BASE .. ".Works")
local Clauses = require(BASE .. ".Clauses")
local Switches = require(BASE .. ".Switches")
local Record = require(BASE .. ".Record")
local Moves = require(BASE .. ".Moves")

local Choices = {}

Choices.PRIORITY = 50

-- Kept with PR 2's in one table, which the simulator prints and resets.
Choices.stats = Moves.stats
Choices.stats.finished, Choices.stats.notNow, Choices.stats.held = 0, {}, Switches.stats
Choices.stats.items = Switches.itemStats

local function count(reason)
  Choices.stats.notNow[reason] = (Choices.stats.notNow[reason] or 0) + 1
end

function Choices.actionHook(enabled)
  return function(next, battle)
    if not enabled(battle) or Works.locked(battle) then return next(battle) end
    local r = Record.of(battle)
    Record.settle(r)
    local enemy = battle.enemy
    local moves = Works.usable(battle, enemy)
    if #moves == 0 then return next(battle) end
    local c = Clauses.context(battle, moves)
    local ok, gone = Clauses.split(c)
    if #ok == 0 then ok, gone = moves, {} end
    for _, g in ipairs(gone) do count(g.reason) end
    c.moves = ok
    local finisher = Clauses.finisher(c)
    if finisher then
      Choices.stats.finished = Choices.stats.finished + 1
      return finisher
    end
    if #gone == 0 then return next(battle) end
    local own = rawget(battle, "usableMoves")
    local method = battle.usableMoves
    battle.usableMoves = function(self, mon)
      if mon == enemy then return ok end
      return method(self, mon)
    end
    local done, chosen = pcall(next, battle)
    battle.usableMoves = own
    if not done then error(chosen, 0) end
    return chosen
  end
end

-- `sharp(battle)`: SHARP's switch rules too (src/Sharp.lua).
function Choices.switchHook(enabled, sharp)
  return function(next, battle)
    if not enabled(battle) then return next(battle) end
    return Switches.decide(battle, sharp and sharp(battle) or false)
  end
end

return Choices
