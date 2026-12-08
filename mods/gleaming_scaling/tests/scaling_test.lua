-- Gleaming Scaling, PR 1 (docs/dev/ai-scaling-difficulty-plan.md): the
-- reference, the raise, the bosses, and the mod loaded by gen1recomp's own
-- loader as if Crystal were running (tests/modkit), its `trainer.party`
-- hook called through the engine's real hook chain.
--
-- No ROM: the few Crystal records the mod reads are typed below, in the
-- shape gen1recomp's import writes them.  The real game is the driver's
-- (tests/drivers/scaling.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Runtime = require("src.mods.Runtime")
local Mon = require("src.battle.gen2.Mon")
local Trainers = require("src.world.gen2.Trainers")
local Scaling = require("mods.gleaming_scaling.src.Scaling")

local MOD = "mods/gleaming_scaling"

-- ---------------------------------------------------------- the reference

local function mons(...)
  local out = {}
  for i, level in ipairs({ ... }) do out[i] = { species = "X", level = level } end
  return out
end

T.eq(Scaling.referenceOf(mons(10, 20, 30, 40)), 30, "the mean of the three highest (40, 30, 20)")
T.eq(Scaling.referenceOf(mons(10, 11)), 10, "fewer than three: the mean of those there are, floored")
T.eq(Scaling.referenceOf({}), 0, "an empty party: 0")
do
  local list = mons(50, 12, 12)
  list[1].isEgg = true
  T.eq(Scaling.referenceOf(list), 12, "an egg is left out")
  local fainted = mons(30, 30, 30)
  fainted[1].hp = 0
  T.eq(Scaling.referenceOf(fainted), 30, "a fainted Pokemon counts")
end
do
  local save = { party = mons(20, 20, 20), boxes = { mons(50, 50), {}, mons(41) } }
  T.eq(Scaling.reference(save, Scaling.PARTY), 20, "SCALE FROM PARTY: the party only")
  T.eq(Scaling.reference(save, Scaling.BOXES), 47, "SCALE FROM PARTY+BOX: the boxes too (50, 50, 41)")
  T.eq(Scaling.reference(nil, Scaling.PARTY), 0, "no save: 0")
end

-- ---------------------------------------------------------- the raise

T.check(Scaling.isBoss("FALKNER") and Scaling.isBoss("RED") and Scaling.isBoss("RIVAL2")
  and Scaling.isBoss("EXECUTIVEF") and Scaling.isBoss("CHAMPION") and Scaling.isBoss("BLUE"),
  "leaders, Red, the rival, the executives and the Champion are bosses")
T.check(not Scaling.isBoss("YOUNGSTER") and not Scaling.isBoss("GRUNTM"), "a Youngster and a grunt are not")
T.check(Scaling.noRaise("RIVAL1_1_CHIKORITA") and Scaling.noRaise("RIVAL1_1_TOTODILE"),
  "the rival's first battle never scales")
T.check(not Scaling.noRaise("RIVAL1_2_CHIKORITA"), "his second does")

local team = mons(7, 9)
T.eq(Scaling.raiseOf(Scaling.OFF, true, 30, team), 0, "OFF: no raise")
T.eq(Scaling.raiseOf(Scaling.BOSSES, true, 30, team), 23, "BOSSES: a boss to reference + 2 (9 -> 32)")
T.eq(Scaling.raiseOf(Scaling.BOSSES, false, 30, team), 0, "BOSSES: an ordinary trainer stays")
T.eq(Scaling.raiseOf(Scaling.ALL, false, 30, team), 16, "ALL: an ordinary trainer to reference - 5 (9 -> 25)")
T.eq(Scaling.raiseOf(Scaling.ALL, true, 30, team), 23, "ALL: a boss still to reference + 2")
T.eq(Scaling.raiseOf(Scaling.BOSSES, true, 5, team), 0, "never down")

-- ---------------------------------------------------------- the mod

-- Crystal's records the hook reads, in the import's shape.
local function crystalData()
  local data = T.fixtures.fresh()
  local function move(id)
    data.moves[id] = { id = id, index = 0, name = id, type = "NORMAL", power = 40,
      accuracy = 100, accuracyRaw = 255, pp = 35, effect = "EFFECT_NORMAL_HIT",
      effectChance = 0, effectChanceRaw = 0 }
  end
  for _, id in ipairs({ "TACKLE", "SAND_ATTACK", "GUST", "QUICK_ATTACK", "WHIRLWIND", "WING_ATTACK",
    "MUD_SLAP", "ROOST_STAND_IN" }) do move(id) end
  local function species(id, levelMoves)
    local rows = {}
    for i, r in ipairs(levelMoves) do rows[i] = { level = r[1], move = r[2] } end
    data.pokemon[id] = { id = id, name = id, types = { "NORMAL", "FLYING" }, growthRate = "MEDIUM_SLOW",
      baseStats = { hp = 40, attack = 45, defense = 40, speed = 56, specialAttack = 35, specialDefense = 35 },
      levelMoves = rows }
  end
  species("PIDGEY", { { 1, "TACKLE" }, { 5, "SAND_ATTACK" }, { 9, "GUST" }, { 15, "QUICK_ATTACK" },
    { 21, "WHIRLWIND" }, { 29, "WING_ATTACK" } })
  species("PIDGEOTTO", { { 1, "TACKLE" }, { 5, "SAND_ATTACK" }, { 9, "GUST" }, { 15, "QUICK_ATTACK" },
    { 23, "WHIRLWIND" }, { 33, "WING_ATTACK" } })
  data.trainers = { classes = {
    FALKNER = { index = 1, name = "FALKNER", trainers = {
      { id = "FALKNER1", name = "FALKNER", party = {
        { species = "PIDGEY", level = 7, moves = { "TACKLE", "MUD_SLAP" } },
        { species = "PIDGEOTTO", level = 9, moves = { "TACKLE", "MUD_SLAP", "GUST" } } } } } },
    YOUNGSTER = { index = 2, name = "YOUNGSTER", trainers = {
      { id = "JOEY1", name = "JOEY", party = { { species = "PIDGEY", level = 4 } } } } },
    RIVAL1 = { index = 3, name = "RIVAL", trainers = {
      { id = "RIVAL1_1_CHIKORITA", name = "?", party = { { species = "PIDGEY", level = 5 } } },
      { id = "RIVAL1_2_CHIKORITA", name = "?", party = { { species = "PIDGEY", level = 12 } } } } },
  } }
  return data
end

local data = crystalData()
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_scaling
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_scaling
T.eq(exports.mode(), Scaling.BOSSES, "LEVEL SCALING is BOSSES by default")

local function setOption(key, value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_scaling = run.loader.modOptions.gleaming_scaling or {}
  run.loader.modOptions.gleaming_scaling[key] = value
end

-- A battle's team, as World:startScriptedBattle builds it, through the hook
-- as Battle.new calls it.
local save = { party = {}, boxes = {} }
local function battle(classId, memberId)
  local record
  for _, row in ipairs(data.trainers.classes[classId].trainers) do
    if row.id == memberId then record = { roster = row.party } end
  end
  local party = Trainers.party(data, record)
  return Runtime.call("trainer.party", function(_, _, p) return p end, classId, memberId, party) or party
end
local function levels(party)
  local out = {}
  for i, mon in ipairs(party) do out[i] = mon.level end
  return table.concat(out, ",")
end
local function moveIds(mon)
  local out = {}
  for i, m in ipairs(mon.moves) do out[i] = m.id end
  return table.concat(out, ",")
end

T.eq(levels(battle("FALKNER", "FALKNER1")), "7,9", "before the game is ready nothing changes")
run.loader.events:emit("game.ready", { game = { data = data, save = save } })

save.party = { Mon.new(data, "PIDGEY", 30), Mon.new(data, "PIDGEY", 30), Mon.new(data, "PIDGEY", 30) }
local falkner = battle("FALKNER", "FALKNER1")
T.eq(levels(falkner), "30,32", "BOSSES: Falkner's team up by 23, to reference + 2")
T.eq(moveIds(falkner[2]), "TACKLE,MUD_SLAP,GUST", "a row with its own moves keeps them")
T.eq(falkner[2].hp, falkner[2].maxHp, "at full health")
local want = Mon.stats(data.pokemon.PIDGEOTTO.baseStats, falkner[2].dvs, 32, falkner[2].statExp)
T.eq(falkner[2].stats.hp, want.hp,
  "with the new level's stats")
T.eq(falkner[2].experience, Mon.experienceForLevel(Mon.growthFor(data, "MEDIUM_SLOW"), 32),
  "and the new level's experience")
T.eq(falkner[2].gleamingRaisedFrom, 9, "the level it had is kept on the Pokemon")
T.eq(levels(battle("YOUNGSTER", "JOEY1")), "4", "BOSSES: Joey stays")
T.eq(levels(battle("RIVAL1", "RIVAL1_1_CHIKORITA")), "5", "the rival's first battle stays")
T.eq(levels(battle("RIVAL1", "RIVAL1_2_CHIKORITA")), "32", "his second goes up")

setOption("levelScaling", Scaling.ALL)
local joey = battle("YOUNGSTER", "JOEY1")
T.eq(levels(joey), "25", "ALL: Joey's Pidgey to reference - 5")
T.eq(moveIds(joey[1]), "SAND_ATTACK,GUST,QUICK_ATTACK,WHIRLWIND",
  "a row without moves takes its new level's (Whirlwind at 21)")
T.eq(levels(battle("RIVAL1", "RIVAL1_1_CHIKORITA")), "5", "ALL: the rival's first battle still stays")

setOption("levelScaling", Scaling.OFF)
T.eq(levels(battle("FALKNER", "FALKNER1")), "7,9", "OFF: Crystal's levels")

setOption("levelScaling", Scaling.BOSSES)
save.boxes = { { Mon.new(data, "PIDGEOTTO", 60) } }
T.eq(levels(battle("FALKNER", "FALKNER1")), "30,32", "SCALE FROM PARTY: the boxes are not read")
setOption("scaleFrom", Scaling.BOXES)
T.eq(exports.reference(), 40, "SCALE FROM PARTY+BOX: the reference reads the boxes (60, 30, 30)")
T.eq(levels(battle("FALKNER", "FALKNER1")), "40,42", "and Falkner follows it")

save.party = { Mon.new(data, "PIDGEOTTO", 99), Mon.new(data, "PIDGEOTTO", 100), Mon.new(data, "PIDGEOTTO", 100) }
save.boxes = {}
T.eq(levels(battle("FALKNER", "FALKNER1")), "99,100", "never above 100 (a raise of 92)")

-- A team built outside the trainer table (the Battle Tower's) names no
-- member there: left alone.
do
  local party = { Mon.new(data, "PIDGEY", 10) }
  local out = Runtime.call("trainer.party", function(_, _, p) return p end, "FALKNER", 3, party)
  T.eq(levels(out), "10", "a Battle Tower team is left alone")
end

run.release()
T.finish("gleaming_scaling")
