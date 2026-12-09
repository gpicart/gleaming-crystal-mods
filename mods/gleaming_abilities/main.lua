-- Gleaming Abilities: the later games' abilities for Pokemon Crystal
-- (docs/dev/abilities-plan.md).
--
-- This file only puts the pieces in place:
--   * the ABILITIES option (ON by default), the mod's own page under
--     START > MODS; OFF is Crystal's battle exactly;
--   * the table of the 251 species (src/Species.lua) and of the 132
--     abilities, their names and lines (src/Abilities.lua);
--   * each Pokemon's slot (src/Slot.lua), written on the player's Pokemon
--     the first time the mod sees them and carried where the engine
--     rebuilds one (src/Saves.lua);
--   * the exports other mods use: on, of, list, name, text, works, setSlot.
--
-- No rule works yet: the battle's rules come in waves, the battle's line
-- and the summary's row in pull request 2.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Abilities = require(src .. "Abilities")
  local Species = require(src .. "Species")
  local Slot = require(src .. "Slot")
  local Saves = require(src .. "Saves")
  local Patch = require(src .. "Patch")
  local Mon = require("src.battle.gen2.Mon")

  mod.options:define({
    { key = "abilities", type = "toggle", label = "ABILITIES", default = true },
  })

  Saves.install(Patch, Slot, require("src.core.gen2.Breeding"), require("src.core.gen2.Gift"))
  Saves.listen(mod.events, Slot, Mon)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Abilities = Abilities
  exports.Species = Species
  exports.Slot = Slot

  -- Whether ABILITIES is ON.
  exports.on = function() return mod.options:get("abilities") ~= false end

  -- A Pokemon's own ability id and slot (1, 2 or 3).  A Pokemon with no
  -- slot reads its DVs' (nothing is written).  Transform is not followed:
  -- this is the Pokemon's own ability.  Nil for a species not in the table.
  exports.of = function(mon)
    if type(mon) ~= "table" then return nil end
    local slot = Slot.get(mon)
    local id = Species.ability(Mon.partySpecies(mon), slot)
    if not id then return nil end
    return id, slot
  end

  -- The species' three ability ids, { first, second, hidden }; the third is
  -- nil for the ten species with no hidden ability.
  exports.list = function(species) return Species.list(species) end

  exports.name = function(id) return Abilities.name(id) end
  exports.text = function(id) return Abilities.text(id) end
  exports.works = function(id) return Abilities.works(id) end

  -- Writes a Pokemon's slot (1, 2 or 3).  False for anything else.
  exports.setSlot = function(mon, slot) return Slot.set(mon, slot) end
end
