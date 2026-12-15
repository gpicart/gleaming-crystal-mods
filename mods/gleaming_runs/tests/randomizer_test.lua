-- Gleaming Runs, PR 4: the randomizer's arithmetic.
--
--   * src/Randomizer.lua: one seed is one mapping, a permutation inside
--     bands of base stat total, the legendaries and Unown fixed; the wild
--     slots rewritten and put back; a trainer's team mapped once; the
--     facilities left alone;
--   * src/Lab.lua: Elm's three balls (picture, cry, name, gift, event and
--     question) rewritten and put back.
--
-- A made-up species table, no ROM: the game itself is the driver's
-- (tests/drivers/randomizer.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_runs"
package.path = MOD .. "/?.lua;" .. package.path
local Randomizer = require("src.Randomizer")
local Lab = require("src.Lab")

-- ------------------------------------------------------------ species
-- 80 made-up species, totals 200 to 674, plus three starters, two
-- legendaries, Unown, an Egg and a table that is not a species.
local pokemon = {}
local function add(id, index, total, kind)
  local each = total / 6
  pokemon[id] = { id = id, name = id, index = index, types = { kind or "NORMAL" },
    baseStats = { hp = each, attack = each, defense = each, speed = each, specialAttack = each,
      specialDefense = each } }
end
for i = 1, 80 do add(("MON%02d"):format(i), i, 200 + i * 6) end
add("CHIKORITA", 152, 318, "GRASS")
add("CYNDAQUIL", 155, 309, "FIRE")
add("TOTODILE", 158, 314, "WATER")
add("MEWTWO", 150, 680, "PSYCHIC")
add("LUGIA", 249, 680, "PSYCHIC")
add("UNOWN", 201, 336, "PSYCHIC")
pokemon.EGG = { id = "EGG", baseStats = { hp = 1 } }
pokemon.growthRates = { MEDIUM_FAST = {} }

local a = Randomizer.mapping(12345, pokemon)
local b = Randomizer.mapping(12345, pokemon)
local c = Randomizer.mapping(54321, pokemon)
local same, differs, count = true, false, 0
for from, to in pairs(a) do
  count = count + 1
  if b[from] ~= to then same = false end
  if c[from] ~= to then differs = true end
end
T.eq(count, 83, "the 80 species and the three starters are mapped")
T.check(same, "one seed is one mapping")
T.check(differs, "another seed is another")

local seen, bijective = {}, true
for _, to in pairs(a) do
  if seen[to] then bijective = false end
  seen[to] = true
end
T.check(bijective, "a permutation: no species taken twice")

local close = true
for from, to in pairs(a) do
  local x, y = Randomizer.bst(pokemon[from]), Randomizer.bst(pokemon[to])
  if math.max(x, y) > math.min(x, y) * Randomizer.BAND * Randomizer.BAND then close = false end
end
T.check(close, "every swap is of a similar total")
T.eq(a.MEWTWO, nil, "the legendaries are out")
T.eq(a.UNOWN, nil, "Unown is fixed")
T.eq(a.EGG, nil, "the Egg is not a species")
T.eq(Randomizer.mapped(a, "MEWTWO"), "MEWTWO", "an unmapped species stays")
T.eq(Randomizer.mapped(nil, "MON01"), "MON01", "no mapping: the species stays")

local moved = 0
for from, to in pairs(a) do if from ~= to then moved = moved + 1 end end
T.check(moved > 60, "most species move (%d of 83)", moved)

local g1, g2 = Randomizer.generator(7), Randomizer.generator(7)
T.eq(g1.next(100), g2.next(100), "the generator is the seed's")

-- ------------------------------------------------------------ the wild
local encounters = {
  grass = { ROUTE_29 = { map = "ROUTE_29", slots = { MORN = { { level = 2, species = "MON01" },
    { level = 3, species = "MON02" } } } } },
  fishGroups = { SHORE = { old = { { species = "MON10", level = 10 } } } },
  treeSets = { A = { common = { { species = "MON20", level = 5 } } } },
  bugContest = { { species = "MON30", min = 7, max = 18, chance = 20 } },
  roamMons = { { species = "MON40", level = 40 } },
  source = "test",
}
local slots = Randomizer.collectSlots(encounters, pokemon)
T.eq(#slots, 4, "grass, rod and tree slots; not the contest nor the roamers")
Randomizer.applyWild(slots, a)
T.eq(encounters.grass.ROUTE_29.slots.MORN[1].species, a.MON01, "a grass slot is mapped")
T.eq(encounters.fishGroups.SHORE.old[1].species, a.MON10, "a rod slot is mapped")
T.eq(encounters.treeSets.A.common[1].species, a.MON20, "a tree slot is mapped")
T.eq(encounters.bugContest[1].species, "MON30", "the contest keeps its own")
T.eq(encounters.roamMons[1].species, "MON40", "the roamers keep theirs")
Randomizer.applyWild(slots, c)
T.eq(encounters.grass.ROUTE_29.slots.MORN[1].species, c.MON01, "another seed maps from the import, not twice")
Randomizer.applyWild(slots, nil)
T.eq(encounters.grass.ROUTE_29.slots.MORN[1].species, "MON01", "off: the import's species again")

-- Gleaming Wild's Gold and Silver tables: collected once, mapped as Crystal's.
do
  local wild = { GOLD = { grass = { ROUTE_29 = { slots = { MORN = { { level = 2, species = "MON03" } } } } } } }
  local state = { map = a }
  Randomizer.applyWildTables(state, wild, pokemon)
  T.eq(wild.GOLD.grass.ROUTE_29.slots.MORN[1].species, a.MON03, "Gold's slot is mapped")
  state.map = c
  Randomizer.applyWildTables(state, wild, pokemon)
  T.eq(wild.GOLD.grass.ROUTE_29.slots.MORN[1].species, c.MON03, "another seed, from Gold's own species")
  state.map = nil
  Randomizer.applyWildTables(state, wild, pokemon)
  T.eq(wild.GOLD.grass.ROUTE_29.slots.MORN[1].species, "MON03", "off: Gold's species again")
  Randomizer.applyWildTables(state, nil, pokemon)
  T.eq(state.wildSlots, nil, "no Gleaming Wild, nothing")
end

-- ------------------------------------------------------------ the trainers
local party = { { species = "MON05", level = 12 }, { species = "MEWTWO", level = 70 } }
local rebuilt = {}
local n = Randomizer.trainerParty(party, a, function(mon, to)
  rebuilt[#rebuilt + 1] = to
  mon.species = to
end)
T.eq(party[1].species, a.MON05, "a trainer's Pokemon is mapped")
T.eq(party[2].species, "MEWTWO", "a legendary stays")
T.eq(n, a.MON05 ~= "MON05" and 1 or 0, "the changes are counted")
Randomizer.trainerParty(party, a, function(mon, to) mon.species = to end)
T.eq(party[1].species, a.MON05, "a team is mapped once, not twice")
T.eq(Randomizer.trainerParty(party, nil, error), 0, "no mapping: nothing")
T.check(Randomizer.kept("BATTLE_TOWER_BATTLE_ROOM", "X"), "the Battle Tower is left alone")
T.check(Randomizer.kept("GLEAMING_TRIAL_ISLE_ROOM", nil), "the Trial Isle too")
T.check(Randomizer.kept("GLEAMING_FRONTIER_HALL_ROOM", nil), "the annex too")
T.check(Randomizer.kept("ROUTE_30", "GLEAMING_CUP"), "the weekly cup too")
T.check(not Randomizer.kept("VIOLET_GYM", "FALKNER1"), "a gym is mapped")

-- ------------------------------------------------------------ Elm's balls
local function ball(num, event, textKey)
  return {
    { op = "pokepic", species = num, object = num, args = { num } },
    { op = "cry", id = num },
    { op = "writetext", text = textKey },
    { op = "setevent", event = event },
    { op = "getmonname", species = num, buffer = 0 },
    { op = "givepoke", species = num, level = 5, item = 1, trainer = 0 },
  }
end
local data = {
  pokemon = pokemon,
  gen2Scripts = {
    ["1e:0001"] = ball(152, 29, "t1"), ["1e:0002"] = ball(155, 27, "t2"), ["1e:0003"] = ball(158, 28, "t3"),
    ["1e:0004"] = { { op = "givepoke", species = 25 } },
  },
  gen2Text = {
    t1 = "ELM: So, you like\nCHIKORITA, the\vgrass POKéMON?{DONE}",
    t2 = "ELM: You'll take\nCYNDAQUIL, the\vfire POKéMON?{DONE}",
    t3 = "ELM: Do you want\nTOTODILE, the\vwater POKéMON?{DONE}",
  },
}
pokemon.MON70.types = { "ELECTRIC" }
local lab = Lab.collect(data)
T.eq(Lab.collect(data), lab, "the same data gives the same lab")
T.check(lab and lab.balls.CHIKORITA and lab.balls.CYNDAQUIL and lab.balls.TOTODILE, "the three balls are found")
Lab.apply(lab, { CHIKORITA = "MON70", CYNDAQUIL = "MON71", TOTODILE = "MON72" }, data)
local s1 = data.gen2Scripts["1e:0001"]
T.eq(s1[1].species, 70, "the picture is the new species'")
T.eq(s1[1].args[1], 70, "... its argument too")
T.eq(s1[2].id, 70, "the cry")
T.eq(s1[5].species, 70, "the name")
T.eq(s1[6].species, 70, "the gift")
T.eq(s1[4].event, 29, "each ball keeps its own event")
T.eq(data.gen2Text.t1, "ELM: So, you like\nMON70, the\velectric POKéMON?{DONE}", "Elm asks with the new name and type")
T.eq(data.gen2Scripts["1e:0004"][1].species, 25, "another gift is not a ball")
Lab.apply(lab, { CHIKORITA = "MON70", CYNDAQUIL = "MON70", TOTODILE = "MON70" }, data,
  { event = "CYNDAQUIL", ask = "ELM: Any?" })
T.eq(data.gen2Scripts["1e:0003"][4].event, 27, "ANY: every ball sets the event asked for")
T.eq(data.gen2Text.t3, "ELM: Any?", "ANY: the question asked for")
Lab.apply(lab, nil, data)
T.eq(s1[1].species, 152, "off: the picture is Chikorita's again")
T.eq(s1[2].id, 152, "... the cry")
T.eq(data.gen2Scripts["1e:0003"][4].event, 28, "... each its own event")
T.eq(data.gen2Text.t1, "ELM: So, you like\nCHIKORITA, the\vgrass POKéMON?{DONE}", "... and Elm's own question")
T.eq(Lab.collect({ pokemon = pokemon, gen2Scripts = {} }), nil, "no lab: nil")

T.finish("gleaming_runs randomizer")
