-- The trainer's switch or item at the head of its turn, IMPROVED and SHARP
-- (docs/dev/ai-baseline.md, "What PRs 2 to 4 fix", PR 3).
--
-- Crystal's own AI_SwitchOrTryItem (Battle.vanillaEnemySwitchOrItem at the
-- pinned gen1recomp), step for step and with the same random rolls, with
-- these guards in front:
--
--   * Finish first (Gleaming's AiFinishFirst, #820): with a knock-out in
--     hand the trainer neither switches nor uses an item, unless a move the
--     player has shown knocks its Pokemon out before it moves.
--   * A Pokemon with +2 or more in its raised stages stays in, unless
--     Perish Song is at one or the player's shown move knocks it out first
--     (Gleaming #782).
--   * No switch loops (Gleaming #787, #831): a Pokemon the trainer switched
--     in stays at least a turn, the one it switched out does not come back
--     by a switch for three turns, and at most two voluntary switches
--     against the same Pokemon of the player's.
--
-- A switch the guards stop leaves the item check, as when Crystal's roll
-- says no.  PR 2's switch when nothing works runs before this and is not
-- held by any guard.
--
-- SHARP (PR 4, src/Sharp.lua) adds these, under the guards:
--
--   * Losing the race to a set-up with no answer in hand, above a third of
--     the HP: a bench Pokemon that takes the race over comes in, whatever
--     Crystal's roll (Gleaming #901).
--   * Crystal's switch needs a reason: the incoming Pokemon keeps more than
--     half its HP against the player's threat and takes it better than the
--     one out; when Crystal's pick does not, the bench Pokemon that does
--     comes in instead, and with none the trainer stays.
--   * Crystal's switch with no coin (docs/dev/ai-gaps-plan.md, PR 1): $10
--     stays, $20 and $30 switch.
--   * The threat: the player's shown knock-out lands first, the Pokemon
--     has no priority knock-out ahead of it and is above a third of its
--     HP: the bench Pokemon that keeps more than half its HP comes in.
--     The boost guard does not hold it, the count does.
--   * No attack touches: every working attack hits at a quarter or less;
--     a bench Pokemon with one that hits better comes in.
--
-- SHARP's item (docs/dev/boss-bags-plan.md, PR 2): besides the highest-
-- level Pokemon, the last one standing may use an item; a heal is left in
-- the bag when a move the player has shown knocks the Pokemon out from
-- full HP (the trainer attacks instead).  Full Heal and the X items keep
-- Crystal's rule.
local BASE = (...):gsub("%.Switches$", "")
local Works = require(BASE .. ".Works")
local Record = require(BASE .. ".Record")
local Clauses = require(BASE .. ".Clauses")
local Sharp = require(BASE .. ".Sharp")
local Hits = require(BASE .. ".Hits")

local Switches = {}

Switches.STAY_TURNS = 1
Switches.BACK_TURNS = 3
Switches.PER_FOE = 2

local Ai, Damage
local function engine()
  Ai = Ai or require("src.battle.gen2.Ai")
  Damage = Damage or require("src.battle.gen2.Damage")
end

-- Why the trainer may not switch voluntarily this turn, or nil.  `c` is
-- Clauses.context for the enemy's working moves.
function Switches.held(b, c)
  local r = c.r
  if (b:volatile(b.enemy).perish or 0) == 1 then return nil end
  if c.fallsFirst then return nil end
  if Clauses.raised(b) >= Clauses.KEEP_BOOSTS then return "boosted" end
  return Switches.counted(b, r)
end

-- The guards no threat lifts: two voluntary switches against the same
-- Pokemon of the player's, and a Pokemon that just came in stays a turn.
function Switches.counted(b, r)
  local count = r.switches
  if count and count.foe == b.player and count.n >= Switches.PER_FOE then return "budget" end
  local last = r.lastSwitch
  if last and last.to == b.enemyIndex and (b.turn or 0) - last.turn <= Switches.STAY_TURNS then
    return "stay"
  end
  return nil
end

-- The bench Pokemon the trainer may not switch to: the one it switched
-- out in the last three turns.
local function barred(b, r, index)
  local last = r.lastSwitch
  return last ~= nil and last.from == index and (b.turn or 0) - last.turn <= Switches.BACK_TURNS
end

-- The stats this layer keeps (Moves.stats.switch).
Switches.stats = { finish = 0, boosted = 0, budget = 0, stay = 0 }

-- CheckAbleToSwitch's bench, as Crystal builds it, less the Pokemon just
-- switched out.
function Switches.bench(b, r)
  local bench = {}
  local playerTypes = b:battlerTypes(b.player) or {}
  local matchups = b.data.type_chart and b.data.type_chart.matchups
  for index, mon in ipairs(b.enemyParty) do
    if index ~= b.enemyIndex and (mon.hp or 0) > 0 and not barred(b, r, index) then
      local def = b:speciesDef(mon)
      local types = (def and def.types) or mon.types or {}
      local incoming = Damage.typeMultiplier(playerTypes[1], types, matchups)
      local super = false
      for _, move in ipairs(mon.moves or {}) do
        local moveDef = b:moveDef(move.id)
        if moveDef and (moveDef.power or 0) > 0 then
          local mult = Damage.typeMultiplier(moveDef.type, playerTypes, matchups)
          if (mult or 10) > 10 then super = true end
        end
      end
      bench[#bench + 1] = { index = index, mon = mon, healthy = true,
        resists = (incoming or 10) < 10, superEffective = super }
    end
  end
  return bench
end

-- What SHARP's item rule did (Moves.stats.items): a heal the last
-- Pokemon standing used, and heals left in the bag because a move the
-- player has shown knocks the Pokemon out from full HP.
Switches.itemStats = { last = 0, wasted = 0 }

-- The trainer's other Pokemon that can still fight.
local function benchLeft(b)
  local n = 0
  for i, mon in ipairs(b.enemyParty or {}) do
    if i ~= b.enemyIndex and (mon.hp or 0) > 0 and not mon.isEgg then n = n + 1 end
  end
  return n
end

-- A heal is wasted when a move the player has shown knocks the enemy's
-- Pokemon out from full HP (highest roll, no critical: src/Hits.lua).
function Switches.wasted(b)
  local e = b.enemy
  local full = e.maxHp or (e.stats and e.stats.hp) or 1
  local best = Hits.threat(b, Record.shownBy(b, Record.of(b)))
  return (best or 0) >= full
end

local function withoutHeals(items)
  local out = {}
  for _, id in ipairs(items or {}) do
    if not Ai.HEAL_ITEMS[id] then out[#out + 1] = id end
  end
  return out
end

-- AI_TryItem: only the trainer's highest-level Pokemon is worth an item.
-- SHARP (docs/dev/boss-bags-plan.md): its last Pokemon standing too, and
-- no heal when a move the player has shown knocks it out from full HP.
function Switches.item(b, sharp)
  local e = b.enemy
  local highest = 0
  for _, mon in ipairs(b.enemyParty) do highest = math.max(highest, mon.level or 0) end
  local isHighest = (e.level or 0) >= highest
  local state = {
    items = b.trainer.items,
    isHighestLevel = isHighest,
    hp = e.hp,
    maxHp = e.maxHp or (e.stats or {}).hp,
    status = e.status,
    enemyTurns = b:volatile(e).turnsTaken or 0,
  }
  local last = false
  if sharp then
    last = not isHighest and benchLeft(b) == 0
    if last then state.isHighestLevel = true end
    local wanted = Ai.chooseItem(state)
    if wanted and Ai.HEAL_ITEMS[wanted] then
      local ok, wasted = pcall(Switches.wasted, b)
      if ok and wasted then
        Switches.itemStats.wasted = Switches.itemStats.wasted + 1
        state.items = withoutHeals(state.items)
      end
    end
  end
  local item = Ai.chooseItem(state)
  if item then
    if last then Switches.itemStats.last = Switches.itemStats.last + 1 end
    return { kind = "item", item = item }
  end
  return false
end

-- SHARP's own reasons to switch, in order: losing the race to a set-up
-- (src/Sharp.lua raceSwitch), the player's shown knock-out landing first,
-- no attack that touches (Gleaming Crystal's AiSharp.wantsSwitch).  The
-- threat lifts the boost guard (`held`) but not the count.  The index to
-- switch to, or nil.
local function sharpReason(b, c, r, held, isBarred)
  local function try(fn, ...)
    local ok, pick = pcall(fn, ...)
    return ok and pick or nil
  end
  local index
  if not held then index = try(Sharp.raceSwitch, b, isBarred) end
  if not index and not (held or Switches.counted(b, r)) then
    index = try(Sharp.threatSwitch, b, c, isBarred)
  end
  if not index and not held then index = try(Sharp.noTouchSwitch, b, isBarred) end
  return index
end

-- Answers what battle.enemy_switch_or_item expects: false, or a
-- { kind = "switch", index } or { kind = "item", item } table.  `sharp`:
-- SHARP plays this battle.
function Switches.decide(b, sharp)
  engine()
  if b.wild or not b.trainer then return false end
  local attributes = b.trainer.attributes
  if type(attributes) ~= "table" then return false end
  local r = Record.of(b)
  Record.settle(r)
  local e = b.enemy
  local c = Clauses.context(b, (Works.split(b, e)))

  -- Finish first: an enemy that can act and has a knock-out in hand.
  local acts = e.status ~= "sleep" and e.status ~= "freeze" and not Works.locked(b)
  if acts and not c.fallsFirst and Clauses.finisher(c) then
    Switches.stats.finish = Switches.stats.finish + 1
    return false
  end

  local trapped = Works.trapped(b)
  local held = Switches.held(b, c)

  local function isBarred(index) return barred(b, r, index) end
  if sharp and not trapped then
    local index = sharpReason(b, c, r, held, isBarred)
    if index then
      Record.noteSwitch(b, r, index)
      return { kind = "switch", index = index }
    end
  end

  local bench = Switches.bench(b, r)
  local score, target = Ai.switchScore({
    bench = bench,
    perishCount = b:volatile(e).perish,
    matchupScore = b:playerMatchupScore(),
  })
  -- SHARP: no coin for the matchup (Sharp.matchupSwitch).
  local wants
  if sharp then wants = Sharp.matchupSwitch(attributes, score)
  else wants = Ai.shouldSwitch(attributes, score, b.random) end
  if not trapped and target and wants then
    if held then
      Switches.stats[held] = Switches.stats[held] + 1
    else
      if sharp then
        local ok, pick = pcall(Sharp.reasonedTarget, b, target, isBarred)
        target = ok and pick or nil
      end
      if target then
        Record.noteSwitch(b, r, target)
        return { kind = "switch", index = target }
      end
    end
  end

  return Switches.item(b, sharp)
end

return Switches
