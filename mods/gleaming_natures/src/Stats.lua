-- The stats formula with natures: `Mon.stats(baseStats, dvs, level, statExp)`
-- (src/battle/gen2/Mon.lua) is the one place every Gen 2 stat is worked out
-- (level-up, evolution, vitamins, the boxes, the battle's own copy), and no
-- public hook reaches it, so it is wrapped (permission engine_internals).
--
-- The nature comes last, on the finished stats (src/Natures.lua), whatever
-- worked them out: Crystal's formula, or Gleaming IVs' and Gleaming EVs'
-- own.  So this wrap is put on when every mod has loaded (main.lua,
-- `game.ready`), OUTSIDE theirs: Gleaming IVs does not call the function it
-- wraps for a table on IVs, and a nature wrapped inside it would be skipped.
local Stats = {}

function Stats.install(Patch, Mon, Natures)
  return Patch.wrap(Mon, "stats", "gleaming_natures.stats", function(original, baseStats, dvs, level, statExp)
    return Natures.apply(original(baseStats, dvs, level, statExp), dvs)
  end)
end

return Stats
