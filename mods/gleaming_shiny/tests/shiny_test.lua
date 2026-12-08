-- Gleaming Shiny PR 1 (docs/dev/options-plan.md): SHINY ODDS on wild
-- Pokemon.  The rule on its own (the odds hold over many rolls, a forced
-- shiny has Crystal's shiny DVs), then the mod loaded by gen1recomp's own
-- loader (tests/modkit) with wild battles built by the engine's real
-- Battle.new, which announces `battle.started` as the game does.
--
-- No ROM: the few Crystal records the mod reads are typed below.  The real
-- game is the driver's (tests/drivers/shiny.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Runtime = require("src.mods.Runtime")
local Unown = require("src.core.gen2.Unown")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Odds = require("mods.gleaming_shiny.src.Odds")

local MOD = "mods/gleaming_shiny"
-- The four Unown sets' engine flags, in Crystal's order of them.
EngineFlags.bind({ "ENGINE_UNLOCKED_UNOWNS_A_TO_K", "ENGINE_UNLOCKED_UNOWNS_L_TO_R",
  "ENGINE_UNLOCKED_UNOWNS_S_TO_W", "ENGINE_UNLOCKED_UNOWNS_X_TO_Z" })
math.randomseed(12345)

-- ---------------------------------------------------------- the rule

T.eq(#Odds.CHOICES, 14, "fourteen values: CRYSTAL, 1/4096 to 1/2, ALWAYS")
T.eq(Odds.CHOICES[1][1] .. "," .. Odds.CHOICES[14][1], "CRYSTAL,ALWAYS", "CRYSTAL first, ALWAYS last")
T.eq(Odds.DEFAULT, 512, "the default is 1/512")
T.check(not Odds.roll(Odds.CRYSTAL, math.random), "CRYSTAL never rolls yes")
T.check(Odds.roll(Odds.ALWAYS, function() error("ALWAYS needs no roll") end), "ALWAYS always says yes")

-- The odds hold: 200,000 rolls at 1/16, 1/512 and 1/2 land within 5% of the
-- expected count (well over four standard deviations at 1/16 and 1/2).
for _, case in ipairs({ { 16, 200000, 0.05 }, { 512, 400000, 0.12 }, { 2, 200000, 0.02 } }) do
  local n, rolls, tolerance = case[1], case[2], case[3]
  local yes = 0
  for _ = 1, rolls do if Odds.roll(n, math.random) then yes = yes + 1 end end
  local expected = rolls / n
  T.check(math.abs(yes - expected) <= expected * tolerance,
    ("1/%d over %d rolls: %d shinies, %d expected"):format(n, rolls, yes, expected))
end
T.check(math.abs(Odds.chance(512) - (1 / 8192 + (8191 / 8192) / 512)) < 1e-12,
  "the chance is Crystal's 1/8192 and the extra roll together")
T.eq(Odds.chance(Odds.CRYSTAL), 1 / 8192, "CRYSTAL: Crystal's 1/8192")

-- ---------------------------------------------------------- the records

local data = T.fixtures.fresh()
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", index = 33, name = "TACKLE", type = "NORMAL",
  power = 35, accuracy = 95, accuracyRaw = 242, pp = 35, effect = "EFFECT_NORMAL_HIT",
  effectChance = 0, effectChanceRaw = 0 }
local function species(id, genderRatio, stats)
  local s = stats or 60
  data.pokemon[id] = { id = id, name = id, index = 200 + (#id % 50), types = { "NORMAL", "NORMAL" },
    growthRate = "MEDIUM_FAST", genderRatio = genderRatio or 127,
    baseStats = { hp = s, attack = s, defense = s, speed = s, specialAttack = s, specialDefense = s },
    levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = {} }
end
species("SENTRET"); species("RAIKOU", 0xff, 100); species("GYARADOS"); species("RATTATA")
species("UNOWN", 0xff); species("MARILL", 31)

-- A non-shiny Pokemon with a given set of DVs.
local function plain(id, level)
  return Mon.new(data, id or "SENTRET", level or 10,
    { wild = true, dvs = { attack = 1, defense = 4, speed = 5, special = 9 } })
end

-- Crystal's shiny DVs and nothing else.
local function isCrystalShiny(mon)
  local d = mon.dvs
  local attackOk = false
  for _, a in ipairs(Odds.SHINY_ATTACK) do if d.attack == a then attackOk = true end end
  return attackOk and d.defense == 10 and d.speed == 10 and d.special == 10
    and d.hp == Mon.hpDV(d) and Mon.vanillaShiny(d)
end

do
  local mon = plain("SENTRET", 30)
  local before = mon.stats.speed
  T.check(Odds.makeShiny(mon, data, math.random), "makeShiny on a plain Sentret")
  T.check(isCrystalShiny(mon), "a forced shiny has Crystal's shiny DVs (Defense, Speed, Special 10)")
  T.check(mon.shiny == true, "and reads as shiny")
  T.check(mon.stats.speed > before, "its stats are worked out again from the new DVs (Speed DV 5 -> 10)")
  T.eq(mon.hp, mon.maxHp, "a Pokemon at full health stays at full health")
  -- Every one of the eight Attack DVs comes up.
  local seen, count = {}, 0
  for _ = 1, 400 do
    local m = plain()
    Odds.makeShiny(m, data, math.random)
    if not seen[m.dvs.attack] then seen[m.dvs.attack] = true count = count + 1 end
  end
  T.eq(count, 8, "the eight Attack DVs all come up")
end

-- Crystal's price: a species one female in eight is male when shiny (its
-- gender reads Attack * 16 + Speed against 31, and a shiny's is 42 or more).
do
  local males = 0
  for _ = 1, 100 do
    local m = plain("MARILL")
    Odds.makeShiny(m, data, math.random)
    if m.gender == "male" then males = males + 1 end
  end
  T.eq(males, 100, "a shiny Marill (one female in eight) is always male, as in Crystal")
end

-- Unown: shiny DVs give only I or V; only an unlocked letter is made.
do
  local flags = {}
  local function unlocked(letter) return Unown.letterUnlocked(letter, flags) end
  T.eq(#Odds.attackChoices("UNOWN", unlocked), 0, "no letter unlocked: no shiny Unown")
  local m = Mon.new(data, "UNOWN", 10, { wild = true, dvs = { attack = 0, defense = 0, speed = 0, special = 0 } })
  T.check(not Odds.makeShiny(m, data, math.random, unlocked), "and makeShiny says no")
  T.check(not m.shiny, "the Unown stays as it was")
  -- The first set (A to K) holds I.
  flags[EngineFlags.id(Unown.UNLOCK_SETS[1].name)] = true
  local choices = Odds.attackChoices("UNOWN", unlocked)
  T.eq(#choices, 4, "A to K unlocked: the four Attack DVs that give I")
  T.check(Odds.makeShiny(m, data, math.random, unlocked), "a shiny Unown then")
  T.eq(m.unownLetter, Unown.index and Unown.index("I") or 9, "and it is an I")
  T.eq(#Odds.attackChoices("SENTRET", unlocked), 8, "other species: all eight")
end

T.check(not Odds.apply((function() local m = plain() m.shiny = true return m end)(),
  { denominator = 1, data = data, random = math.random }), "an already shiny Pokemon is left alone")

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_shiny
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_shiny
T.eq(exports.odds(), 512, "SHINY ODDS is 1/512 by default")

local function setOdds(value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_shiny = run.loader.modOptions.gleaming_shiny or {}
  run.loader.modOptions.gleaming_shiny.shinyOdds = value
end

local save = { party = {}, boxes = {}, engineFlags = {} }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })

local player = Mon.new(data, "SENTRET", 50)
local function wildBattle(mon, opts)
  opts = opts or {}
  return Battle.new({ data = data, party = { player }, wild = mon, battleType = opts.battleType,
    roaming = opts.roaming, save = save })
end

setOdds(Odds.ALWAYS)
T.eq(exports.odds(), 1, "ALWAYS")
do
  local mon = plain()
  wildBattle(mon)
  T.check(mon.shiny and isCrystalShiny(mon), "ALWAYS: a wild Pokemon is shiny, with Crystal's DVs")
  -- The battle screen announces battle.started again with the same Pokemon:
  -- it is not rolled twice.
  local attack = mon.dvs.attack
  for _ = 1, 20 do
    Runtime.emit("battle.started", { battle = { battle = {}, enemyParty = { mon }, enemy = mon }, kind = "wild" })
  end
  T.eq(mon.dvs.attack, attack, "rolled once: the screen's second notice changes nothing")
end
do
  local mon = plain()
  wildBattle(mon, { battleType = "fish" })
  T.check(mon.shiny, "a rod's bite too")
  local tree = plain()
  wildBattle(tree, { battleType = "tree" })
  T.check(tree.shiny, "a Headbutt tree's too")
  local contest = plain()
  wildBattle(contest, { battleType = Battle.BATTLETYPE_CONTEST })
  T.check(contest.shiny, "the Bug-Catching Contest's too")
end
do
  local mon = plain("RATTATA", 5)
  wildBattle(mon, { battleType = Battle.BATTLETYPE_TUTORIAL })
  T.check(not mon.shiny, "the catching tutorial's Rattata is left alone")
  local gyarados = Mon.new(data, "GYARADOS", 30,
    { wild = true, dvs = { attack = 14, defense = 10, speed = 10, special = 10 } })
  wildBattle(gyarados, { battleType = Battle.BATTLETYPE_FORCESHINY })
  T.eq(gyarados.dvs.attack, 14, "the red Gyarados keeps Crystal's DVs")
end
do
  local trainerMon = plain()
  Battle.new({ data = data, party = { player }, trainer = { class = 1, classId = 1, party = { trainerMon } } })
  T.check(not trainerMon.shiny, "a trainer's Pokemon is left alone")
end

-- A roaming beast: rolled at the first meeting (the slot has no HP yet),
-- the slot keeps the shiny DVs and the new full HP; later meetings keep
-- them.
do
  local slot = { species = "RAIKOU", level = 40, map = "ROUTE_36", hp = 0 }
  Runtime.emit("roamer.encountered", { index = 1, slot = slot, species = "RAIKOU", level = 40, mapId = "ROUTE_36" })
  local Roamers = require("src.core.gen2.Roamers")
  local beast = Mon.new(data, "RAIKOU", 40, { wild = true, dvs = { attack = 1, defense = 4, speed = 5, special = 9 } })
  slot.dvs = beast.dvs
  slot.hp = beast.maxHp
  -- The slot's HP is written by beginBattle after the notice: the mod read
  -- it as a first meeting when the notice came.
  wildBattle(beast, { roaming = 1 })
  T.check(beast.shiny and isCrystalShiny(beast), "a roaming beast at its first meeting is rolled")
  T.check(slot.dvs == beast.dvs and isCrystalShiny({ dvs = slot.dvs }), "its slot keeps the shiny DVs")
  T.eq(slot.hp, math.min(Roamers.MAX_STORED_HP, beast.maxHp), "and the full HP of its new stats")
  -- A later meeting: the slot holds HP, the DVs are Crystal's stored ones.
  local later = Mon.new(data, "RAIKOU", 40, { wild = true, dvs = { attack = 1, defense = 4, speed = 5, special = 9 } })
  Runtime.emit("roamer.encountered", { index = 1, slot = { species = "RAIKOU", hp = 80, dvs = later.dvs },
    species = "RAIKOU", level = 40 })
  wildBattle(later, { roaming = 1 })
  T.check(not later.shiny, "a later meeting keeps the beast's stored DVs")
end

setOdds(Odds.CRYSTAL)
do
  local shinies = 0
  for _ = 1, 300 do
    local mon = plain()
    wildBattle(mon)
    if mon.shiny then shinies = shinies + 1 end
  end
  T.eq(shinies, 0, "CRYSTAL: nothing added (300 plain Pokemon stay plain)")
end

-- 1/16 through the real battles: about one in sixteen.
setOdds(16)
do
  local shinies, n = 0, 4000
  for _ = 1, n do
    local mon = plain()
    wildBattle(mon)
    if mon.shiny then shinies = shinies + 1 end
  end
  T.check(shinies > n / 16 * 0.75 and shinies < n / 16 * 1.25,
    ("1/16: %d shinies in %d wild battles (%d expected)"):format(shinies, n, n / 16))
end

run.release()
T.finish("gleaming_shiny")
