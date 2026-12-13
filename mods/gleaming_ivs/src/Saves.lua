-- The player's Pokemon on IVs.  Crystal's DVs (a `dvs` table without the
-- mod's mark, src/Ivs.lua) become IVs the first time the mod sees the
-- player's Pokemon:
--
--   * when a save is loaded (a game started before the mod was installed);
--   * when the game is saved (whatever joined since and was still made with
--     Crystal's DVs);
--   * when another mod asks for a Pokemon's IVs (exports.get).
--
-- IV = DV x 2 + 1, so no stat goes down, and Crystal's four keys stay the
-- DVs they were: the shiny, the gender and Unown's letter do not move.
-- Enemy and Battle Tower Pokemon are never the player's and never converted.
local Saves = {}

-- Converts one Pokemon if its table is Crystal's DVs, and gives a table on
-- IVs its marks (shiny, gender, Unown's letter: src/Identity.lua) if it has
-- none yet, as the Pokemon shows them today (Saves.stamp, set by main.lua).
-- Returns true when it changed.  A Pokemon on Crystal's DVs gets a new table
-- (a `dvs` table may be shared with the game's data, such as a scripted
-- gift's row).  `data` (the game's) lets
-- its stats be worked out again; without it they are left for the next
-- recalculation.
-- Pokemon a link lent for a battle (src/Link.lua): never converted, so both
-- games keep working out the same stats.  Weak keys.
Saves.borrowed = setmetatable({}, { __mode = "k" })

function Saves.convert(Ivs, Mon, mon, data)
  if type(mon) ~= "table" or type(mon.dvs) ~= "table" or Saves.borrowed[mon] then return false end
  -- One that came back from a trade with its record gets its IVs back
  -- (Saves.restore, set by main.lua).
  if not Ivs.isIvs(mon.dvs) and Saves.restore and Saves.restore(mon, data) then return true end
  if Ivs.hasMarks(mon.dvs) then return false end
  if not Ivs.isIvs(mon.dvs) then mon.dvs = Ivs.converted(mon.dvs) end
  if Saves.stamp then Saves.stamp(mon, data) end
  -- A Pokemon in a box may carry no stats; it is worked out when read.
  if data and mon.stats ~= nil then Mon.refreshStats(mon, data) end
  return true
end

-- Every Pokemon of a save: party, boxes, both Day-Care sides, the egg.
function Saves.convertAll(Ivs, Mon, save, data)
  local n = 0
  Mon.eachSaveMon(save, function(mon)
    if Saves.convert(Ivs, Mon, mon, data) then n = n + 1 end
  end)
  return n
end

return Saves
