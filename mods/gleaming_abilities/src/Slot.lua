-- A Pokemon's ability slot: 1 or 2 (its ordinary abilities) or 3 (the
-- hidden one), kept on the Pokemon as `mon.abilitySlot`.  The name is read
-- from the species' row (src/Species.lua), so an evolution keeps the slot
-- and takes the new species' ability, as in the later games.
--
-- A Pokemon with no slot (one from before the mod, a trade, a trainer's, a
-- link opponent's, the Battle Tower's) reads 1 or 2 from its DVs: always the
-- same answer for the same Pokemon.  The player's own get it written the
-- first time the mod sees them (src/Saves.lua).
local Slot = {}

Slot.FIRST, Slot.SECOND, Slot.HIDDEN = 1, 2, 3

function Slot.valid(slot)
  return slot == 1 or slot == 2 or slot == 3
end

-- 1 or 2 from the four DVs: their sum's parity.  Every DV takes part, so it
-- does not follow gender (Attack DV), shininess or Unown's letter alone, and
-- a shiny Pokemon can be either.
function Slot.fromDvs(dvs)
  if type(dvs) ~= "table" then return Slot.FIRST end
  local sum = 0
  for _, key in ipairs({ "attack", "defense", "speed", "special" }) do
    sum = sum + math.floor(tonumber(dvs[key]) or 0)
  end
  return sum % 2 + 1
end

-- The slot a Pokemon plays with: its own, or its DVs' when it has none.
function Slot.get(mon)
  if type(mon) ~= "table" then return Slot.FIRST end
  if Slot.valid(mon.abilitySlot) then return mon.abilitySlot end
  return Slot.fromDvs(mon.dvs)
end

-- Writes the DVs' slot on a Pokemon that has none.  True when it wrote.
function Slot.ensure(mon)
  if type(mon) ~= "table" or Slot.valid(mon.abilitySlot) then return false end
  mon.abilitySlot = Slot.fromDvs(mon.dvs)
  return true
end

-- Writes a slot.  False (and nothing written) for anything but 1, 2 or 3.
function Slot.set(mon, slot)
  if type(mon) ~= "table" or not Slot.valid(slot) then return false end
  mon.abilitySlot = slot
  return true
end

-- Carries a slot from a Pokemon to the one the engine rebuilt from it (the
-- Day-Care's withdrawal, a hatch, a gift Egg changed by another mod).
function Slot.carry(from, to)
  if type(from) ~= "table" or type(to) ~= "table" or from == to then return end
  if Slot.valid(from.abilitySlot) then to.abilitySlot = from.abilitySlot end
end

return Slot
