-- The stats formula with IVs: `Mon.stats(baseStats, dvs, level, statExp)`
-- (src/battle/gen2/Mon.lua) is the one place every Gen 2 stat is worked out
-- (level-up, evolution, vitamins, the boxes, the battle's own copy), and no
-- public hook reaches it, so it is wrapped (permission engine_internals).
--
-- A table of IVs (src/Ivs.lua) takes each IV where Crystal takes twice the
-- DV.  The training term is not worked out here: the engine's own function
-- is asked for it, with nothing else in the sum (base 0, DVs 0, level 100,
-- where the formula is the term + 5, and + 110 for HP).  So whatever reads
-- `statExp` (Crystal's stat experience, or gleaming_evs's EVs, wrapped inside
-- or outside this one) gives the same term as it does without this mod.
--
-- Crystal's DVs, or no table at all, go to the original as they are.
local Stats = {}

local ZERO_BASE = { hp = 0, attack = 0, defense = 0, speed = 0, specialAttack = 0, specialDefense = 0 }
local ZERO_DVS = { attack = 0, defense = 0, speed = 0, special = 0 }

-- The six training terms the engine's formula adds for `statExp`.
function Stats.terms(original, statExp)
  local probe = original(ZERO_BASE, ZERO_DVS, 100, statExp)
  local terms = {}
  for key, v in pairs(probe) do terms[key] = math.max(0, v - 5) end
  terms.hp = math.max(0, probe.hp - 110)
  return terms
end

function Stats.install(Patch, Mon, Ivs)
  return Patch.wrap(Mon, "stats", "gleaming_ivs.stats", function(original, baseStats, dvs, level, statExp)
    if not Ivs.isIvs(dvs) then return original(baseStats, dvs, level, statExp) end
    return Ivs.stats(baseStats, Ivs.unpack(dvs), level, Stats.terms(original, statExp))
  end)
end

return Stats
