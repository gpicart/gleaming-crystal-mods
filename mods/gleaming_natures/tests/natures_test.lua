-- Gleaming Natures, PR 1 (docs/dev/natures-plan.md): the grid and where the
-- nature is kept, the stats on the engine's real Mon.stats (alone and with
-- an IV and an EV wrap put on before it, the way Gleaming IVs and Gleaming
-- EVs wrap it), new Pokemon, the sum for a save in progress, the keys
-- through a save, the 0-15 clamp, the boxes, the Day-Care, evolution,
-- hatching and an Egg whose species another mod changes, and the exports,
-- with the mod loaded by gen1recomp's own loader as if Crystal were running
-- (tests/modkit); and PR 2, Crystal's summary (pink and blue pages).
--
-- No ROM: the species the tests need are typed below, in the shape
-- gen1recomp's import writes them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local SaveData = require("src.core.SaveData")
local SaveSerializer = require("src.core.SaveSerializer")
local Save2 = require("src.core.gen2.Save")
local Evolution = require("src.core.gen2.Evolution")
local Breeding = require("src.core.gen2.Breeding")
local Boxes = require("src.core.gen2.Boxes")
local Gift = require("src.core.gen2.Gift")
local Natures = require("mods.gleaming_natures.src.Natures")

local MOD = "mods/gleaming_natures"

-- ---------------------------------------------------------- the grid

T.eq(#Natures.NAMES, 25, "25 natures")
T.eq(table.concat(Natures.STATS, ","), "attack,defense,speed,specialAttack,specialDefense",
  "five stats, the modern order, no HP")
do
  local want = {
    Adamant = "attack,specialAttack", Modest = "specialAttack,attack", Jolly = "speed,specialAttack",
    Timid = "speed,attack", Bold = "defense,attack", Calm = "specialDefense,attack",
    Brave = "attack,speed", Quiet = "specialAttack,speed", Impish = "defense,specialAttack",
    Careful = "specialDefense,specialAttack", Lonely = "attack,defense", Naive = "speed,specialDefense",
    Hasty = "speed,defense", Lax = "defense,specialDefense", Rash = "specialAttack,specialDefense",
    Mild = "specialAttack,defense", Gentle = "specialDefense,defense", Naughty = "attack,specialDefense",
    Relaxed = "defense,speed", Sassy = "specialDefense,speed",
  }
  local bad = {}
  for name, pair in pairs(want) do
    local up, down = Natures.effect(name)
    if tostring(up) .. "," .. tostring(down) ~= pair then bad[#bad + 1] = name end
  end
  T.eq(table.concat(bad, " "), "", "the 20 natures that move a stat raise and lower what the games say")
  local neutral = {}
  for _, name in ipairs(Natures.NAMES) do
    if Natures.effect(name) == nil then neutral[#neutral + 1] = name end
  end
  T.eq(table.concat(neutral, ","), "Hardy,Docile,Serious,Bashful,Quirky", "five neutral, on the diagonal")
end
T.eq(Natures.pick("attack", "specialAttack"), "Adamant", "pick by stat keys")
T.eq(Natures.pick(2, 3), "Jolly", "pick by indexes")
T.eq(Natures.pick("speed", "speed"), "Serious", "the same stat twice: that row's neutral nature")
T.eq(Natures.pick("hp", "attack"), nil, "HP is not a nature's stat")
T.eq(select(1, Natures.indexes("mOdEsT")), 3, "names in any case")
T.eq(Natures.effect("Bulky"), nil, "a name that is not a nature has no effect")

do
  local dvs = { attack = 15, defense = 10, speed = 7, special = 12, ivMark = 1 }
  T.check(not Natures.has(dvs), "a table without the keys has no nature")
  Natures.write(dvs, Natures.indexes("Timid"))
  T.eq(Natures.name(dvs), "Timid", "written and read back")
  T.eq(dvs.ivMark, 1, "the table's other keys are kept")
  T.eq(dvs.attack .. "," .. dvs.special, "15,12", "and Crystal's DVs")
  local legal = true
  for _, v in pairs(dvs) do
    if type(v) ~= "number" or v % 1 ~= 0 or v < 0 or v > 15 then legal = false end
  end
  T.check(legal, "every value whole and 0-15: the save's clamp leaves it")
  T.check(Natures.write(dvs, 5, 0) == nil and Natures.name(dvs) == "Timid", "an index over 4 is refused")
  dvs.natUp = 7
  T.check(not Natures.has(dvs), "a key out of range reads as no nature")
end

do
  -- The sum: the same Pokemon always the same nature, every nature reachable,
  -- spread evenly over every DV set.
  local dvs = { attack = 3, defense = 14, speed = 9, special = 0 }
  local a, b = Natures.fromSum(dvs, 12345)
  local c, d = Natures.fromSum({ attack = 3, defense = 14, speed = 9, special = 0, ivMark = 1, ivLow = 7 }, 12345)
  T.check(a == c and b == d, "the sum reads only Crystal's four DVs and the trainer ID")
  local count = {}
  for word = 0, 65535 do
    local up, down = Natures.fromSum({ attack = math.floor(word / 4096), defense = math.floor(word / 256) % 16,
      speed = math.floor(word / 16) % 16, special = word % 16 }, 54321)
    local name = Natures.nameOf(up, down)
    count[name] = (count[name] or 0) + 1
  end
  local least, most, n = math.huge, 0, 0
  for _, v in pairs(count) do
    n = n + 1
    least, most = math.min(least, v), math.max(most, v)
  end
  T.eq(n, 25, "all 65536 DV sets: every nature comes out")
  T.check(most - least <= 1, "evenly (" .. least .. " to " .. most .. " each)")
end

do
  local stats = { hp = 300, attack = 200, defense = 151, speed = 99, specialAttack = 9, specialDefense = 10 }
  local adamant = {}
  Natures.write(adamant, Natures.indexes("Adamant"))
  local out = Natures.apply(stats, adamant)
  T.eq(out.attack .. "," .. out.specialAttack, "220,8", "x1.1 and x0.9, rounded down")
  T.eq(out.hp .. "," .. out.defense .. "," .. out.speed .. "," .. out.specialDefense, "300,151,99,10",
    "the other stats and HP untouched")
  T.eq(stats.attack, 200, "the stats handed in are not changed")
  local calm = Natures.apply(stats, Natures.write({}, Natures.indexes("Calm")))
  T.eq(calm.specialDefense .. "," .. calm.attack, "11,180", "Calm")
  T.check(Natures.apply(stats, Natures.write({}, 2, 2)) == stats, "a neutral nature gives the stats back")
  T.check(Natures.apply(stats, {}) == stats, "no nature gives the stats back")
end

-- ---------------------------------------------------------- the mod and the formula

local data = T.fixtures.fresh()
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1, genderRatio = 127,
  evolutions = { { method = "LEVEL", level = 99, into = "TESTEVO" } },
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
data.pokemon.TESTEVO = { id = "TESTEVO", name = "TESTEVO", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 2, genderRatio = 127,
  baseStats = { hp = 95, attack = 100, defense = 90, speed = 85, specialAttack = 110, specialDefense = 105 } }
data.pokemon.NURSE = { id = "NURSE", name = "NURSE", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 3, genderRatio = 254, eggSteps = 20,
  baseStats = { hp = 250, attack = 5, defense = 5, speed = 50, specialAttack = 35, specialDefense = 105 } }
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }
local base = data.pokemon.TESTMON.baseStats
local DVS = { attack = 15, defense = 10, speed = 7, special = 12 }

local function line(s)
  return table.concat({ s.hp, s.attack, s.defense, s.speed, s.specialAttack, s.specialDefense }, ",")
end
local function withNature(dvs, name)
  local t = {}
  for k, v in pairs(dvs) do t[k] = v end
  return Natures.write(t, Natures.indexes(name))
end

-- Stand-ins for Gleaming IVs' and Gleaming EVs' own wraps (a test only uses
-- its own mod), put on BEFORE the mod loads, as theirs are.  The IV one
-- answers a marked table without calling the function it wraps, as
-- Gleaming IVs does; the EV one changes the stat experience and calls it.
local plain = Mon.stats
local function ivWrap(original)
  return function(baseStats, dvs, level, statExp)
    if type(dvs) == "table" and dvs.ivMark == 1 then
      local s = original(baseStats, { attack = 0, defense = 0, speed = 0, special = 0 }, level, statExp)
      for k, v in pairs(s) do s[k] = v + 1 end
      return s
    end
    return original(baseStats, dvs, level, statExp)
  end
end
local function evWrap(original)
  return function(baseStats, dvs, level, statExp)
    if type(statExp) == "table" and statExp.ev then statExp = { attack = 65535, defense = 0 } end
    return original(baseStats, dvs, level, statExp)
  end
end
local randomCalls = 0
local plainRandom = Mon.randomDVs
local function ivRandom()
  -- Gleaming IVs answers its own table and never calls the engine's roll.
  randomCalls = randomCalls + 1
  return { attack = 1, defense = 2, speed = 3, special = 4, ivMark = 1 }
end
Mon.stats = evWrap(ivWrap(plain))
Mon.randomDVs = ivRandom

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_natures
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_natures
T.eq(#exports.NAMES, 25, "export NAMES")

local crystal = Mon.stats(base, DVS, 100, nil)
T.eq(line(Mon.stats(base, withNature(DVS, "Adamant"), 100, nil)), line(crystal),
  "before the game is ready the formula is not wrapped yet")

-- The player's save, met when the game is ready.
local function crystalMon(species, level, otId)
  local dvs = {}
  for k, v in pairs(DVS) do dvs[k] = v end
  local mon = Mon.new(data, species or "TESTMON", level or 50, { dvs = dvs })
  mon.otId = otId
  return mon
end
local party1, party2 = crystalMon("TESTMON", 50, 4321), crystalMon("TESTMON", 100, 4321)
party2.hp = 1
local boxed = { species = "TESTMON", level = 30, otId = 4321,
  dvs = { attack = 4, defense = 5, speed = 6, special = 7 } }
local egg = crystalMon("TESTMON", 5, 4321)
egg.isEgg, egg.hp = true, 0
local enemy = crystalMon("TESTMON", 40, nil)
local save = { party = { party1, party2, egg }, boxes = { { boxed } },
  dayCare = { man = { mon = crystalMon("TESTMON", 20, 999) } }, player = { money = 99999, id = 4321 } }
local oldStats = party2.stats

run.loader.events:emit("game.ready", { game = { data = data, save = save } })

local function checkFormula(label)
  local neutralLine = line(Mon.stats(base, DVS, 100, nil))
  T.eq(neutralLine, line(crystal), label .. ": no nature, Crystal's stats")
  T.eq(line(Mon.stats(base, withNature(DVS, "Docile"), 100, nil)), line(crystal),
    label .. ": a neutral nature, the same")
  local a = Mon.stats(base, withNature(DVS, "Adamant"), 100, nil)
  T.eq(a.attack, math.floor(crystal.attack * 11 / 10), label .. ": Adamant raises Attack by a tenth")
  T.eq(a.specialAttack, math.floor(crystal.specialAttack * 9 / 10), label .. ": and lowers Sp. Atk by a tenth")
  T.eq(a.hp .. "," .. a.defense .. "," .. a.speed .. "," .. a.specialDefense,
    crystal.hp .. "," .. crystal.defense .. "," .. crystal.speed .. "," .. crystal.specialDefense,
    label .. ": the rest untouched")
  -- On IVs: the IV stand-in answers without calling the engine; the nature
  -- still lands, on its numbers.
  local onIvs = withNature({ attack = 0, defense = 0, speed = 0, special = 0, ivMark = 1 }, "Jolly")
  local raw = ivWrap(plain)(base, { attack = 0, defense = 0, speed = 0, special = 0, ivMark = 1 }, 100, nil)
  local j = Mon.stats(base, onIvs, 100, nil)
  T.eq(j.speed .. "," .. j.specialAttack,
    math.floor(raw.speed * 11 / 10) .. "," .. math.floor(raw.specialAttack * 9 / 10),
    label .. ": a table on IVs (a wrap inside that never calls the engine) gets its nature too")
  local trained = Mon.stats(base, withNature(DVS, "Brave"), 100, { ev = true })
  local rawTrained = plain(base, DVS, 100, { attack = 65535, defense = 0 })
  T.eq(trained.attack .. "," .. trained.speed, math.floor(rawTrained.attack * 11 / 10) .. ","
    .. math.floor(rawTrained.speed * 9 / 10), label .. ": on top of the EV wrap's training")
end
checkFormula("outside both")

do
  -- A wrap another mod puts on later, outside this one, changes nothing.
  local withMod = Mon.stats
  Mon.stats = evWrap(withMod)
  checkFormula("one more wrap outside")
  Mon.stats = withMod
end

-- ---------------------------------------------------------- new Pokemon

do
  local count, n = {}, 0
  math.randomseed(7)
  for _ = 1, 2500 do
    local mon = Mon.new(data, "TESTMON", 10, { wild = true })
    local name = Natures.name(mon.dvs)
    if name then count[name] = (count[name] or 0) + 1 end
  end
  local least, most = math.huge, 0
  for _, v in pairs(count) do
    n = n + 1
    least, most = math.min(least, v), math.max(most, v)
  end
  T.eq(n, 25, "2500 wild Pokemon: every one has a nature, all 25 come out")
  T.check(least > 50 and most < 160, "about one in 25 each (" .. least .. " to " .. most .. ")")
  T.check(randomCalls >= 2500, "(the IV stand-in made their DVs and never called the engine's roll)")
  local mon = Mon.new(data, "TESTMON", 50, { wild = true })
  T.eq(line(mon.stats), line(Mon.stats(base, mon.dvs, 50, mon.statExp)), "a new Pokemon's stats carry its nature")
  local trainer = Mon.new(data, "TESTMON", 30, { dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
  T.check(not Natures.has(trainer.dvs), "a Pokemon built with DVs given (a trainer's) has none: neutral")
end

-- ---------------------------------------------------------- a save in progress

run.loader.events:emit("save.loaded", { save = save })
T.check(Natures.has(party1.dvs) and Natures.has(party2.dvs) and Natures.has(boxed.dvs)
  and Natures.has(egg.dvs) and Natures.has(save.dayCare.man.mon.dvs),
  "loading gives the party, the boxes, an Egg and the Day-Care a nature")
do
  local up, down = Natures.fromSum(DVS, 4321)
  T.eq(Natures.name(party2.dvs), Natures.nameOf(up, down), "the nature of the sum of its DVs and trainer ID")
  T.eq(Natures.name(party1.dvs), Natures.name(party2.dvs), "the same DVs and trainer, the same nature")
  local du, dd = Natures.fromSum(DVS, 999)
  T.eq(Natures.name(save.dayCare.man.mon.dvs), Natures.nameOf(du, dd), "another trainer ID, its own sum")
  local want = Natures.apply(Mon.stats(base, DVS, 100, nil), party2.dvs)
  T.eq(line(party2.stats), line(want), "and the stats were worked out again")
  T.check(line(party2.stats) ~= line(oldStats) or up == down, "(they changed: " .. Natures.nameOf(up, down) .. ")")
end
T.eq(party2.hp, 1, "the current HP stays where it was")
T.eq(egg.hp, 0, "an Egg stays at zero HP")
T.eq(boxed.stats, nil, "a boxed Pokemon with no stats gets none (worked out when read)")
T.check(not Natures.has(enemy.dvs), "an enemy's Pokemon is never the player's: no nature")
do
  local before = Natures.name(party1.dvs)
  Natures.write(party1.dvs, Natures.indexes(before == "Hardy" and "Quirky" or "Hardy"))
  local kept = Natures.name(party1.dvs)
  run.loader.events:emit("save.loaded", { save = save })
  T.eq(Natures.name(party1.dvs), kept, "a written nature is kept: loading again changes nothing")
end

-- Whatever joins later without one gets it when the game is saved.
local traded = crystalMon("TESTMON", 12, 777)
save.party[4] = traded
run.loader.events:emit("save.writing", { save = save })
T.check(Natures.has(traded.dvs), "saving gives one to a Pokemon that joined without one")

-- ---------------------------------------------------------- the keys survive

do
  local mon = crystalMon("TESTMON", 50, 1)
  exports.set(mon, "Modest", data)
  local s = { party = { mon }, boxes = { { crystalMon("TESTMON", 9, 1) } }, player = { name = "GOLD", id = 1 } }
  exports.set(s.boxes[1][1], "Careful", data)
  s.boxes[1][1].dvs.ivMark, s.boxes[1][1].dvs.ivLow = 1, 9  -- Gleaming IVs' keys beside them

  local back = SaveSerializer.decode(SaveSerializer.encode(s))
  Save2.normalize(back, data)
  Save2.validate(back)
  T.eq(Natures.name(back.party[1].dvs), "Modest", "through a save: party")
  T.eq(Natures.name(back.boxes[1][1].dvs), "Careful", "through a save: box")
  T.eq(back.boxes[1][1].dvs.ivMark .. "," .. back.boxes[1][1].dvs.ivLow, "1,9", "beside Gleaming IVs' keys")

  -- The shared save scrub that clamps every DV to 0-15 (SaveData.validate,
  -- run on an online trade).  It rebuilds stats with Gen 1's five-stat
  -- rule, so its species need a `special` base stat.
  local scrubData = { pokemon = {}, moves = data.moves, items = data.items or {} }
  for id, def in pairs(data.pokemon) do
    local b = {}
    for k, v in pairs(def.baseStats or {}) do b[k] = v end
    b.special = b.special or b.specialAttack or 1
    scrubData.pokemon[id] = { id = id, baseStats = b }
  end
  local scrubbed = SaveSerializer.decode(SaveSerializer.encode(s))
  SaveData.validate(scrubbed, scrubData)
  T.eq(Natures.name(scrubbed.party[1].dvs), "Modest", "through the 0-15 clamp: party")
  T.eq(Natures.name(scrubbed.boxes[1][1].dvs), "Careful", "through the 0-15 clamp: box")

  local pc = { party = { mon, crystalMon() }, boxes = {} }
  T.check(Boxes.deposit(pc, 1, 1, data), "(deposited)")
  T.check(Boxes.withdraw(pc, 1, 1), "(withdrawn)")
  T.eq(Natures.name(pc.party[2].dvs), "Modest", "through a PC box")

  local dc = { party = { mon, crystalMon() }, player = { money = 99999 } }
  T.check(Breeding.deposit(data, dc, "man", 1), "(left at the Day-Care)")
  local ok, out = Breeding.withdraw(data, dc, "man")
  T.check(ok, "(taken back)")
  T.eq(Natures.name(out and out.dvs), "Modest", "through the Day-Care")
  T.eq(out.stats.specialAttack, math.floor(plain(base, out.dvs, out.level, out.statExp).specialAttack * 11 / 10),
    "with its stats on its nature")

  local evolved = Evolution.apply(data, mon, { into = "TESTEVO" })
  T.eq(Natures.name(evolved and evolved.dvs), "Modest", "through evolution")
  local evoBase = data.pokemon.TESTEVO.baseStats
  T.eq(evolved.stats.attack, math.floor(plain(evoBase, evolved.dvs, evolved.level, evolved.statExp).attack * 9 / 10),
    "and the evolved stats read it")

  -- Hatching rebuilds the Pokemon with Mon.new from the Egg's table.
  local e = Gift.egg(data, { player = { name = "GOLD", id = 1 } }, "TESTMON", 5)
  exports.set(e, "Hasty", data)
  T.eq(e.hp, 0, "(an Egg set a nature stays at zero HP)")
  local hs = { party = { e }, player = { name = "GOLD", id = 1 } }
  local hatched = Breeding.hatch(data, hs, 1, nil, {})
  T.eq(Natures.name(hatched and hatched.dvs), "Hasty", "through hatching")

  -- An Egg whose species another mod changes is built again from Crystal's
  -- four DVs: the nature is carried over.
  local g = Gift.egg(data, { player = { name = "GOLD", id = 1 } }, "TESTMON", 5)
  exports.set(g, "Gentle", data)
  local before = Gift.beforeGive
  Gift.beforeGive = function(_, _, _, level) return "NURSE", level end
  local swapped = Gift.giveEgg(data, {}, { player = { name = "GOLD", id = 1 } }, g)
  Gift.beforeGive = before
  T.check(swapped ~= g and swapped.species == "NURSE", "(another mod changed the Egg's species)")
  T.eq(Natures.name(swapped.dvs), "Gentle", "the new Egg keeps the nature")
  T.check(swapped.isEgg and swapped.hp == 0, "still an Egg at zero HP")
end

-- ---------------------------------------------------------- the exports

do
  local mon = crystalMon("TESTMON", 30, 55)
  local got = exports.get(mon, data)
  local up, down = Natures.fromSum(DVS, 55)
  T.eq(got, Natures.nameOf(up, down), "get gives one of the player's without a nature the sum's, written")
  T.check(Natures.has(mon.dvs), "(written)")
  T.eq(exports.get(crystalMon("TESTMON", 30, nil), data), nil, "get of a Pokemon nobody owns and without one: nil")
  T.eq(exports.set(mon, "jolly", data), "Jolly", "set by name, any case")
  T.eq(mon.stats.speed, math.floor(plain(base, mon.dvs, 30, mon.statExp).speed * 11 / 10),
    "set works the stats out again")
  mon.dvs.later = 3
  exports.set(mon, "Bold", data)
  T.eq(mon.dvs.later, 3, "set keeps the table's other keys")
  T.eq(exports.set(mon, "Grumpy", data), nil, "set of a name that is not a nature: nil")
  T.eq(exports.get(mon), "Bold", "and changes nothing")
  local up2, down2 = exports.effect("Bold")
  T.eq(up2 .. "," .. down2, "defense,attack", "effect")
  T.eq(exports.pick("specialDefense", "speed"), "Sassy", "pick")
  T.check(exports.hasNature(mon.dvs) and not exports.hasNature(DVS), "hasNature")
end

-- ---------------------------------------------------------- Crystal's summary (PR 2)

do
  local Summary = require("mods.gleaming_natures.src.Summary")
  local pink = Summary.pinkEntries("Adamant")
  T.eq(#pink == 1 and pink[1].text .. "@" .. pink[1].x .. "," .. pink[1].y, "ADAMANT@11,15",
    "pink page: the name in capitals, row 15 at the right")
  T.eq(#Summary.pinkEntries(nil), 0, "pink page: nothing without a nature")
  local function values()
    local list = {}
    for _, y in pairs(Summary.VALUE_ROW) do list[#list + 1] = { text = " 99", x = 17, y = y } end
    list[#list + 1] = { text = "SPEED", x = 11, y = 16 }
    return list
  end
  local function inks(list)
    local up, down = {}, {}
    for _, e in ipairs(list) do
      if e.natureInk == "up" then up[#up + 1] = e.y elseif e.natureInk == "down" then down[#down + 1] = e.y end
    end
    return table.concat(up, ",") .. "/" .. table.concat(down, ",")
  end
  T.eq(inks(Summary.markBlue(values(), "speed", "attack")), "17/9",
    "blue page: Speed's value (row 17) marked up, Attack's (row 9) down")
  T.eq(inks(Summary.markBlue(values(), nil, nil)), "/", "a neutral nature: no marks")
  local inked = Summary.inked({ "a", "b", "c", { 0, 0, 0 } }, "up")
  T.check(inked[1] == "a" and inked[4] == Summary.INK.up, "the page's palette with the ink swapped")

  -- On a stand-in of the engine's SummaryMenu (the wraps only add to its lists).
  local Patch = require("mods.gleaming_natures.src.Patch")
  local drawn = {}
  local Menu = {
    otColumn = function() return 2 end,
    pinkPlacements = function() return { { text = "STATUS/", x = 0, y = 12 } } end,
    bluePlacements = function()
      return { { text = "ATTACK", x = 11, y = 8 }, { text = " 90", x = 17, y = 9 }, { text = " 50", x = 17, y = 13 } }
    end,
    drawPlacements = function(_, list, palette)
      for _, e in ipairs(list) do drawn[#drawn + 1] = { text = e.text, ink = palette and palette[4] } end
    end,
  }
  local names = { mine = "Modest" }
  Summary.install(Patch, Menu, function(mon) return names[mon.who] end, Natures.effect)
  local m = { mon = { who = "mine" } }
  local list = Menu.pinkPlacements(m)
  T.eq(#list == 2 and list[2].text, "MODEST", "the pink page gains the name")
  list = Menu.bluePlacements(m)
  T.eq(inks(list), "13/9", "Modest: Sp. Atk's value up, Attack's down")
  m.gleamingIvsView = true
  T.eq(inks(Menu.bluePlacements(m)), "/", "not in Gleaming IVs' view")
  m.gleamingIvsView = nil
  T.eq(#Menu.pinkPlacements({ mon = { who = "enemy" } }), 1, "a Pokemon without a nature: nothing")
  T.eq(#Menu.pinkPlacements({ mon = { who = "mine", isEgg = true } }), 1, "an Egg: nothing")
  T.eq(Summary.install(Patch, Menu, function() end, Natures.effect), false, "put on twice: refused")
  local black = { 0, 0, 0 }
  Menu.drawPlacements(m, list, { {}, {}, {}, black })
  local got = {}
  for _, d in ipairs(drawn) do got[#got + 1] = d.text .. ":" .. (d.ink == black and "black"
    or d.ink == Summary.INK.up and "red" or d.ink == Summary.INK.down and "blue" or "?") end
  T.eq(table.concat(got, ","), "ATTACK:black, 90:blue, 50:red", "drawn: the rest in the page's ink, then red and blue")
  drawn = {}
  Menu.drawPlacements(m, list, nil)
  T.eq(#drawn, 3, "without a palette: drawn as they were")
end

run.release()
Mon.stats = plain
Mon.randomDVs = plainRandom
-- The tea poured once is remembered (Gleaming Rivals' Cap reads it).
T.eq(exports.teaUsed(), false, "no cup yet")
run.loader.modSave.gleaming_natures = run.loader.modSave.gleaming_natures or {}
run.loader.modSave.gleaming_natures.teaUsed = true
T.eq(exports.teaUsed(), true, "a cup remembered in the mod's save")
run.loader.modSave.gleaming_natures.teaUsed = nil

T.finish("gleaming_natures")
