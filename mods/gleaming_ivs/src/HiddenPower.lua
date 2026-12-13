-- Hidden Power from the six IVs (docs/dev/ivs-plan.md, pull request 3).
--
-- Crystal works Hidden Power out of the DVs (`Battle:hiddenPower`,
-- src/battle/gen2/Battle.lua): the type from the two low bits of Attack and
-- Defense, the power, 31 to 70, from the top bits.  A Pokemon on IVs takes
-- the modern rule instead:
--
--   type   the lowest bit of each IV, HP 1, Attack 2, Defense 4, Speed 8,
--          Special Attack 16, Special Defense 32; that sum x 15 / 63,
--          rounded down, picks one of the same sixteen types in Crystal's
--          order (Fighting first, Dark last).  Six IVs of 31 give Dark.
--   power  always 60.
--
-- The battle, the enemy's AI and every mod that asks the battle (Gleaming
-- Comforts' EFFECTIVENESS, Gleaming AI) go through `Battle:hiddenPower`, so
-- wrapping it reaches all of them; no public hook does.  Transform's copy
-- (`volatile.transformDvs`) is the target's own table, so a Pokemon that
-- transforms into one on IVs uses that one's type, as it does in Crystal.
-- A table that is not IVs (an enemy trainer's, a Battle Tower opponent's)
-- goes to the original as it is.
local HiddenPower = {}

HiddenPower.POWER = 60
HiddenPower.TAG = "gleaming_ivs.hiddenPower"

-- Crystal's sixteen, in its order (Battle.HIDDEN_POWER_TYPES, used instead
-- when the engine has it).
HiddenPower.TYPES = {
  "FIGHTING", "FLYING", "POISON", "GROUND", "ROCK", "BUG", "GHOST", "STEEL",
  "FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC_TYPE", "ICE", "DRAGON", "DARK",
}

-- The bit each IV's lowest bit stands for, in the modern order.
local BITS = {
  { key = "hp", bit = 1 }, { key = "attack", bit = 2 }, { key = "defense", bit = 4 },
  { key = "speed", bit = 8 }, { key = "specialAttack", bit = 16 }, { key = "specialDefense", bit = 32 },
}

-- 1 to 16: the place of the type six IVs give in the list.
function HiddenPower.index(ivs)
  local sum = 0
  for _, b in ipairs(BITS) do
    sum = sum + (math.floor(tonumber(ivs and ivs[b.key]) or 0) % 2) * b.bit
  end
  return math.floor(sum * 15 / 63) + 1
end

-- The type six IVs give.  `types` the list to read (Crystal's by default).
function HiddenPower.typeOf(ivs, types)
  return (types or HiddenPower.TYPES)[HiddenPower.index(ivs)]
end

-- The table Hidden Power reads for a Pokemon: Transform's copy first, as
-- the engine does.
function HiddenPower.dvsOf(mon)
  return mon and ((mon.volatile and mon.volatile.transformDvs) or mon.dvs) or nil
end

-- Power and type for a Pokemon on IVs; nil, nil for anything else (the
-- caller then asks Crystal's rule).
function HiddenPower.of(Ivs, mon, types)
  local ivs = Ivs.unpack(HiddenPower.dvsOf(mon))
  if not ivs then return nil, nil end
  return HiddenPower.POWER, HiddenPower.typeOf(ivs, types)
end

function HiddenPower.install(Patch, Battle, Ivs)
  local types = Battle.HIDDEN_POWER_TYPES or HiddenPower.TYPES
  return Patch.wrap(Battle, "hiddenPower", HiddenPower.TAG, function(original, self, mon, ...)
    local power, type_ = HiddenPower.of(Ivs, mon, types)
    if power then return power, type_ end
    return original(self, mon, ...)
  end)
end

return HiddenPower
