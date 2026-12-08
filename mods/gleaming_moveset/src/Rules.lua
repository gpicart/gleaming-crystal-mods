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
--   * Effects Crystal lists but never uses: EFFECT_SP_ATK_DOWN_HIT is in
--     Crystal's list of effects, yet no move of Crystal's has it, so the
--     engine neither knows the id (it learns effects from the moves that
--     carry them) nor lowers anything after the hit.  The id is registered,
--     and the drop joins the engine's own table of drops after a hit, beside
--     Iron Tail's and Icy Wind's, so it rolls the effect chance, is stopped
--     by Mist and a Substitute, and says its line as theirs do.
local Rules = {}

-- The unused effects the new moves stand on, with the stage each changes:
-- { stat, stages, who } as the engine's Effects.STAT_CHANGES_ON_HIT rows.
Rules.UNUSED_EFFECTS = {
  EFFECT_SP_ATK_DOWN_HIT = { "specialAttack", -1, "foe" },
}

-- Registers the ids the engine did not learn from Crystal's moves, and
-- gives each its drop.  Answers the ids registered.
function Rules.installUnusedEffects(Effects, moveEffects, Moves)
  local used = {}
  for _, id in ipairs(Moves.ORDER) do used[Moves.LIST[id].effect] = true end
  local registered = {}
  for effect, change in pairs(Rules.UNUSED_EFFECTS) do
    if used[effect] then
      if moveEffects:get(effect) == nil then
        moveEffects:register(effect, { kind = "full" })
        registered[#registered + 1] = effect
      end
      if Effects.STAT_CHANGES_ON_HIT[effect] == nil then
        Effects.STAT_CHANGES_ON_HIT[effect] = { change[1], change[2], change[3] }
      end
    end
  end
  table.sort(registered)
  return registered
end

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

return Rules
