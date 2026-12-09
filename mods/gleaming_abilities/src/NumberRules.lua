-- Wave 1 (docs/dev/abilities-plan.md, pull request 4): the abilities that
-- change a number.  Damage dealt and taken, criticals, accuracy, Speed and
-- priority, as in the newest games in a single battle.  Silent, as there,
-- except Sturdy.
--
--   Damage dealt (battle.damage)
--     Huge Power      its Attack doubles.
--     Hustle          its Attack x1.5; its physical moves' accuracy x0.8.
--     Guts            with a status its Attack x1.5, and a burn does not
--                     halve it.
--     Technician      moves of 60 power or less x1.5.
--     Iron Fist       punching moves x1.2 (the punch mark, src/Flags.lua).
--     Reckless        recoil and crash moves x1.2 (not Struggle).
--     Sand Force      Rock, Ground and Steel moves x1.3 in a sandstorm.
--     Rivalry         x1.25 against its own gender, x0.75 against the
--                     other; nothing when either has none.
--     Analytic        x1.3 when it moves after the foe this turn.
--     Adaptability    the same-type bonus is x2 instead of x1.5.
--     Sniper          a critical hit does x1.5 more.
--     Tinted Lens     a not-very-effective hit does double.
--     Scrappy         Normal and Fighting moves hit Ghosts.
--   Damage taken
--     Thick Fat       Fire and Ice moves at half power.
--     Marvel Scale    with a status its Defense x1.5.
--     Filter          super-effective hits x0.75.
--     Multiscale      half damage at full HP.
--     Sturdy          at full HP a hit leaves it on 1 HP ("X's Sturdy!",
--                     then Crystal's "Endured the hit!"); the one-hit KO
--                     moves do not affect it.
--     Rock Head       no recoil (Struggle's still hurts).
--   Criticals (battle.crit)
--     Battle Armor, Shell Armor   no critical hits against it.
--     Super Luck      one rung up Crystal's critical ladder.
--   Accuracy (battle.accuracy)
--     Compound Eyes   x1.3.
--     No Guard        every move by it or on it hits, Fly and Dig too.
--     Keen Eye        the target's raised evasion is ignored.  Keeping
--                     its own accuracy from drops is wave 2's.
--     Sand Veil       moves on it x0.8 in a sandstorm.
--     Snow Cloak      x0.8 in hail (Gleaming Moveset's).
--     Tangled Feet    x0.5 while it is confused.
--     Wonder Skin     status moves on it hit at most half the time.
--   Speed (Battle.effectiveSpeed)
--     Swift Swim, Chlorophyll, Sand Rush   x2 in rain, sun, sandstorm.
--     Quick Feet      with a status x1.5, and paralysis does not cut it.
--   Priority (battle.turn_order)
--     Prankster       its status moves come one step sooner.  The later
--                     games' Dark-type immunity to them is not here: Gen 2
--                     moves do not say whom they aim at.
--   Light Metal       halves its weight; no move here reads weight, so it
--                     does nothing, as Plus does in a single battle.
--
-- The weather is read through NumberRules.weather: Cloud Nine on the field
-- turns it off for these rules.  Abilities are read only through
-- `abilityOf(battle, mon)` (the mod's active()), so Mold Breaker and
-- Neutralizing Gas (wave 4) reach every rule here.
local NumberRules = {}

-- The battle using a move now, for the module-level wraps (Effects) the
-- engine calls without one.
NumberRules.current = nil

NumberRules.WORKS = {
  "HUGE_POWER", "HUSTLE", "GUTS", "TECHNICIAN", "IRON_FIST", "RECKLESS", "SAND_FORCE", "RIVALRY",
  "ANALYTIC", "ADAPTABILITY", "SNIPER", "TINTED_LENS", "SCRAPPY", "THICK_FAT", "MARVEL_SCALE",
  "FILTER", "MULTISCALE", "STURDY", "ROCK_HEAD", "BATTLE_ARMOR", "SHELL_ARMOR", "SUPER_LUCK",
  "COMPOUND_EYES", "NO_GUARD", "SAND_VEIL", "SNOW_CLOAK", "TANGLED_FEET", "WONDER_SKIN",
  "SWIFT_SWIM", "CHLOROPHYLL", "SAND_RUSH", "QUICK_FEET", "PRANKSTER", "LIGHT_METAL",
}

NumberRules.TEXT = {
  GleamingAbilityUnaffectedText = "It doesn't affect\n{TARGET}!{PROMPT}",
}

NumberRules.RECKLESS = { EFFECT_RECOIL_HIT = true, EFFECT_JUMP_KICK = true }
NumberRules.SAND_FORCE = { ROCK = true, GROUND = true, STEEL = true }
NumberRules.THICK_FAT = { FIRE = true, ICE = true }
NumberRules.SCRAPPY = { NORMAL = true, FIGHTING = true }
NumberRules.NO_CRIT = { BATTLE_ARMOR = true, SHELL_ARMOR = true }
NumberRules.SPEED_IN = { SWIFT_SWIM = "rain", CHLOROPHYLL = "sun", SAND_RUSH = "sandstorm" }
NumberRules.EVASION_IN = { SAND_VEIL = "sandstorm", SNOW_CLOAK = "hail" }
-- No recoil.  Magic Guard (wave 4) rides the same wrap.
NumberRules.NO_RECOIL = { ROCK_HEAD = true, MAGIC_GUARD = true }
NumberRules.NO_WEATHER = { CLOUD_NINE = true, AIR_LOCK = true }

local function alive(mon) return type(mon) == "table" and (mon.hp or 0) > 0 end

function NumberRules.isBattle(b)
  return type(b) == "table" and type(b.emit) == "function" and type(b.volatile) == "function"
    and b.player ~= nil and b.stages ~= nil
end

local function foeOf(b, mon) return mon == b.player and b.enemy or b.player end

function NumberRules.hasStatus(mon)
  local s = type(mon) == "table" and mon.status or nil
  return s ~= nil and s ~= false and s ~= "" and s ~= "none"
end

local function maxHp(mon) return mon.maxHp or (mon.stats and mon.stats.hp) or 0 end

-- A move with no power of its own: Crystal's status moves.
function NumberRules.isStatus(def)
  return type(def) == "table" and (def.power or 0) == 0
end

-- The weather these rules see: none while a Cloud Nine is on the field.
function NumberRules.weather(b, abilityOf)
  local w = b.weather
  if not w then return nil end
  for _, mon in ipairs({ b.player, b.enemy }) do
    if alive(mon) and NumberRules.NO_WEATHER[abilityOf(b, mon) or ""] then return nil end
  end
  return w
end

local function scale(value, num, den)
  return math.max(1, math.floor((value or 0) * num / den))
end

local function mult(opts, f) opts.finalMultiplier = (opts.finalMultiplier or 1) * f end

-- The rules of the battle.damage link, one function per ability, each
-- given the hit `x` ({ b, user, target, opts, def, moveId, moveType,
-- physical, weather, abilityOf, Flags, Damage }).
--
-- Power: a factor on the move's power, or nil.  Technician reads the power
-- the move came in with, so it goes first.
NumberRules.POWER_ORDER = { "TECHNICIAN", "IRON_FIST", "RECKLESS", "SAND_FORCE", "RIVALRY", "ANALYTIC" }
NumberRules.USER_POWER = {
  TECHNICIAN = function(x) return x.opts.power <= 60 and 3 / 2 or nil end,
  IRON_FIST = function(x) return x.Flags.has(x.moveId, "punch") and 6 / 5 or nil end,
  RECKLESS = function(x)
    return (NumberRules.RECKLESS[x.def.effect or ""] and x.moveId ~= "STRUGGLE") and 6 / 5 or nil
  end,
  SAND_FORCE = function(x)
    return (x.weather == "sandstorm" and NumberRules.SAND_FORCE[x.moveType or ""]) and 13 / 10 or nil
  end,
  RIVALRY = function(x)
    local g1, g2 = x.user.gender, x.target.gender
    if (g1 ~= "male" and g1 ~= "female") or (g2 ~= "male" and g2 ~= "female") then return nil end
    return g1 == g2 and 5 / 4 or 3 / 4
  end,
  ANALYTIC = function(x)
    local b = x.b
    return (b.firstMover and type(b.sideOf) == "function" and b:sideOf(x.user) ~= b.firstMover) and 13 / 10 or nil
  end,
}
NumberRules.TARGET_POWER = {
  THICK_FAT = function(x) return NumberRules.THICK_FAT[x.moveType or ""] and 1 / 2 or nil end,
}

-- Stats, raw, ahead of the stages as in the later games (physical hits).
NumberRules.USER_STAT = {
  HUGE_POWER = function(x) x.opts.attacker.attack = (x.opts.attacker.attack or 1) * 2 end,
  HUSTLE = function(x) x.opts.attacker.attack = scale(x.opts.attacker.attack, 3, 2) end,
  GUTS = function(x)
    if not NumberRules.hasStatus(x.user) then return end
    x.opts.attacker.attack = scale(x.opts.attacker.attack, 3, 2)
    x.opts.attacker.attackPenalty = nil
  end,
}
NumberRules.TARGET_STAT = {
  MARVEL_SCALE = function(x)
    if NumberRules.hasStatus(x.target) then x.opts.defender.defense = scale(x.opts.defender.defense, 3, 2) end
  end,
}

-- After the formula: a factor on the final damage, or nil.  `eff` is the
-- matchup in tenths (10 is neutral), nil for a typeless hit (Struggle).
NumberRules.USER_FINAL = {
  ADAPTABILITY = function(x)
    if x.opts.skipStab then return nil end
    for _, t in ipairs(x.opts.attacker.types or {}) do
      if t == x.moveType then return 4 / 3 end
    end
    return nil
  end,
  TINTED_LENS = function(x) return (x.eff and x.eff > 0 and x.eff < 10) and 2 or nil end,
  SNIPER = function(x) return x.opts.critical and 3 / 2 or nil end,
}
NumberRules.TARGET_FINAL = {
  FILTER = function(x) return (x.eff and x.eff > 10) and 3 / 4 or nil end,
  MULTISCALE = function(x)
    local top = maxHp(x.target)
    return (top > 0 and (x.target.hp or 0) >= top) and 1 / 2 or nil
  end,
}

-- Scrappy: Ghost's immunity rows to Normal and Fighting are dropped.
function NumberRules.scrappy(opts, moveType)
  if not NumberRules.SCRAPPY[moveType or ""] or type(opts.matchups) ~= "table" then return end
  local kept = {}
  for _, row in ipairs(opts.matchups) do
    if not (row.attacker == moveType and row.defender == "GHOST" and (row.multiplier or 0) == 0) then
      kept[#kept + 1] = row
    end
  end
  opts.matchups = kept
end

local function apply(fn, x)
  return fn and fn(x) or nil
end

-- The battle.damage link.  `Damage` is the engine's gen2 Damage (typing).
function NumberRules.damageHook(on, abilityOf, Damage, Flags)
  return function(next, c)
    local b, user, target, opts = c.battle, c.user, c.target, c.opts
    if not (on() and opts and NumberRules.isBattle(b) and type(user) == "table" and type(target) == "table")
        or (opts.power or 0) <= 0 then
      return next(c)
    end
    opts.attacker, opts.defender = opts.attacker or {}, opts.defender or {}
    local def = c.move or {}
    local x = { b = b, user = user, target = target, opts = opts, def = def,
      moveId = c.moveId or def.id, moveType = opts.moveType or def.type, Flags = Flags,
      weather = NumberRules.weather(b, abilityOf) }
    local mine, theirs = abilityOf(b, user) or "", abilityOf(b, target) or ""
    local f = apply(NumberRules.USER_POWER[mine], x)
    if f then opts.power = scale(opts.power, f, 1) end
    f = apply(NumberRules.TARGET_POWER[theirs], x)
    if f then opts.power = scale(opts.power, f, 1) end
    if Damage.isPhysical(x.moveType, opts.types) then
      apply(NumberRules.USER_STAT[mine], x)
      apply(NumberRules.TARGET_STAT[theirs], x)
    end
    if mine == "SCRAPPY" then NumberRules.scrappy(opts, x.moveType) end
    if not opts.skipStab then x.eff = Damage.typeMultiplier(x.moveType, opts.defender.types, opts.matchups) end
    f = apply(NumberRules.USER_FINAL[mine], x)
    if f then mult(opts, f) end
    f = apply(NumberRules.TARGET_FINAL[theirs], x)
    if f then mult(opts, f) end
    return next(c)
  end
end

-- The battle.crit link.  The ctx names the attacker only; in a single
-- battle the target is the other side's.
function NumberRules.critHook(on, abilityOf)
  return function(next, c)
    local b, user = c.battle, c.attacker
    if not (on() and NumberRules.isBattle(b) and type(user) == "table") then return next(c) end
    local target = foeOf(b, user)
    if alive(target) and NumberRules.NO_CRIT[abilityOf(b, target) or ""] then return false end
    if abilityOf(b, user) == "SUPER_LUCK" then c.criticalLevel = (c.criticalLevel or 0) + 1 end
    return next(c)
  end
end

-- The accuracy factor ({ num, den }) the abilities of both sides give.
function NumberRules.accuracyFactor(b, target, def, mine, theirs, abilityOf, Damage)
  local num, den = 1, 1
  if mine == "COMPOUND_EYES" then num, den = num * 13, den * 10 end
  if mine == "HUSTLE" and not NumberRules.isStatus(def)
      and Damage.isPhysical(def.type, b.data and b.data.type_chart and b.data.type_chart.types) then
    num, den = num * 4, den * 5
  end
  local wanted = NumberRules.EVASION_IN[theirs or ""]
  if wanted and NumberRules.weather(b, abilityOf) == wanted then num, den = num * 4, den * 5 end
  if theirs == "TANGLED_FEET" and (b:volatile(target).confuseCount or 0) > 0 then den = den * 2 end
  return num, den
end

-- Calls fn(...) with the target's raised evasion at 0 (Keen Eye).
local function withoutEvasion(b, target, fn, ...)
  local stages = b.stages[b:sideOf(target)]
  local eva = stages and stages.evasion or 0
  if eva <= 0 then return fn(...) end
  stages.evasion = 0
  local ok, result = pcall(fn, ...)
  stages.evasion = eva
  if not ok then error(result, 0) end
  return result
end

-- The battle.accuracy link.  The roll is made against the accuracy byte
-- (`accuracyRaw`); it is left above 255 when a rule raises it, as the
-- engine clamps after the stages.
function NumberRules.accuracyHook(on, abilityOf, Damage, Announce, nameOf)
  return function(next, c)
    local b, user, target = c.battle, c.user, c.target
    if not (on() and NumberRules.isBattle(b) and type(user) == "table" and type(target) == "table") then
      return next(c)
    end
    local def = c.move or {}
    local mine, theirs = abilityOf(b, user), abilityOf(b, target)
    if def.effect == "EFFECT_OHKO" and theirs == "STURDY" and user ~= target then
      Announce.say(b, target, theirs, nameOf(theirs))
      b.gleamingUnaffected = true
      return false
    end
    if mine == "NO_GUARD" or theirs == "NO_GUARD" then return true end
    if type(c.accuracyRaw) ~= "number" then return next(c) end
    local num, den = NumberRules.accuracyFactor(b, target, def, mine, theirs, abilityOf, Damage)
    local raw = math.max(1, math.floor(c.accuracyRaw * num / den))
    if theirs == "WONDER_SKIN" and NumberRules.isStatus(def) and raw > 128 then raw = 128 end
    c.accuracyRaw = raw
    if mine == "KEEN_EYE" then return withoutEvasion(b, target, next, c) end
    return next(c)
  end
end

-- The battle.turn_order link (Prankster).  When the bonus decides, it
-- answers; on a tie the rest of the chain runs with both priorities equal.
function NumberRules.orderHook(on, abilityOf)
  return function(next, player, playerDef, enemy, enemyDef, c)
    local b = c and c.battle
    if not (on() and NumberRules.isBattle(b) and type(b.movePriority) == "function") then
      return next(player, playerDef, enemy, enemyDef, c)
    end
    local function bonus(mon, def)
      return (alive(mon) and def and NumberRules.isStatus(def) and abilityOf(b, mon) == "PRANKSTER") and 1 or 0
    end
    local pb, eb = bonus(b.player, playerDef), bonus(b.enemy, enemyDef)
    if pb == 0 and eb == 0 then return next(player, playerDef, enemy, enemyDef, c) end
    local pp = (c.playerMove and b:movePriority(c.playerMove) or 0) + pb
    local ep = (c.enemyMove and b:movePriority(c.enemyMove) or 0) + eb
    if pp ~= ep then return pp > ep end
    local own = rawget(b, "movePriority")
    b.movePriority = function() return 0 end
    local ok, result = pcall(next, player, playerDef, enemy, enemyDef, c)
    b.movePriority = own
    if not ok then error(result, 0) end
    return result
  end
end

-- The engine wraps: Speed, Sturdy's hit, recoil, Fly and Dig for No Guard.
function NumberRules.wrap(Patch, Battle, Effects, Damage, on, abilityOf, Announce, nameOf)
  Patch.wrap(Battle, "effectiveSpeed", "gleaming_abilities.speed", function(original, self, mon)
    if not (on() and NumberRules.isBattle(self) and type(mon) == "table") then return original(self, mon) end
    local id = abilityOf(self, mon)
    if id == "QUICK_FEET" and NumberRules.hasStatus(mon) then
      local stages = self.stages[self:sideOf(mon)] or {}
      local speed = Damage.applyStage((mon.stats or {}).speed or 1, stages.speed or 0)
      if self:battleBadgeBoosts(mon).speed then speed = Battle.boostStat(speed) end
      return math.floor(speed * 3 / 2)
    end
    local speed = original(self, mon)
    local wanted = NumberRules.SPEED_IN[id or ""]
    if wanted and NumberRules.weather(self, abilityOf) == wanted then speed = speed * 2 end
    return speed
  end)

  -- The battle, mover and move id of the move being used, for the wraps
  -- below that the engine calls without them.
  Patch.wrap(Battle, "useMove", "gleaming_abilities.mover", function(original, self, attacker, defender, moveId, ...)
    local before = NumberRules.current
    local mover, moveIdBefore = rawget(self, "gleamingMover"), rawget(self, "gleamingMoveId")
    NumberRules.current, self.gleamingMover, self.gleamingMoveId = self, attacker, moveId
    self.gleamingUnaffected, self.gleamingNoRecoil = nil, nil
    local results = { pcall(original, self, attacker, defender, moveId, ...) }
    NumberRules.current, self.gleamingMover, self.gleamingMoveId = before, mover, moveIdBefore
    self.gleamingUnaffected, self.gleamingNoRecoil = nil, nil
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
  end)

  -- Sturdy: a hit from the foe at full HP leaves 1 HP.
  Patch.wrap(Battle, "dealDamage", "gleaming_abilities.sturdy", function(original, self, attacker, defender,
      damage, opts)
    if not (on() and NumberRules.isBattle(self) and type(defender) == "table" and attacker ~= defender) then
      return original(self, attacker, defender, damage, opts)
    end
    local hp = defender.hp or 0
    local sturdy = abilityOf(self, defender) == "STURDY" and hp > 1 and hp >= maxHp(defender)
      and (self:volatile(defender).substitute or 0) <= 0 and math.floor(damage or 0) >= hp
    if not sturdy then return original(self, attacker, defender, damage, opts) end
    local dealt = original(self, attacker, defender, hp - 1, opts)
    Announce.say(self, defender, "STURDY", nameOf("STURDY"))
    self:emit({ kind = "message", text = self:romText("EnduredText", attacker, defender) })
    return dealt
  end)

  -- Rock Head: the recoil is nothing, and its line is not said.
  Patch.wrap(Effects, "recoilDamage", "gleaming_abilities.recoil", function(original, dealt, ...)
    local amount = original(dealt, ...)
    local b = NumberRules.current
    local mover = b and rawget(b, "gleamingMover")
    if on() and mover and b.gleamingMoveId ~= "STRUGGLE"
        and NumberRules.NO_RECOIL[abilityOf(b, mover) or ""] then
      b.gleamingNoRecoil = true
      return 0
    end
    return amount
  end)
  Patch.wrap(Battle, "moveText", "gleaming_abilities.texts", function(original, self, label, attacker, defender, value)
    if label == "RecoilText" and rawget(self, "gleamingNoRecoil") then
      self.gleamingNoRecoil = nil
      return
    end
    if label == "AttackMissedText" and rawget(self, "gleamingUnaffected") then
      self.gleamingUnaffected = nil
      return original(self, "GleamingAbilityUnaffectedText", attacker, defender, value)
    end
    return original(self, label, attacker, defender, value)
  end)

  -- No Guard reaches a Pokemon in the air or underground.
  Patch.wrap(Effects, "hitsVanished", "gleaming_abilities.no_guard", function(original, chargeMove, moveId, ...)
    local b = NumberRules.current
    local mover = b and rawget(b, "gleamingMover")
    if on() and mover then
      local target = foeOf(b, mover)
      if abilityOf(b, mover) == "NO_GUARD" or (alive(target) and abilityOf(b, target) == "NO_GUARD") then
        return true
      end
    end
    return original(chargeMove, moveId, ...)
  end)
end

function NumberRules.install(hooks, Patch, Battle, Effects, Damage, Flags, on, abilityOf, Announce, nameOf, romText)
  for label, line in pairs(NumberRules.TEXT) do romText:register(label, line) end
  hooks:wrap("battle.damage", NumberRules.damageHook(on, abilityOf, Damage, Flags), 310)
  hooks:wrap("battle.crit", NumberRules.critHook(on, abilityOf), 310)
  hooks:wrap("battle.accuracy", NumberRules.accuracyHook(on, abilityOf, Damage, Announce, nameOf), 310)
  hooks:wrap("battle.turn_order", NumberRules.orderHook(on, abilityOf), 400)
  NumberRules.wrap(Patch, Battle, Effects, Damage, on, abilityOf, Announce, nameOf)
end

return NumberRules
