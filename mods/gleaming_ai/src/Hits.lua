-- How hard a move hits, for PR 3's rules (finish first, the player's
-- threat, Self-Destruct and Explosion only when worth it).
--
-- The battle's own formula with no critical and a fixed roll: "min" is the
-- lowest damage roll (217/255), "max" the highest.  It is built the way
-- Battle:hitOnce builds it at the pinned gen1recomp (stat stages, badges,
-- burn, held type boosts, weather, screens, Thick Club, Light Ball, Metal
-- Powder) and goes through the public battle.damage hook, so a mod that
-- changes the formula (Gleaming Split's categories, Gleaming Moveset's
-- moves) changes this reading too.  Nothing here touches the battle's
-- random numbers.
--
-- A move whose damage is not known ahead answers nil: Psywave, Present,
-- Counter, Mirror Coat, Bide, Future Sight, Triple Kick's later hits.
local Ability = require((...):gsub("%.Hits$", "") .. ".Ability")

local Hits = {}

local Damage, Effects, Runtime
local function engine()
  Damage = Damage or require("src.battle.gen2.Damage")
  Effects = Effects or require("src.battle.gen2.Effects")
  if Runtime == nil then
    local ok, mod = pcall(require, "src.mods.Runtime")
    Runtime = ok and mod or false
  end
end

local function maxHp(mon) return mon.maxHp or (mon.stats and mon.stats.hp) or 1 end

-- A bench Pokemon's volatile is never created (the party table is the
-- save's or the trainer's own); one on the field is the battle's.
local function vol(b, mon)
  if mon == b.player or mon == b.enemy then return b:volatile(mon) end
  return mon.volatile or {}
end

-- Moves that need a turn to charge: no damage this turn (Solar Beam in sun
-- fires at once).
function Hits.charges(b, def)
  engine()
  if not Effects.CHARGE[def.effect] then return false end
  return not (def.effect == "EFFECT_SOLARBEAM" and b.weather == "sun")
end

-- Effects whose damage this cannot read ahead.
local UNKNOWN = {
  EFFECT_PSYWAVE = true, EFFECT_PRESENT = true, EFFECT_COUNTER = true,
  EFFECT_MIRROR_COAT = true, EFFECT_BIDE = true, EFFECT_FUTURE_SIGHT = true,
  EFFECT_OHKO = true, EFFECT_BEAT_UP = true,
}

-- The power the move hits with (Hidden Power, Return, Flail...), or nil.
local function power(b, attacker, def, roll)
  local effect = def.effect
  if effect == "EFFECT_HIDDEN_POWER" and b.hiddenPower then
    local p, t = b:hiddenPower(attacker)
    return p, t
  end
  if effect == "EFFECT_RETURN" then return Effects.happinessPower(attacker.happiness), def.type end
  if effect == "EFFECT_FRUSTRATION" then return Effects.happinessPower(attacker.happiness, true), def.type end
  if effect == "EFFECT_MAGNITUDE" then
    local lo, hi
    for _, row in ipairs(Effects.MAGNITUDE_POWER or {}) do
      local p = type(row) == "table" and row[2] or nil
      if p then lo, hi = math.min(lo or p, p), math.max(hi or p, p) end
    end
    return (roll == "max" and hi or lo) or 10, def.type
  end
  if effect == "EFFECT_REVERSAL" then
    local rows = b.data.type_chart.battleRules and b.data.type_chart.battleRules.flailPower
    if not rows then return nil end
    local full, hp = maxHp(attacker), attacker.hp or 0
    local divisor = full
    if full >= 256 then divisor, hp = math.floor(full / 4), math.floor(hp * 48 / 4)
    else hp = hp * 48 end
    local band = math.floor(hp / math.max(1, divisor))
    for _, row in ipairs(rows) do if band <= row[1] then return row[2], def.type end end
    return nil
  end
  return def.power, def.type
end

-- One side of the formula: stats, types, stages, badges and the burn's
-- Attack penalty.
local function side(b, mon)
  local stats = mon.stats or {}
  local statusRecord = b.statusRecordFor and b.statusRecordFor(b.data, mon.status)
  local penalty = statusRecord and statusRecord.statPenalty
  return {
    attack = stats.attack or 1, specialAttack = stats.specialAttack or 1,
    defense = stats.defense or 1, specialDefense = stats.specialDefense or 1,
    types = b:battlerTypes(mon),
    stages = b.stages[b:sideOf(mon)],
    badgeStatBoosts = b:battleBadgeBoosts(mon),
    attackPenalty = penalty and penalty.stat == "attack" and { 1, penalty.div } or nil,
  }
end

-- The opts table Battle:hitOnce hands Damage.calc, with no critical and
-- the roll fixed at `vary`.
local function calcOpts(b, attacker, defender, def, p, moveType, vary)
  local types = b.data.type_chart.types
  local physical = Damage.isPhysical(moveType, types)
  local heldEffect, heldParam = b:heldEffect(attacker, "damage")
  local itemBoost
  if moveType and heldEffect
      and heldEffect == "HELD_" .. (moveType == "PSYCHIC_TYPE" and "PSYCHIC" or moveType) .. "_BOOST" then
    itemBoost = heldParam
  end
  local partySpecies = (vol(b, attacker).preTransform or attacker).species
  local thickClub = physical and attacker.item == "THICK_CLUB"
    and (partySpecies == "CUBONE" or partySpecies == "MAROWAK")
  local lightBall = not physical and partySpecies == "PIKACHU" and attacker.item == "LIGHT_BALL"
  return {
    level = attacker.level or 1,
    power = p,
    noVariation = def.effect == "EFFECT_REVERSAL",
    variation = vary,
    moveType = moveType,
    attacker = side(b, attacker),
    defender = side(b, defender),
    types = types,
    matchups = b:matchupsAgainst(defender),
    critical = false,
    itemBoostPercent = itemBoost,
    attackDoubled = thickClub or lightBall,
    metalPowder = (vol(b, defender).preTransform or defender).species == "DITTO"
      and defender.item == "METAL_POWDER",
    weatherPercent = math.floor(Effects.weatherModifier(Ability.weather(b), moveType, def.effect) * 10),
    badgeTypeBoost = b:badgeTypeBoost(attacker, moveType),
    screen = b:screenActive(defender, physical),
    defenseHalved = def.effect == "EFFECT_SELFDESTRUCT",
    reflectOverflowFixed = b:reflectOverflowFixed(),
    random = function() return vary - Damage.MIN_VARIATION end,
  }
end

-- One hit's damage of `id` from `attacker` to `defender` at the `roll`
-- ("min" or "max"), no critical; 0 when the target is immune; nil when it
-- cannot be read ahead.
local function oneHit(b, attacker, defender, def, id, roll)
  local p, moveType = power(b, attacker, def, roll)
  if not p or p <= 0 then return nil end
  if Damage.typeMultiplier(moveType, b:battlerTypes(defender), b:matchupsAgainst(defender)) == 0 then
    return 0
  end
  local vary = roll == "max" and Damage.MAX_VARIATION or Damage.MIN_VARIATION
  local opts = calcOpts(b, attacker, defender, def, p, moveType, vary)
  local fixed = function() return 0 end
  local damage
  if Runtime and Runtime.wantsHook and Runtime.wantsHook("battle.damage") then
    damage = Runtime.call("battle.damage", function(c) return Damage.calc(c.opts) end,
      { battle = b, user = attacker, target = defender, move = def, moveId = id,
        opts = opts, rng = { random = fixed }, random = fixed })
  else
    damage = Damage.calc(opts)
  end
  return tonumber(damage)
end

-- What Hits.damage answers before reading the formula: nil (not known
-- ahead), 0 (no damage this turn), or true to go on.
function Hits.early(b, defender, def, opts)
  if not def or UNKNOWN[def.effect] then return nil end
  if (def.power or 0) <= 0 and Effects.AFTER_ANIM[def.effect] ~= "damage" then return 0 end
  if Hits.charges(b, def) and not (opts and opts.charged) then return 0 end
  if def.effect == "EFFECT_DREAM_EATER" and defender.status ~= "sleep" then return 0 end
  return true
end

-- The damage `id` does this turn, at the `roll`, counting every hit of a
-- multi-hit move at its fewest (min) or most (max) hits.  0 for a status
-- move, an immune target or a move that needs a charge turn; nil when it
-- cannot be read ahead.  `opts` (SHARP's reading, src/Value.lua):
--   def       a move record to read instead of `id`'s (an assumed move)
--   charged   a move that charges first counts its hit as if it landed
function Hits.damage(b, attacker, defender, id, roll, opts)
  engine()
  local def = (opts and opts.def) or b:moveDef(id)
  local early = Hits.early(b, defender, def, opts)
  if early ~= true then return early end
  -- An ability the trainer knows of drinks or stops it (src/Ability.lua).
  if id and Ability.stops(b, attacker, defender, id) then return 0 end
  if not id and Ability.stopsDef(b, defender, def) then return 0 end
  if def.effect == "EFFECT_FALSE_SWIPE" then
    local d = oneHit(b, attacker, defender, def, id, roll)
    return d and math.min(d, math.max(0, (defender.hp or 0) - 1))
  end
  local fixed = Effects.fixedDamage(def.effect, attacker, defender, nil, def.power)
  if fixed and def.effect ~= "EFFECT_PSYWAVE" then
    if Damage.typeMultiplier(def.type, b:battlerTypes(defender), b:matchupsAgainst(defender)) == 0 then
      return 0
    end
    return fixed
  end
  local d = oneHit(b, attacker, defender, def, id, roll)
  if not d then return nil end
  local hits
  if def.effect == "EFFECT_MULTI_HIT" then hits = roll == "max" and 5 or 2
  elseif def.effect == "EFFECT_TRIPLE_KICK" then hits = roll == "max" and 3 or 1
  else hits = (Effects.HIT_COUNTS or {})[def.effect] or 1 end
  return d * hits
end

-- A move that hits more than once.
function Hits.multiHit(def)
  engine()
  local e = def.effect
  return e == "EFFECT_MULTI_HIT" or e == "EFFECT_TRIPLE_KICK" or ((Effects.HIT_COUNTS or {})[e] or 1) > 1
end

-- The usable moves of the enemy that knock the player's Pokemon out this
-- turn at the lowest roll, as { id, def, damage } rows.  None while the
-- player hides behind a Substitute or in the air or underground.
function Hits.knockOuts(b, moves)
  local out = {}
  local p, e = b.player, b.enemy
  if not (p and e) or (p.hp or 0) <= 0 then return out end
  local state = b:volatile(p)
  if (state.substitute or 0) > 0 or state.vanished then return out end
  -- Sturdy at full HP lives through one hit (a multi-hit move still counts
  -- every hit, so it is left as read).
  local sturdy = (p.hp or 0) >= maxHp(p) and Ability.known(b, p) == "STURDY"
  for _, m in ipairs(moves) do
    local ok, d = pcall(Hits.damage, b, e, p, m.id)
    local def = sturdy and b:moveDef(m.id)
    if ok and d and def and not Hits.multiHit(def) then d = math.min(d, (p.hp or 0) - 1) end
    if ok and d and d >= (p.hp or 0) and d > 0 then
      out[#out + 1] = { id = m.id, def = b:moveDef(m.id), damage = d }
    end
  end
  return out
end

-- The most a move the player has shown does to the enemy's Pokemon this
-- turn (highest roll), and the highest priority among those that knock it
-- out (nil when none does).  `shown` is a set of move ids.
function Hits.threat(b, shown)
  local p, e = b.player, b.enemy
  local best, koPriority = 0, nil
  if not (p and e) then return best, koPriority end
  for id in pairs(shown or {}) do
    local ok, d = pcall(Hits.damage, b, p, e, id, "max")
    if ok and d then
      if d > best then best = d end
      if d >= (e.hp or 0) and d > 0 then
        local pr = b.movePriority and b:movePriority(id) or 0
        if koPriority == nil or pr > koPriority then koPriority = pr end
      end
    end
  end
  return best, koPriority
end

return Hits
