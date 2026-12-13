-- Gleaming IVs, PR 4 (docs/dev/ivs-plan.md): a Day-Care Egg on IVs.  Three
-- IVs inherited from the parents, the rest rolled; 1 in 64 with a shiny
-- parent; Crystal's "too alike" pair breeds; a Ditto or a parent still on
-- Crystal's DVs; the Egg's gender from its ratio; collected and hatched with
-- the same IVs.  The engine's own Day-Care (initBreeding, collectEgg, hatch),
-- the mod loaded by gen1recomp's own loader.
--
-- No ROM: the species the tests need are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local EngineBreeding = require("src.core.gen2.Breeding")
local Ivs = require("mods.gleaming_ivs.src.Ivs")
local Breeding = require("mods.gleaming_ivs.src.Breeding")

local MOD = "mods/gleaming_ivs"

local data = T.fixtures.fresh()
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", index = 33, name = "TACKLE", type = "NORMAL",
  power = 35, accuracy = 95, accuracyRaw = 242, pp = 35, effect = "EFFECT_NORMAL_HIT",
  effectChance = 0, effectChanceRaw = 0 }
local nextIndex = 200
local function species(id, ratio)
  nextIndex = nextIndex + 1
  data.pokemon[id] = { id = id, name = id, index = nextIndex, types = { "NORMAL", "NORMAL" },
    eggGroups = { "GROUND", "GROUND" }, eggSteps = 20, eggMoves = {},
    growthRate = "MEDIUM_FAST", genderRatio = ratio,
    baseStats = { hp = 60, attack = 60, defense = 60, speed = 60, specialAttack = 60, specialDefense = 60 },
    levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = {} }
end
species("SENTRET", 127)
species("EEVEE", 31)
species("DITTO", 0xff)
species("MAGNEMITE", 0xff)

math.randomseed(20261213)
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_ivs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local x = run.loader.exports.gleaming_ivs
local save = { party = {}, boxes = {}, player = { name = "GOLD", id = 1 } }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })

local MOTHER = { hp = 1, attack = 3, defense = 5, speed = 7, specialAttack = 9, specialDefense = 11 }
local FATHER = { hp = 20, attack = 22, defense = 24, speed = 26, specialAttack = 28, specialDefense = 30 }

local function parent(id, gender, ivs, shiny)
  local mon = Mon.new(data, id, 20)
  x.set(mon, ivs, data)
  x.setShiny(mon, shiny == true, data)
  if gender then x.setGender(mon, gender, data) end
  Mon.refreshStats(mon, data)
  return mon
end

-- Fills the Day-Care with two Pokemon and has Crystal build the Egg.
local function dayCare(man, lady)
  save.party = {}
  save.dayCare = nil
  local dc = EngineBreeding.dayCare(save)
  dc.man.mon, dc.lady.mon = man, lady
  local ok = EngineBreeding.initBreeding(data, save, {})
  return ok, dc
end

-- ---------------------------------------------------------- the rule alone

do
  local n, perStat, bad = 6000, {}, 0
  for _, key in ipairs(Ivs.ORDER) do perStat[key] = 0 end
  for _ = 1, n do
    local ivs, from = Breeding.eggIvs(Ivs, { dvs = Ivs.pack(MOTHER) }, { dvs = Ivs.pack(FATHER) }, math.random)
    local count = 0
    for key, who in pairs(from) do
      count = count + 1
      perStat[key] = perStat[key] + 1
      if ivs[key] ~= (who == "mother" and MOTHER or FATHER)[key] then bad = bad + 1 end
    end
    if count ~= 3 then bad = bad + 1 end
  end
  T.eq(bad, 0, "every Egg takes exactly three different IVs, each its parent's")
  for _, key in ipairs(Ivs.ORDER) do
    -- 6000 x 3 / 6 = 3000 expected
    T.check(perStat[key] >= 2750 and perStat[key] <= 3250,
      ("%s is inherited half the time (%d of %d)"):format(key, perStat[key], n))
  end
  local crystal = Breeding.parentIvs(Ivs, { dvs = { attack = 15, defense = 0, speed = 7, special = 12 } })
  T.eq(("%d/%d/%d/%d/%d"):format(crystal.attack, crystal.defense, crystal.speed, crystal.specialAttack,
    crystal.specialDefense), "31/1/15/25/25", "a parent on Crystal's DVs gives them as it would be converted")
end

-- ---------------------------------------------------------- the Day-Care

do
  local mother = parent("SENTRET", "female", MOTHER)
  local father = parent("SENTRET", "male", FATHER)
  local ok, dc = dayCare(father, mother)
  T.check(ok and dc.egg, "a pair on IVs is compatible and the Egg is built")
  local egg = dc.egg
  T.check(egg and Ivs.hasMarks(egg.dvs), "the Egg is on IVs, with its marks")
  if egg then
    local ivs, inherited = Ivs.unpack(egg.dvs), 0
    for _, key in ipairs(Ivs.ORDER) do
      if ivs[key] == MOTHER[key] or ivs[key] == FATHER[key] then inherited = inherited + 1 end
    end
    T.check(inherited >= 3, "at least three of its IVs are a parent's (" .. inherited .. ")")
    T.eq(egg.hp, 0, "carried at zero HP")
    T.check(egg.gender == "male" or egg.gender == "female", "its gender is kept (" .. tostring(egg.gender) .. ")")
    T.eq(egg.gender, Ivs.genderMark(egg.dvs), "on the mark")
    dc.hasEgg = true
    local before = Ivs.unpack(egg.dvs)
    local got, collected = EngineBreeding.collectEgg(data, save, {})
    T.check(got and collected == egg, "collected: the same record")
    collected.eggSteps = 0
    local hatched = EngineBreeding.hatch(data, save, 1, nil, {})
    local after = hatched and Ivs.unpack(hatched.dvs)
    T.check(after ~= nil and after.hp == before.hp and after.attack == before.attack
      and after.specialDefense == before.specialDefense, "it hatches with the same IVs")
    T.check(hatched and hatched.gender == egg.gender and hatched.shiny == egg.shiny,
      "the same gender and shiny")
    T.check(hatched and hatched.hp == hatched.maxHp and hatched.maxHp > 0, "and full HP")
  end
end

do
  -- Crystal's "too alike": the same Defense DV and the same low three bits of
  -- the Special DV.  On IVs those are the top bits of Defense and Special
  -- Attack.
  local mother = parent("SENTRET", "female", { hp = 0, attack = 0, defense = 20, speed = 0, specialAttack = 10,
    specialDefense = 0 })
  local father = parent("SENTRET", "male", { hp = 31, attack = 31, defense = 21, speed = 31, specialAttack = 11,
    specialDefense = 31 })
  T.check(EngineBreeding.dvsMatch(mother, father), "(Crystal would call them too alike)")
  T.eq(EngineBreeding.compatibility(data, father, mother, { dayCare = true }), 177,
    "the pair is not refused: same species, same trainer")
  father.otId = 99
  T.eq(EngineBreeding.compatibility(data, father, mother), 254, "254 with another trainer")
  local ok = dayCare(father, mother)
  T.check(ok, "and it breeds")
  local other = parent("EEVEE", "female", MOTHER)
  T.eq(EngineBreeding.compatibility(data, father, other), 128, "two species: Crystal's 128")
  local robot = parent("MAGNEMITE", nil, MOTHER)
  T.eq(EngineBreeding.compatibility(data, robot, other), 0, "a genderless pair without a Ditto still never breeds")
end

do
  -- A Ditto gives its IVs as any parent.
  local ditto = parent("DITTO", nil, MOTHER)
  local robot = parent("MAGNEMITE", nil, FATHER)
  local ok, dc = dayCare(robot, ditto)
  T.check(ok and dc.egg and dc.egg.species == "MAGNEMITE", "a Ditto and a genderless Pokemon give an Egg")
  local fromDitto, n = 0, 400
  for _ = 1, n do
    local ivs, from = Breeding.eggIvs(Ivs, ditto, robot, math.random)
    for key, who in pairs(from) do
      if who == "mother" and ivs[key] == MOTHER[key] then fromDitto = fromDitto + 1 end
    end
  end
  -- 400 x 3 / 2 = 600 expected
  T.check(fromDitto >= 500 and fromDitto <= 700, "the Ditto gives half the inherited IVs (" .. fromDitto .. ")")
  T.eq(dc.egg and dc.egg.gender, "unknown", "the genderless Egg stays genderless")
end

do
  -- A parent still on Crystal's DVs (deposited before the next save).
  local mother = Mon.new(data, "SENTRET", 20, { dvs = { attack = 3, defense = 10, speed = 2, special = 6 } })
  local father = parent("SENTRET", "male", FATHER)
  mother.gender = "female"
  T.check(not Ivs.isIvs(mother.dvs), "(a parent on Crystal's DVs)")
  local ok, dc = dayCare(father, mother)
  T.check(ok and dc.egg and Ivs.hasMarks(dc.egg.dvs), "its Egg is on IVs all the same")
end

-- ---------------------------------------------------------- the shiny

do
  local plain = parent("SENTRET", "female", MOTHER, false)
  local shiny = parent("SENTRET", "male", FATHER, true)
  local other = parent("SENTRET", "male", FATHER, false)
  local n, withShiny, without = 64000, 0, 0
  for _ = 1, n do
    if Breeding.eggShiny(Ivs, Mon, plain, shiny, math.random) then withShiny = withShiny + 1 end
    if Breeding.eggShiny(Ivs, Mon, plain, other, math.random) then without = without + 1 end
  end
  -- 64000 / 64 = 1000; 64000 / 8192 = 7.8
  T.check(withShiny >= 880 and withShiny <= 1120, "a shiny parent: 1 in 64 (" .. withShiny .. " in " .. n .. ")")
  T.check(without <= 22, "no shiny parent: 1 in 8192 (" .. without .. " in " .. n .. ")")
  local crystalShiny = Mon.new(data, "SENTRET", 20, { dvs = { attack = 2, defense = 10, speed = 10, special = 10 } })
  T.check(Breeding.parentShiny(Ivs, Mon, crystalShiny), "a Crystal shiny on its DVs counts as a shiny parent")

  -- Through the Day-Care: a shiny parent's Eggs, many times.
  local shinyEggs, eggs = 0, 1280
  for _ = 1, eggs do
    local ok, dc = dayCare(shiny, plain)
    if ok and dc.egg and dc.egg.shiny then shinyEggs = shinyEggs + 1 end
  end
  -- 1280 / 64 = 20 expected
  T.check(shinyEggs >= 6 and shinyEggs <= 38, "the Day-Care's Eggs too (" .. shinyEggs .. " in " .. eggs .. ")")
end

do
  -- The gender of an Egg follows its ratio, not its IVs.
  local mother = parent("EEVEE", "female", MOTHER)
  local father = parent("EEVEE", "male", FATHER)
  local female, n = 0, 1600
  for _ = 1, n do
    local _, dc = dayCare(father, mother)
    if dc.egg and dc.egg.gender == "female" then female = female + 1 end
  end
  -- 1600 / 8 = 200 expected
  T.check(female >= 140 and female <= 260, "a 1-in-8 species' Egg is female about 1 in 8 (" .. female .. ")")
end

run.release()
T.finish("gleaming_ivs breeding")
