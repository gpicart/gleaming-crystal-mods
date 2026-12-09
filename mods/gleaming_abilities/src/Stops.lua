-- Wave 2 (docs/dev/abilities-plan.md, pull request 5): the abilities that
-- stop a move aimed at their holder, or drink it.
--
--   Volt Absorb, Water Absorb   an Electric / Water move aimed at it heals a
--                               quarter of its HP instead ("HP is full"
--                               when it is).
--   Lightning Rod, Sap Sipper   an Electric / Grass move aimed at it raises
--                               its Special Attack / Attack one stage.
--   Flash Fire                  a Fire move aimed at it (Will-O-Wisp too)
--                               does nothing and its own Fire moves are half
--                               again as strong until it leaves the field.
--   Levitate                    damaging Ground moves miss it.
--   Soundproof                  sound moves aimed at it do nothing (Perish
--                               Song counts for everyone else).
--   Overcoat                    powder moves do nothing (the sandstorm part
--                               is wave 3's, with every weather chip).
--   Damp                        nobody on the field can Self-Destruct or
--                               Explode; the user keeps its HP.
--   Suction Cups                Roar and Whirlwind fail.
--   Oblivious                   Attract does nothing.
--   Insomnia, Vital Spirit,
--   Leaf Guard (sun)            Rest fails.
--
-- As in the newest games the ability is asked after Protect and the turn
-- under ground or in the sky, and before accuracy: an absorbed move never
-- misses.  The charge turn of a two-turn move does not reach the target, so
-- Solar Beam is drunk on the turn it fires.
--
-- How: while a move that is stopped runs, Battle:moveDef answers a copy of
-- the move whose effect is this mod's own primary effect (Stops.EFFECT).  The
-- engine then announces the move, spends its PP and, past Protect and Fly /
-- Dig, runs that effect in place of the move's own: the ability's line and
-- what it does.  Nothing else of the move happens.
local Effects = require("src.battle.gen2.Effects")

local Stops = {}

Stops.EFFECT = "EFFECT_GLEAMING_ABILITY_STOP"

Stops.TEXT = {
  GleamingAbilityCannotUseText = "{USER} cannot use\n{STRBUF}!{PROMPT}",
  GleamingAbilityAnchorText = "{TARGET}\nanchors itself!{PROMPT}",
  GleamingAbilityFirePowerText = "{USER}'s FIRE\nmoves powered up!{PROMPT}",
}

Stops.WORKS = {
  "VOLT_ABSORB", "WATER_ABSORB", "LIGHTNING_ROD", "SAP_SIPPER", "FLASH_FIRE",
  "LEVITATE", "SOUNDPROOF", "OVERCOAT", "DAMP", "SUCTION_CUPS",
}

-- The type each absorbing ability drinks.
Stops.TYPE = {
  VOLT_ABSORB = "ELECTRIC", WATER_ABSORB = "WATER", LIGHTNING_ROD = "ELECTRIC",
  SAP_SIPPER = "GRASS", FLASH_FIRE = "FIRE",
}
Stops.HEAL = { VOLT_ABSORB = true, WATER_ABSORB = true }
Stops.RAISE = { LIGHTNING_ROD = { "specialAttack", 1 }, SAP_SIPPER = { "attack", 1 } }
Stops.NO_REST = { INSOMNIA = true, VITAL_SPIRIT = true }

-- Status moves that are aimed at the foe (the rest raise the user's stats,
-- heal it, set up the field or the weather).  Every *_DOWN effect that is
-- not a *_HIT one lowers the foe's stats, and is aimed at it too.
local FOE_STATUS = {}
for _, e in ipairs({
  "EFFECT_SLEEP", "EFFECT_PARALYZE", "EFFECT_POISON", "EFFECT_TOXIC", "EFFECT_BURN",
  "EFFECT_CONFUSE", "EFFECT_SWAGGER", "EFFECT_ATTRACT", "EFFECT_LEECH_SEED",
  "EFFECT_FORCE_SWITCH", "EFFECT_DISABLE", "EFFECT_ENCORE", "EFFECT_MEAN_LOOK",
  "EFFECT_NIGHTMARE", "EFFECT_SPITE", "EFFECT_FORESIGHT", "EFFECT_LOCK_ON",
  "EFFECT_PAIN_SPLIT", "EFFECT_TRANSFORM", "EFFECT_MIMIC", "EFFECT_SKETCH",
  "EFFECT_CONVERSION2", "EFFECT_PSYCH_UP", "EFFECT_TRICK", "EFFECT_PERISH_SONG",
}) do FOE_STATUS[e] = true end
Stops.FOE_STATUS = FOE_STATUS

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end
local function maxHp(mon) return mon.maxHp or (mon.stats and mon.stats.hp) or 1 end

function Stops.damaging(def) return (def.power or 0) > 0 end

-- Whether the move reaches the foe (the ones an ability on the foe can stop).
function Stops.aimedAtFoe(def)
  if Stops.damaging(def) then return true end
  local e = def.effect
  if type(e) ~= "string" then return false end
  if FOE_STATUS[e] then return true end
  return e:find("_DOWN", 1, true) ~= nil and e:sub(-4) ~= "_HIT"
end

-- The foe's abilities that stop a move aimed at them, each a test of the
-- move: true stops it with "It doesn't affect ...", a string names how.
Stops.AGAINST = {
  SOUNDPROOF = function(ctx, def, moveId)
    return ctx.hasFlag(moveId, "sound") and def.effect ~= "EFFECT_PERISH_SONG"
  end,
  OVERCOAT = function(ctx, _, moveId) return ctx.hasFlag(moveId, "powder") end,
  SUCTION_CUPS = function(_, def) return def.effect == "EFFECT_FORCE_SWITCH" and "anchor" end,
  OBLIVIOUS = function(_, def) return def.effect == "EFFECT_ATTRACT" end,
  LEVITATE = function(_, def) return def.type == "GROUND" and Stops.damaging(def) end,
}
for id, kind in pairs(Stops.TYPE) do
  Stops.AGAINST[id] = function(_, def)
    return def.type == kind and def.effect ~= "EFFECT_PERISH_SONG" and "absorb"
  end
end

-- The user's own side: Rest under Insomnia, Vital Spirit or Leaf Guard in
-- the sun; Damp, on either side, holding back an explosion.
function Stops.own(ctx, b, attacker, defender, def, moveId)
  local abilityOf = ctx.abilityOf
  if moveId == "REST" then
    local mine = abilityOf(b, attacker)
    if mine and (Stops.NO_REST[mine] or (mine == "LEAF_GUARD" and b.weather == "sun")) then
      return { ability = mine, mon = attacker, how = "fail" }
    end
    return nil
  end
  if def.effect == "EFFECT_SELFDESTRUCT" then
    if alive(defender) and defender ~= attacker and abilityOf(b, defender) == "DAMP" then
      return { ability = "DAMP", mon = defender, how = "cannot" }
    end
    if abilityOf(b, attacker) == "DAMP" then
      return { ability = "DAMP", mon = attacker, how = "cannot" }
    end
  end
  return nil
end

-- What stops this move, or nil: { ability, mon (the holder), how }.  `how`
-- is "absorb", "cannot" (Damp), "fail" (Rest), "anchor" (Suction Cups) or
-- nil ("It doesn't affect ...").  `ctx` carries the mod's abilityOf and
-- hasFlag.
function Stops.check(ctx, b, attacker, defender, def, moveId)
  if not (alive(attacker) and def) then return nil end
  -- The charge turn does not reach the target.
  local charge = Effects.CHARGE[def.effect]
  if def.effect == "EFFECT_SOLARBEAM" and b.weather == "sun" then charge = nil end
  if charge and b:volatile(attacker).chargeMove ~= moveId then return nil end
  if moveId == "REST" or def.effect == "EFFECT_SELFDESTRUCT" then
    local own = Stops.own(ctx, b, attacker, defender, def, moveId)
    if own or moveId == "REST" then return own end
  end
  if not alive(defender) or defender == attacker or not Stops.aimedAtFoe(def) then return nil end
  local theirs = ctx.abilityOf(b, defender)
  local test = theirs and Stops.AGAINST[theirs]
  local how = test and test(ctx, def, moveId)
  if not how then return nil end
  return { ability = theirs, mon = defender, how = how ~= true and how or nil }
end

-- The stopped move's effect: the holder's line, then what the ability does.
function Stops.run(ctx, b, attacker, defender, def)
  local current = b.gleamingStop
  local block = current and current.block
  b:markMissed()
  if not block then
    b:emit({ kind = "message", text = b:romText("ButItFailedText") })
    return
  end
  local mon, id = block.mon, block.ability
  ctx.say(b, mon, id)
  if block.how == "cannot" then
    b:emit({ kind = "message", text = b:romText("GleamingAbilityCannotUseText", attacker, nil,
      def and def.name or "") })
  elseif block.how == "fail" then
    b:emit({ kind = "message", text = b:romText("ButItFailedText") })
  elseif block.how == "anchor" then
    b:emit({ kind = "message", text = b:romText("GleamingAbilityAnchorText", nil, mon) })
  elseif block.how == "absorb" and Stops.HEAL[id] then
    if (mon.hp or 0) >= maxHp(mon) then
      b:emit({ kind = "message", text = b:romText("HPIsFullText", mon) })
    else
      b:heal(mon, math.max(1, math.floor(maxHp(mon) / 4)))
      b:emit({ kind = "message", text = b:romText("RegainedHealthText", mon) })
    end
  elseif block.how == "absorb" and Stops.RAISE[id] then
    local raise = Stops.RAISE[id]
    b:changeStage(mon, raise[1], raise[2])
  elseif block.how == "absorb" and id == "FLASH_FIRE" and not b:volatile(mon).gleamingFlashFire then
    b:volatile(mon).gleamingFlashFire = true
    b:emit({ kind = "message", text = b:romText("GleamingAbilityFirePowerText", mon) })
  else
    b:moveText("DoesntAffectText", attacker, defender)
  end
end

-- Flash Fire's boost, a battle.damage link.
function Stops.damageHook(ctx)
  return function(next, c)
    local b, user, opts = c.battle, c.user, c.opts
    if ctx.on() and opts and ctx.isBattle(b) and type(user) == "table"
        and type(user.volatile) == "table" and user.volatile.gleamingFlashFire
        and ctx.abilityOf(b, user) == "FLASH_FIRE" then
      local kind = opts.moveType or (c.move and c.move.type)
      if kind == "FIRE" and (opts.power or 0) > 0 then
        opts.power = math.floor(opts.power * 3 / 2)
      end
    end
    return next(c)
  end
end

-- Perish Song: a Soundproof Pokemon does not hear it.
local function perishSnapshot(b)
  return { player = b:volatile(b.player).perish, enemy = b:volatile(b.enemy).perish }
end
local function perishUndo(ctx, b, before)
  for _, side in ipairs({ "player", "enemy" }) do
    local mon = b[side]
    if alive(mon) and before[side] == nil and b:volatile(mon).perish ~= nil
        and ctx.abilityOf(b, mon) == "SOUNDPROOF" then
      b:volatile(mon).perish = nil
    end
  end
end

-- The move in hand, for the other wave 2 rules (Serene Grace reads the
-- user, the stat and status guards whether a status move aimed it): a stack
-- on the battle, since Metronome, Mirror Move and Sleep Talk call useMove
-- from inside useMove.
function Stops.current(b)
  local stack = type(b) == "table" and rawget(b, "gleamingMoves")
  return stack and stack[#stack] or nil
end

function Stops.install(ctx, Patch, Battle, content, hooks)
  content.move_effects:register(Stops.EFFECT, { kind = "primary",
    run = function(b, attacker, defender, def) return Stops.run(ctx, b, attacker, defender, def) end })

  Patch.wrap(Battle, "moveDef", "gleaming_abilities.stops", function(original, self, moveId)
    local def = original(self, moveId)
    local stop = type(self) == "table" and rawget(self, "gleamingStop")
    if stop and def and stop.moveId == moveId then
      if not stop.copy then
        local copy = {}
        for k, v in pairs(def) do copy[k] = v end
        copy.effect = Stops.EFFECT
        stop.copy = copy
      end
      return stop.copy
    end
    return def
  end)

  Patch.wrap(Battle, "useMove", "gleaming_abilities.stops", function(original, self, attacker, defender, moveId)
    if not (ctx.on() and ctx.isBattle(self)) then return original(self, attacker, defender, moveId) end
    local def = self:moveDef(moveId)
    local stack = rawget(self, "gleamingMoves") or {}
    self.gleamingMoves = stack
    local entry = { attacker = attacker, defender = defender, def = def, moveId = moveId,
      statusBefore = attacker and attacker.status }
    stack[#stack + 1] = entry
    local block = def and Stops.check(ctx, self, attacker, defender, def, moveId)
    local outer = rawget(self, "gleamingStop")
    self.gleamingStop = block and { moveId = moveId, block = block } or nil
    local perish = def and def.effect == "EFFECT_PERISH_SONG" and perishSnapshot(self) or nil
    local ok, err = pcall(original, self, attacker, defender, moveId)
    self.gleamingStop = outer
    stack[#stack] = nil
    if not ok then error(err, 0) end
    if perish then perishUndo(ctx, self, perish) end
    if ctx.afterMove then ctx.afterMove(self, entry) end
  end)

  hooks:wrap("battle.damage", Stops.damageHook(ctx), 300)
end

return Stops
