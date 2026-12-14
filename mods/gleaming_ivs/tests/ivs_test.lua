-- Gleaming IVs, PR 1 (docs/dev/ivs-plan.md): where the IVs are kept, the
-- stats formula on the engine's real Mon.stats (alone and with an EV wrap
-- inside or outside it), the conversion of a save in progress, the keys
-- through a save, the boxes, the Day-Care and evolution, and the exports, with
-- the mod loaded by gen1recomp's own loader as if Crystal were running
-- (tests/modkit).
--
-- No ROM: the species the tests need are typed below, in the shape
-- gen1recomp's import writes them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Gender = require("src.core.gen2.Gender")
local Unown = require("src.core.gen2.Unown")
local SaveData = require("src.core.SaveData")
local SaveSerializer = require("src.core.SaveSerializer")
local Save2 = require("src.core.gen2.Save")
local Evolution = require("src.core.gen2.Evolution")
local Breeding = require("src.core.gen2.Breeding")
local Boxes = require("src.core.gen2.Boxes")
local Ivs = require("mods.gleaming_ivs.src.Ivs")

local MOD = "mods/gleaming_ivs"

-- Crystal's formula, typed from the engine's own comment, to compare with.
local function crystalStat(base, dv, level, term)
  return math.floor(((base * 2 + dv * 2 + (term or 0)) * level) / 100) + 5
end
local function modernStat(base, iv, level, term)
  return math.floor(((base * 2 + iv + (term or 0)) * level) / 100) + 5
end
local function modernHp(base, iv, level, term)
  return math.floor(((base * 2 + iv + (term or 0)) * level) / 100) + level + 10
end

local function ivs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end
local function sameIvs(a, b)
  for _, key in ipairs(Ivs.ORDER) do
    if a[key] ~= b[key] then return false end
  end
  return true
end
local function show(t)
  local out = {}
  for _, key in ipairs(Ivs.ORDER) do out[#out + 1] = tostring(t[key]) end
  return table.concat(out, ",")
end
-- Every value whole and 0-15: what the save's clamp and the boxes' check want.
local function legalNibbles(dvs)
  for _, v in pairs(dvs) do
    if type(v) ~= "number" or v % 1 ~= 0 or v < 0 or v > 15 then return false end
  end
  return true
end
local function crystalKeys(dvs)
  return dvs.attack .. "," .. dvs.defense .. "," .. dvs.speed .. "," .. dvs.special
end

-- ---------------------------------------------------------- the storage

T.eq(Ivs.MAX, 31, "IVs go to 31")
T.check(not Ivs.isIvs({ attack = 15, defense = 15, speed = 15, special = 15 }), "Crystal's four DVs are not IVs")
T.check(not Ivs.isIvs(nil), "no table is not IVs")
T.check(Ivs.isIvs(Ivs.pack(Ivs.perfect())), "a packed table is IVs")

do
  -- Every IV of every stat, each with a different set of the others, round trips.
  local bad, n = {}, 0
  for v = 0, 31 do
    for k, key in ipairs(Ivs.ORDER) do
      local want = ivs((v + 7 * k) % 32, (v + 3) % 32, (v * 5 + 1) % 32, (v + 11 * k) % 32, (31 - v), v)
      want[key] = v
      local packed = Ivs.pack(want)
      n = n + 1
      if not sameIvs(Ivs.unpack(packed), want) then bad[#bad + 1] = show(want) end
      if not legalNibbles(packed) then bad[#bad + 1] = "nibbles " .. show(want) end
      if packed.hp ~= Mon.hpDV(packed) then bad[#bad + 1] = "hp DV " .. show(want) end
    end
  end
  T.eq(table.concat(bad, " "), "", "pack and unpack round trip, every value 0-15 (" .. n .. " sets)")
end

do
  local p = Ivs.pack(ivs(31, 30, 1, 0, 17, 16))
  T.eq(crystalKeys(p), "15,0,0,8", "Crystal's four keys are the top bits of Attack, Defense, Speed, Sp. Atk")
  T.eq(show(Ivs.unpack(p)), "31,30,1,0,17,16", "and the rest comes back from the mod's keys")
  local over = Ivs.pack(ivs(99, -4, 12.7, "x", 31, nil))
  T.eq(show(Ivs.unpack(over)), "31,0,12,0,31,0", "values are cut to 0-31, a missing or odd one is 0")
  local kept = Ivs.pack(Ivs.perfect(), { attack = 3, other = 9 })
  T.eq(kept.other, 9, "pack keeps the other keys of the table it writes into")
end

do
  -- Conversion from Crystal's DVs: IV = DV x 2 + 1, and Crystal's keys do not move.
  local dvs = { attack = 15, defense = 10, speed = 7, special = 12 }
  local c = Ivs.fromDvs(dvs)
  T.eq(show(c), tostring(Mon.hpDV(dvs) * 2 + 1) .. ",31,21,15,25,25",
    "conversion: DV x 2 + 1, the HP DV for HP, Special to both")
  local t = Ivs.converted(dvs)
  T.eq(crystalKeys(t), "15,10,7,12", "a converted table keeps Crystal's DVs in its four keys")
  T.check(t ~= dvs and dvs.ivMark == nil, "converted is a new table; the old one is untouched")
  local bad = {}
  for a = 0, 15 do for d = 0, 15 do for s = 0, 15 do for sp = 0, 15 do
    local old = { attack = a, defense = d, speed = s, special = sp }
    local new = Ivs.converted(old)
    if crystalKeys(new) ~= crystalKeys(old)
      or Mon.vanillaShiny(new) ~= Mon.vanillaShiny(old)
      or Gender.of(127, new) ~= Gender.of(127, old)
      or Gender.of(31, new) ~= Gender.of(31, old)
      or Unown.letterFromDVs(new) ~= Unown.letterFromDVs(old) then
      bad[#bad + 1] = crystalKeys(old)
    end
  end end end end
  T.eq(#bad, 0, "all 65536 DV sets: shiny, gender and Unown's letter stay what they were")
end

-- ---------------------------------------------------------- the mod and the formula

local data = T.fixtures.fresh()
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1, genderRatio = 127,
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
data.pokemon.TESTEVO = { id = "TESTEVO", name = "TESTEVO", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 2, genderRatio = 127,
  baseStats = { hp = 95, attack = 100, defense = 90, speed = 85, specialAttack = 110, specialDefense = 105 } }
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }
local base = data.pokemon.TESTMON.baseStats
local DVS = { attack = 15, defense = 10, speed = 7, special = 12 }

-- A stand-in for gleaming_evs's own wrap (a test only uses its own mod): a
-- table of six EVs goes to Crystal's formula as each EV squared.  Marked so
-- that two of them in one chain do not square twice.
local function evWrap(original)
  return function(baseStats, dvs, level, statExp)
    if type(statExp) == "table" and statExp.special == nil and statExp.specialAttack ~= nil
        and not statExp.squared then
      local sq = { squared = true }
      for _, key in ipairs(Ivs.ORDER) do sq[key] = (statExp[key] or 0) ^ 2 end
      statExp = sq
    end
    return original(baseStats, dvs, level, statExp)
  end
end
local EVS = ivs(252, 0, 4, 100, 7, 0)
local function evTerm(ev) return math.floor(ev / 4) end

-- Crystal's stats before the mod, from the engine's own function.
local crystalZero = Mon.stats(base, DVS, 100, nil)
T.eq(crystalZero.attack, crystalStat(82, 15, 100), "(the engine's formula is Crystal's)")

-- The EV stand-in INSIDE the mod's wrap: put on before the mod loads.
local plain = Mon.stats
Mon.stats = evWrap(plain)

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_ivs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_ivs
T.eq(exports.MAX, 31, "export MAX")

local function checkFormula(label)
  local s = Mon.stats(base, Ivs.pack(Ivs.perfect()), 100, nil)
  T.eq(s.attack, modernStat(82, 31, 100), label .. ": 31 in Attack at level 100")
  T.eq(s.attack - crystalZero.attack, 1, label .. ": one point over Crystal's DV 15")
  T.eq(s.hp, modernHp(80, 31, 100), label .. ": HP has its own IV")
  local mixed = Mon.stats(base, Ivs.pack(ivs(0, 1, 2, 3, 31, 0)), 50, nil)
  T.eq(show(mixed), table.concat({ modernHp(80, 0, 50), modernStat(82, 1, 50), modernStat(83, 2, 50),
    modernStat(80, 3, 50), modernStat(100, 31, 50), modernStat(100, 0, 50) }, ","),
    label .. ": each stat its own IV, Special Attack and Special Defense apart")
  local trained = Mon.stats(base, Ivs.pack(ivs(5, 6, 7, 8, 9, 10)), 77, EVS)
  T.eq(show(trained), table.concat({ modernHp(80, 5, 77, evTerm(252)), modernStat(82, 6, 77, 0),
    modernStat(83, 7, 77, evTerm(4)), modernStat(80, 8, 77, evTerm(100)), modernStat(100, 9, 77, evTerm(7)),
    modernStat(100, 10, 77, 0) }, ","), label .. ": EVs add their term on top of the IVs")
  local exp = { hp = 65535, attack = 10000, defense = 0, speed = 1, special = 2500 }
  local crystalExp = Mon.stats(base, Ivs.pack(Ivs.perfect()), 100, exp)
  T.eq(crystalExp.specialDefense, modernStat(100, 31, 100, 12), label .. ": Crystal's stat experience works too")
  T.eq(crystalExp.hp, modernHp(80, 31, 100, 63), label .. ": (maxed HP stat experience)")
  local untouched = Mon.stats(base, DVS, 63, EVS)
  T.eq(show(untouched), show(plain(base, DVS, 63, { hp = 252 ^ 2, attack = 0, defense = 16, speed = 10000,
    specialAttack = 49, specialDefense = 0 })), label .. ": Crystal's DVs (an enemy) keep Crystal's formula")
end
checkFormula("EVs inside")

-- The EV stand-in OUTSIDE the mod's wrap.
local withMod = Mon.stats
Mon.stats = evWrap(withMod)
checkFormula("EVs outside")
Mon.stats = withMod

do
  -- A converted Pokemon never loses a stat: every DV set, two levels.
  local worse = 0
  for a = 0, 15 do for d = 0, 15 do for s = 0, 15 do for sp = 0, 15 do
    local old = { attack = a, defense = d, speed = s, special = sp }
    for _, level in ipairs({ 100, 37 }) do
      local before = plain(base, old, level, nil)
      local after = Mon.stats(base, Ivs.converted(old), level, nil)
      for _, key in ipairs(Ivs.ORDER) do
        if after[key] < before[key] then worse = worse + 1 end
      end
    end
  end end end end
  T.eq(worse, 0, "all 65536 DV sets at levels 100 and 37: no stat goes down")
end

-- ---------------------------------------------------------- a save in progress

local function crystalMon(species, level)
  local dvs = {}
  for k, v in pairs(DVS) do dvs[k] = v end
  return Mon.new(data, species or "TESTMON", level or 50, { dvs = dvs })
end

local party1, party2 = crystalMon(), crystalMon("TESTMON", 100)
party2.hp = 1
local boxed = { species = "TESTMON", level = 30, dvs = { attack = 4, defense = 5, speed = 6, special = 7 } }
local enemy = crystalMon("TESTMON", 40)
local save = { party = { party1, party2 }, boxes = { { boxed } },
  dayCare = { man = { mon = crystalMon("TESTMON", 20) } }, player = { money = 99999 } }
local oldStats = party2.stats
local shared = party1.dvs

run.loader.events:emit("game.ready", { game = { data = data, save = save } })
run.loader.events:emit("save.loaded", { save = save })
T.check(Ivs.isIvs(party1.dvs) and Ivs.isIvs(party2.dvs) and Ivs.isIvs(boxed.dvs)
  and Ivs.isIvs(save.dayCare.man.mon.dvs), "loading converts the party, the boxes and the Day-Care")
T.check(party1.dvs ~= shared and shared.ivMark == nil, "each gets a new table (the old one may be shared)")
T.eq(show(Ivs.unpack(party2.dvs)), tostring(Mon.hpDV(DVS) * 2 + 1) .. ",31,21,15,25,25", "IV = DV x 2 + 1")
do
  local up, down = 0, 0
  for _, key in ipairs(Ivs.ORDER) do
    if party2.stats[key] > oldStats[key] then up = up + 1 end
    if party2.stats[key] < oldStats[key] then down = down + 1 end
  end
  T.eq(down, 0, "no stat went down")
  T.check(up > 0, "and the stats were worked out again (" .. up .. " rose)")
end
T.eq(party2.hp, 1, "the current HP stays where it was")
T.eq(boxed.stats, nil, "a boxed Pokemon with no stats gets none (worked out when read)")
T.check(not Ivs.isIvs(enemy.dvs), "an enemy's Pokemon is never the player's: not converted")
do
  local before = party1.dvs
  run.loader.events:emit("save.loaded", { save = save })
  T.check(party1.dvs == before, "loading twice changes nothing")
end

-- Whatever joins later is converted when the game is saved.
local caught = crystalMon("TESTMON", 12)
save.party[3] = caught
T.check(not Ivs.isIvs(caught.dvs), "(a Pokemon given Crystal's DVs, as a trade brings it)")
run.loader.events:emit("save.writing", { save = save })
T.check(Ivs.isIvs(caught.dvs), "saving converts it")

-- ---------------------------------------------------------- the keys survive

do
  local mon = crystalMon("TESTMON", 50)
  exports.set(mon, ivs(31, 30, 29, 28, 1, 0), data)
  local want = show(Ivs.unpack(mon.dvs))
  local s = { party = { mon }, boxes = { { crystalMon("TESTMON", 9) } }, player = { name = "GOLD", id = 1 } }
  exports.set(s.boxes[1][1], ivs(0, 1, 2, 3, 4, 31), data)

  -- Written to disk and read back the way Crystal's save is (src/core/gen2/Save.lua).
  local back = SaveSerializer.decode(SaveSerializer.encode(s))
  Save2.normalize(back, data)
  Save2.validate(back)
  T.eq(show(Ivs.unpack(back.party[1].dvs) or {}), want, "through a save: party")
  T.eq(show(Ivs.unpack(back.boxes[1][1].dvs) or {}), "0,1,2,3,4,31", "through a save: box")

  -- And through the shared save scrub that clamps every DV to 0-15
  -- (SaveData.validate, run on an online trade).  It rebuilds stats with
  -- Gen 1's five-stat rule, so its species need a `special` base stat.
  local scrubData = { pokemon = {}, moves = data.moves, items = data.items or {} }
  for id, def in pairs(data.pokemon) do
    local b = {}
    for k, v in pairs(def.baseStats or {}) do b[k] = v end
    b.special = b.special or b.specialAttack or 1
    scrubData.pokemon[id] = { id = id, baseStats = b }
  end
  local scrubbed = SaveSerializer.decode(SaveSerializer.encode(s))
  SaveData.validate(scrubbed, scrubData)
  T.eq(show(Ivs.unpack(scrubbed.party[1].dvs) or {}), want, "through the 0-15 clamp: party")
  T.eq(show(Ivs.unpack(scrubbed.boxes[1][1].dvs) or {}), "0,1,2,3,4,31", "through the 0-15 clamp: box")

  -- Into a PC box and out.
  local pc = { party = { mon, crystalMon() }, boxes = {} }
  T.check(Boxes.deposit(pc, 1, 1, data), "(deposited)")
  T.check(Boxes.withdraw(pc, 1, 1), "(withdrawn)")
  T.eq(show(Ivs.unpack(pc.party[2].dvs) or {}), want, "through a PC box")

  -- Day-Care and back (Breeding.withdraw rebuilds the Pokemon with Mon.new).
  local dc = { party = { mon, crystalMon() }, player = { money = 99999 } }
  T.check(Breeding.deposit(data, dc, "man", 1), "(left at the Day-Care)")
  local ok, out = Breeding.withdraw(data, dc, "man")
  T.check(ok, "(taken back)")
  T.eq(show(Ivs.unpack(out and out.dvs) or {}), want, "through the Day-Care")
  T.eq(out.stats.attack, modernStat(82, 30, out.level), "with its stats on IVs")

  -- Evolution rebuilds it with Mon.new too.
  local evolved = Evolution.apply(data, mon, { into = "TESTEVO" })
  T.eq(show(Ivs.unpack(evolved and evolved.dvs) or {}), want, "through evolution")
  T.eq(evolved.stats.hp, modernHp(95, 31, 50), "and the evolved stats read the IVs")
end

-- ---------------------------------------------------------- the exports

do
  local traded = crystalMon("TESTMON", 30)
  local got = exports.get(traded, data)
  T.check(Ivs.isIvs(traded.dvs), "get converts a Pokemon still on Crystal's DVs")
  T.eq(got.attack, 31, "and gives its IVs")
  got.attack = 0
  T.eq(Ivs.unpack(traded.dvs).attack, 31, "get hands back a copy")
  traded.dvs.later = 2  -- a key another pull request adds (the shiny mark)
  local wrote = exports.set(traded, exports.perfect(), data)
  T.eq(show(wrote), "31,31,31,31,31,31", "set(mon, perfect())")
  T.eq(traded.dvs.later, 2, "set keeps the table's other keys")
  T.eq(traded.stats.speed, modernStat(80, 31, 30), "set works the stats out again")
  T.eq(show(exports.set(traded, { attack = 40, speed = 12 }, data)), "0,31,0,12,0,0",
    "set cuts to 0-31, a missing IV is 0")
  T.eq(show(exports.get(nil)), "0,0,0,0,0,0", "get of nothing: six zeros")
  T.check(exports.isIvs(traded.dvs) and not exports.isIvs(DVS), "isIvs")
  local p1, p2 = exports.perfect(), exports.perfect()
  p1.hp = 0
  T.eq(p2.hp, 31, "perfect gives a new table each time")
end

-- Its scrolling menu is Gleaming UI's kit.ListBox when that mod is there
-- (docs/dev/screens-rest-plan.md, decision 5), its own copy when not.
do
  local Own = require("mods.gleaming_ivs.src.ListBox")
  local saved = Own.kit
  local made = nil
  local Kit = { new = function(_, o) made = o return { kit = true } end }
  Own.kit = function() return Kit end
  local made_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(made_box.kit == true and made and made.labels[1] == "CANCEL", "kit.ListBox draws it with Gleaming UI")
  Own.kit = function() return nil end
  local own_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(rawget(own_box, "kit") == nil and own_box.list ~= nil, "its own copy without it")
  Own.kit = saved
end

run.release()
T.finish("gleaming_ivs")
