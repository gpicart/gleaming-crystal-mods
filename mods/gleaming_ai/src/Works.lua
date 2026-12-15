-- Moves that cannot work (docs/dev/ai-baseline.md, "What PRs 2 to 4 fix",
-- PR 2).  IMPROVED and SHARP never pick a move that fails for sure in the
-- battle as it stands, and a Pokemon with nothing that can work is switched
-- out for one that has something.
--
-- Each rule reads the same state the engine reads when the move runs
-- (src/battle/gen2/Battle.lua, CrystalRules.lua, MoveRules.lua at the pinned
-- gen1recomp), so "fails for sure" means what it says: a move that only
-- might fail (a miss, Crystal's quarter fail for a trainer's status move,
-- Protect twice in a row) is left to the scoring.
--
-- Where a move needs the player to have moved (Disable, Spite, Encore,
-- Mimic, Mirror Move), it is dismissed only when the enemy should move
-- first: from behind, the player's move of this turn is what it answers.
local Category = require((...):gsub("%.Works$", "") .. ".Category")
local Ability = require((...):gsub("%.Works$", "") .. ".Ability")

local Works = {}

local ENGINE_DAMAGE = "src.battle.gen2.Damage"
local ENGINE_EFFECTS = "src.battle.gen2.Effects"

local Damage, Effects
local function engine()
  Damage = Damage or require(ENGINE_DAMAGE)
  Effects = Effects or require(ENGINE_EFFECTS)
end

local MAX_STAGE = 6

-- The status each status move inflicts (Battle.STATUS_EFFECTS).
local STATUS = {
  EFFECT_SLEEP = "sleep", EFFECT_POISON = "poison", EFFECT_TOXIC = "toxic",
  EFFECT_PARALYZE = "paralyze", EFFECT_BURN = "burn", EFFECT_FREEZE = "freeze",
  EFFECT_CONFUSE = "confuse",
}

-- Damaging effects whose type is not read against the target: Future Sight
-- is typeless when it lands, Beat Up hits with no types.
local TYPELESS = { EFFECT_FUTURE_SIGHT = true, EFFECT_BEAT_UP = true }

-- Effects that copy or answer the player's last move.
local NEEDS_LAST = {
  EFFECT_DISABLE = true, EFFECT_SPITE = true, EFFECT_ENCORE = true,
  EFFECT_MIMIC = true, EFFECT_MIRROR_MOVE = true,
}

local function maxHp(mon)
  return mon.maxHp or (mon.stats and mon.stats.hp) or 1
end

-- The volatile of a mon on the field, or what a bench mon carries (nothing,
-- after a switch): never created on a bench mon, which is the party's own
-- table.
local function vol(b, mon)
  if mon == b.player or mon == b.enemy then return b:volatile(mon) end
  return mon.volatile or {}
end

-- A bench mon comes in with no stat stages.
local function stagesOf(b, mon)
  if mon == b.enemy then return b.stages.enemy or {} end
  if mon == b.player then return b.stages.player or {} end
  return {}
end

local function hasType(types, wanted)
  for _, t in ipairs(types or {}) do if t == wanted then return true end end
  return false
end

local function typesOf(b, mon)
  if mon == b.player or mon == b.enemy then return b:battlerTypes(mon) or {} end
  local def = b.speciesDef and b:speciesDef(mon)
  return (def and def.types) or mon.types or {}
end

-- The type a move hits with: Hidden Power's comes from the user's DVs.
local function moveType(b, mon, def)
  if def.effect == "EFFECT_HIDDEN_POWER" and b.hiddenPower then
    local _, t = b:hiddenPower(mon)
    if t then return t end
  end
  return def.type
end

local function damaging(def)
  engine()
  return (def.power or 0) > 0 or Effects.AFTER_ANIM[def.effect] == "damage"
end

-- Whether `mon` should move ahead of the player, by Speed alone (the AI
-- does not know the player's move, so priority is not counted).
function Works.movesFirst(b, mon)
  local ok, mine = pcall(b.effectiveSpeed, b, mon)
  local ok2, theirs = pcall(b.effectiveSpeed, b, b.player)
  if not (ok and ok2) then return true end
  return (mine or 0) > (theirs or 0)
end

-- How hard `def`, used by `mon`, hits the player's Pokemon by type, in
-- Crystal's tenths (10 neutral, 5 half, 2 a quarter, 0 immune); typeless
-- effects are neutral.
function Works.multiplier(b, mon, def)
  engine()
  if TYPELESS[def.effect] then return 10 end
  local matchups = b.matchupsAgainst and b:matchupsAgainst(b.player)
    or (b.data.type_chart and b.data.type_chart.matchups)
  return Damage.typeMultiplier(moveType(b, mon, def), b:battlerTypes(b.player) or {}, matchups) or 10
end

-- Another able Pokemon in `party` than `except`.
local function bench(party, except)
  for _, m in ipairs(party or {}) do
    if m ~= except and (m.hp or 0) > 0 and not m.isEgg then return true end
  end
  return false
end

local function knows(mon, id)
  for _, m in ipairs(mon.moves or {}) do if m.id == id then return true end end
  return false
end

local function substitute(state) return (state.substitute or 0) > 0 end

-- The player's last move, the one Disable, Spite, Encore, Mimic, Mirror
-- Move, Counter and Mirror Coat read.
local function lastMove(b, keptToo)
  local target = vol(b, b.player)
  return target.lastMove or (keptToo and target.lastMoveKept) or nil
end

-- The rules, one per effect.  Each takes the case `c` (Works.reason builds
-- it) and answers why the move cannot work, or nil.
local RULES = {}

-- An attack: the target's types (after Foresight), then what the effect
-- itself needs.
local function attackReason(c)
  local b, mon, def, effect = c.b, c.mon, c.def, c.def.effect
  if effect == "EFFECT_FUTURE_SIGHT" and b.moveRuleFutureSight and b.moveRuleFutureSight.enemy then
    return "already"
  end
  if not TYPELESS[effect] then
    local matchups = b.matchupsAgainst and b:matchupsAgainst(c.player)
      or (b.data.type_chart and b.data.type_chart.matchups)
    if Damage.typeMultiplier(moveType(b, mon, def), c.playerTypes, matchups) == 0 then
      return "immune"
    end
  end
  local rule = RULES[effect]
  return rule and rule(c) or nil
end

RULES.EFFECT_DREAM_EATER = function(c)
  if c.player.status ~= "sleep" then return "awake" end
end
RULES.EFFECT_SNORE = function(c)
  if c.mon.status ~= "sleep" then return "awake" end
end
RULES.EFFECT_SLEEP_TALK = RULES.EFFECT_SNORE
RULES.EFFECT_OHKO = function(c)
  if not Effects.ohkoAccuracy(c.def.accuracyRaw, c.mon.level, c.player.level) then return "level" end
end

-- Counter and Mirror Coat answer the hit taken this turn: the AI reads the
-- player's last move as the one it will use again.
local function counterRule(c)
  local last = lastMove(c.b)
  local lastDef = last and c.b:moveDef(last)
  if not lastDef or (lastDef.power or 0) <= 0 or Effects.COUNTER[lastDef.effect] then
    return "counter"
  end
  local physical = Category.physical(c.b, last, lastDef)
  if physical ~= (Effects.COUNTER[c.def.effect] == "physical") then return "counter" end
end
RULES.EFFECT_COUNTER, RULES.EFFECT_MIRROR_COAT = counterRule, counterRule

-- A status move: one status at a time, then Safeguard, a Substitute and the
-- target's type.
local function statusReason(c, status)
  local b, player = c.b, c.player
  if status == "confuse" then
    if c.target.confuseCount then return "has" end
  elseif player.status then
    return "has"
  end
  if b.safeguarded and b:safeguarded(player) then return "safeguard" end
  if substitute(c.target) then return "substitute" end
  if b.statusRefusedByType and b:statusRefusedByType(player, moveType(b, c.mon, c.def), status) then
    return "immune"
  end
end

-- A stat move: the stage at its cap, then Mist and a Substitute for a drop.
local function statReason(c, change)
  local stat, delta, who = change[1], change[2], change[3]
  if who == "self" then
    if delta > 0 and (stagesOf(c.b, c.mon)[stat] or 0) >= MAX_STAGE then return "maxed" end
    return nil
  end
  if delta < 0 and (stagesOf(c.b, c.player)[stat] or 0) <= -MAX_STAGE then return "maxed" end
  if c.target.mist then return "mist" end
  if substitute(c.target) then return "substitute" end
end

-- Disable, Spite, Encore, Mimic and Mirror Move: the player's last move.
local function lastMoveReason(c)
  local b, effect = c.b, c.def.effect
  local last = lastMove(b, effect == "EFFECT_ENCORE")
  if effect == "EFFECT_DISABLE" and c.target.disabled then return "already" end
  if effect == "EFFECT_ENCORE" and c.target.encore then return "already" end
  if not last then
    if Works.movesFirst(b, c.mon) then return "nolast" end
    return nil
  end
  if effect == "EFFECT_MIMIC" or effect == "EFFECT_MIRROR_MOVE" then
    if knows(c.mon, last) then return "known" end
    return nil
  end
  if effect == "EFFECT_ENCORE" and Effects.ENCORE_BLOCKED[last] then return "nolast" end
  local entry
  for _, m in ipairs(c.player.moves or {}) do if m.id == last then entry = m end end
  if not entry or (entry.pp or 0) <= 0 or last == "STRUGGLE" then return "nolast" end
end
for effect in pairs(NEEDS_LAST) do RULES[effect] = lastMoveReason end

RULES.EFFECT_TELEPORT = function(c)
  if not c.b.wild then return "trainer" end
end
RULES.EFFECT_SPLASH = function() return "nothing" end
RULES.EFFECT_PSYCH_UP = function(c)
  for _, v in pairs(stagesOf(c.b, c.player)) do if v ~= 0 then return nil end end
  return "nothing"
end
RULES.EFFECT_FORESIGHT = function(c)
  if c.target.identified then return "already" end
  if not hasType(c.playerTypes, "GHOST") and (stagesOf(c.b, c.player).evasion or 0) <= 0 then
    return "useless"
  end
end
RULES.EFFECT_FOCUS_ENERGY = function(c)
  if c.own.focusEnergy then return "already" end
end
RULES.EFFECT_MIST = function(c)
  if c.own.mist then return "already" end
end
local SCREENS = { EFFECT_LIGHT_SCREEN = "lightScreen", EFFECT_REFLECT = "reflect",
  EFFECT_SAFEGUARD = "safeguard" }
for effect, key in pairs(SCREENS) do
  RULES[effect] = function(c)
    local side = c.b.screens and c.b.screens.enemy or {}
    if (side[key] or 0) > 0 then return "already" end
  end
end
RULES.EFFECT_BELLY_DRUM = function(c)
  if (c.mon.hp or 0) <= math.max(1, math.floor(maxHp(c.mon) / 2)) then return "hp" end
  if (stagesOf(c.b, c.mon).attack or 0) >= MAX_STAGE then return "maxed" end
end
local function healRule(c)
  if (c.mon.hp or 0) >= maxHp(c.mon) then return "full" end
end
RULES.EFFECT_HEAL = healRule
RULES.EFFECT_SUBSTITUTE = function(c)
  if substitute(c.own) then return "already" end
  if (c.mon.hp or 0) <= Effects.substituteCost(maxHp(c.mon)) then return "hp" end
end
RULES.EFFECT_LEECH_SEED = function(c)
  if hasType(c.playerTypes, "GRASS") then return "immune" end
  if c.target.leechSeed then return "already" end
  if substitute(c.target) then return "substitute" end
end
RULES.EFFECT_CURSE = function(c)
  if hasType(typesOf(c.b, c.mon), "GHOST") then
    if c.target.cursed then return "already" end
    if substitute(c.target) then return "substitute" end
    return nil
  end
  local s = stagesOf(c.b, c.mon)
  if (s.attack or 0) >= MAX_STAGE and (s.defense or 0) >= MAX_STAGE then return "maxed" end
end
RULES.EFFECT_SWAGGER = function(c)
  if (stagesOf(c.b, c.player).attack or 0) >= MAX_STAGE then return "maxed" end
end
RULES.EFFECT_MEAN_LOOK = function(c)
  if c.own.trapsTarget then return "already" end
  -- Its own Shadow Tag, Arena Trap or Magnet Pull already holds the player.
  if c.mon == c.b.enemy and Ability.traps(c.b, c.mon, c.player) then return "already" end
end
RULES.EFFECT_SPIKES = function(c)
  if c.b.spikes and c.b.spikes.player then return "already" end
end
RULES.EFFECT_PERISH_SONG = function(c)
  if c.target.perish and c.own.perish then return "already" end
end
RULES.EFFECT_FORCE_SWITCH = function(c)
  if not bench(c.b.party, c.player) then return "nobench" end
end
RULES.EFFECT_BATON_PASS = function(c)
  if not bench(c.b.enemyParty, c.mon) then return "nobench" end
end
RULES.EFFECT_NIGHTMARE = function(c)
  if c.player.status ~= "sleep" or c.target.nightmare then return "awake" end
  if substitute(c.target) then return "substitute" end
end
RULES.EFFECT_ATTRACT = function(c)
  local mine, theirs = c.mon.gender or "unknown", c.player.gender or "unknown"
  if mine == "unknown" or theirs == "unknown" or mine == theirs then return "gender" end
  if c.target.attract then return "already" end
end
RULES.EFFECT_TRANSFORM = function(c)
  if c.target.transformed then return "already" end
end
RULES.EFFECT_PAIN_SPLIT = function(c)
  if substitute(c.target) then return "substitute" end
end
RULES.EFFECT_LOCK_ON = function(c)
  if substitute(c.target) then return "substitute" end
  if c.target.lockOn then return "already" end
end
RULES.EFFECT_CONVERSION = function(c)
  local types = typesOf(c.b, c.mon)
  for _, m in ipairs(c.mon.moves or {}) do
    local d = c.b:moveDef(m.id)
    local t = d and d.type
    if t and t ~= "CURSE_TYPE" and t ~= types[1] and t ~= types[2] then return nil end
  end
  return "nothing"
end
RULES.EFFECT_HEAL_BELL = function(c)
  if c.mon.status then return nil end
  for _, m in ipairs(c.b.enemyParty or {}) do if m.status then return nil end end
  return "nothing"
end

-- Why `id` cannot work for `mon` (the enemy's active Pokemon or one on its
-- bench) against the player's active Pokemon, or nil when it may work.
function Works.reason(b, mon, id)
  engine()
  local def = b:moveDef(id)
  if not def or not b.player then return nil end
  local c = { b = b, mon = mon, def = def, player = b.player,
    target = vol(b, b.player), own = vol(b, mon),
    playerTypes = b:battlerTypes(b.player) or {} }
  local effect = def.effect
  -- The player's ability stops or drinks it, or its own refuses it
  -- (src/Ability.lua: as far as the trainer knows).
  if Ability.stops(b, mon, b.player, id) then return "ability" end
  if damaging(def) then return attackReason(c) end
  if STATUS[effect] then return statusReason(c, STATUS[effect]) end
  local change = Effects.STAT_CHANGES[effect]
  if change then return statReason(c, change) end
  if Effects.SUN_HEAL[effect] then return healRule(c) end
  if Effects.WEATHER[effect] then
    if b.weather == Effects.WEATHER[effect] then return "already" end
    if Ability.cloudNine(b) then return "cloudnine" end
    return nil
  end
  local rule = RULES[effect]
  return rule and rule(c) or nil
end

-- The moves `mon` may pick (the engine's usable list for the one on the
-- field, the moves with PP for a bench Pokemon).
function Works.usable(b, mon)
  if mon == b.enemy then return b:usableMoves(mon) end
  local out = {}
  for _, m in ipairs(mon.moves or {}) do
    if (m.pp or 0) > 0 then out[#out + 1] = m end
  end
  return out
end

-- The usable moves split in two: those that may work and those that cannot.
function Works.split(b, mon)
  local ok, gone = {}, {}
  for _, m in ipairs(Works.usable(b, mon)) do
    local okR, why = pcall(Works.reason, b, mon, m.id)
    if okR and why then gone[#gone + 1] = { move = m, reason = why }
    else ok[#ok + 1] = m end
  end
  return ok, gone
end

-- True when `mon` has usable moves and none of them can work.
function Works.nothingWorks(b, mon)
  local ok, gone = Works.split(b, mon)
  return #ok == 0 and #gone > 0
end

-- The player's stats are not lowered past this stage (its negative) while
-- another move can do something (src/Clauses.lua).
Works.DROP_CAP = 2

-- A stat-down move whose stat is already at -DROP_CAP or lower on the
-- player's Pokemon: it still works, but has done what it can.
function Works.spentDrop(b, def)
  engine()
  if not def or damaging(def) then return false end
  local change = Effects.STAT_CHANGES[def.effect]
  if not change or change[3] == "self" or change[2] >= 0 then return false end
  return ((b.stages.player or {})[change[1]] or 0) <= -Works.DROP_CAP
end

-- Every move of the active Pokemon that may work is a spent stat-down
-- move: a Kadabra left with Teleport and Flash after Flash brought the
-- player's accuracy to -2.
function Works.onlySpentDrops(b, mon)
  local ok = Works.split(b, mon)
  if #ok == 0 then return false end
  for _, m in ipairs(ok) do
    if not Works.spentDrop(b, b:moveDef(m.id)) then return false end
  end
  return true
end

-- The enemy cannot choose its move this turn: a two-turn move, a lock, an
-- Encore, Bide, a recharge.
function Works.locked(b)
  local mon = b.enemy
  if not mon then return true end
  if b.forcedMove and b:forcedMove(mon) then return true end
  local state = b:volatile(mon)
  return state.chargeMove ~= nil or state.recharge ~= nil
end

-- The enemy cannot switch: a live wrap on it, the player's Mean Look, or
-- the player's Shadow Tag, Arena Trap or Magnet Pull.
function Works.trapped(b)
  return (b:volatile(b.enemy).wrapCount or 0) > 0
    or b:volatile(b.player).trapsTarget == true
    or Ability.traps(b, b.player, b.enemy)
end

-- How well a bench Pokemon would do against the player, or nil when it has
-- no attack that works.
local function benchScore(b, mon, playerTypes, matchups)
  local hit, attacks = 0, false
  for _, m in ipairs((Works.split(b, mon))) do
    local def = b:moveDef(m.id)
    if def and damaging(def) then
      attacks = true
      local mult = TYPELESS[def.effect] and 10
        or Damage.typeMultiplier(moveType(b, mon, def), playerTypes, matchups) or 10
      if mult > hit then hit = mult end
    end
  end
  if not attacks then return nil end
  local taken = 0
  for _, t in ipairs(playerTypes) do
    taken = math.max(taken, Damage.typeMultiplier(t, typesOf(b, mon), b.data.type_chart.matchups) or 10)
  end
  -- Intimidate against a physical attacker: between two that hit alike,
  -- the one that lowers its Attack as it comes in.
  local bonus = 0
  if Ability.physicalPlayer(b) and Ability.intimidates(b, mon) then bonus = Works.INTIMIDATE_BONUS end
  return hit * 100 - taken + bonus
end

-- What Intimidate adds to a bench Pokemon's score: half a step in the
-- types it takes (10 to 20 is a weakness), so it decides between two that
-- hit and take alike, never against a type.
Works.INTIMIDATE_BONUS = 5

-- The bench Pokemon to send in when nothing the active one knows can work
-- (or all it has left are spent stat-down moves, Works.onlySpentDrops):
-- among those with an attack that works (one with only status moves would
-- soon be stuck too: a Metapod for a Kakuna, both knowing only Harden),
-- the one whose working attacks hit the player hardest by type, then the
-- one that takes the player's types best; the first in the party on a tie.
-- Nil when there is none.  `skip[mon]` leaves a Pokemon out (Moves: one
-- this rule already took out).
function Works.stuckSwitch(b, skip)
  engine()
  if Works.locked(b) or Works.trapped(b) then return nil end
  if not Works.nothingWorks(b, b.enemy) and not Works.onlySpentDrops(b, b.enemy) then return nil end
  return Works.bestBench(b, skip)
end

-- The same pick among the bench (every live Pokemon but the one on the
-- field), whatever the one on the field can do: also the replacement after
-- a faint on IMPROVED (src/Replace.lua).
function Works.bestBench(b, skip)
  engine()
  local playerTypes = b:battlerTypes(b.player) or {}
  local matchups = b.matchupsAgainst and b:matchupsAgainst(b.player)
    or b.data.type_chart.matchups
  local best, bestIndex
  for index, mon in ipairs(b.enemyParty or {}) do
    if index ~= b.enemyIndex and (mon.hp or 0) > 0 and not mon.isEgg
        and not (skip and skip[mon]) then
      local score = benchScore(b, mon, playerTypes, matchups)
      if score and (not best or score > best) then best, bestIndex = score, index end
    end
  end
  return bestIndex
end

return Works
