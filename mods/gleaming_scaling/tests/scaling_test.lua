-- Gleaming Scaling, PRs 1 and 2 (docs/dev/ai-scaling-difficulty-plan.md):
-- the reference, the raise, the bosses, evolving on the way, and the mod loaded by gen1recomp's own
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

-- ---------------------------------------------------------- evolving on the way

-- Crystal's evolution rows, in the import's shape (RomExtractorGen2).
local function L(level, into) return { method = "EVOLVE_LEVEL", level = level, into = into } end
local function I(item, into) return { method = "EVOLVE_ITEM", item = item, into = into } end
local function TR(into, item) return { method = "EVOLVE_TRADE", item = item, into = into } end
local function H(into, time) return { method = "EVOLVE_HAPPINESS", time = time, into = into } end
local function S(level, comparison, into)
  return { method = "EVOLVE_STAT", level = level, comparison = comparison, into = into }
end
local dex = {
  PIDGEY = { evolutions = { L(18, "PIDGEOTTO") } }, PIDGEOTTO = { evolutions = { L(36, "PIDGEOT") } }, PIDGEOT = {},
  ZUBAT = { evolutions = { L(22, "GOLBAT") } }, GOLBAT = { evolutions = { H("CROBAT") } }, CROBAT = {},
  GASTLY = { evolutions = { L(25, "HAUNTER") } }, HAUNTER = { evolutions = { TR("GENGAR") } }, GENGAR = {},
  ONIX = { evolutions = { TR("STEELIX", "METAL_COAT") } }, STEELIX = {},
  PICHU = { evolutions = { H("PIKACHU") } }, PIKACHU = { evolutions = { I("THUNDERSTONE", "RAICHU") } }, RAICHU = {},
  ODDISH = { evolutions = { L(21, "GLOOM") } },
  GLOOM = { evolutions = { I("LEAF_STONE", "VILEPLUME"), I("SUN_STONE", "BELLOSSOM") } },
  VILEPLUME = {}, BELLOSSOM = {},
  SLOWPOKE = { evolutions = { L(37, "SLOWBRO"), TR("SLOWKING", "KINGS_ROCK") } }, SLOWBRO = {}, SLOWKING = {},
  EEVEE = { evolutions = { I("THUNDERSTONE", "JOLTEON"), I("WATER_STONE", "VAPOREON"), I("FIRE_STONE", "FLAREON"),
    H("ESPEON", "MORNDAY"), H("UMBREON", "NITE") } },
  JOLTEON = {}, VAPOREON = {}, FLAREON = {}, ESPEON = {}, UMBREON = {},
  TYROGUE = { evolutions = { S(20, "ATK_GT_DEF", "HITMONLEE"), S(20, "ATK_LT_DEF", "HITMONCHAN"),
    S(20, "ATK_EQ_DEF", "HITMONTOP") } },
  HITMONLEE = {}, HITMONCHAN = {}, HITMONTOP = {},
}
local function ev(species, to, opts) return Scaling.evolve(dex, species, to, opts) end
T.eq(ev("PIDGEY", 17), "PIDGEY", "a level row: not before its level")
T.eq(ev("PIDGEY", 18), "PIDGEOTTO", "a level row: at its level")
T.eq(ev("PIDGEY", 40), "PIDGEOT", "the whole chain at once")
T.eq(ev("GOLBAT", 31), "GOLBAT", "happiness: ten levels after Golbat's own 22")
T.eq(ev("ZUBAT", 32), "CROBAT", "and at 32 a Zubat is a Crobat")
T.eq(ev("HAUNTER", 36), "HAUNTER", "a trade row: not before 37")
T.eq(ev("GASTLY", 37), "GENGAR", "a trade row at 37")
T.eq(ev("ONIX", 37), "STEELIX", "a trade with an item too")
T.eq(ev("PICHU", 14), "PICHU", "a baby: not before 15")
T.eq(ev("PICHU", 15), "PIKACHU", "a baby at 15")
T.eq(ev("PICHU", 29), "PIKACHU", "Pikachu not before 30 (a stone, and 15 + 10)")
T.eq(ev("PIKACHU", 30), "RAICHU", "a stone row at 30")
T.eq(ev("ODDISH", 40), "VILEPLUME", "Gloom's fixed target: Vileplume (at 31)")
T.eq(ev("ODDISH", 30), "GLOOM", "not before Gloom's 21 + 10")
T.eq(ev("SLOWPOKE", 37), "SLOWBRO", "Slowpoke's level row comes before its trade")
T.eq(ev("PIDGEY", 40, { item = "EVERSTONE" }), "PIDGEY", "never with an Everstone")
T.eq(ev("PIKACHU", 80, { classId = "RED" }), "PIKACHU", "Red's Pikachu stays a Pikachu")
T.eq(ev("PIKACHU", 40, { classId = "POKEFANM" }), "PIKACHU", "a Pokefan's too")
T.eq(ev("PIKACHU", 40, { classId = "BLUE" }), "RAICHU", "any other Pikachu evolves")
do
  local seen = {}
  for i = 0, 4 do seen[ev("EEVEE", 30, { seed = i })] = true end
  local n = 0
  for _ in pairs(seen) do n = n + 1 end
  T.eq(n, 5, "Eevee: the five targets, one per seed")
  local first = ev("EEVEE", 30, { seed = Scaling.trainerSeed("BEAUTY", "VICTORIA") })
  T.eq(ev("EEVEE", 50, { seed = Scaling.trainerSeed("BEAUTY", "VICTORIA") }), first,
    "the same trainer, the same Eeveelution")
  T.eq(ev("EEVEE", 29, { seed = 0 }), "EEVEE", "not before 30")
end
local function stats(a, d) return { stats = function() return { attack = a, defense = d } end } end
T.eq(ev("TYROGUE", 20, stats(30, 20)), "HITMONLEE", "Tyrogue by its stats: Attack above")
T.eq(ev("TYROGUE", 20, stats(20, 30)), "HITMONCHAN", "Attack below")
T.eq(ev("TYROGUE", 20, stats(25, 25)), "HITMONTOP", "equal")
T.eq(ev("TYROGUE", 19, stats(30, 20)), "TYROGUE", "not before 20")

-- New moves for a row with its own (Gleaming Crystal's rule).
do
  local defs = {
    TELEPORT = { power = 0, effect = "EFFECT_TELEPORT" }, FLASH = { power = 0, effect = "EFFECT_ACCURACY_DOWN" },
    CONFUSION = { power = 50 }, PSYBEAM = { power = 65 }, DISABLE = { power = 0 }, TACKLE = { power = 35 },
    PSYCHIC_M = { power = 90 }, NIGHT_SHADE = { power = 1, effect = "EFFECT_LEVEL_DAMAGE" },
  }
  local function moveDef(id) return defs[id] end
  local function make(id) return { id = id } end
  local function ids(moves)
    local out = {}
    for i, m in ipairs(moves) do out[i] = m.id end
    return table.concat(out, ",")
  end
  local kadabra = { levelMoves = { { level = 1, move = "TELEPORT" }, { level = 16, move = "CONFUSION" },
    { level = 18, move = "DISABLE" }, { level = 21, move = "PSYBEAM" }, { level = 38, move = "PSYCHIC_M" } } }
  local pokemon = { KADABRA = kadabra }
  T.eq(table.concat(Scaling.levelCandidates(pokemon, "KADABRA", 13, 23), ","), "PSYBEAM,DISABLE,CONFUSION",
    "the level moves past the old level, newest first")
  local moves = { make("TELEPORT"), make("FLASH") }
  T.eq(Scaling.addMoves(moves, Scaling.levelCandidates(pokemon, "KADABRA", 13, 23), moveDef, make), 2,
    "two at most")
  T.eq(ids(moves), "TELEPORT,FLASH,PSYBEAM,DISABLE", "an Abra raised into a Kadabra gets an attack")
  local full = { make("TELEPORT"), make("FLASH"), make("TACKLE"), make("NIGHT_SHADE") }
  Scaling.addMoves(full, { "DISABLE", "PSYCHIC_M", "CONFUSION" }, moveDef, make)
  T.eq(ids(full), "TELEPORT,FLASH,PSYCHIC_M,NIGHT_SHADE",
    "full: a status move never replaces, an attack replaces the weakest attack, fixed damage stays")
end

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
  local function species(id, levelMoves, evolutions)
    local rows = {}
    for i, r in ipairs(levelMoves) do rows[i] = { level = r[1], move = r[2] } end
    data.pokemon[id] = { id = id, name = id, types = { "NORMAL", "FLYING" }, growthRate = "MEDIUM_SLOW",
      baseStats = { hp = 40, attack = 45, defense = 40, speed = 56, specialAttack = 35, specialDefense = 35 },
      levelMoves = rows, evolutions = evolutions or {} }
  end
  species("PIDGEY", { { 1, "TACKLE" }, { 5, "SAND_ATTACK" }, { 9, "GUST" }, { 15, "QUICK_ATTACK" },
    { 21, "WHIRLWIND" }, { 29, "WING_ATTACK" } }, { L(18, "PIDGEOTTO") })
  species("PIDGEOTTO", { { 1, "TACKLE" }, { 5, "SAND_ATTACK" }, { 9, "GUST" }, { 15, "QUICK_ATTACK" },
    { 23, "WHIRLWIND" }, { 33, "WING_ATTACK" } }, { L(36, "PIDGEOT") })
  species("PIDGEOT", { { 1, "TACKLE" }, { 5, "SAND_ATTACK" }, { 9, "GUST" }, { 15, "QUICK_ATTACK" },
    { 23, "WHIRLWIND" }, { 33, "WING_ATTACK" }, { 44, "MUD_SLAP" } })
  species("PIKACHU", { { 1, "QUICK_ATTACK" } }, { I("THUNDERSTONE", "RAICHU") })
  species("RAICHU", { { 1, "QUICK_ATTACK" } })
  data.trainers = { classes = {
    FALKNER = { index = 1, name = "FALKNER", trainers = {
      { id = "FALKNER1", name = "FALKNER", party = {
        { species = "PIDGEY", level = 7, moves = { "TACKLE", "MUD_SLAP" } },
        { species = "PIDGEOTTO", level = 9, moves = { "TACKLE", "MUD_SLAP", "GUST" } } } } } },
    YOUNGSTER = { index = 2, name = "YOUNGSTER", trainers = {
      { id = "JOEY1", name = "JOEY", party = { { species = "PIDGEY", level = 4 } } } } },
    RED = { index = 4, name = "RED", trainers = {
      { id = "RED1", name = "RED", party = { { species = "PIKACHU", level = 30 } } } } },
    BIRD_KEEPER = { index = 5, name = "BIRD KEEPER", trainers = {
      { id = "ROD", name = "ROD", party = { { species = "PIDGEY", level = 7, item = "EVERSTONE" } } } } },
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
T.eq(falkner[1].species, "PIDGEOTTO", "his Pidgey 7 raised to 30 evolved on the way")
T.eq(falkner[1].name, "PIDGEOTTO", "and goes by its new name")
T.eq(falkner[1].gleamingEvolvedFrom, "PIDGEY", "the species it had is kept on the Pokemon")
T.eq(falkner[2].species, "PIDGEOTTO", "his Pidgeotto 9 at 32 stays one (Pidgeot at 36)")
T.eq(falkner[2].gleamingEvolvedFrom, nil, "and carries no gleamingEvolvedFrom")
T.eq(moveIds(falkner[1]), "TACKLE,MUD_SLAP,WHIRLWIND,QUICK_ATTACK",
  "an evolved row with its own moves keeps them and learns two on the way, newest first")
T.eq(moveIds(falkner[2]), "TACKLE,MUD_SLAP,GUST,WHIRLWIND",
  "a row with its own moves keeps them; a learned attack only replaces a weaker one")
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
T.eq(joey[1].species, "PIDGEOTTO", "and evolved")
T.eq(moveIds(joey[1]), "SAND_ATTACK,GUST,QUICK_ATTACK,WHIRLWIND",
  "a row without moves takes its new species' moves at its new level (Whirlwind at 23)")
do
  local rod = battle("BIRD_KEEPER", "ROD")
  T.eq(levels(rod), "25", "ALL: Rod's Pidgey goes up")
  T.eq(rod[1].species, "PIDGEY", "but holds an Everstone: no evolution")
end
T.eq(levels(battle("RIVAL1", "RIVAL1_1_CHIKORITA")), "5", "ALL: the rival's first battle still stays")

setOption("levelScaling", Scaling.OFF)
T.eq(levels(battle("FALKNER", "FALKNER1")), "7,9", "OFF: Crystal's levels")

-- Another mod asks for at least a mode (gleaming_difficulty's ULTRA: the
-- bosses always raised), read when each team is built.
T.eq(Scaling.strongerMode(Scaling.OFF, Scaling.BOSSES), Scaling.BOSSES, "BOSSES is stronger than OFF")
T.eq(Scaling.strongerMode(Scaling.ALL, Scaling.BOSSES), Scaling.ALL, "ALL is stronger than BOSSES")
T.eq(Scaling.strongerMode(Scaling.BOSSES, nil), Scaling.BOSSES, "nothing asked keeps the option")
do
  local wanted = Scaling.BOSSES
  exports.request(function() return wanted end)
  T.eq(exports.mode(), Scaling.BOSSES, "OFF, and BOSSES asked: BOSSES counts")
  T.eq(levels(battle("FALKNER", "FALKNER1")), "30,32", "so Falkner goes up")
  T.eq(levels(battle("YOUNGSTER", "JOEY1")), "4", "and Joey stays")
  exports.request(function() error("a broken request") end)
  T.eq(exports.mode(), Scaling.BOSSES, "a request that fails is skipped")
  wanted = nil
  T.eq(exports.mode(), Scaling.OFF, "nothing asked: the option again")
  T.eq(levels(battle("FALKNER", "FALKNER1")), "7,9", "and Crystal's levels")
end

setOption("levelScaling", Scaling.BOSSES)
save.boxes = { { Mon.new(data, "PIDGEOTTO", 60) } }
T.eq(levels(battle("FALKNER", "FALKNER1")), "30,32", "SCALE FROM PARTY: the boxes are not read")
setOption("scaleFrom", Scaling.BOXES)
T.eq(exports.reference(), 40, "SCALE FROM PARTY+BOX: the reference reads the boxes (60, 30, 30)")
T.eq(levels(battle("FALKNER", "FALKNER1")), "40,42", "and Falkner follows it")

do
  local red = battle("RED", "RED1")
  T.eq(levels(red), "42", "Red goes up")
  T.eq(red[1].species, "PIKACHU", "and his Pikachu stays a Pikachu")
end

save.party = { Mon.new(data, "PIDGEOTTO", 99), Mon.new(data, "PIDGEOTTO", 100), Mon.new(data, "PIDGEOTTO", 100) }
save.boxes = {}
do
  local top = battle("FALKNER", "FALKNER1")
  T.eq(levels(top), "99,100", "never above 100 (a raise of 92)")
  T.eq(top[1].species .. "," .. top[2].species, "PIDGEOT,PIDGEOT", "and both reach Pidgeot")
  local pidgeot = Mon.stats(data.pokemon.PIDGEOT.baseStats, top[1].dvs, 99, top[1].statExp)
  T.eq(top[1].stats.attack, pidgeot.attack, "with Pidgeot's stats")
end

-- A team built outside the trainer table (the Battle Tower's) names no
-- member there: left alone.
do
  local party = { Mon.new(data, "PIDGEY", 10) }
  local out = Runtime.call("trainer.party", function(_, _, p) return p end, "FALKNER", 3, party)
  T.eq(levels(out), "10", "a Battle Tower team is left alone")
end

-- ---------------------------------------------------------- bags (PR 4)

T.eq(Scaling.potionFor(19), "POTION", "under 20: a Potion")
T.eq(Scaling.potionFor(20), "SUPER_POTION", "from 20 a Super Potion")
T.eq(Scaling.potionFor(40), "HYPER_POTION", "from 40 a Hyper Potion")
T.eq(Scaling.potionFor(55), "MAX_POTION", "from 55 a Max Potion")
T.eq(Scaling.potionFor(60), "FULL_RESTORE", "from 60 a Full Restore")
T.eq(Scaling.bagItem("HYPER_POTION", 60), "FULL_RESTORE", "Pryce's Hyper Potion at 60")
T.eq(Scaling.bagItem("MAX_POTION", 45), "MAX_POTION", "never down")
T.eq(Scaling.bagItem("FULL_HEAL", 90), "FULL_HEAL", "Full Heal stays")
T.eq(Scaling.bagItem("DIRE_HIT", 90), "DIRE_HIT", "Dire Hit stays")
T.eq(Scaling.heldItem("BERRY", 30), "GOLD_BERRY", "a Berry is a Gold Berry from 30")
T.eq(Scaling.heldItem("BERRY", 29), "BERRY", "not before")
do
  local items = { "HYPER_POTION", "FULL_HEAL" }
  T.eq(Scaling.liftBag(items, { { level = 31 } }), 0, "a team Crystal's levels: the bag stays")
  T.eq(items[1], "HYPER_POTION", "Hyper Potion kept")
  T.eq(Scaling.liftBag(items, { { level = 58, gleamingRaisedFrom = 27 }, { level = 60, gleamingRaisedFrom = 29 } }), 1,
    "a raised team: one item changed")
  T.eq(table.concat(items, ","), "FULL_RESTORE,FULL_HEAL", "the potion, by the team's highest level")
  local empty = {}
  Scaling.liftBag(empty, { { level = 60, gleamingRaisedFrom = 9 } })
  T.eq(#empty, 0, "an empty bag stays empty")
end

-- Through the mod: `battle.started` after the hook raised the team.
data.trainers.classes.FALKNER.trainers[1].party[1].item = "BERRY"
do
  setOption("scaleFrom", Scaling.PARTY)
  save.party = { Mon.new(data, "PIDGEOT", 58), Mon.new(data, "PIDGEOT", 58), Mon.new(data, "PIDGEOT", 58) }
  local raisedTeam = battle("FALKNER", "FALKNER1")
  T.eq(levels(raisedTeam), "58,60", "Falkner raised to 60")
  T.eq(raisedTeam[1].item, "GOLD_BERRY", "his raised Pokemon's Berry is a Gold Berry")
  local trainer = { classId = "FALKNER", memberId = "FALKNER1", items = { "HYPER_POTION", "FULL_HEAL" },
    party = raisedTeam }
  Runtime.emit("battle.started", { kind = "trainer", trainer = trainer, battle = { enemyParty = raisedTeam } })
  T.eq(table.concat(trainer.items, ","), "FULL_RESTORE,FULL_HEAL", "battle.started: the potion follows the team")
  setOption("levelScaling", Scaling.OFF)
  local plain = battle("FALKNER", "FALKNER1")
  local t2 = { classId = "FALKNER", memberId = "FALKNER1", items = { "HYPER_POTION" }, party = plain }
  Runtime.emit("battle.started", { kind = "trainer", trainer = t2, battle = { enemyParty = plain } })
  T.eq(t2.items[1], "HYPER_POTION", "OFF: Crystal's bag")
  T.eq(plain[1].item, "BERRY", "and Crystal's Berry")
  setOption("levelScaling", Scaling.BOSSES)
end
data.trainers.classes.FALKNER.trainers[1].party[1].item = nil

run.release()
T.finish("gleaming_scaling")
