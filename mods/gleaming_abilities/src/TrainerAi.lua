-- Trainers and Crystal's AI (docs/dev/abilities-plan.md, pull request 9).
--
-- The trainer's slot.  A trainer's Pokemon takes slot 1 or 2 from the
-- trainer (class and roster) and its place in the team, so it plays the same
-- ability in every rematch.  Crystal gives every Pokemon of a class the same
-- DVs, so the DV rule alone would hand a whole team the same slot.  A slot a
-- mod already wrote (gleaming_difficulty's bosses) is kept, and so is one
-- the Pokemon carries (a link opponent's, the Battle Tower's).  Trainers
-- never get the hidden one by this rule.
--
-- The AI layer.  One small layer on Crystal's own trainer AI (an
-- `ai_classes` record, so every class that runs any AI runs it): a move the
-- player's ability makes useless is dismissed (+10, Crystal's own dismiss)
-- once the trainer has seen that ability's line in this battle.  The first
-- time it can still walk into it, as a person would.  Its own Pokemon's
-- ability it always knows (Rest under Insomnia, Self-Destruct beside Damp).
-- With gleaming_ai at IMPROVED or SHARP the layer steps aside: that mod
-- reads abilities itself (pull request 11), through `useless` and `seen`.
local Stops = require((...):gsub("%.TrainerAi$", "") .. ".Stops")
local StatusGuard = require((...):gsub("%.TrainerAi$", "") .. ".StatusGuard")
local StageGuard = require((...):gsub("%.TrainerAi$", "") .. ".StageGuard")
local Wave4 = require((...):gsub("%.TrainerAi$", "") .. ".Wave4")

local TrainerAi = {}

TrainerAi.ID = "GLEAMING_ABILITIES"
TrainerAi.DISMISS = 10

-- ------------------------------------------------------------- the slot

-- 1 or 2 from the class, the roster and the place in the team: a string
-- hash, so neighbouring places do not simply alternate.
function TrainerAi.slot(class, member, index)
  local key = tostring(class or "?") .. ":" .. tostring(member or 1) .. ":" .. tostring(index or 1)
  local h = 5381
  for i = 1, #key do h = (h * 33 + key:byte(i)) % 2147483647 end
  return math.floor(h / 7) % 2 + 1
end

-- Writes the slot on every Pokemon of a trainer's team that has none.
-- Returns how many it wrote.
function TrainerAi.assign(battle, Slot)
  local trainer = type(battle) == "table" and battle.trainer
  if battle.wild or type(trainer) ~= "table" then return 0 end
  local class = trainer.classId or trainer.class
  local member = trainer.memberId or trainer.index or 1
  local n = 0
  for i, mon in ipairs(battle.enemyParty or {}) do
    if type(mon) == "table" and not Slot.valid(mon.abilitySlot) then
      mon.abilitySlot = TrainerAi.slot(class, member, i)
      n = n + 1
    end
  end
  return n
end

-- ------------------------------------------------------- useless moves

local STATUS_OF = {
  EFFECT_SLEEP = "sleep", EFFECT_PARALYZE = "paralyze", EFFECT_POISON = "poison",
  EFFECT_TOXIC = "toxic", EFFECT_BURN = "burn",
}
local STAT_OF = {
  ATTACK = "attack", DEFENSE = "defense", SPEED = "speed", SP_ATK = "specialAttack",
  SP_DEF = "specialDefense", ACCURACY = "accuracy", EVASION = "evasion",
}
TrainerAi.STATUS_OF, TrainerAi.STAT_OF = STATUS_OF, STAT_OF

-- The stat a status move lowers on its target (EFFECT_ATTACK_DOWN,
-- EFFECT_SP_DEF_DOWN_2), or nil.  A damaging move's drop is a bonus: the
-- move is not useless for losing it.
function TrainerAi.dropOf(def)
  if (def.power or 0) > 0 or type(def.effect) ~= "string" then return nil end
  local stat = def.effect:match("^EFFECT_([A-Z_]-)_DOWN_?2?$")
  return stat and STAT_OF[stat] or nil
end

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

-- The ability of `defender` that makes `moveId` useless against it, or nil.
-- ctx: { abilityOf(b, mon), hasFlag(move, mark) }.
function TrainerAi.against(ctx, b, defender, def, moveId)
  if not (def and alive(defender)) then return nil end
  local id = ctx.abilityOf(b, defender)
  if not id then return nil end
  -- Moves stopped or drunk (Levitate, the absorbers, Soundproof...).
  local test = Stops.AGAINST[id]
  if test and Stops.aimedAtFoe(def) and test(ctx, def, moveId) then return id end
  if (def.power or 0) > 0 then
    if def.effect == "EFFECT_OHKO" and id == "STURDY" then return id end
    return nil
  end
  -- Status moves from here on.
  if id == "MAGIC_BOUNCE" and Wave4.BOUNCE[moveId] then return id end
  local status = STATUS_OF[def.effect]
  if status and StatusGuard.immune(ctx, b, defender, status) then return id end
  if (def.effect == "EFFECT_CONFUSE" or def.effect == "EFFECT_SWAGGER") and id == "OWN_TEMPO" then
    return id
  end
  local stat = TrainerAi.dropOf(def)
  if stat and (StageGuard.keeps(ctx, b, defender, stat) or StageGuard.RISE[id]) then return id end
  return nil
end

-- The user's own side: Rest it cannot sleep through, an explosion Damp
-- holds back (either side's Damp; the user always knows its own).
function TrainerAi.own(ctx, b, attacker, defender, def, moveId)
  if not def then return nil end
  if moveId ~= "REST" and def.effect ~= "EFFECT_SELFDESTRUCT" then return nil end
  local hit = Stops.own(ctx, b, attacker, defender, def, moveId)
  if not hit then return nil end
  return hit.ability, hit.mon
end

-- Runs fn() as if `attacker`'s move were running: a Mold Breaker user's
-- target reads its breakable abilities as none (src/Wave4Core.lua).
function TrainerAi.asUser(ctx, b, attacker, fn)
  if type(b) ~= "table" or ctx.abilityOf(b, attacker) ~= "MOLD_BREAKER" then return fn() end
  local before = rawget(b, "gleamingBreaker")
  b.gleamingBreaker = attacker
  local ok, a = pcall(fn)
  b.gleamingBreaker = before
  if not ok then error(a, 0) end
  return a
end

-- What makes the move useless (the ability's id), whoever holds it, or nil.
-- Does not ask whether anybody has seen it.  Either Pokemon may be on the
-- bench: nothing here reads the battle's volatile state.
function TrainerAi.useless(ctx, b, attacker, defender, moveId)
  local def = b and b.moveDef and b:moveDef(moveId)
  if not def then return nil end
  return TrainerAi.asUser(ctx, b, attacker, function()
    return (TrainerAi.own(ctx, b, attacker, defender, def, moveId))
      or TrainerAi.against(ctx, b, defender, def, moveId)
  end)
end

-- ------------------------------------------------------------- seen

-- battle -> { [mon] = { [abilityId] = true } }, filled from the lines shown.
local seen = setmetatable({}, { __mode = "k" })
TrainerAi.seenBy = seen

function TrainerAi.saw(battle, mon, id)
  if type(battle) ~= "table" or type(mon) ~= "table" or not id then return end
  local byMon = seen[battle]
  if not byMon then byMon = setmetatable({}, { __mode = "k" }); seen[battle] = byMon end
  byMon[mon] = byMon[mon] or {}
  byMon[mon][id] = true
end

-- Whether `mon`'s ability line was shown in `battle` (with `id`: that one).
function TrainerAi.seen(battle, mon, id)
  local byMon = type(battle) == "table" and seen[battle]
  local set = byMon and type(mon) == "table" and byMon[mon]
  if not set then return false end
  if id then return set[id] == true end
  return next(set) ~= nil
end

-- --------------------------------------------------------- the layer

-- ctx: { on(), abilityOf, hasFlag, current() -> battle, steps(battle) ->
-- true when another AI reads abilities itself }.
function TrainerAi.layer(ctx)
  return { kind = "layer", score = function(view, def, score)
    local b = ctx.current()
    if not (b and def and view and view.move and ctx.on()) then return score end
    if b.wild or ctx.steps(b) then return score end
    local attacker, defender, moveId = b.enemy, b.player, view.move.id
    local dismiss = TrainerAi.asUser(ctx, b, attacker, function()
      local id, holder = TrainerAi.own(ctx, b, attacker, defender, def, moveId)
      if id then return holder == attacker or TrainerAi.seen(b, holder, id) end
      id = TrainerAi.against(ctx, b, defender, def, moveId)
      return id ~= nil and TrainerAi.seen(b, defender, id)
    end)
    if dismiss then return score + TrainerAi.DISMISS end
    return score
  end }
end

function TrainerAi.install(o)
  -- The slot, before every rule reads a trainer's Pokemon (Hidden's wild
  -- roll is 1000 and only reads wild battles).
  o.events:on("battle.started", function(p)
    local b = p and p.battle
    if o.isBattle(b) then TrainerAi.assign(b, o.Slot) end
  end, 1001)
  local current
  o.events:on("battle.started", function(p) current = p and p.battle end, 1001)
  o.events:on("battle.ended", function(p)
    if p and p.battle == current then current = nil end
  end)
  o.onShown(function(b, mon, id) TrainerAi.saw(b, mon, id) end)
  o.content.ai_classes:register(TrainerAi.ID, TrainerAi.layer({
    on = o.on, abilityOf = o.abilityOf, hasFlag = o.hasFlag,
    current = function() return current end, steps = o.steps,
  }))
end

return TrainerAi
