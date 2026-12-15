-- Finish first and the clauses (docs/dev/ai-baseline.md, "What PRs 2 to 4
-- fix", PR 3), IMPROVED and SHARP, every trainer class.
--
-- Clauses.reason says why a move that may work (src/Works.lua let it
-- through) is still not for now; Clauses.finisher picks the move that
-- knocks the player's Pokemon out, when one does.  Both read the battle
-- and what it remembers (src/Record.lua); neither touches the battle's
-- random numbers.
--
-- Ported from Gleaming Crystal's own AI layers (AiFinishFirst #820,
-- AiClause #824 #826, AiSacrifice #782, AiResidual), written again for
-- Crystal's moves and engine.
local BASE = (...):gsub("%.Clauses$", "")
local Works = require(BASE .. ".Works")
local Hits = require(BASE .. ".Hits")
local Record = require(BASE .. ".Record")

local Clauses = {}

local Effects
local function engine() Effects = Effects or require("src.battle.gen2.Effects") end

-- A Pokemon whose status moves failed this many times in a row stops
-- using that move.
Clauses.FAILS = 2
-- Evasion is not raised past this stage while an attack works.
Clauses.EVASION_CAP = 2
-- Raised stages (their sum) that keep a Pokemon in.
Clauses.KEEP_BOOSTS = 2

local function maxHp(mon) return mon.maxHp or (mon.stats and mon.stats.hp) or 1 end

local RESIDUAL = { EFFECT_TOXIC = true, EFFECT_POISON = true, EFFECT_LEECH_SEED = true }
local SELF_HEAL = { EFFECT_HEAL = true, EFFECT_MORNING_SUN = true, EFFECT_SYNTHESIS = true,
  EFFECT_MOONLIGHT = true }
local EVASION = { EFFECT_EVASION_UP = true, EFFECT_EVASION_UP_2 = true }
local STATUS = { EFFECT_SLEEP = true, EFFECT_POISON = true, EFFECT_TOXIC = true,
  EFFECT_PARALYZE = true, EFFECT_BURN = true, EFFECT_FREEZE = true, EFFECT_CONFUSE = true,
  EFFECT_SWAGGER = true, EFFECT_ATTRACT = true, EFFECT_LEECH_SEED = true }
-- A status that eats HP every turn: Rest is worth it against one.
local WEARING = { poison = true, toxic = true, burn = true }

-- Effects that cost the turn after or lock the user in: a knock-out
-- without them is better.
local DRAWBACK = { EFFECT_HYPER_BEAM = true, EFFECT_RECOIL_HIT = true, EFFECT_RAMPAGE = true,
  EFFECT_SELFDESTRUCT = true, EFFECT_JUMP_KICK = true }

local function damaging(def)
  engine()
  return (def.power or 0) > 0 or Effects.AFTER_ANIM[def.effect] == "damage"
end

-- A stat move aimed at the player's Pokemon that lowers it.
local function statDown(def)
  engine()
  local change = Effects.STAT_CHANGES[def.effect]
  return change ~= nil and change[3] ~= "self" and change[2] < 0
end

-- What every rule of one decision reads, gathered once.  `moves` is the
-- list Works let through.
function Clauses.context(b, moves)
  local r = Record.of(b)
  local e, p = b.enemy, b.player
  local c = { b = b, r = r, moves = moves, hp = e.hp or 0, max = maxHp(e),
    playerHp = p.hp or 0 }
  -- The enemy's best attack against the player (lowest roll).
  c.best = 0
  for _, m in ipairs(moves) do
    local def = b:moveDef(m.id)
    if def and damaging(def) then
      local ok, d = pcall(Hits.damage, b, e, p, m.id)
      if ok and d and d > c.best then c.best = d end
    end
  end
  -- The player's threat: its shown moves at the highest roll.
  c.threat, c.koPriority = Hits.threat(b, Record.shownBy(b, r))
  c.first = Works.movesFirst(b, e)
  -- The player's knock-out lands before the enemy moves.
  c.fallsFirst = c.koPriority ~= nil and (c.koPriority > 0 or not c.first)
  c.bench, c.playerLeft = 0, 0
  for i, m in ipairs(b.enemyParty or {}) do
    if i ~= b.enemyIndex and (m.hp or 0) > 0 and not m.isEgg then c.bench = c.bench + 1 end
  end
  for _, m in ipairs(b.party or {}) do
    if (m.hp or 0) > 0 and not m.isEgg then c.playerLeft = c.playerLeft + 1 end
  end
  return c
end

-- Self-Destruct and Explosion: the user is cornered when it is at a third
-- of its HP or less, when the player's shown move knocks it out before it
-- moves, or when nothing else it knows may work.
local function cornered(c)
  if c.hp * 3 <= c.max then return true end
  if c.fallsFirst then return true end
  return #c.moves <= 1
end

local RULES = {}

RULES.EFFECT_SLEEP = function(c)
  if Record.clauseHolds(c.b, c.r) then return "clause" end
  if Record.sleptBefore(c.b, c.r) then return "slept" end
end

-- Toxic, Poison and Leech Seed pay over turns: not when the enemy knocks
-- the player out in two hits anyway, nor when two of the player's hits
-- take the enemy out first.
local function residual(c)
  if c.best > 0 and c.best * 2 >= c.playerHp then return "quick" end
  if c.threat > 0 and c.threat * 2 >= c.hp then return "frail" end
end
for effect in pairs(RESIDUAL) do RULES[effect] = residual end

RULES.EFFECT_SELFDESTRUCT = function(c, id)
  if c.bench == 0 and c.playerLeft > 1 then return "last" end
  if not cornered(c) then return "early" end
  local ok, d = pcall(Hits.damage, c.b, c.b.enemy, c.b.player, id)
  if #c.moves > 1 and ok and d and d * 2 < c.playerHp then return "weak" end
end

-- Destiny Bond holds only until the user moves again: it is worth the
-- turn when the user moves first and the player's shown move knocks it
-- out after.
RULES.EFFECT_DESTINY_BOND = function(c)
  if not (c.first and c.koPriority ~= nil and c.koPriority <= 0) then return "bond" end
end

-- Recover and the like not above three quarters of the HP; Rest only when
-- it saves the Pokemon: at a third or less, or at three quarters or less
-- with a status that wears it down or the player's threat taking what is
-- left in two hits.
local function selfHeal(c, id)
  if id == "REST" then
    if c.hp * 3 <= c.max then return nil end
    if c.hp * 4 <= c.max * 3 then
      if WEARING[c.b.enemy.status] then return nil end
      if c.threat > 0 and c.threat * 2 >= c.hp then return nil end
    end
    return "rest"
  end
  if c.hp * 4 > c.max * 3 then return "healthy" end
end
for effect in pairs(SELF_HEAL) do RULES[effect] = selfHeal end

local function evasion(c)
  local stage = (c.b.stages.enemy or {}).evasion or 0
  if stage >= Clauses.EVASION_CAP and c.best > 0 then return "evasive" end
end
for effect in pairs(EVASION) do RULES[effect] = evasion end

-- A stat-down move once the player's stat is already at -2 or lower
-- (Works.DROP_CAP), while an attack does damage: Kinesis, Sand-Attack,
-- Flash or Growl over and over instead of a resisted attack.
local function lowered(c, def)
  if c.best > 0 and Works.spentDrop(c.b, def) then return "lowered" end
end

-- Why `id` is not for now, or nil.
function Clauses.reason(c, id)
  local b = c.b
  local def = b:moveDef(id)
  if not def then return nil end
  local effect = def.effect
  -- A status move that failed twice in a row from this Pokemon.
  if not damaging(def) then
    local run = c.r.fails[b.enemy]
    if run and run.id == id and run.n >= Clauses.FAILS then return "failing" end
  end
  local rule = RULES[effect]
  local why = (rule and rule(c, id)) or lowered(c, def)
  if why then return why end
  -- At a quarter of the HP or less, an attack that does damage beats a
  -- status or a stat-down move.
  if c.hp * 4 <= c.max and c.best > 0 and not damaging(def)
      and (STATUS[effect] or statDown(def)) then
    return "low"
  end
  return nil
end

-- The moves of `moves` that are for now, and those set aside with why.
function Clauses.split(c)
  local ok, gone = {}, {}
  for _, m in ipairs(c.moves) do
    local okR, why = pcall(Clauses.reason, c, m.id)
    if okR and why then gone[#gone + 1] = { move = m, reason = why }
    else ok[#ok + 1] = m end
  end
  return ok, gone
end

-- Which knock-out to take: one that costs nothing (no recoil, no
-- recharge, not the user's own life), one with priority when the enemy is
-- the slower, then the surest, then the first in the list.
local function rank(b, row, first)
  local def = row.def
  local priority = b.movePriority and b:movePriority(row.id) or 0
  return {
    DRAWBACK[def.effect] and 1 or 0,
    first and 0 or -priority,
    -(def.accuracy or 100),
  }
end

local function better(a, b)
  for i = 1, #a do
    if a[i] ~= b[i] then return a[i] < b[i] end
  end
  return false
end

-- The move id that knocks the player's Pokemon out this turn, among
-- `moves`, or nil.
function Clauses.finisher(c)
  local b = c.b
  local kos = Hits.knockOuts(b, c.moves)
  local pick, pickRank
  for _, row in ipairs(kos) do
    local r = rank(b, row, c.first)
    if not pick or better(r, pickRank) then pick, pickRank = row.id, r end
  end
  return pick
end

-- The sum of the enemy's raised stages.
function Clauses.raised(b)
  local n = 0
  for _, v in pairs(b.stages.enemy or {}) do
    v = tonumber(v) or 0
    if v > 0 then n = n + v end
  end
  return n
end

return Clauses
