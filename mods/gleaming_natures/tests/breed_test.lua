-- Gleaming Natures, PR 4 (docs/dev/natures-plan.md): the Everstone and
-- Synchronize.  The rules on their own (src/Breed.lua), then with the mod
-- loaded by gen1recomp's own loader: a real Day-Care Egg decided by the
-- engine's Breeding.initBreeding, with and without an Everstone, after a
-- stand-in for Gleaming IVs that builds the Egg's table again; the
-- hatchling keeps it; an Egg the Day-Care decided before the mod; and wild
-- Pokemon met with a Synchronize lead (through a stand-in for Gleaming
-- Abilities' exports), with an Egg in front, with abilities off, a roaming
-- beast met again, and the Red Gyarados' fixed DVs.
--
-- No ROM: the species the tests need are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Breeding = require("src.core.gen2.Breeding")
local Unown = require("src.core.gen2.Unown")
local Natures = require("mods.gleaming_natures.src.Natures")
local Breed = require("mods.gleaming_natures.src.Breed")

local MOD = "mods/gleaming_natures"

local function nat(name) return Natures.write({}, Natures.indexes(name)) end
local function seq(...)
  local list, i = { ... }, 0
  return function(a)
    i = i + 1
    return list[i] or a
  end
end

-- ---------------------------------------------------------- the rules

do
  local read = function(mon) return Natures.read(mon.dvs) end
  local mother = { item = "EVERSTONE", dvs = nat("Modest") }
  local father = { item = "LEFTOVERS", dvs = nat("Adamant") }
  local up, down, from = Breed.eggNature(Natures, mother, father, seq(), read)
  T.eq(Natures.nameOf(up, down), "Modest", "Everstone on the mother: hers")
  T.check(from == mother, "(from the mother)")
  mother.item, father.item = nil, "EVERSTONE"
  T.eq(Natures.nameOf(Breed.eggNature(Natures, mother, father, seq(), read)), "Adamant",
    "Everstone on the father (or a Ditto): his")
  mother.item = "EVERSTONE"
  T.eq(Natures.nameOf(Breed.eggNature(Natures, mother, father, seq(1), read)), "Modest", "both: one at random (1)")
  T.eq(Natures.nameOf(Breed.eggNature(Natures, mother, father, seq(2), read)), "Adamant", "both: one at random (2)")
  mother.item, father.item = nil, nil
  local u, d, f = Breed.eggNature(Natures, mother, father, seq(18), read)
  T.eq(Natures.nameOf(u, d), Natures.NAMES[19], "no Everstone: a roll")
  T.check(f == nil, "(from nobody)")
  local stamped = { item = "EVERSTONE", dvs = {} }
  local u2 = Breed.eggNature(Natures, stamped, father, seq(0), function(mon)
    if not Natures.has(mon.dvs) then Natures.write(mon.dvs, Natures.indexes("Calm")) end
    return Natures.read(mon.dvs)
  end)
  T.eq(Natures.nameOf(u2, select(2, Natures.indexes("Calm"))), "Calm",
    "a parent from before the mod gets its nature first, then passes it")

  local sync = function() return "SYNCHRONIZE" end
  local lead = { dvs = nat("Timid") }
  T.eq(Natures.nameOf(Breed.synchronize(lead, sync, seq(1), read)), "Timid", "Synchronize: the lead's, on a 1")
  T.eq(Breed.synchronize(lead, sync, seq(2), read), nil, "and nothing on a 2 (one time in two)")
  T.eq(Breed.synchronize(lead, function() return "STATIC" end, seq(1), read), nil, "another ability: nothing")
  T.eq(Breed.synchronize(lead, function() return nil end, seq(1), read), nil, "abilities off or missing: nothing")
  T.eq(Breed.lead({ { isEgg = true, dvs = nat("Bold") }, lead }), nil, "an Egg at the head of the party is no lead")
  T.check(Breed.lead({ lead }) == lead and Breed.lead({}) == nil, "the first Pokemon, or none")
end

-- ---------------------------------------------------------- the mod

local data = T.fixtures.fresh()
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1, genderRatio = 127, eggSteps = 20, eggGroups = { "FIELD", "FIELD" },
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
data.pokemon[Breeding.DITTO] = { id = Breeding.DITTO, name = "DITTO", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 132, genderRatio = 255, eggSteps = 20, eggGroups = { "DITTO", "DITTO" },
  baseStats = { hp = 48, attack = 48, defense = 48, speed = 48, specialAttack = 48, specialDefense = 48 } }
data.pokemon.UNOWN = data.pokemon.UNOWN or { id = "UNOWN", name = "UNOWN", types = { "PSYCHIC", "PSYCHIC" },
  growthRate = "MEDIUM_FAST", dex = 201, genderRatio = 255,
  baseStats = { hp = 48, attack = 72, defense = 48, speed = 48, specialAttack = 72, specialDefense = 48 } }
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }
local base = data.pokemon.TESTMON.baseStats

-- A stand-in for Gleaming IVs' `breeding.egg_created` (priority 500): it
-- builds the Egg's table again, so the nature must land after it.
local Runtime = require("src.mods.Runtime")
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
T.check(run.mods.gleaming_natures and run.mods.gleaming_natures.state == "loaded",
  "the mod loaded (" .. tostring(run.mods.gleaming_natures and run.mods.gleaming_natures.error) .. ")")
local rebuilt = 0
run.loader.events:on("breeding.egg_created", function(p)
  local old = p.egg.dvs
  p.egg.dvs = { attack = old.attack, defense = old.defense, speed = old.speed, special = old.special, ivMark = 1 }
  rebuilt = rebuilt + 1
end, 500, "stand_in_ivs")

-- A stand-in for Gleaming Abilities' exports: every Pokemon nicknamed SYNC
-- has Synchronize.
local abilitiesOn = true
run.loader.mods.gleaming_abilities = { enabled = true, failed = false, manifest = { version = "test" } }
run.loader.exports.gleaming_abilities = {
  on = function() return abilitiesOn end,
  of = function(mon) return mon.nickname == "SYNC" and "SYNCHRONIZE" or "RUN_AWAY", 1 end,
}

local function crystalMon(species, level, otId, dvs)
  local mon = Mon.new(data, species, level, { dvs = dvs or { attack = 15, defense = 10, speed = 7, special = 12 } })
  mon.otId = otId
  return mon
end

local lead = crystalMon("TESTMON", 50, 4321)
lead.nickname = "SYNC"
local save = { party = { lead }, boxes = {}, player = { name = "GOLD", id = 4321, money = 99999 } }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })
run.loader.events:emit("save.loaded", { save = save })
T.check(Natures.has(lead.dvs), "(the lead has its nature)")
local leadNature = Natures.name(lead.dvs)

local Roll = require("mods.gleaming_natures.src.Roll")
local realRandom = Roll.random

-- ---------------------------------------------------------- the Day-Care

local function dayCareEgg(motherItem, dittoItem, rolls)
  local mother = crystalMon("TESTMON", 30, 4321, { attack = 3, defense = 4, speed = 5, special = 6 })
  local ditto = crystalMon(Breeding.DITTO, 30, 999, { attack = 9, defense = 1, speed = 2, special = 11 })
  mother.item, ditto.item = motherItem, dittoItem
  local s = { party = {}, boxes = {}, player = { name = "GOLD", id = 4321 },
    dayCare = { man = { mon = mother }, lady = { mon = ditto } } }
  Natures.write(mother.dvs, Natures.indexes("Modest"))
  Natures.write(ditto.dvs, Natures.indexes("Jolly"))
  Roll.random = rolls or realRandom
  local before = rebuilt
  local ok = Breeding.initBreeding(data, s, { rng = function() return 200 end })
  Roll.random = realRandom
  T.check(ok and s.dayCare.egg ~= nil, "(the engine decided an Egg)")
  T.check(rebuilt == before + 1, "(the IV stand-in built its table again)")
  return s.dayCare.egg, s, mother, ditto
end

do
  local egg = dayCareEgg("EVERSTONE", nil)
  T.eq(Natures.name(egg.dvs), "Modest", "a parent holding an Everstone passes its nature to the Egg")
  T.eq(egg.dvs.ivMark, 1, "on the table the IV stand-in left (it ran first)")
  T.eq(egg.hp, 0, "the Egg stays at zero HP")
  T.eq(egg.stats.attack, math.floor(Mon.stats(base, { attack = egg.dvs.attack, defense = egg.dvs.defense,
    speed = egg.dvs.speed, special = egg.dvs.special }, egg.level, egg.statExp).attack * 9 / 10),
    "and its stats carry it (Modest lowers Attack)")

  local fromDitto = dayCareEgg(nil, "EVERSTONE")
  T.eq(Natures.name(fromDitto.dvs), "Jolly", "a Ditto holding one passes its own")

  local counts, n = {}, 0
  for _ = 1, 40 do
    local e = dayCareEgg("EVERSTONE", "EVERSTONE")
    local name = Natures.name(e.dvs)
    counts[name] = (counts[name] or 0) + 1
  end
  for _ in pairs(counts) do n = n + 1 end
  T.check(n == 2 and counts.Modest and counts.Jolly, "both holding one: one or the other, each some of the time")

  local rolled = dayCareEgg(nil, nil, seq(7))
  T.eq(Natures.name(rolled.dvs), Natures.NAMES[8], "no Everstone: the Egg rolls its own")

  -- Hatched: the hatchling is built from the Egg's table and keeps it.
  local e = dayCareEgg("EVERSTONE", nil)
  e.eggSteps = 0
  local hs = { party = { e }, player = { name = "GOLD", id = 4321 } }
  local hatched = Breeding.hatch(data, hs, 1, nil, {})
  T.eq(Natures.name(hatched and hatched.dvs), "Modest", "the hatchling keeps the Egg's nature")
  T.eq(hatched.hp, hatched.maxHp, "(at full health)")
end

do
  -- egg.hatched: a hatchling another mod built without the keys takes the Egg's.
  local egg = { dvs = nat("Rash"), isEgg = true }
  local mon = crystalMon("TESTMON", 5, 4321)
  mon.hp = mon.maxHp
  Runtime.emit("egg.hatched", { mon = mon, egg = egg, slot = 1 })
  T.eq(Natures.name(mon.dvs), "Rash", "a hatchling without the keys takes the Egg's nature")
  T.eq(mon.hp, mon.maxHp, "(still at full health)")
  local orphan = crystalMon("TESTMON", 5, 4321)
  Runtime.emit("egg.hatched", { mon = orphan, egg = { dvs = {} }, slot = 1 })
  T.check(Natures.has(orphan.dvs), "and with no Egg nature either, rolls one")
end

do
  -- An Egg the Day-Care decided before the mod, found when the save loads.
  local mother = crystalMon("TESTMON", 30, 4321, { attack = 3, defense = 4, speed = 5, special = 6 })
  local father = crystalMon("TESTMON", 30, 4321, { attack = 8, defense = 4, speed = 5, special = 6 })
  father.item = "EVERSTONE"
  local egg = crystalMon("TESTMON", 5, 4321, { attack = 1, defense = 2, speed = 3, special = 4 })
  egg.isEgg, egg.hp = true, 0
  local s = { party = {}, boxes = {}, player = { id = 4321 },
    dayCare = { man = { mon = mother }, lady = { mon = father }, egg = egg } }
  run.loader.events:emit("save.loaded", { save = s })
  T.check(Natures.has(father.dvs), "(the parent from before the mod got its nature)")
  T.eq(Natures.name(egg.dvs), Natures.name(father.dvs), "an Egg decided before the mod takes the Everstone parent's")
  T.eq(egg.hp, 0, "(still at zero HP)")
  local plainEgg = crystalMon("TESTMON", 5, 4321, { attack = 1, defense = 2, speed = 3, special = 4 })
  plainEgg.isEgg = true
  father.item = nil
  local s2 = { party = {}, boxes = {}, player = { id = 4321 },
    dayCare = { man = { mon = mother }, lady = { mon = father }, egg = plainEgg } }
  run.loader.events:emit("save.loaded", { save = s2 })
  T.eq(Natures.name(plainEgg.dvs), Natures.nameOf(Natures.fromSum(plainEgg.dvs, 4321)),
    "without an Everstone, the sum, as for any Pokemon from before the mod")
end

-- ---------------------------------------------------------- Synchronize

local function wilds(n, opts)
  local count, out = {}, 0
  for _ = 1, n do
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.wild = true
    local mon = Mon.new(data, "TESTMON", 10, o)
    local name = Natures.name(mon.dvs)
    count[name] = (count[name] or 0) + 1
    if name == leadNature then out = out + 1 end
    T.check(mon.hp == mon.maxHp, "(a wild Pokemon at full health)")
  end
  return out, count
end

do
  math.randomseed(11)
  local same = wilds(400)
  T.check(same > 160 and same < 260,
    ("a Synchronize lead: about half the wild Pokemon share its nature (%d of 400, %s)"):format(same, leadNature))
  local mon = Mon.new(data, "TESTMON", 40, { wild = true })
  local want = Mon.stats(base, mon.dvs, 40, mon.statExp)
  T.eq(mon.stats.attack .. "," .. mon.stats.speed .. "," .. mon.stats.specialAttack,
    want.attack .. "," .. want.speed .. "," .. want.specialAttack, "(a wild Pokemon's stats carry its nature)")

  lead.nickname = nil
  local plain = wilds(400)
  T.check(plain < 50, ("another ability: about one in 25 (%d of 400)"):format(plain))
  lead.nickname = "SYNC"

  abilitiesOn = false
  T.check(wilds(400) < 50, "ABILITIES off: Synchronize does nothing")
  abilitiesOn = true

  save.party = { { isEgg = true, nickname = "SYNC", dvs = nat("Hardy") }, lead }
  T.check(wilds(400) < 50, "an Egg in front: no lead, nothing")
  save.party = { lead }

  local trainer = Mon.new(data, "TESTMON", 30, { dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
  T.check(not Natures.has(trainer.dvs), "a trainer's Pokemon (not wild): still no nature")

  local beast = { attack = 1, defense = 2, speed = 3, special = 4 }
  Natures.write(beast, Natures.indexes(leadNature == "Lax" and "Hasty" or "Lax"))
  local kept = Natures.name(beast)
  local met = Mon.new(data, "TESTMON", 40, { wild = true, dvs = beast })
  T.eq(Natures.name(met.dvs), kept, "a roaming beast met again keeps its nature")

  local red = 0
  for _ = 1, 200 do
    local fixed = { attack = 14, defense = 10, speed = 10, special = 10 }
    local g = Mon.new(data, "TESTMON", 30, { wild = true, dvs = fixed })
    T.check(Natures.has(g.dvs), "(fixed DVs with no nature get one)")
    if Natures.name(g.dvs) == leadNature then red = red + 1 end
  end
  T.check(red > 70 and red < 130, ("fixed DVs (the Red Gyarados) take Synchronize too (%d of 200)"):format(red))

  -- The Unown of the Ruins: their DVs are rolled before Mon.new, by
  -- Unown.wildDVs; still a fresh roll.
  local u = 0
  local anyUnlocked = Unown.anyUnlocked
  Unown.anyUnlocked = function() return false end  -- no chamber's flags bound in a test
  for _ = 1, 200 do
    local dvs = Unown.wildDVs({}, Mon.randomDVs)
    local m = Mon.new(data, "UNOWN", 10, { wild = true, dvs = dvs })
    if Natures.name(m.dvs) == leadNature then u = u + 1 end
  end
  Unown.anyUnlocked = anyUnlocked
  T.check(u > 70 and u < 130, ("Unown's own roll takes Synchronize too (%d of 200)"):format(u))
end

run.release()
T.finish("gleaming_natures breed")
