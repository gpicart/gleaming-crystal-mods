-- The stats formula with EVs: `Mon.stats(baseStats, dvs, level, statExp)`
-- (src/battle/gen2/Mon.lua) is the one place every Gen 2 stat is worked out
-- (level-up, evolution, vitamins, the boxes, the battle's own copy), and no
-- public hook reaches it, so it is wrapped (permission engine_internals).
--
-- A table of EVs (src/Evs.lua: six keys, no `special`) is handed to
-- Crystal's own formula as each EV squared, which that formula reads as
-- floor(EV / 4): the modern term, with Crystal's DVs and HP DV untouched.
-- Crystal's stat experience, or no table at all, goes to the original as it
-- is.
local Stats = {}

function Stats.install(Patch, Mon, Evs)
  return Patch.wrap(Mon, "stats", "gleaming_evs.stats", function(original, baseStats, dvs, level, statExp)
    if Evs.isEvs(statExp) then statExp = Evs.forFormula(statExp) end
    return original(baseStats, dvs, level, statExp)
  end)
end

return Stats
