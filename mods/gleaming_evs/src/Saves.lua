-- The player's Pokemon on EVs.  Crystal's stat experience (a table with its
-- `special` word, src/Evs.lua) becomes EVs the first time the mod sees the
-- player's Pokemon:
--
--   * when a save is loaded (a game started before the mod was installed);
--   * when the game is saved (whatever joined since: a catch, a gift, a
--     trade, a hatch, all made by the engine with Crystal's five words);
--   * when another mod asks for a Pokemon's EVs (exports.get).
--
-- A Pokemon converted with nothing trimmed keeps exactly its stats; one
-- whose six pass 510 is cut down in proportion and its stats are worked out
-- again.  Enemy and Battle Tower Pokemon are never the player's and never
-- converted.
local Saves = {}

-- Converts one Pokemon if it carries Crystal's stat experience (or none).
-- Returns true when it changed.  `data` (the game's) lets its stats be
-- worked out again; without it they are left for the next recalculation.
function Saves.convert(Evs, Mon, mon, data)
  if type(mon) ~= "table" or Evs.isEvs(mon.statExp) then return false end
  mon.statExp = Evs.fromStatExp(mon.statExp)
  -- A Pokemon in a box may carry no stats; it is worked out when read.
  if data and mon.stats ~= nil then Mon.refreshStats(mon, data) end
  return true
end

-- Every Pokemon of a save: party, boxes, both Day-Care sides, the egg.
function Saves.convertAll(Evs, Mon, save, data)
  local n = 0
  Mon.eachSaveMon(save, function(mon)
    if Saves.convert(Evs, Mon, mon, data) then n = n + 1 end
  end)
  return n
end

return Saves
