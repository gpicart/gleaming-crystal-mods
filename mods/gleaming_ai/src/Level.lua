-- Which trainer AI plays a battle (docs/dev/ai-scaling-difficulty-plan.md).
--
-- CRYSTAL is the game's own AI, untouched.  IMPROVED fixes plain mistakes
-- for every trainer.  SHARP is IMPROVED plus the Hard and Ultra tactics.
-- Each level contains the one before it, so a level is a number and "at
-- least IMPROVED" is a comparison.
--
-- Wild Pokemon, the Battle Tower and link battles get Crystal's AI,
-- whatever the option says, except the wild battles src/Wild.lua marks
-- (the day's alpha; the one-off legendaries on SHARP).
local Level = {}

Level.CRYSTAL, Level.IMPROVED, Level.SHARP = "crystal", "improved", "sharp"
Level.ORDER = { Level.CRYSTAL, Level.IMPROVED, Level.SHARP }

-- The option's label for the game's own AI: CRYSTAL on Crystal, ORIGINAL on
-- Gold and Silver (gen1recomp's GameVersion id).
function Level.originalLabel(version)
  if version == "gold" or version == "silver" then return "ORIGINAL" end
  return "CRYSTAL"
end
Level.DEFAULT = Level.IMPROVED

local RANK = {}
for i, id in ipairs(Level.ORDER) do RANK[id] = i end

-- A stored option value, or anything else, as one of the three levels.
function Level.normalize(value)
  if RANK[value] then return value end
  return Level.DEFAULT
end

function Level.rank(value) return RANK[Level.normalize(value)] end

-- True when `value` is `level` or above it.
function Level.atLeast(value, level) return Level.rank(value) >= Level.rank(level) end

-- The battles this mod never touches.
function Level.exempt(battle)
  if type(battle) ~= "table" then return true end
  if battle.wild or not battle.trainer then return true end
  if battle.inBattleTowerBattle then return true end
  if battle.link or battle.linkBattle then return true end
  return false
end

-- The level that plays `battle`: the player's choice, raised by what other
-- mods ask for (each `requests[i](battle)` answers a level or nil; the
-- difficulty mod asks for SHARP on Hard and Ultra).  Crystal's for the
-- battles in Level.exempt, unless `wild` (src/Wild.lua) is given and marks
-- a wild battle: `wild.kind(battle)` names it and `wild.level` says which
-- levels play it.
function Level.of(battle, chosen, requests, wild)
  local kind = wild and type(battle) == "table" and battle.wild and wild.kind(battle) or nil
  if not kind and Level.exempt(battle) then return Level.CRYSTAL end
  local best = Level.normalize(chosen)
  for _, ask in ipairs(requests or {}) do
    local ok, wanted = pcall(ask, battle)
    if ok and RANK[wanted] and RANK[wanted] > RANK[best] then best = wanted end
  end
  if kind then return wild.level(kind, best, Level) or Level.CRYSTAL end
  return best
end

return Level
