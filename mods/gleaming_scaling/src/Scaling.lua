-- LEVEL SCALING and SCALE FROM for Pokemon Crystal
-- (docs/dev/ai-scaling-difficulty-plan.md, gleaming_scaling PR 1).
--
-- Gleaming Crystal's rules, written again for the original game.  Nothing
-- is stored: every number is worked out when a trainer's team is built, so
-- an option changed in the middle of a game only changes the next battle.
--
-- The reference: the floor of the mean of the three highest levels in the
-- party (SCALE FROM PARTY+BOX: the party and the boxes), eggs left out,
-- fainted Pokemon counted; with fewer than three, the mean of those there
-- are.
--
-- LEVEL SCALING:
--   OFF     Crystal's levels.
--   BOSSES  a boss's team goes up by max(0, reference + 2 - its highest).
--   ALL     and an ordinary trainer's by max(0, reference - 5 - its highest).
-- Every Pokemon of a team goes up by the same amount, at most to 100,
-- never down.  A row the trainer was given moves for keeps them; any other
-- row takes the moves of its new level, as Crystal builds it.  No
-- evolution yet (PR 2).
local Scaling = {}

Scaling.BOSS_MARGIN = 2
Scaling.TRAINER_MARGIN = -5
Scaling.MAX_LEVEL = 100

-- The option values (mod.options).
Scaling.OFF, Scaling.BOSSES, Scaling.ALL = "off", "bosses", "all"
Scaling.PARTY, Scaling.BOXES = "party", "boxes"

-- The bosses: Crystal's trainer classes (constants/trainer_constants.asm)
-- of the Johto and Kanto leaders, the Elite Four, the Champion, Red, the
-- rival (both of his classes) and Team Rocket's executives.
Scaling.BOSS_CLASSES = {
  FALKNER = true, BUGSY = true, WHITNEY = true, MORTY = true,
  CHUCK = true, JASMINE = true, PRYCE = true, CLAIR = true,
  WILL = true, KOGA = true, BRUNO = true, KAREN = true, CHAMPION = true,
  BROCK = true, MISTY = true, LT_SURGE = true, ERIKA = true,
  JANINE = true, SABRINA = true, BLAINE = true, BLUE = true,
  RED = true,
  RIVAL1 = true, RIVAL2 = true,
  EXECUTIVEM = true, EXECUTIVEF = true,
}

-- Battles that never scale: the rival's first, in Cherrygrove, before the
-- player can have a second Pokemon (one member per starter he took).  The
-- catching tutorial is a wild battle and never reaches trainer.party.
Scaling.NO_RAISE_PREFIXES = { "RIVAL1_1_" }

local floor = math.floor

function Scaling.isBoss(classId)
  return Scaling.BOSS_CLASSES[classId] == true
end

function Scaling.noRaise(memberId)
  if type(memberId) ~= "string" then return false end
  for _, prefix in ipairs(Scaling.NO_RAISE_PREFIXES) do
    if memberId:sub(1, #prefix) == prefix then return true end
  end
  return false
end

-- The reference from a list of Pokemon.
function Scaling.referenceOf(mons)
  local levels = {}
  for _, mon in ipairs(mons) do
    if type(mon) == "table" and not mon.isEgg and tonumber(mon.level) then
      levels[#levels + 1] = tonumber(mon.level)
    end
  end
  if #levels == 0 then return 0 end
  table.sort(levels, function(a, b) return a > b end)
  local n = math.min(3, #levels)
  local sum = 0
  for i = 1, n do sum = sum + levels[i] end
  return floor(sum / n)
end

-- The reference of a save: its party, and with SCALE FROM PARTY+BOX every
-- box too (save.boxes[i], lists of Pokemon).
function Scaling.reference(save, scaleFrom)
  if type(save) ~= "table" then return 0 end
  local mons = {}
  for _, mon in ipairs(save.party or {}) do mons[#mons + 1] = mon end
  if scaleFrom == Scaling.BOXES then
    for _, box in pairs(type(save.boxes) == "table" and save.boxes or {}) do
      for _, mon in pairs(type(box) == "table" and box or {}) do
        if type(mon) == "table" and mon.species then mons[#mons + 1] = mon end
      end
    end
  end
  return Scaling.referenceOf(mons)
end

function Scaling.shift(reference, highest, margin)
  return math.max(0, (reference or 0) + margin - (highest or 0))
end

-- How many levels a team goes up, or 0.
function Scaling.raiseOf(mode, boss, reference, party)
  local margin
  if boss and (mode == Scaling.BOSSES or mode == Scaling.ALL) then
    margin = Scaling.BOSS_MARGIN
  elseif not boss and mode == Scaling.ALL then
    margin = Scaling.TRAINER_MARGIN
  else
    return 0
  end
  local highest = 0
  for _, mon in ipairs(party or {}) do highest = math.max(highest, tonumber(mon.level) or 0) end
  return Scaling.shift(reference, highest, margin)
end

-- The roster row a member id names in the game's trainer data
-- (data.trainers.classes[classId].trainers[i], whose `id` is the member's
-- constant), or nil.  Teams built outside that table (the Battle Tower's)
-- name no member there, and are left alone.
function Scaling.roster(data, classId, memberId)
  local classes = data and data.trainers and data.trainers.classes
  local class = classes and classes[classId]
  if type(class) ~= "table" or type(memberId) ~= "string" then return nil end
  for _, row in pairs(class.trainers or {}) do
    if type(row) == "table" and row.id == memberId then return row.party or {} end
  end
  return nil
end

-- The whole pass on a team as Crystal built it (a list of Pokemon).
--   env.mode, env.scaleFrom   the options
--   env.save                  the player's save
--   env.rows                  the roster rows (moves given or not)
--   env.rebuild(mon, level, keepMoves)   the Pokemon at its new level
-- Returns the raise.
function Scaling.trainerParty(classId, memberId, party, env)
  if type(party) ~= "table" or #party == 0 then return 0 end
  if Scaling.noRaise(memberId) then return 0 end
  local raise = Scaling.raiseOf(env.mode, Scaling.isBoss(classId),
    Scaling.reference(env.save, env.scaleFrom), party)
  if raise <= 0 then return 0 end
  local rows = env.rows or {}
  for i, mon in ipairs(party) do
    local from = tonumber(mon.level) or 1
    local to = math.min(Scaling.MAX_LEVEL, from + raise)
    if to > from then
      local row = rows[i]
      local keepMoves = type(row) == "table" and type(row.moves) == "table" and #row.moves > 0
      env.rebuild(mon, to, keepMoves)
      mon.gleamingRaisedFrom = from
    end
  end
  return raise
end

return Scaling
