-- The hidden ability's chance (docs/dev/abilities-plan.md, pull request 6;
-- the number was the owner's pick): a wild Pokemon, a gift and an Egg roll
-- their slot when they are made, the hidden one one time in twenty (when
-- the species has one), else the first or second evenly.  An Egg whose
-- mother has her hidden ability (or the other parent, beside a Ditto) gets
-- it six times in ten, as in the later games.
--
-- A Pokemon that already has a slot keeps it.
local Hidden = {}

Hidden.ODDS = 20          -- one in twenty
Hidden.INHERIT = 60       -- in a hundred

-- `roll(n)` -> 0 .. n-1.  `hasHidden`: the species has a third slot.
function Hidden.slot(roll, hasHidden)
  if hasHidden and roll(Hidden.ODDS) == 0 then return 3 end
  return roll(2) + 1
end

local function default(n) return math.random(n) - 1 end

-- Writes a rolled slot on a Pokemon that has none.  True when it wrote.
function Hidden.give(mon, Slot, Species, roll)
  if type(mon) ~= "table" or Slot.valid(mon.abilitySlot) then return false end
  local list = Species.list(mon.species)
  if not list then return false end
  mon.abilitySlot = Hidden.slot(roll or default, list[3] ~= nil)
  return true
end

-- An Egg from the Day-Care: the parent that passes the ability is the
-- mother, or the other one beside a Ditto.
function Hidden.egg(egg, mother, father, Slot, Species, roll)
  if type(egg) ~= "table" or Slot.valid(egg.abilitySlot) then return false end
  roll = roll or default
  local parent = mother
  if type(mother) == "table" and mother.species == "DITTO" then parent = father end
  local list = Species.list(egg.species)
  if list and list[3] and type(parent) == "table" and parent.abilitySlot == 3
      and roll(100) < Hidden.INHERIT then
    egg.abilitySlot = 3
    return true
  end
  return Hidden.give(egg, Slot, Species, roll)
end

-- events: the mod's bus; World and Gift: the engine's (gifts are wrapped,
-- the engine raises nothing for them).
function Hidden.install(events, Patch, Slot, Species, World, Gift, isBattle)
  -- A wild Pokemon, before any rule reads it (priority 1000: the bus sorts
  -- listeners by priority only, so registration order is not kept).
  events:on("battle.started", function(p)
    local b = p and p.battle
    if isBattle(b) and b.wild and type(b.enemy) == "table" then
      Hidden.give(b.enemy, Slot, Species, b:roller())
    end
  end, 1000)
  events:on("breeding.egg_created", function(p)
    if p then Hidden.egg(p.egg, p.mother, p.father, Slot, Species) end
  end)
  if World and type(World.givePoke) == "function" then
    Patch.wrap(World, "givePoke", "gleaming_abilities.hidden", function(original, self, ...)
      local mon, named = original(self, ...)
      Hidden.give(mon, Slot, Species)
      return mon, named
    end)
  end
  if Gift and type(Gift.egg) == "function" then
    Patch.wrap(Gift, "egg", "gleaming_abilities.hidden", function(original, ...)
      local mon = original(...)
      Hidden.give(mon, Slot, Species)
      return mon
    end)
  end
end

return Hidden
