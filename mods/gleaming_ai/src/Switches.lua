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
-- SHARP (PR 4, src/Sharp.lua) adds two things, both under the guards:
--
--   * Losing the race to a set-up with no answer in hand, above a third of
--     the HP: a bench Pokemon that takes the race over comes in, whatever
--     Crystal's roll (Gleaming #901).
--   * Crystal's switch needs a reason: the incoming Pokemon keeps more than
--     half its HP against the player's threat and takes it better than the
--     one out; when Crystal's pick does not, the bench Pokemon that does
--     comes in instead, and with none the trainer stays.
local BASE = (...):gsub("%.Switches$", "")
local Works = require(BASE .. ".Works")
local Record = require(BASE .. ".Record")
local Clauses = require(BASE .. ".Clauses")
local Sharp = require(BASE .. ".Sharp")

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

-- AI_TryItem: only the trainer's highest-level Pokemon is worth an item.
function Switches.item(b)
  local e = b.enemy
  local highest = 0
  for _, mon in ipairs(b.enemyParty) do highest = math.max(highest, mon.level or 0) end
  local item = Ai.chooseItem({
    items = b.trainer.items,
    isHighestLevel = (e.level or 0) >= highest,
    hp = e.hp,
    maxHp = e.maxHp or (e.stats or {}).hp,
    status = e.status,
    enemyTurns = b:volatile(e).turnsTaken or 0,
  })
  if item then return { kind = "item", item = item } end
  return false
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
  if sharp and not trapped and not held then
    local ok, index = pcall(Sharp.raceSwitch, b, isBarred)
    if ok and index then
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
  if not trapped and target and Ai.shouldSwitch(attributes, score, b.random) then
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

  return Switches.item(b)
end

return Switches
