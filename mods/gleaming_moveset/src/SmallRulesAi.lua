-- The trainer AI for the small-rule moves (docs/dev/moveset-plan.md, PR 5,
-- "The trainer AI").
--
-- Each move stands on a Crystal effect, so Crystal's own layers already
-- score it as they score that effect: the set-up moves as stat raises
-- (AI_Setup, AI_Smart), the fangs as their status hit, Will-O-Wisp as a
-- status move (AI_Basic and AI_Status refuse it against a target that
-- already has one).  Two layers of our own, through the `ai_classes`
-- registry, add what those cannot see.  A layer's score is Crystal's: a
-- LOWER score wins, +10 is AIDiscourageMove.
--
--   GLEAMING_MOVESET_BASIC (runs with AI_Basic): never use a move where it
--     does nothing: Will-O-Wisp on a Fire type, a set-up move whose stats
--     are all at the top already.
--   GLEAMING_MOVESET_SMART (runs with AI_Smart): use the rules well: Hex on
--     a target with a status, Venoshock on a poisoned one, Gyro Ball when
--     slower, Foul Play on a stronger attacker, Hurricane in rain and not in
--     sun; no Draco Meteor or Close Combat when that stat is already down
--     two; no set-up below half HP.
local SmallRules = require((tostring(...):gsub("SmallRulesAi$", "SmallRules")))

local Ai = {}

local DISMISS = 10
local TOP = 6

local function hasType(types, wanted)
  for _, t in ipairs(types or {}) do
    if t == wanted then return true end
  end
  return false
end

-- The raises of a set-up move (SmallRules.SELF without `hit`), each stat
-- once, including the one its Crystal effect makes.
local function raises(moveId, def)
  local rule = SmallRules.SELF[moveId]
  if not rule or rule.hit then return nil end
  local out = {}
  for _, change in ipairs(rule) do
    if change[2] > 0 then out[#out + 1] = change[1] end
  end
  local own = SmallRules.engineChange(def and def.effect)
  if own and own[2] > 0 then out[#out + 1] = own[1] end
  return out
end
Ai.raises = raises

Ai.BASIC = { kind = "layer", flag = "BASIC",
  score = function(view, def, score)
    local id = view.move and view.move.id
    if view.status == "burn" and hasType(view.defender.types, "FIRE") then
      return score + DISMISS
    end
    local stats = raises(id, def)
    if stats and #stats > 0 then
      local stages = view.context.attackerStages or {}
      for _, stat in ipairs(stats) do
        if (stages[stat] or 0) < TOP then return score end
      end
      return score + DISMISS
    end
    return score
  end }

-- The user's stat a hit lowers, for Draco Meteor and Close Combat.
local LOWERS = {}
for moveId, rule in pairs(SmallRules.SELF) do
  if rule.hit and rule[1] and rule[1][2] < 0 then LOWERS[moveId] = rule[1][1] end
end

-- Per move: (view, context, smart) -> the score change.
local BY_MOVE = {
  HEX = function(view) return view.defender.status and -1 or 0 end,
  VENOSHOCK = function(view)
    local status = view.defender.status
    return (status == "poison" or status == "toxic") and -1 or 0
  end,
  GYRO_BALL = function(_, _, smart)
    if smart.enemyFaster == nil then return 0 end
    return smart.enemyFaster and 1 or -1
  end,
  FOUL_PLAY = function(view)
    local theirs = (view.defender.stats or {}).attack or 0
    local mine = (view.attacker.stats or {}).attack or 0
    return theirs > mine and -1 or 0
  end,
}
for moveId in pairs(SmallRules.THUNDER_WEATHER) do
  BY_MOVE[moveId] = function(_, _, smart)
    if smart.weather == "rain" then return -1 end
    if smart.weather == "sun" then return 1 end
    return 0
  end
end
for moveId, stat in pairs(LOWERS) do
  BY_MOVE[moveId] = function(_, context)
    return ((context.attackerStages or {})[stat] or 0) <= -2 and 1 or 0
  end
end

Ai.SMART = { kind = "layer", flag = "SMART",
  score = function(view, def, score)
    local id = view.move and view.move.id
    local context = view.context
    local rule = BY_MOVE[id]
    if rule then return score + rule(view, context, context.smart or {}) end
    if raises(id, def) then
      local hp, maxHp = context.enemyHp, context.enemyMaxHp
      if hp and maxHp and maxHp > 0 and hp * 2 < maxHp then return score + 1 end
    end
    return score
  end }

Ai.LAYERS = {
  GLEAMING_MOVESET_BASIC = Ai.BASIC,
  GLEAMING_MOVESET_SMART = Ai.SMART,
}

return Ai
