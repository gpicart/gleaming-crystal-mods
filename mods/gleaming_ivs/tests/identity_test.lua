-- Gleaming IVs, PR 2 (docs/dev/ivs-plan.md): new Pokemon roll six IVs, and
-- the shiny, the gender and Unown's letter are kept apart from them.  The
-- rates over many rolls, a shiny with 31s, a female with Attack 31, Unown's
-- letter, the conversion's marks, the cross-game box, an Egg whose species
-- changes, and the exports, with the mod loaded by gen1recomp's own loader.
--
-- No ROM: the species the tests need are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Unown = require("src.core.gen2.Unown")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Evolution = require("src.core.gen2.Evolution")
local Catalog = require("src.box.Catalog")
local Gift = require("src.core.gen2.Gift")
local Ivs = require("mods.gleaming_ivs.src.Ivs")
local Identity = require("mods.gleaming_ivs.src.Identity")

local MOD = "mods/gleaming_ivs"

EngineFlags.bind({ "ENGINE_UNLOCKED_UNOWNS_A_TO_K", "ENGINE_UNLOCKED_UNOWNS_L_TO_R",
  "ENGINE_UNLOCKED_UNOWNS_S_TO_W", "ENGINE_UNLOCKED_UNOWNS_X_TO_Z" })

local function modernStat(base, iv, level)
  return math.floor(((base * 2 + iv) * level) / 100) + 5
end

local data = T.fixtures.fresh()
local function species(id, dex, ratio, b)
  data.pokemon[id] = { id = id, name = id, types = { "NORMAL", "NORMAL" }, growthRate = "MEDIUM_FAST",
    dex = dex, genderRatio = ratio,
    baseStats = b or { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
end
species("TESTMON", 1, 127)                  -- half female
species("TESTEVO", 2, 127, { hp = 95, attack = 100, defense = 90, speed = 85, specialAttack = 110,
  specialDefense = 105 })
species("STARTER", 3, 31)                   -- one in eight female
species("ROBOT", 4, 0xff)                   -- genderless
species("NURSE", 5, 0xfe)                   -- all female
species("UNOWN", 201, 0xff)
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }

math.randomseed(20261213)
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_ivs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_ivs
local save = { party = {}, boxes = {}, player = { name = "GOLD", id = 1 } }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })

-- ---------------------------------------------------------- new Pokemon

do
  local mon = Mon.new(data, "TESTMON", 50)
  T.check(Ivs.hasMarks(mon.dvs), "a Pokemon built with no DVs given is on IVs, with its marks")
  local ivs = Ivs.unpack(mon.dvs)
  T.eq(mon.stats.attack, modernStat(82, ivs.attack, 50), "and its stats read its IVs")
  T.eq(mon.gender, Ivs.genderMark(mon.dvs), "its gender is kept")
  local trainer = Mon.new(data, "TESTMON", 50, { dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
  T.check(not Ivs.isIvs(trainer.dvs), "one built with DVs given (a trainer's) stays on Crystal's DVs")
end

do
  local n, shiny, values, female, starters = 120000, 0, {}, 0, 16000
  for _ = 1, n do
    local dvs = Mon.randomDVs()
    if Ivs.shinyMark(dvs) then shiny = shiny + 1 end
    values[Ivs.unpack(dvs).specialDefense] = true
  end
  local seen = 0
  for v = 0, 31 do if values[v] then seen = seen + 1 end end
  T.eq(seen, 32, "every IV from 0 to 31 is rolled")
  -- 120000 / 8192 = 14.6 expected
  T.check(shiny >= 3 and shiny <= 35, "shiny about 1 in 8192 (" .. shiny .. " in " .. n .. ")")
  for _ = 1, starters do
    if Mon.new(data, "STARTER", 5).gender == "female" then female = female + 1 end
  end
  -- 16000 / 8 = 2000 expected
  T.check(female >= 1750 and female <= 2250, "a 1-in-8 species is female about 1 in 8 (" .. female .. ")")
  local half = 0
  for _ = 1, 4000 do if Mon.new(data, "TESTMON", 5).gender == "female" then half = half + 1 end end
  T.check(half >= 1850 and half <= 2150, "a half-female species about half (" .. half .. ")")
end

do
  -- The shiny and the gender do not follow the IVs any more.
  local saved = Identity.random
  Identity.random = function(_, b) return b end      -- every IV 31, never shiny, male
  local strong = Mon.new(data, "STARTER", 50)
  T.eq(Ivs.unpack(strong.dvs).attack, 31, "(all 31)")
  T.check(not strong.shiny, "31s and not shiny")
  Identity.random = function(a) return a end          -- every IV 0, shiny, female
  local weak = Mon.new(data, "STARTER", 50)
  T.check(weak.shiny == true and Ivs.unpack(weak.dvs).attack == 0, "a shiny with 0s")
  T.eq(weak.gender, "female", "(female)")
  Identity.random = saved
end

-- A shiny with 31s, a female with Attack 31.
do
  local mon = Mon.new(data, "TESTMON", 50)
  exports.setGender(mon, "female", data)
  exports.set(mon, exports.perfect(), data)
  exports.setShiny(mon, true, data)
  Mon.refreshStats(mon, data)
  T.check(mon.shiny == true and exports.isShiny(mon), "a shiny with six 31s")
  T.check(not Mon.vanillaShiny(mon.dvs), "(its Crystal DVs are not the shiny pattern)")
  T.eq(mon.gender, "female", "female with Attack 31")
  T.eq(mon.stats.attack, modernStat(82, 31, 50), "with the stats of 31s")
  exports.setShiny(mon, false, data)
  Mon.refreshStats(mon, data)
  T.check(mon.shiny == false and not exports.isShiny(mon), "setShiny(false) takes it away, and it stays away")
  T.eq(exports.setGender(mon, "male", data), "male", "setGender male")
  Mon.refreshStats(mon, data)
  T.eq(exports.gender(mon), "male", "and it is kept")
  local robot = Mon.new(data, "ROBOT", 10)
  T.eq(exports.setGender(robot, "female", data), "unknown", "a genderless species stays unknown")
  local nurse = Mon.new(data, "NURSE", 10)
  T.eq(exports.setGender(nurse, "male", data), "female", "an all-female species stays female")
  T.eq(nurse.gender, "female", "(its field too)")
end

-- Another mod's shiny reaches the mark: a hook outside this one, the
-- engine's opts.shiny, or a mod that writes Crystal's shiny DVs.
do
  local forced = Mon.new(data, "TESTMON", 30, { shiny = true })
  T.check(Ivs.shinyMark(forced.dvs) == true, "opts.shiny marks it")
  local off = run.loader.hooks:wrap("shiny.roll", function() return true end, 100)
  local charmed = Mon.new(data, "TESTMON", 30)
  off()
  T.check(Ivs.shinyMark(charmed.dvs) == true and charmed.shiny, "a shiny.roll hook outside this one marks it")
  local plain = Mon.new(data, "TESTMON", 30)
  exports.setShiny(plain, false, data)
  plain.dvs.attack, plain.dvs.defense, plain.dvs.speed, plain.dvs.special = 2, 10, 10, 10
  plain.shiny = true      -- what gleaming_shiny's makeShiny does today
  Mon.refreshStats(plain, data)
  T.check(Ivs.shinyMark(plain.dvs) == true, "a Pokemon given Crystal's shiny DVs and flag gets the mark")
end

-- Unown's letter: rolled among the unlocked letters, then kept.
do
  local flags = { [EngineFlags.id("ENGINE_UNLOCKED_UNOWNS_A_TO_K")] = true }
  local letters, bad = {}, 0
  for _ = 1, 400 do
    local mon = Mon.new(data, "UNOWN", 20, { dvs = Unown.wildDVs(flags, Mon.randomDVs) })
    local letter = mon.unownLetter
    if not Ivs.hasMarks(mon.dvs) or Ivs.letterMark(mon.dvs) ~= letter or letter < 1 or letter > 11 then
      bad = bad + 1
    end
    letters[letter] = true
  end
  local n = 0
  for _ in pairs(letters) do n = n + 1 end
  T.eq(bad, 0, "a wild Unown is on IVs with its letter kept, always an unlocked one (A to K)")
  T.eq(n, 11, "all eleven unlocked letters turn up")
  local mon = Mon.new(data, "UNOWN", 20, { dvs = Unown.wildDVs(flags, Mon.randomDVs) })
  local letter = mon.unownLetter
  exports.set(mon, exports.perfect(), data)
  T.eq(mon.unownLetter, letter, "its letter does not move when its IVs do")
  T.eq(Unown.letterFromDVs(mon.dvs), letter, "Unown.letterFromDVs answers the kept letter")
  for l = 1, 26 do
    local t = Ivs.pack(Ivs.zero())
    Ivs.setLetterMark(t, l)
    if Ivs.letterMark(t) ~= l then bad = bad + 1 end
    for _, v in pairs(t) do if v < 0 or v > 15 then bad = bad + 1 end end
  end
  T.eq(bad, 0, "every letter A-Z kept in keys of 0-15")
end

-- Evolution keeps the IVs, the shiny and the gender.
do
  local mon = Mon.new(data, "TESTMON", 40)
  exports.set(mon, { hp = 1, attack = 2, defense = 3, speed = 4, specialAttack = 5, specialDefense = 6 }, data)
  exports.setShiny(mon, true, data)
  exports.setGender(mon, "female", data)
  local evolved = Evolution.apply(data, mon, { into = "TESTEVO" })
  T.check(evolved.shiny == true and evolved.gender == "female", "evolution keeps the shiny and the gender")
  T.eq(Ivs.unpack(evolved.dvs).specialDefense, 6, "and the IVs")
end

-- ---------------------------------------------------------- a save in progress

do
  -- Crystal's shiny DVs, a low Attack (female) and an Unown, from before the mod.
  local shiny = Mon.new(data, "TESTMON", 30, { dvs = { attack = 2, defense = 10, speed = 10, special = 10 } })
  local female = Mon.new(data, "TESTMON", 30, { dvs = { attack = 1, defense = 10, speed = 3, special = 9 } })
  local unown = Mon.new(data, "UNOWN", 30, { dvs = { attack = 6, defense = 1, speed = 12, special = 3 } })
  T.check(shiny.shiny and female.gender == "female", "(Crystal's shiny and female)")
  local letter = unown.unownLetter
  -- One converted by pull request 1, before the marks existed.
  local early = Mon.new(data, "TESTMON", 30, { dvs = { attack = 3, defense = 10, speed = 10, special = 10 } })
  early.dvs = Ivs.converted(early.dvs)
  T.check(Ivs.isIvs(early.dvs) and not Ivs.hasMarks(early.dvs), "(a table from pull request 1, no marks)")
  save.party = { shiny, female, unown, early }
  run.loader.events:emit("save.loaded", { save = save })
  for _, mon in ipairs(save.party) do exports.set(mon, exports.perfect(), data) end
  T.check(shiny.shiny == true and exports.isShiny(shiny), "a Crystal shiny stays shiny, with 31s")
  T.eq(female.gender, "female", "a Crystal female stays female, with Attack 31")
  T.eq(unown.unownLetter, letter, "an Unown keeps its letter")
  T.check(Ivs.hasMarks(early.dvs) and early.shiny == true, "a table from pull request 1 gets its marks too")
end

-- ---------------------------------------------------------- the box, an Egg

do
  local mon = Mon.new(data, "TESTMON", 30)
  exports.set(mon, exports.perfect(), data)
  exports.setShiny(mon, true, data)
  exports.setGender(mon, "female", data)
  local get = Catalog.get
  Catalog.get = function() return { generation = 2, pokemon = data.pokemon, moves = {}, items = {} } end
  local ok, display = pcall(Catalog.describe, "crystal", mon)
  Catalog.get = get
  T.check(ok, "(the box describes it: " .. tostring(not ok and display or "") .. ")")
  if ok then
    T.eq(display.shiny, true, "the box shows the shiny mark, not Crystal's DV pattern")
    T.eq(display.gender, "Female", "and the kept gender")
  end
end

do
  local egg = Gift.egg(data, save, "TESTMON", 5)
  T.check(Ivs.hasMarks(egg.dvs), "a gift Egg is on IVs")
  exports.set(egg, { hp = 7, attack = 31, defense = 0, speed = 30, specialAttack = 1, specialDefense = 29 }, data)
  exports.setShiny(egg, true, data)
  local before = Gift.beforeGive
  Gift.beforeGive = function(_, _, _, level) return "NURSE", level end
  local out = Gift.giveEgg(data, {}, save, egg)
  Gift.beforeGive = before
  T.check(out ~= egg and out.species == "NURSE", "(another mod changed the Egg's species)")
  T.eq(table.concat({ Ivs.unpack(out.dvs).hp, Ivs.unpack(out.dvs).attack, Ivs.unpack(out.dvs).speed,
    Ivs.unpack(out.dvs).specialDefense }, ","), "7,31,30,29", "the new Egg keeps the IVs")
  T.check(out.shiny == true and out.isEgg and out.hp == 0, "and the shiny, still an Egg")
  T.eq(out.gender, "female", "its gender is the new species' (all female)")
end

run.release()
T.finish("gleaming_ivs identity")
