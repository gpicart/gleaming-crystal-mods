-- EFFECTIVENESS: how a move fares against the foe, as Crystal's own damage
-- would count it (docs/dev/options-plan.md, wave 2).
--
-- The multiplier is Crystal's x10 one (Damage.typeMultiplier: 40, 20, 10, 5,
-- 2 or 0), against the foe's types as the battle has them now (Conversion,
-- Transform) and with Foresight's rows dropped when it is on.  Hidden Power
-- counts with its own type.  The rest is what the type does NOT decide:
--
--   * a move with no power (a status move) gets no mark, except the three
--     Crystal refuses on a zero matchup (Thunder Wave, Poison Gas / Poison
--     Powder, Toxic), which get the "no effect" mark;
--   * a move whose damage is fixed (Dragon Rage, Seismic Toss, Super Fang,
--     Psywave, the one-hit KOs) gets only the "no effect" mark, when the
--     type rules it out;
--   * Counter, Mirror Coat and Bide get none: their damage is the foe's.
local Damage = require("src.battle.gen2.Damage")

local Effectiveness = {}

local FIXED = {
  EFFECT_STATIC_DAMAGE = true, EFFECT_LEVEL_DAMAGE = true, EFFECT_SUPER_FANG = true,
  EFFECT_PSYWAVE = true, EFFECT_OHKO = true,
}
local NONE = { EFFECT_COUNTER = true, EFFECT_MIRROR_COAT = true, EFFECT_BIDE = true }
local TYPE_GATED_STATUS = { EFFECT_PARALYZE = "paralyze", EFFECT_POISON = "poison", EFFECT_TOXIC = "toxic" }

-- Whether Hidden Power's type is kept back (Gleaming Unlocks' TYPE PRISM);
-- main.lua sets it, nothing is kept back without that mod.
Effectiveness.hidden = function() return false end

-- The x10 multiplier `move` (a party move, { id = ... }) has from `user`
-- against `foe` in `battle` (a gen2 Battle), or nil for no mark.
function Effectiveness.of(battle, user, foe, move)
  local data = battle and battle.data
  local def = data and data.moves and move and data.moves[move.id]
  if not (def and foe) then return nil end
  if NONE[def.effect] then return nil end
  local moveType = def.type
  -- Hidden Power's mark tells its type: none while Gleaming Unlocks keeps
  -- the type back (Effectiveness.hidden, set by main.lua).
  if def.effect == "EFFECT_HIDDEN_POWER" and Effectiveness.hidden() then return nil end
  if def.effect == "EFFECT_HIDDEN_POWER" and user and battle.hiddenPower then
    local _, hpType = battle:hiddenPower(user)
    moveType = hpType or moveType
  end
  local types = battle:battlerTypes(foe)
  local multiplier = Damage.typeMultiplier(moveType, types, battle:matchupsAgainst(foe))
  local status = TYPE_GATED_STATUS[def.effect]
  if (def.power or 0) <= 0 then
    if status and battle:statusRefusedByType(foe, moveType, status) then return 0 end
    return nil
  end
  if FIXED[def.effect] then return multiplier == 0 and 0 or nil end
  return multiplier
end

-- The mark beside the move's name: "up" (super effective), "down" (not
-- very), "none" (no effect), nil (neutral or no mark).
function Effectiveness.mark(multiplier)
  if multiplier == nil then return nil end
  if multiplier == 0 then return "none" end
  if multiplier > 10 then return "up" end
  if multiplier < 10 then return "down" end
  return nil
end

local LABELS = { [40] = "4", [20] = "2", [10] = "1", [5] = ".5", [2] = ".25", [0] = "0" }

-- The info box's line for the move under the cursor: "×4", "×.5", "×0"...
function Effectiveness.label(multiplier)
  if multiplier == nil then return nil end
  local n = LABELS[multiplier] or tostring(multiplier / 10)
  return "\xc3\x97" .. n
end

return Effectiveness
