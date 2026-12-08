-- The small rules some new moves carry that a move record alone does not
-- reach in Crystal (docs/dev/moveset-plan.md, "The moves").
--
--   * High critical moves (a record's `highCrit`): Crystal keeps them in a
--     table of its own (the import's battleRules.highCriticalMoves, Slash,
--     Crabhammer...), read by move id when the hit is rolled.  The move is
--     put in that table, so it climbs the critical ladder exactly as Slash
--     does (Focus Energy and Scope Lens on top, Lucky Punch and Stick aside).
--
--   * A first-turn line of its own (a record's `chargeLine`): Crystal picks
--     a two-turn move's line by its effect, and by move only for Dig.  A move
--     on Fly's effect would say it flew up high; the line here is a ROM-text
--     label of this mod's, answered for that move only.  No public hook
--     reaches the line, so the engine's Effects.chargeText is wrapped
--     (permission engine_internals); every other move gets the engine's own
--     answer, untouched.
--
--   * Every kick rolls its own accuracy (a record's `everyKickRolls`): on
--     Triple Kick's effect Crystal rolls once and then picks one to three
--     kicks at random.  Gleaming's Triple Axel kicks three times, each kick
--     after the first rolling the move's accuracy again, and stops at the
--     first miss (20, 40, 60).  No hook reaches the kick count or the loop,
--     so Battle.useMove, hitOnce and hitTimesText are wrapped for those
--     moves only; the kicks still go through the engine's own hit.
local Rules = {}

-- The ROM-text label of a move's first-turn line.
function Rules.chargeLabel(id)
  return "_GleamingMoveset" .. id .. "ChargeText"
end

-- Puts every high critical move of `Moves` in Crystal's table.  `data` is
-- the game's dataset; answers the ids added.
function Rules.highCritical(data, Moves)
  local added = {}
  local rules = data and data.type_chart and data.type_chart.battleRules
  local table_ = rules and rules.highCriticalMoves
  if type(table_) ~= "table" then return added end
  for _, id in ipairs(Moves.ORDER) do
    if Moves.LIST[id].highCrit and not table_[id] then
      table_[id] = true
      added[#added + 1] = id
    end
  end
  return added
end

-- The lines: one ROM-text label per move that has one, and the wrapper
-- that answers it.  `romText` is the mod's rom_text registry, `Effects` the
-- engine's src.battle.gen2.Effects.  Answers the number of lines.
function Rules.installChargeLines(Patch, Effects, romText, Moves)
  local labels, count = {}, 0
  for _, id in ipairs(Moves.ORDER) do
    local line = Moves.LIST[id].chargeLine
    if line then
      labels[id] = Rules.chargeLabel(id)
      romText:override(labels[id], line)
      count = count + 1
    end
  end
  if count == 0 then return 0 end
  Patch.wrap(Effects, "chargeText", "gleaming_moveset:chargeLines", function(original, data, effect, moveId, name)
    local label = labels[moveId]
    local charge = label and Effects.CHARGE and Effects.CHARGE[effect]
    if not charge then return original(data, effect, moveId, name) end
    -- The engine's own line ("<user>" and the effect's label), with this
    -- move's label in place of the effect's.
    local saved = charge.text
    charge.text = label
    local ok, text = pcall(original, data, effect, moveId, name)
    charge.text = saved
    if not ok then error(text, 0) end
    return text
  end)
  return count
end

-- The kicks: three, the first through the engine's own accuracy check and
-- each later one through a roll of its own.  Answers the number of moves.
function Rules.installEveryKick(Patch, Battle, Moves)
  local ids, count = {}, 0
  for _, id in ipairs(Moves.ORDER) do
    if Moves.LIST[id].everyKickRolls then ids[id], count = true, count + 1 end
  end
  if count == 0 then return 0 end
  local TAG = "gleaming_moveset:everyKick"

  -- The run of one use: the count of kicks Crystal would roll is three.
  Patch.wrap(Battle, "useMove", TAG, function(original, self, attacker, defender, moveId, ...)
    if not ids[moveId] then return original(self, attacker, defender, moveId, ...) end
    local outer, random = self.kickRun, self.random
    local run = { kicks = 0, landed = 0, counted = false }
    self.kickRun = run
    self.random = function(n)
      -- Triple Kick's count is the one roll out of three before any kick.
      if n == 3 and not run.counted and run.kicks == 0 then
        run.counted = true
        return 2
      end
      if random then return random(n) end
      if rawget(_G, "love") and love.math and love.math.random then return love.math.random(n) - 1 end
      return math.random(n) - 1
    end
    local results = { pcall(original, self, attacker, defender, moveId, ...) }
    self.random, self.kickRun = random, outer
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2, table.maxn(results))
  end)

  -- Each kick after the first rolls the move's accuracy; after a miss the
  -- rest do nothing.
  Patch.wrap(Battle, "hitOnce", TAG, function(original, self, attacker, defender, def, opts)
    local run = self.kickRun
    if not (run and def and ids[(opts and opts.moveId) or def.id]) then
      return original(self, attacker, defender, def, opts)
    end
    run.kicks = run.kicks + 1
    if run.stopped or (run.kicks > 1 and not self:accuracyRoll(def, attacker, defender)) then
      run.stopped = true
      return 0, run.info
    end
    local amount, info = original(self, attacker, defender, def, opts)
    if not (info and info.effectiveness == 0) then run.landed = run.landed + 1 end
    run.info = info
    return amount, info
  end)

  -- "Hit 2 times!" counts the kicks that landed, not the ones skipped.
  Patch.wrap(Battle, "hitTimesText", TAG, function(original, self, attacker, landed)
    local run = self.kickRun
    if run and run.kicks > 0 then landed = run.landed end
    return original(self, attacker, landed)
  end)
  return count
end

return Rules
