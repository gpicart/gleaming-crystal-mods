-- Gleaming Abilities, PR 1 (docs/dev/abilities-plan.md): the two tables,
-- the slot rule, and the slot's whole trip through the engine's own code
-- (a save written and read back, a box, the Day-Care, evolving, an Egg made
-- and hatched), with the mod loaded by gen1recomp's own loader as if
-- Crystal were running (tests/modkit).
--
-- No ROM: the species the tests need are typed below, in the shape
-- gen1recomp's import writes them.  The real game is the driver's
-- (tests/drivers/abilities.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Breeding = require("src.core.gen2.Breeding")
local Boxes = require("src.core.gen2.Boxes")
local Evolution = require("src.core.gen2.Evolution")
local Save = require("src.core.gen2.Save")
local SaveSerializer = require("src.core.SaveSerializer")
local Abilities = require("mods.gleaming_abilities.src.Abilities")
local Species = require("mods.gleaming_abilities.src.Species")
local Slot = require("mods.gleaming_abilities.src.Slot")

local MOD = "mods/gleaming_abilities"

-- ---------------------------------------------------------- the tables

do
  local n, missing, unused, hidden, two = 0, {}, {}, 0, 0
  local seen = {}
  for species, row in pairs(Species.BY_SPECIES) do
    n = n + 1
    for i = 1, 3 do
      local id = row[i]
      if id ~= nil then
        seen[id] = true
        if not Abilities.exists(id) then missing[#missing + 1] = species .. "." .. i .. "=" .. id end
      elseif i < 3 then
        missing[#missing + 1] = species .. "." .. i .. " empty"
      end
    end
    if row[3] then hidden = hidden + 1 end
    if row[1] ~= row[2] then two = two + 1 end
  end
  for _, id in ipairs(Abilities.ORDER) do
    if not seen[id] then unused[#unused + 1] = id end
  end
  T.eq(n, 251, "a row for each of Crystal's 251 species")
  T.eq(table.concat(missing, " "), "", "every id in a row is one of the 132 abilities")
  T.eq(#Abilities.ORDER, 132, "132 abilities")
  T.eq(table.concat(unused, " "), "", "and every one of them is somebody's")
  T.eq(hidden, 241, "241 species have a hidden ability")
  T.eq(two, 164, "164 have two ordinary ones")
end

do
  local bad, names = {}, {}
  for _, id in ipairs(Abilities.ORDER) do
    local a = Abilities.BY_ID[id]
    local rows = Abilities.rows(a.text)
    local long = false
    for _, r in ipairs(rows) do if #r > Abilities.ROW then long = true end end
    if #rows < 1 or #rows > Abilities.ROWS or long then bad[#bad + 1] = id end
    if names[a.name] then bad[#bad + 1] = "name twice: " .. a.name end
    names[a.name] = true
    if a.name == a.name:upper() and #a.name > 3 then bad[#bad + 1] = "all caps: " .. a.name end
    if not id:match("^[A-Z_]+$") then bad[#bad + 1] = "id: " .. id end
  end
  T.eq(table.concat(bad, " "), "", "every line fits two rows of 18 letters; names unique and in mixed case")
  T.eq(Abilities.name("SPEED_BOOST"), "Speed Boost", "names in mixed case")
  T.eq(Abilities.name("COMPOUND_EYES"), "Compound Eyes", "Compound Eyes")
  T.eq(table.concat(Abilities.rows("Grass moves up when HP is low."), "|"), "Grass moves up|when HP is low.",
    "rows: cut by words")
  T.eq(Abilities.works("INTIMIDATE"), false, "no rule works yet")
end

-- A few rows against the games.
local function row(species) return table.concat(Species.list(species), "/", 1, 2) .. "/" ..
  tostring(Species.list(species)[3]) end
T.eq(row("CHARIZARD"), "BLAZE/BLAZE/SOLAR_POWER", "Charizard")
T.eq(row("GYARADOS"), "INTIMIDATE/INTIMIDATE/MOXIE", "Gyarados")
T.eq(row("GENGAR"), "CURSED_BODY/CURSED_BODY/nil", "Gengar: the newest games' Cursed Body, no hidden one")
T.eq(row("DITTO"), "LIMBER/LIMBER/IMPOSTER", "Ditto")
T.eq(row("WEEZING"), "LEVITATE/NEUTRALIZING_GAS/STENCH", "Weezing")
T.eq(row("MR__MIME"), "SOUNDPROOF/FILTER/TECHNICIAN", "Mr. Mime")
T.eq(row("TYRANITAR"), "SAND_STREAM/SAND_STREAM/UNNERVE", "Tyranitar")
T.eq(row("HO_OH"), "PRESSURE/PRESSURE/REGENERATOR", "Ho-Oh")
T.eq(Species.ability("CELEBI", 3), "NATURAL_CURE", "slot 3 of a species with no hidden one reads slot 1")
T.eq(Species.list("TESTMON"), nil, "a species it does not know: nothing")

-- ---------------------------------------------------------- the slot rule

T.eq(Slot.fromDvs({ attack = 15, defense = 15, speed = 15, special = 15 }), 1, "even DV sum: slot 1")
T.eq(Slot.fromDvs({ attack = 14, defense = 15, speed = 15, special = 15 }), 2, "odd DV sum: slot 2")
T.eq(Slot.fromDvs({ attack = 2, defense = 10, speed = 10, special = 10 }), 1, "a shiny can be slot 1")
T.eq(Slot.fromDvs({ attack = 3, defense = 10, speed = 10, special = 10 }), 2, "and slot 2")
T.eq(Slot.fromDvs(nil), 1, "no DVs: slot 1")
do
  local counts = { 0, 0 }
  for a = 0, 15 do for d = 0, 15 do for s = 0, 15 do for p = 0, 15 do
    local k = Slot.fromDvs({ attack = a, defense = d, speed = s, special = p })
    counts[k] = counts[k] + 1
  end end end end
  T.eq(counts[1] .. "/" .. counts[2], "32768/32768", "over every DV spread, half and half")
end

-- ---------------------------------------------------------- the mod

local data = T.fixtures.fresh()
local function species(id, dex, types)
  data.pokemon[id] = { id = id, name = id, types = types, growthRate = "MEDIUM_SLOW", dex = dex,
    baseExp = 64, eggGroups = { "MONSTER", "MONSTER" }, genderRatio = 31, eggSteps = 20,
    baseStats = { hp = 45, attack = 49, defense = 49, speed = 45, specialAttack = 65, specialDefense = 65 },
    evolutions = {}, learnset = {}, eggMoves = {} }
end
species("BULBASAUR", 1, { "GRASS", "POISON" })
species("IVYSAUR", 2, { "GRASS", "POISON" })
species("WEEZING", 110, { "POISON", "POISON" })
data.pokemon.BULBASAUR.evolutions = { { method = "EVOLVE_LEVEL", level = 16, into = "IVYSAUR" } }

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_abilities
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_abilities
T.check(exports ~= nil, "exports are there")
T.eq(exports.on(), true, "ABILITIES is ON by default")

local ODD = { attack = 14, defense = 15, speed = 15, special = 15 }   -- slot 2
local EVEN = { attack = 15, defense = 15, speed = 15, special = 15 }  -- slot 1
local function mon(id, level, dvs)
  return Mon.new(data, id, level, { dvs = dvs })
end

do
  local w = mon("WEEZING", 30, ODD)
  T.eq(w.abilitySlot, nil, "(a Pokemon made by the engine has no slot)")
  local id, slot = exports.of(w)
  T.eq(id .. "/" .. slot, "NEUTRALIZING_GAS/2", "of: no slot reads its DVs")
  T.eq(w.abilitySlot, nil, "of writes nothing")
  T.eq(select(1, exports.of(mon("WEEZING", 30, EVEN))), "LEVITATE", "the same species, the other DVs: slot 1")
  T.check(exports.setSlot(w, 3), "setSlot 3")
  T.eq(select(1, exports.of(w)), "STENCH", "of: the hidden one")
  T.check(not exports.setSlot(w, 4) and w.abilitySlot == 3, "setSlot refuses 4 and keeps the slot")
  T.check(not exports.setSlot(w, "2"), "and a string")
  T.eq(exports.list("WEEZING")[2], "NEUTRALIZING_GAS", "list")
  T.eq(exports.name("NEUTRALIZING_GAS"), "Neutralizing Gas", "name")
  T.eq(exports.text("LEVITATE"), "Floats: Ground moves miss.", "text")
  T.eq(exports.works("LEVITATE"), true, "works (wave 2)")
  T.eq(exports.works("NOT_AN_ABILITY"), false, "an unknown id does not")
  T.eq(exports.of(nil), nil, "of nothing: nil")
  T.eq(exports.of({ species = "TESTMON" }), nil, "of a species it does not know: nil")
end

-- A save: loading writes a slot on every Pokemon that has none.
local party1 = mon("BULBASAUR", 15, ODD)
local hidden = mon("WEEZING", 40, EVEN)
hidden.abilitySlot = 3
local boxed = mon("WEEZING", 20, ODD)
local man = mon("WEEZING", 25, EVEN)
local save = { version = "crystal", player = { name = "GOLD", id = 12345, money = 10000 },
  party = { party1, hidden }, boxes = { { boxed } },
  dayCare = { man = { mon = man }, lady = {} } }
run.loader.events:emit("save.loaded", { save = save })
T.eq(party1.abilitySlot .. "/" .. hidden.abilitySlot .. "/" .. boxed.abilitySlot .. "/" .. man.abilitySlot,
  "2/3/2/1", "loading writes the DVs' slot on the party, boxes and Day-Care, and keeps one already there")

-- Whatever joins later is written when the game is saved.
local later = mon("WEEZING", 12, ODD)
save.party[3] = later
run.loader.events:emit("save.writing", { save = save })
T.eq(later.abilitySlot, 2, "saving writes it")

-- A catch and a trade get theirs at once.
do
  local c = mon("WEEZING", 5, EVEN)
  run.loader.events:emit("pokemon.caught", { mon = c })
  T.eq(c.abilitySlot, 1, "a catch")
  local t = mon("WEEZING", 5, ODD)
  run.loader.events:emit("pokemon.received", { mon = t, from = "link" })
  T.eq(t.abilitySlot, 2, "a trade")
end

-- The save file: written and read back with the engine's own serializer and
-- its load checks (migrate, normalize, validate).
do
  local back = SaveSerializer.decode(SaveSerializer.encode(save))
  Save.migrate(back)
  Save.normalize(back, data)
  Save.validate(back)
  T.eq(back.party[2].abilitySlot, 3, "the file keeps a party Pokemon's hidden slot")
  T.eq(back.boxes[1][1].abilitySlot, 2, "a boxed one's")
  T.eq(back.dayCare.man.mon.abilitySlot, 1, "a Day-Care one's")
end

-- A box: deposit and withdraw with the engine's own code.
do
  T.check(Boxes.deposit(save, 2, 1, data), "deposit the hidden Weezing")
  local box = Boxes.box(save, 1)
  T.eq(box[#box].abilitySlot, 3, "in the box it keeps slot 3")
  local ok, back = Boxes.withdraw(save, 1, #box)
  T.check(ok and back.abilitySlot == 3, "and back in the party too")
end

-- The Day-Care rebuilds a Pokemon when it is withdrawn: the slot is carried.
do
  local h = save.party[#save.party]
  T.eq(h.abilitySlot, 3, "(the hidden Weezing is last in the party)")
  save.dayCare.man.mon = nil
  save.dayCare.lady = {}
  T.check(Breeding.deposit(data, save, "man", #save.party), "deposit it at the Day-Care")
  local ok, rebuilt = Breeding.withdraw(data, save, "man")
  T.check(ok and rebuilt ~= h, "(withdrawn as a new record)")
  T.eq(rebuilt and rebuilt.abilitySlot, 3, "the Day-Care gives it back with its hidden slot")
end

-- Evolving keeps the slot and takes the new species' ability.
do
  party1.abilitySlot = 3
  local evolved = Evolution.apply(data, party1, { method = "EVOLVE_LEVEL", level = 16, into = "IVYSAUR" })
  T.check(evolved ~= nil and evolved.species == "IVYSAUR", "(Bulbasaur evolved)")
  T.eq(evolved.abilitySlot, 3, "evolving keeps the slot")
  T.eq(select(1, exports.of(evolved)), "CHLOROPHYLL", "and Ivysaur's hidden ability is its own")
end

-- An Egg: made with a slot, hatched with it.
do
  local egg = mon("WEEZING", 5, ODD)
  egg.isEgg = true
  run.loader.events:emit("breeding.egg_created", { egg = egg })
  local s = egg.abilitySlot
  T.check(s == 1 or s == 2 or s == 3, "an Egg gets its slot when the Day-Care makes it (rolled, 1 in 20 hidden)")
  egg.abilitySlot = 3
  save.party = { mon("WEEZING", 30, EVEN), egg }
  local hatched = Breeding.hatch(data, save, 2, nil, {})
  T.check(hatched ~= nil and hatched ~= egg and not hatched.isEgg, "(the engine hatched it as a new record)")
  T.eq(hatched and hatched.abilitySlot, 3, "the hatchling keeps the Egg's slot")
end

-- A gift Egg another mod changed is rebuilt: the slot is carried.
do
  local Gift = require("src.core.gen2.Gift")
  local before = Gift.beforeGive
  Gift.beforeGive = function(_, _, _, level) return "WEEZING", level + 1 end
  local egg = mon("WEEZING", 5, ODD)
  egg.isEgg = true
  egg.abilitySlot = 3
  local out = Gift.giveEgg(data, {}, save, egg)
  Gift.beforeGive = before
  T.check(out ~= egg, "(a changed gift Egg is a new record)")
  T.eq(out.abilitySlot, 3, "and keeps the slot")
end

run.release()
T.finish("gleaming_abilities")
