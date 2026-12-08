-- The moves with a small rule each (docs/dev/moveset-plan.md, PR 5).
--
-- Every move here stands on one of Crystal's own effects (src/Moves.lua),
-- which the engine runs as it runs Crystal's moves: accuracy, Protect, the
-- damage, the secondary status, the recoil, the AI's own scoring of that
-- effect.  What the later games add on top is written here, keyed by move
-- id, in four places:
--
--   * after the move (a wrapper on Battle.useMove): the user's own stat
--     changes (SELF), the fangs' flinch (FLINCH) and Flare Blitz's burn
--     (BURN);
--   * the damage formula (the public battle.damage hook): Foul Play,
--     Psystrike, Hex, Venoshock, Acrobatics and Gyro Ball;
--   * the accuracy roll (the public battle.accuracy hook): Hurricane;
--   * before the move (a wrapper on Battle.canAct): Flare Blitz thaws its
--     frozen user, as Flame Wheel and Sacred Fire do.
--
-- Will-O-Wisp stands on EFFECT_BURN, which no Crystal move uses but the
-- engine already has as a `move_effects` record (a primary burn, landed the
-- way Crystal's sleep and paralysis moves land theirs; Fire types are
-- refused by Crystal's own rule), so it needs no rule here.
local SmallRules = {}

-- The user's stat changes, complete (the later games' numbers).  Where the
-- move's Crystal effect already makes one of them (Effects.STAT_CHANGES,
-- e.g. Calm Mind's EFFECT_SP_ATK_UP), the engine has made it and it is
-- skipped here.  `hit = true`: only after a hit that connected; otherwise
-- whenever the move was used.
SmallRules.SELF = {
  DRACO_METEOR = { hit = true, { "specialAttack", -2 } },
  CLOSE_COMBAT = { hit = true, { "defense", -1 }, { "specialDefense", -1 } },
  FLAME_CHARGE = { hit = true, { "speed", 1 } },
  CALM_MIND = { { "specialAttack", 1 }, { "specialDefense", 1 } },
  BULK_UP = { { "attack", 1 }, { "defense", 1 } },
  DRAGON_DANCE = { { "attack", 1 }, { "speed", 1 } },
  HONE_CLAWS = { { "attack", 1 }, { "accuracy", 1 } },
  SHELL_SMASH = { { "attack", 2 }, { "specialAttack", 2 }, { "speed", 2 },
    { "defense", -1 }, { "specialDefense", -1 } },
  -- EFFECT_SP_ATK_UP_2: no Crystal move uses it, so the engine has no rule
  -- for it and the whole +2 is made here.
  NASTY_PLOT = { { "specialAttack", 2 } },
}

-- Crystal effects no Crystal move uses, which the moves above stand on.
SmallRules.UNUSED_EFFECTS = { "EFFECT_SP_ATK_UP_2" }

-- A flinch rolled at the move's own effect chance, after its status.
SmallRules.FLINCH = { FIRE_FANG = true, ICE_FANG = true, THUNDER_FANG = true }

-- A burn rolled at the move's own effect chance on a move whose Crystal
-- effect is not a burn (Flare Blitz's is the recoil).
SmallRules.BURN = { FLARE_BLITZ = true }

-- Moves a frozen user can use, thawing out first.
SmallRules.THAWS_USER = { FLARE_BLITZ = true }

-- Moves that reach a target up in the air (Fly's first turn), as Gust,
-- Whirlwind, Thunder and Twister do in Crystal.
SmallRules.HITS_FLYING = { HURRICANE = true }

-- Moves on Thunder's weather rule: sure to hit in rain, half as accurate in
-- sun (Crystal's own numbers, read from the engine's table for Thunder).
SmallRules.THUNDER_WEATHER = { HURRICANE = true }

-- ------------------------------------------------------------ the damage

local function copy(t)
  local out = {}
  for k, v in pairs(t or {}) do out[k] = v end
  return out
end

-- Gyro Ball's power: 25 times the target's Speed over the user's, plus
-- one, at most 150 (both Speeds as the battle orders turns: stages, badges
-- and paralysis).
function SmallRules.gyroPower(userSpeed, targetSpeed)
  return math.min(150, math.floor(25 * (targetSpeed or 1) / math.max(1, userSpeed or 1)) + 1)
end

-- Doubles the power when the rule's case holds.
SmallRules.DOUBLES = {
  HEX = function(_, target) return target.status ~= nil end,
  VENOSHOCK = function(_, target) return target.status == "poison" or target.status == "toxic" end,
  ACROBATICS = function(user) return user.item == nil end,
}

-- The battle.damage body, (next, c).  c.opts is the table the formula
-- runs on; anything changed is a copy, never the battle's own stage tables.
function SmallRules.damageHook()
  return function(next, c)
    local id, opts, user, target = c.moveId or (c.move and c.move.id), c.opts, c.user, c.target
    if not (id and opts and user and target) then return next(c) end
    local double = SmallRules.DOUBLES[id]
    if double and double(user, target) then
      opts.power = (opts.power or 0) * 2
    elseif id == "GYRO_BALL" and c.battle and c.battle.effectiveSpeed then
      opts.power = SmallRules.gyroPower(c.battle:effectiveSpeed(user), c.battle:effectiveSpeed(target))
    elseif id == "FOUL_PLAY" then
      -- The target's Attack, its stages and its badge boost; the user's
      -- own burn still halves it.
      local attacker = copy(opts.attacker)
      local stat = (target.stats or {}).attack or attacker.attack
      attacker.attack, attacker.specialAttack = stat, stat
      local stages = copy(attacker.stages)
      local stage = ((opts.defender or {}).stages or {}).attack or 0
      stages.attack, stages.specialAttack = stage, stage
      attacker.stages = stages
      local boosts = (opts.defender or {}).badgeStatBoosts
      local attackBoost = boosts and boosts.attack or nil
      attacker.badgeStatBoosts = { attack = attackBoost, specialAttack = attackBoost }
      opts.attacker = attacker
      opts.attackDoubled = false
    elseif id == "PSYSTRIKE" then
      -- Special, against the target's Defense and its Defense stage.
      local defender = copy(opts.defender)
      defender.specialDefense = defender.defense
      local stages = copy(defender.stages)
      stages.specialDefense = stages.defense or 0
      defender.stages = stages
      if defender.badgeStatBoosts then
        local boosts = copy(defender.badgeStatBoosts)
        boosts.specialDefense = boosts.defense
        defender.badgeStatBoosts = boosts
      end
      opts.defender = defender
    end
    return next(c)
  end
end

-- ---------------------------------------------------------- the accuracy

function SmallRules.accuracyHook(Effects)
  return function(next, c)
    local id = c.moveId or (c.move and c.move.id)
    if id and SmallRules.THUNDER_WEATHER[id] and c.battle then
      local override = Effects.weatherAccuracyOverride(c.battle.weather, "EFFECT_THUNDER")
      if override == true then return true end
      if override then c.accuracyRaw = override end
    end
    return next(c)
  end
end

-- ------------------------------------------------------ around the move

-- What one useMove call of ours saw: hits that connected and their damage.
local current

-- The rule's changes the engine did not already make; returns whether any
-- was tried and whether any landed.
local function selfChanges(battle, attacker, def, rule)
  local applied, tried = false, false
  local own = SmallRules.engineChange(def.effect)
  for _, change in ipairs(rule) do
    local stat, delta = change[1], change[2]
    if not (own and own[1] == stat and own[2] == delta) then
      tried = true
      if battle:changeStage(attacker, stat, delta) then applied = true end
    end
  end
  return tried, applied
end

-- The engine's own stat change for a Crystal effect, if it has one
-- (filled in by install).
SmallRules.engineChange = function() return nil end

function SmallRules.install(Patch, Battle, Effects)
  SmallRules.engineChange = function(effect)
    local change = Effects.STAT_CHANGES[effect]
    if change and change[3] == "self" then return change end
    return nil
  end
  for moveId in pairs(SmallRules.HITS_FLYING) do
    Effects.FLY_DIG_EXCEPTIONS.FLY = Effects.FLY_DIG_EXCEPTIONS.FLY or {}
    Effects.FLY_DIG_EXCEPTIONS.FLY[moveId] = true
  end

  -- Counts what our moves' hits did; a damage-only estimate
  -- (calculateOnly) is not a hit.
  Patch.wrap(Battle, "hitOnce", "gleaming_moveset.small_rules.hit",
    function(original, self, attacker, defender, def, opts)
    local dealt, info = original(self, attacker, defender, def, opts)
    if current and current.battle == self and not (opts and opts.calculateOnly)
        and info and info.effectiveness ~= 0 then
      current.connected = true
      current.dealt = current.dealt + (dealt or 0)
    end
    return dealt, info
  end)

  Patch.wrap(Battle, "canAct", "gleaming_moveset.small_rules.thaw", function(original, self, mon, moveId, ...)
    if mon and mon.status == "freeze" and SmallRules.THAWS_USER[moveId] and self.thaw then
      self:thaw(mon)
    end
    return original(self, mon, moveId, ...)
  end)

  Patch.wrap(Battle, "useMove", "gleaming_moveset.small_rules.move",
    function(original, self, attacker, defender, moveId, ...)
      if not (SmallRules.SELF[moveId] or SmallRules.FLINCH[moveId] or SmallRules.BURN[moveId]) then
        return original(self, attacker, defender, moveId, ...)
      end
      local outer = current
      local mine = { battle = self, connected = false, dealt = 0 }
      current = mine
      local hadSubstitute = defender and (self:volatile(defender).substitute or 0) > 0
      local ok, a, b = pcall(original, self, attacker, defender, moveId, ...)
      current = outer
      if not ok then error(a, 0) end

      local event = self.moveEvent
      local def = self:moveDef(moveId)
      -- The move ran (not refused before its announcement: no PP, no move).
      if def and event and event.move == moveId then
        SmallRules.afterHit(self, attacker, defender, def, moveId, mine, hadSubstitute)
        SmallRules.afterSelf(self, attacker, def, moveId, mine, event, Effects.MAX_STAGE)
      end
      return a, b
    end)
end

-- The fangs' flinch and Flare Blitz's burn, after a hit that connected.
function SmallRules.afterHit(battle, attacker, defender, def, moveId, mine, hadSubstitute)
  if not (mine.connected and mine.dealt > 0 and defender and (defender.hp or 0) > 0) then return end
  if SmallRules.FLINCH[moveId] and not hadSubstitute
      and (battle:volatile(defender).substitute or 0) <= 0
      and not battle:effectChanceFailed(def, defender) then
    battle:flinch(defender)
  end
  if SmallRules.BURN[moveId] then
    -- Crystal's own burn secondary, with this move's chance: the Fire type,
    -- a status already there, a Substitute and Safeguard all refuse it as
    -- they do Ember's, and a frozen target thaws.
    battle:applyMoveSecondary(attacker, defender, { effect = "EFFECT_BURN_HIT", type = def.type,
      effectChanceRaw = def.effectChanceRaw, id = moveId, name = def.name }, hadSubstitute)
  end
end

-- The user's own stat changes.
function SmallRules.afterSelf(battle, attacker, def, moveId, mine, event, top)
  local rule = SmallRules.SELF[moveId]
  if not rule or (attacker.hp or 0) <= 0 then return end
  local own = SmallRules.engineChange(def.effect)
  local ran
  if rule.hit then
    ran = mine.connected
  else
    -- A status move ran unless something refused it after the
    -- announcement; Crystal's own change marks the move missed only when
    -- that stat was already at the top.
    local stage = own and (battle.stages[battle:sideOf(attacker)][own[1]] or 0)
    ran = not event.missed or (own ~= nil and stage >= top)
  end
  if not ran then return end
  local tried, applied = selfChanges(battle, attacker, def, rule)
  if tried and not rule.hit then
    -- The animation plays when anything rose or fell, and not when
    -- nothing did.
    if applied then
      event.missed = nil
    elseif not own then
      event.missed = true
    end
  end
end

return SmallRules
