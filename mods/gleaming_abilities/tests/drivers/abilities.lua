-- Gleaming Abilities PR 1 in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/abilities.lua
--
-- Checks: the mod loaded with its option; the table's 251 species are
-- exactly the game's 251 ids; a party with slots written survives the
-- game's own save (Game2:writeSave) read back from disk (Save.load); a
-- Pokemon with no slot gets its DVs' one on saving; the real Day-Care gives
-- back a hidden-slot Pokemon with its slot; a real evolution and a real
-- hatch keep the slot.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Breeding = require("src.core.gen2.Breeding")
local Evolution = require("src.core.gen2.Evolution")
local Save = require("src.core.gen2.Save")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[abilities] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[abilities] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_abilities
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local data, save = game.data, game.save
  if not ok(data and data.pokemon and data.pokemon.TYPHLOSION and save, "the Crystal world booted") then
    return finish()
  end
  local exports = loader.exports and loader.exports.gleaming_abilities
  if not ok(exports ~= nil, "the exports are there") then return finish() end
  ok(exports.on() == true, "ABILITIES is ON")

  -- The table against the game's own species ids.
  local Species = exports.Species
  local extra, missing, n = {}, {}, 0
  for id in pairs(data.pokemon) do
    if type(id) == "string" and type(data.pokemon[id]) == "table" and data.pokemon[id].baseStats then
      n = n + 1
      if not Species.BY_SPECIES[id] then missing[#missing + 1] = id end
    end
  end
  for id in pairs(Species.BY_SPECIES) do
    if not data.pokemon[id] then extra[#extra + 1] = id end
  end
  ok(#missing == 0, "every species of the game has a row (%d species; missing: %s)", n, table.concat(missing, " "))
  ok(#extra == 0, "every row is a species of the game (extra: %s)", table.concat(extra, " "))

  local function make(species, level, dvs, slot)
    local mon = Mon.new(data, species, level, { dvs = dvs })
    Mon.stampOT(save, mon)
    mon.hp = mon.maxHp
    mon.abilitySlot = slot
    return mon
  end
  local ODD = { attack = 14, defense = 15, speed = 15, special = 15 }
  local EVEN = { attack = 15, defense = 15, speed = 15, special = 15 }

  -- The save, written by the game and read back from disk.
  local gyarados = make("GYARADOS", 40, EVEN, 3)
  local weezing = make("WEEZING", 35, ODD, nil)
  local boxed = make("TYRANITAR", 55, EVEN, 2)
  save.party = { gyarados, weezing }
  save.boxes = save.boxes or {}
  save.boxes[1] = save.boxes[1] or {}
  table.insert(save.boxes[1], boxed)
  local written = game:writeSave()
  ok(written ~= false, "the game saved (%s)", tostring(written))
  ok(weezing.abilitySlot == 2, "saving wrote the DVs' slot on a Pokemon with none (%s)", tostring(weezing.abilitySlot))
  local back = Save.load(save.version, data)
  if ok(back ~= nil, "the save reads back from disk") then
    local b = back.boxes and back.boxes[1]
    ok(back.party[1].abilitySlot == 3 and back.party[2].abilitySlot == 2 and b and b[#b].abilitySlot == 2,
      "the slots came back: %s/%s/%s", tostring(back.party[1].abilitySlot), tostring(back.party[2].abilitySlot),
      tostring(b and b[#b] and b[#b].abilitySlot))
  end
  local id, slot = exports.of(gyarados)
  ok(id == "MOXIE" and slot == 3, "Gyarados with slot 3 has %s (%s)", tostring(exports.name(id)), tostring(slot))
  ok(exports.of(weezing) == "NEUTRALIZING_GAS", "Weezing with slot 2 has %s",
    tostring(exports.name(exports.of(weezing))))

  -- The Day-Care.
  save.dayCare = save.dayCare or {}
  save.dayCare.man = save.dayCare.man or {}
  save.dayCare.lady = save.dayCare.lady or {}
  save.dayCare.man.mon, save.dayCare.lady.mon = nil, nil
  save.party = { make("TYPHLOSION", 50, EVEN, 1), gyarados }
  save.player = save.player or {}
  save.player.money = 99999
  local deposited = Breeding.deposit(data, save, "man", 2)
  ok(deposited, "Gyarados left at the Day-Care")
  local wok, rebuilt = Breeding.withdraw(data, save, "man")
  ok(wok and rebuilt ~= gyarados and rebuilt.abilitySlot == 3,
    "the Day-Care gave it back rebuilt, with slot 3 (%s)", tostring(rebuilt and rebuilt.abilitySlot))

  -- Evolving.
  local larvitar = make("PUPITAR", 55, ODD, 1)
  local entryEvo
  for _, e in ipairs(data.pokemon.PUPITAR.evolutions or {}) do entryEvo = e end
  local evolved = entryEvo and Evolution.apply(data, larvitar, entryEvo)
  ok(evolved and evolved.species == "TYRANITAR" and evolved.abilitySlot == 1
    and exports.of(evolved) == "SAND_STREAM", "Pupitar evolved into Tyranitar with slot 1: %s",
    tostring(evolved and exports.of(evolved)))
  local bulba = make("IVYSAUR", 32, ODD, 3)
  for _, e in ipairs(data.pokemon.IVYSAUR.evolutions or {}) do entryEvo = e end
  local venu = Evolution.apply(data, bulba, entryEvo)
  ok(venu and venu.abilitySlot == 3 and exports.of(venu) == "CHLOROPHYLL",
    "Ivysaur's hidden slot is Venusaur's Chlorophyll (%s)", tostring(venu and exports.of(venu)))

  -- Hatching.
  local egg = make("TOGEPI", 5, ODD, 3)
  egg.isEgg = true
  egg.eggSteps = 0
  save.party = { make("TYPHLOSION", 50, EVEN, 1), egg }
  local hatched = Breeding.hatch(data, save, 2, nil, {})
  ok(hatched and hatched ~= egg and hatched.abilitySlot == 3 and exports.of(hatched) == "SUPER_LUCK",
    "a Togepi hatched with the Egg's slot 3: %s", tostring(hatched and exports.of(hatched)))

  finish()
end
