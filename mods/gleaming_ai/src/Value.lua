-- What a move is worth in the damage race, for SHARP (docs/dev/ai-baseline.md,
-- "What PRs 2 to 4 fix", PR 4).  Ported from Gleaming Crystal's AiSharp and
-- AiValue, written again on Crystal's engine and moves.
--
-- The race: how many hits the trainer's Pokemon needs to knock the
-- player's out (`eHits`, its best attack at the lowest roll) and how many
-- the player's needs the other way (`pHits`, the player's threat at the
-- highest roll).  The threat is what the AI can know: the moves the
-- player's Pokemon has shown, and, while fewer than four are shown, one
-- assumed move of each of its types it has not shown an attack of
-- (`Value.assumedPower` by level).  Never the move the player chose this
-- turn.
--
-- A status or set-up move costs the turn an attack would have used, so it
-- is worth it only when it moves the race by more than that turn
-- (`Value.verdict`):
--   * a stat move (a boost of the trainer's or a drop of the player's)
--     when it changes how many hits a knock-out takes by two or more, up to
--     +2 (a stat-down down to -2);
--   * sleep, paralysis, Toxic, Leech Seed, confusion and Attract by the
--     matchup: not when the trainer knocks out in two hits anyway;
--   * Swagger only on a Pokemon that has shown special attacks alone;
--   * a screen when it changes the player's hits by two or more.
-- Moves this does not judge (Protect, Substitute, Spikes, weather...) are
-- left to Crystal's own scoring.
--
-- Losing the race to a set-up (Gleaming #901): the player's Pokemon is at
-- +2 in Attack, Sp. Atk or Speed (+1 right after a set-up move) and the
-- trainer's best attack takes less than half its HP.  `Value.answers` lists
-- what stops it.
--
-- Nothing here touches the battle's random numbers; the stages it tries
-- are put back before it returns.
local BASE = (...):gsub("%.Value$", "")
local Hits = require(BASE .. ".Hits")
local Record = require(BASE .. ".Record")
local Works = require(BASE .. ".Works")
local Category = require(BASE .. ".Category")
local Ability = require(BASE .. ".Ability")
local Moves = require(BASE .. ".Moves")

local Value = {}

local Effects, Damage
local function engine()
  Effects = Effects or require("src.battle.gen2.Effects")
  Damage = Damage or require("src.battle.gen2.Damage")
end

local INF = math.huge

-- Stat stages are not raised past this, and stat-downs not pushed below
-- its negative, while an attack does damage.
Value.STAGE_CAP = 2
-- A move that moves the race by this many hits pays for its turn.
Value.GAIN = 2
-- The player's stages that start the race (Gleaming's RACE_STATS).
Value.RACE_STATS = { "attack", "specialAttack", "speed" }

local function maxHp(mon) return mon.maxHp or (mon.stats and mon.stats.hp) or 1 end

local function hitsFor(hp, dmg)
  if not dmg or dmg <= 0 then return INF end
  return math.max(1, math.ceil((hp or 0) / dmg))
end
Value.hitsFor = hitsFor

-- The stats each set-up effect raises on the user (Crystal's, and the ones
-- Gleaming Moveset adds that read the same).
Value.UP = {
  EFFECT_ATTACK_UP = { attack = 1 }, EFFECT_ATTACK_UP_2 = { attack = 2 },
  EFFECT_DEFENSE_UP = { defense = 1 }, EFFECT_DEFENSE_UP_2 = { defense = 2 },
  EFFECT_DEFENSE_CURL = { defense = 1 },
  EFFECT_SPEED_UP = { speed = 1 }, EFFECT_SPEED_UP_2 = { speed = 2 },
  EFFECT_SP_ATK_UP = { specialAttack = 1 }, EFFECT_SP_ATK_UP_2 = { specialAttack = 2 },
  EFFECT_SP_DEF_UP = { specialDefense = 1 }, EFFECT_SP_DEF_UP_2 = { specialDefense = 2 },
  EFFECT_EVASION_UP = { evasion = 1 }, EFFECT_EVASION_UP_2 = { evasion = 2 },
  EFFECT_ACCURACY_UP = { accuracy = 1 }, EFFECT_ACCURACY_UP_2 = { accuracy = 2 },
}
-- The stats each stat-down effect lowers on the target.
Value.DOWN = {
  EFFECT_ATTACK_DOWN = { attack = -1 }, EFFECT_ATTACK_DOWN_2 = { attack = -2 },
  EFFECT_DEFENSE_DOWN = { defense = -1 }, EFFECT_DEFENSE_DOWN_2 = { defense = -2 },
  EFFECT_SPEED_DOWN = { speed = -1 }, EFFECT_SPEED_DOWN_2 = { speed = -2 },
  EFFECT_SP_ATK_DOWN = { specialAttack = -1 }, EFFECT_SP_ATK_DOWN_2 = { specialAttack = -2 },
  EFFECT_SP_DEF_DOWN = { specialDefense = -1 }, EFFECT_SP_DEF_DOWN_2 = { specialDefense = -2 },
  EFFECT_ACCURACY_DOWN = { accuracy = -1 }, EFFECT_ACCURACY_DOWN_2 = { accuracy = -2 },
  EFFECT_EVASION_DOWN = { evasion = -1 }, EFFECT_EVASION_DOWN_2 = { evasion = -2 },
}

local function damaging(def)
  engine()
  return (def.power or 0) > 0 or Effects.AFTER_ANIM[def.effect] == "damage"
end
Value.damaging = damaging

-- Runs fn() with the stages of `side` changed by `delta` ({ stat = n },
-- kept within -6..+6), then puts them back.
local function withStages(b, side, delta, fn)
  local stages = b.stages[side]
  if not stages then return fn() end
  local saved = {}
  for stat, n in pairs(delta) do
    saved[stat] = stages[stat]
    stages[stat] = math.max(-6, math.min(6, (stages[stat] or 0) + n))
  end
  local ok, a, c = pcall(fn)
  for stat in pairs(delta) do stages[stat] = saved[stat] end
  if not ok then error(a, 0) end
  return a, c
end
Value.withStages = withStages

-- Runs fn() reading a bench Pokemon of the trainer's as if it stood on the
-- field: no stages of its own, and its party table left as it was.
local function asBench(b, mon, fn)
  if mon == b.enemy then return fn() end
  local stages, volatile = b.stages.enemy, mon.volatile
  local fresh = {}
  for stat in pairs(stages or {}) do fresh[stat] = 0 end
  b.stages.enemy = fresh
  local ok, a, c = pcall(fn)
  b.stages.enemy, mon.volatile = stages, volatile
  if not ok then error(a, 0) end
  return a, c
end
Value.asBench = asBench

-- The most `attacker`'s working attacks do to the player's Pokemon this
-- turn at the lowest roll (0 when none touches it).  A move that charges
-- first counts half.
function Value.bestHit(b, attacker, moves)
  engine()
  local best = 0
  for _, m in ipairs(moves or (Works.split(b, attacker))) do
    local def = b:moveDef(m.id)
    if def and damaging(def) and (m.pp == nil or m.pp > 0) then
      local charge = Hits.charges(b, def)
      local ok, d = pcall(Hits.damage, b, attacker, b.player, m.id, "min", { charged = charge })
      if ok and d then
        if charge then d = math.floor(d / 2) end
        if d > best then best = d end
      end
    end
  end
  return best
end

-- The assumed move's power by the player's level: what a player can be
-- expected to carry of its own type.
Value.ASSUMED_POWER = { { 45, 90 }, { 30, 80 }, { 18, 60 }, { 0, 40 } }
function Value.assumedPower(level)
  for _, row in ipairs(Value.ASSUMED_POWER) do
    if (level or 0) >= row[1] then return row[2] end
  end
  return 40
end

-- The assumed moves: one per type of the player's Pokemon with no attack
-- of that type shown, none once four moves are shown.
function Value.assumed(b, shown)
  local n, types = 0, {}
  for id in pairs(shown or {}) do
    n = n + 1
    local def = b:moveDef(id)
    if def and (def.power or 0) > 0 and def.type then types[def.type] = true end
  end
  if n >= 4 then return {} end
  local out = {}
  local power = Value.assumedPower(b.player.level)
  for _, t in ipairs(b:battlerTypes(b.player) or {}) do
    if not types[t] then
      types[t] = true
      out[#out + 1] = { id = nil, type = t, power = power, accuracy = 100,
        effect = "EFFECT_NORMAL_HIT", assumed = true }
    end
  end
  return out
end

-- The most the player's shown (and assumed) moves do to `target` this turn
-- at the highest roll, and whether a shown one is special only.
function Value.threat(b, target)
  local r = Record.of(b)
  local shown = Record.shownBy(b, r)
  local best = 0
  local function try(id, def)
    local ok, d = pcall(Hits.damage, b, b.player, target, id, "max", def and { def = def } or nil)
    if ok and d and d > best then best = d end
  end
  local function read()
    return asBench(b, target, function()
      for id in pairs(shown) do try(id) end
      for _, def in ipairs(Value.assumed(b, shown)) do try(nil, def) end
      return best
    end)
  end
  -- A bench Pokemon with Intimidate lowers the player's Attack as it comes
  -- in (src/Ability.lua).
  if target ~= b.enemy and Ability.intimidates(b, target) then
    return withStages(b, "player", { attack = -1 }, read)
  end
  return read()
end

-- The race for the trainer's Pokemon on the field against the player's:
-- { eHits, pHits, first, best, threat }.  `moves`: the trainer's working
-- moves.
function Value.race(b, moves)
  local e, p = b.enemy, b.player
  local best = Value.bestHit(b, e, moves)
  local threat = Value.threat(b, e)
  return {
    best = best, threat = threat,
    eHits = hitsFor(p.hp, best), pHits = hitsFor(e.hp, threat),
    first = Works.movesFirst(b, e),
  }
end

-- The highest of the player's raised RACE_STATS (0 for none).
function Value.playerBoost(b)
  local ps, top = b.stages.player or {}, 0
  for _, k in ipairs(Value.RACE_STATS) do top = math.max(top, ps[k] or 0) end
  return top
end

-- Was the player's last move a set-up move (a boost of its own)?
function Value.lastWasSetup(b)
  local last = b:volatile(b.player).lastMove
  local def = last and b:moveDef(last)
  return def ~= nil and Value.UP[def.effect] ~= nil
end

-- Does `attacker` (on the field or on the bench) hit the player's Pokemon
-- hard enough to take it out in two hits?
function Value.winsRace(b, attacker)
  local best = asBench(b, attacker, function() return Value.bestHit(b, attacker) end)
  return best * 2 >= (b.player.hp or 0)
end

-- Is the trainer's Pokemon on the field losing the race to a set-up?
function Value.losingRace(b)
  if (b.player.hp or 0) <= 0 then return false end
  local boost = Value.playerBoost(b)
  if boost < 1 then return false end
  if boost < 2 and not Value.lastWasSetup(b) then return false end
  return not Value.winsRace(b, b.enemy)
end

local function sumRaised(stages)
  local n = 0
  for _, v in pairs(stages or {}) do
    v = tonumber(v) or 0
    if v > 0 then n = n + v end
  end
  return n
end

local function playerBench(b)
  for _, m in ipairs(b.party or {}) do
    if m ~= b.player and (m.hp or 0) > 0 and not m.isEgg then return true end
  end
  return false
end

local function enemyBench(b)
  for i, m in ipairs(b.enemyParty or {}) do
    if i ~= b.enemyIndex and (m.hp or 0) > 0 and not m.isEgg then return true end
  end
  return false
end

-- How each effect answers a boosted player (Value.answer).
local ANSWER = {}

ANSWER.EFFECT_LEECH_SEED = function(b)
  local p = b.player
  for _, t in ipairs(b:battlerTypes(p) or {}) do
    if t == "GRASS" then return nil end
  end
  if not b:volatile(p).leechSeed then return "status" end
end

local function slows(_, _, _, p) if not p.status then return "status" end end
ANSWER.EFFECT_SLEEP = slows
ANSWER.EFFECT_TOXIC = slows
ANSWER.EFFECT_PARALYZE = function(_, _, ps, p)
  if not p.status and (ps.speed or 0) >= 1 then return "status" end
end
ANSWER.EFFECT_BURN = function(_, _, ps, p)
  if not p.status and (ps.attack or 0) >= 1 then return "status" end
end

ANSWER.EFFECT_RESET_STATS = function(b, _, ps)
  if sumRaised(ps) > sumRaised(b.stages.enemy) then return "haze" end
end

-- Crystal's Roar and Whirlwind fail when the user moves first.
ANSWER.EFFECT_FORCE_SWITCH = function(b, race)
  if playerBench(b) and not (race and race.first) then return "roar" end
end

ANSWER.EFFECT_ENCORE = function(b)
  if Value.lastWasSetup(b) then return "encore" end
end

ANSWER.EFFECT_PERISH_SONG = function(b, _, _, p)
  if enemyBench(b) and not b:volatile(p).perish then return "perish" end
end

-- How `def` answers a boosted player, or nil: "status" (sleep, Toxic,
-- Leech Seed, paralysis on raised Speed, a burn on raised Attack: the
-- boosted Pokemon is slowed down or runs out of HP), "haze", "roar",
-- "encore", "drop" (lowers a raised stat), "perish".
function Value.answer(b, def, race)
  if not def or damaging(def) then return nil end
  local p, ps = b.player, b.stages.player or {}
  local rule = ANSWER[def.effect]
  if rule then return rule(b, race, ps, p) end
  local down = Value.DOWN[def.effect]
  if down then
    for stat in pairs(down) do
      if (ps[stat] or 0) >= 1 then return "drop" end
    end
  end
  return nil
end

-- The order SHARP takes the answers in.
Value.ANSWER_ORDER = { status = 1, encore = 2, haze = 3, roar = 4, drop = 5, perish = 6 }

-- Does bench Pokemon `mon` carry an answer to the boost?
function Value.hasAnswer(b, mon)
  for _, m in ipairs(mon.moves or {}) do
    local def = b:moveDef(m.id)
    if def and (m.pp or 1) > 0 then
      local kind = Value.answer(b, def)
      if kind and kind ~= "roar" then return true end
    end
  end
  return false
end

-- Can bench Pokemon `mon` take the race over?  It wins it or carries an
-- answer, and lives long enough to act: the switch-in hit, and one more
-- when the boosted Pokemon is faster (the player's shown and assumed
-- moves at the highest roll, at the boosted stages).
function Value.raceAnswer(b, mon)
  if not (Value.winsRace(b, mon) or Value.hasAnswer(b, mon)) then return false end
  local speed = (mon.stats and mon.stats.speed) or 0
  local ok, theirs = pcall(b.effectiveSpeed, b, b.player)
  local hits = (ok and speed > (theirs or 0)) and 1 or 2
  return Value.threat(b, mon) * hits < (mon.hp or 0)
end

-- ------------------------------------------------------------ verdicts
-- Each rule answers "yes" (worth the turn), "no" (an attack plays
-- better) or nil (not judged here), for the move `def` in the race `v`.
local VERDICT = {}

local function stage(b, side, stat) return ((b.stages[side] or {})[stat]) or 0 end

-- The trainer's hits after its own boost.
local function eHitsAfter(b, delta, moves)
  return withStages(b, "enemy", delta, function()
    return hitsFor(b.player.hp, Value.bestHit(b, b.enemy, moves))
  end)
end

-- The player's hits after a change of `side`'s stages.
local function pHitsAfter(b, side, delta)
  return withStages(b, side, delta, function()
    return hitsFor(b.enemy.hp, Value.threat(b, b.enemy))
  end)
end

local function survivesTwo(v) return v.pHits > 2 end

-- A boost of the trainer's own.
local function boost(b, v, def, moves, _, delta)
  delta = delta or Value.UP[def.effect]
  for stat in pairs(delta) do
    if stage(b, "enemy", stat) >= Value.STAGE_CAP then return "no" end
  end
  if delta.evasion or delta.accuracy then
    -- One stage, while the trainer lasts: the player misses a hit in four.
    for stat in pairs(delta) do
      if stage(b, "enemy", stat) >= 1 then return "no" end
    end
    if survivesTwo(v) and v.eHits >= 2 then return "yes" end
    return "no"
  end
  if delta.attack or delta.specialAttack then
    if not survivesTwo(v) then return "no" end
    local after = eHitsAfter(b, delta, moves)
    if v.eHits ~= INF and v.eHits - after >= Value.GAIN and v.pHits > 1 + after then return "yes" end
    return "no"
  end
  if delta.speed then
    -- Moving first is worth a hit, not the turn: no.
    return "no"
  end
  if delta.defense or delta.specialDefense then
    if v.eHits <= 1 or v.threat <= 0 then return "no" end
    local after = pHitsAfter(b, "enemy", delta)
    if after ~= INF and after - v.pHits >= Value.GAIN then return "yes" end
    if after == INF and v.pHits ~= INF then return "yes" end
    return "no"
  end
  return nil
end

-- A drop of the player's stats.
local function drop(b, v, def, moves)
  local delta = Value.DOWN[def.effect]
  for stat in pairs(delta) do
    if stage(b, "player", stat) <= -Value.STAGE_CAP then return "no" end
  end
  if delta.accuracy or delta.evasion then
    if delta.evasion then return nil end
    if stage(b, "player", "accuracy") <= -1 then return "no" end
    if survivesTwo(v) and v.eHits >= 2 then return "yes" end
    return "no"
  end
  if delta.defense or delta.specialDefense then
    if not survivesTwo(v) then return "no" end
    local after = withStages(b, "player", delta, function()
      return hitsFor(b.player.hp, Value.bestHit(b, b.enemy, moves))
    end)
    if v.eHits ~= INF and v.eHits - after >= Value.GAIN and v.pHits > 1 + after then return "yes" end
    return "no"
  end
  if delta.attack or delta.specialAttack then
    if v.eHits <= 1 or v.threat <= 0 then return "no" end
    local after = pHitsAfter(b, "player", delta)
    if after ~= INF and after - v.pHits >= Value.GAIN then return "yes" end
    return "no"
  end
  if delta.speed then return "no" end
  return nil
end

for effect in pairs(Value.UP) do VERDICT[effect] = boost end

-- Curse on a Pokemon that is not a Ghost: Attack and Defense up (its Speed
-- drop is not weighed); a Ghost's Curse is left to Crystal's scoring.
VERDICT.EFFECT_CURSE = function(b, v, def, moves, id)
  for _, t in ipairs(b:battlerTypes(b.enemy) or {}) do
    if t == "GHOST" then return nil end
  end
  return boost(b, v, def, moves, id, { attack = 1, defense = 1 })
end
for effect in pairs(Value.DOWN) do VERDICT[effect] = drop end

-- Sleep: a few free turns, unless the trainer knocks out in two anyway.
VERDICT.EFFECT_SLEEP = function(_, v)
  if v.eHits >= 3 or (v.eHits == 2 and not v.first) then return "yes" end
  return "no"
end

-- Paralysis: the player's Pokemon loses its speed and a turn in four.
VERDICT.EFFECT_PARALYZE = function(_, v)
  if v.eHits >= 3 then return "yes" end
  if v.eHits == 2 and not v.first and v.pHits >= 2 then return "yes" end
  return "no"
end

-- Toxic, Poison and Leech Seed pay over turns (PR 3 already sets them
-- aside when the race is short).
local function residual(_, v)
  if v.eHits >= 3 and v.pHits >= 3 then return "yes" end
  return "no"
end
VERDICT.EFFECT_TOXIC = residual
VERDICT.EFFECT_POISON = residual
VERDICT.EFFECT_LEECH_SEED = residual

-- Confusion and Attract: a coin each turn, worth it in a long race.
local function coinStatus(_, v)
  if v.eHits >= 3 and v.pHits >= 2 then return "yes" end
  return "no"
end
VERDICT.EFFECT_CONFUSE = coinStatus
VERDICT.EFFECT_ATTRACT = coinStatus

-- Swagger: +2 Attack for the player's Pokemon, so only on one that has
-- shown special attacks and no physical one.
VERDICT.EFFECT_SWAGGER = function(b, v)
  engine()
  local special, physical = false, false
  for id in pairs(Record.shownBy(b, Record.of(b))) do
    local def = b:moveDef(id)
    if def and (def.power or 0) > 0 then
      if Category.physical(b, id, def) then physical = true else special = true end
    end
  end
  if special and not physical and v.eHits >= 3 then return "yes" end
  return "no"
end

-- Reflect and Light Screen halve one kind of hit: worth it when the
-- player's threat is of that kind and the halving moves the race.
local function screen(physicalScreen)
  return function(b, v)
    engine()
    if v.eHits <= 1 or v.threat <= 0 then return "no" end
    local r = Record.of(b)
    local best = 0
    for id in pairs(Record.shownBy(b, r)) do
      local def = b:moveDef(id)
      if def and (def.power or 0) > 0
          and Category.physical(b, id, def) == physicalScreen then
        local ok, d = pcall(Hits.damage, b, b.player, b.enemy, id, "max")
        if ok and d and d > best then best = d end
      end
    end
    if best < v.threat then return "no" end
    local after = hitsFor(b.enemy.hp, math.floor(best / 2))
    if after - v.pHits >= Value.GAIN then return "yes" end
    return "no"
  end
end
VERDICT.EFFECT_REFLECT = screen(true)
VERDICT.EFFECT_LIGHT_SCREEN = screen(false)

-- Recover and the like (PR 3 keeps them under three quarters): worth it at
-- half the HP or less when the HP it gives back holds two more of the
-- player's hits than the trainer has now (a heal that only trades with the
-- player's hit stalls).
VERDICT.EFFECT_HEAL = function(b, v, _, _, id)
  if id == "REST" then return nil end
  local e = b.enemy
  local full = maxHp(e)
  local follow = Value.follow(b, "heal", v)
  if follow then return follow end
  if (e.hp or 0) * 2 > full then return "no" end
  if v.threat <= 0 then return "yes" end
  local after = hitsFor(math.min(full, (e.hp or 0) + math.floor(full / 2)), v.threat)
  if after - v.pHits >= Value.GAIN then return "yes" end
  return "no"
end
VERDICT.EFFECT_MORNING_SUN = VERDICT.EFFECT_HEAL
VERDICT.EFFECT_SYNTHESIS = VERDICT.EFFECT_HEAL
VERDICT.EFFECT_MOONLIGHT = VERDICT.EFFECT_HEAL

-- Haze and Roar away from a boosted player: a turn for little.
VERDICT.EFFECT_RESET_STATS = function(b)
  if sumRaised(b.stages.player) == 0 then return "no" end
  return nil
end
VERDICT.EFFECT_FORCE_SWITCH = function(b)
  if sumRaised(b.stages.player) == 0 then return "no" end
  return nil
end

-- Focus Energy (a critical hit in eight) and Spite (a few PP): a turn
-- for little while an attack does damage.
VERDICT.EFFECT_FOCUS_ENERGY = function() return "no" end
VERDICT.EFFECT_SPITE = function() return "no" end

-- Disable: worth it on the player's strongest shown attack while it is
-- winning the race; a turn for little otherwise.
VERDICT.EFFECT_DISABLE = function(b, v)
  local last = b:volatile(b.player).lastMove
  local def = last and b:moveDef(last)
  if not def or (def.power or 0) <= 0 then return "no" end
  local ok, d = pcall(Hits.damage, b, b.player, b.enemy, last, "max")
  if not ok or not d or d < v.threat then return "no" end
  if v.pHits <= v.eHits and v.pHits >= 2 then return "yes" end
  return "no"
end

-- Lock-On and Mind Reader: only for a one-hit knock-out move.
local function knowsOhko(b)
  for _, m in ipairs(b.enemy.moves or {}) do
    local def = b:moveDef(m.id)
    if def and def.effect == "EFFECT_OHKO" and (m.pp or 1) > 0 then return true end
  end
  return false
end
VERDICT.EFFECT_LOCK_ON = function(b, v)
  if knowsOhko(b) and not b:volatile(b.player).lockOn and v.pHits >= 2 then return "yes" end
  return "no"
end

-- Protect, Detect and Endure: not twice in a row (the second mostly
-- fails).
local function guard(b)
  if (b:volatile(b.enemy).protectCount or 0) > 0 then return "no" end
  return nil
end
VERDICT.EFFECT_PROTECT = function(b, v)
  if (b:volatile(b.enemy).protectCount or 0) > 0 then return "no" end
  return Value.follow(b, "protect", v)
end
VERDICT.EFFECT_ENDURE = guard
VERDICT.EFFECT_SUBSTITUTE = function(b, v) return Value.follow(b, "substitute", v) end

-- The poison follow-up (Gleaming's RESIDUAL_FOLLOW, docs/dev/ai-gaps-plan.md
-- PR 3): while the player's Pokemon is badly poisoned, poisoned or
-- seeded, a turn the trainer's Pokemon does not lose plays for it:
--   * a healing move under two thirds of the HP, when the HP it gives
--     back lives through the player's threat (else the heal is wasted);
--   * Protect or Detect when it did not protect last turn (the poison
--     ticks for free);
--   * Substitute above half the HP with none up.
-- src/Sharp.lua counts the ones the trainer takes.

-- Is the player's Pokemon losing HP to poison or Leech Seed?
function Value.playerDraining(b)
  local status = b.player and b.player.status
  if status == "toxic" or status == "poison" then return true end
  return b:volatile(b.player).leechSeed and true or false
end

-- "yes" when the follow-up takes the move of `kind` ("heal", "protect",
-- "substitute"), else nil (the move's other rules answer).
function Value.follow(b, kind, v)
  if not Value.playerDraining(b) then return nil end
  local e = b.enemy
  local hp, full = e.hp or 0, maxHp(e)
  local take = false
  if kind == "heal" then
    local healed = math.min(full, hp + math.floor(full / 2))
    take = hp * 3 < full * 2 and healed > (v and v.threat or 0)
  elseif kind == "protect" then
    take = true
  elseif kind == "substitute" then
    take = hp * 2 > full and (b:volatile(e).substitute or 0) <= 0
  end
  if not take then return nil end
  return "yes"
end

Value.FOLLOW_KIND = { EFFECT_HEAL = "heal", EFFECT_MORNING_SUN = "heal", EFFECT_SYNTHESIS = "heal",
  EFFECT_MOONLIGHT = "heal", EFFECT_PROTECT = "protect", EFFECT_SUBSTITUTE = "substitute" }

-- The follow-up kind of the move `id` while the player's Pokemon drains,
-- or nil.
function Value.followKind(b, id)
  local def = id and b:moveDef(id)
  local kind = def and Value.FOLLOW_KIND[def.effect]
  if kind and id ~= "REST" and Value.playerDraining(b) then return kind end
  return nil
end

-- What the small rules said (docs/dev/ai-gaps-plan.md, PR 4), in
-- Moves.stats.sharp beside SHARP's own counters.
local function count(key)
  local S = Moves.stats.sharp
  if S then S[key] = (S[key] or 0) + 1 end
end

-- Spikes (Gleaming Crystal's AiValue): on the user's first turn, worth it
-- when the player has three Pokemon or more to send in over them and the
-- user lives through two hits; not when the player has two or fewer.
function Value.playerLeft(b)
  local n = 0
  for _, mon in ipairs(b.party or {}) do
    if (mon.hp or 0) > 0 and not mon.isEgg then n = n + 1 end
  end
  return n
end
VERDICT.EFFECT_SPIKES = function(b, v)
  local left = Value.playerLeft(b)
  if left <= 2 then count("spikesNo") return "no" end
  if (b:volatile(b.enemy).turnsTaken or 0) == 0 and v.pHits >= 2 then
    count("spikesYes")
    return "yes"
  end
  return nil
end

-- Low HP (Gleaming Crystal's AiValue): at a third of the HP or less, with
-- the player's next hit knocking the user out, a move that does not stop
-- that hit wastes the last turn: only one that stops it is worth it.
Value.STOPS = {
  -- From a faster user, on a Pokemon with no status.
  EFFECT_SLEEP = "first", EFFECT_PARALYZE = "first",
  -- A heal from a faster user.
  EFFECT_HEAL = "first", EFFECT_MORNING_SUN = "first", EFFECT_SYNTHESIS = "first",
  EFFECT_MOONLIGHT = "first",
  -- Always (Protect and Detect not twice running: their own rule).
  EFFECT_PROTECT = "always", EFFECT_ENDURE = "always", EFFECT_SUBSTITUTE = "always",
}
-- Moves the low HP rule leaves to their own rules: they are made for the
-- last turn.
Value.LAST_TURN = { EFFECT_DESTINY_BOND = true, EFFECT_PERISH_SONG = true }

-- "yes", "no" or nil (not at low HP) for a non-damaging move.
function Value.lowHp(b, v, def)
  local e = b.enemy
  if (e.hp or 0) * 3 > maxHp(e) or v.pHits > 1 then return nil end
  if Value.LAST_TURN[def.effect] then return nil end
  local stop = Value.STOPS[def.effect]
  if stop == "always" or (stop == "first" and v.first) then
    if (def.effect == "EFFECT_SLEEP" or def.effect == "EFFECT_PARALYZE") and b.player.status then
      count("lowNo")
      return "no"
    end
    if def.effect == "EFFECT_PROTECT" and (b:volatile(e).protectCount or 0) > 0 then return "no" end
    count("lowStop")
    return "yes"
  end
  count("lowNo")
  return "no"
end

-- "yes", "no" or nil for move `m` (a { id } of the trainer's list).
function Value.verdict(b, v, m, moves)
  local def = b:moveDef(m.id)
  if not def or damaging(def) then return nil end
  local okLow, low = pcall(Value.lowHp, b, v, def)
  if okLow and low then return low end
  local rule = VERDICT[def.effect]
  if not rule then return nil end
  local ok, why = pcall(rule, b, v, def, moves, m.id)
  if ok then return why end
  return nil
end

-- Which "yes" plays first when several do.
Value.YES_ORDER = {
  EFFECT_SLEEP = 1, EFFECT_PARALYZE = 2, EFFECT_TOXIC = 3, EFFECT_LEECH_SEED = 4,
  EFFECT_POISON = 5, EFFECT_HEAL = 6, EFFECT_MORNING_SUN = 6, EFFECT_SYNTHESIS = 6,
  EFFECT_MOONLIGHT = 6, EFFECT_PROTECT = 7, EFFECT_SUBSTITUTE = 8,
}
function Value.yesRank(b, m)
  local def = b:moveDef(m.id)
  if not def then return 99 end
  if Value.YES_ORDER[def.effect] then return Value.YES_ORDER[def.effect] end
  if Value.UP[def.effect] then return 10 end
  if Value.DOWN[def.effect] then return 11 end
  return 20
end

-- ------------------------------------------------------------ attacks
-- Effects that cost the turn after, the user's HP or its life: the
-- attack's value is cut (a knock-out with one is PR 3's, which prefers one without).
local COSTLY = { EFFECT_HYPER_BEAM = 0.5, EFFECT_RECOIL_HIT = 0.75, EFFECT_JUMP_KICK = 0.75,
  EFFECT_RAMPAGE = 0.75, EFFECT_SELFDESTRUCT = 0.5 }

-- Crystal's accuracy stage multipliers, as fractions.
local function stageAccuracy(n)
  if n >= 0 then return (3 + n) / 3 end
  return 3 / (3 - n)
end

-- What an attack is worth this turn: its damage at the lowest roll (no
-- more than the HP left) times its chance to hit, less a drawback; nil
-- when it cannot be read ahead (Counter, Psywave, Present...).
function Value.attack(b, m)
  engine()
  local def = b:moveDef(m.id)
  if not def or not damaging(def) then return nil end
  -- A one-hit knock-out move (PR 2 already set it aside against a higher
  -- level): the HP left, at its chance.
  if def.effect == "EFFECT_OHKO" then
    local acc = b:volatile(b.player).lockOn and 100 or math.min(100, def.accuracy or 30)
    return (b.player.hp or 0) * acc / 100
  end
  local charge = Hits.charges(b, def)
  local ok, d = pcall(Hits.damage, b, b.enemy, b.player, m.id, "min", { charged = charge })
  if not ok or d == nil then return nil end
  d = math.min(d, b.player.hp or 0)
  if charge then d = d / 2 end
  local acc = def.accuracy or 100
  if acc <= 0 or def.effect == "EFFECT_ALWAYS_HIT" then acc = 100
  else
    local n = stage(b, "enemy", "accuracy") - stage(b, "player", "evasion")
    acc = math.min(100, acc * stageAccuracy(math.max(-6, math.min(6, n))))
  end
  return d * acc / 100 * (COSTLY[def.effect] or 1)
end

return Value
