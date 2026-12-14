-- Gleaming Shiny's SHINY TRAINERS (docs/dev/casual-cup-shiny-plan.md, part
-- 2): who is picked (the bosses' named Pokemon, the rivals' starters, one
-- ordinary trainer in forty by name), who is left out, one shiny a team,
-- looks only (DVs and stats untouched), then the mod on gen1recomp's own
-- `trainer.party` chain through the engine's real Battle.new.
--
-- No ROM: the few Crystal records read are typed below.  The real game is
-- the driver's (tests/drivers/trainers.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Trainers = require("mods.gleaming_shiny.src.Trainers")

local MOD = "mods/gleaming_shiny"

local data = T.fixtures.fresh()
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", index = 33, name = "TACKLE", type = "NORMAL",
  power = 35, accuracy = 95, accuracyRaw = 242, pp = 35, effect = "EFFECT_NORMAL_HIT",
  effectChance = 0, effectChanceRaw = 0 }
local nextIndex = 200
local function species(id, into)
  nextIndex = nextIndex + 1
  data.pokemon[id] = { id = id, name = id, index = nextIndex, types = { "NORMAL", "NORMAL" },
    eggGroups = { "GROUND", "GROUND" }, eggSteps = 20, eggMoves = {},
    growthRate = "MEDIUM_FAST", genderRatio = 127,
    baseStats = { hp = 60, attack = 60, defense = 60, speed = 60, specialAttack = 60, specialDefense = 60 },
    levelMoves = { { level = 1, move = "TACKLE" } },
    evolutions = into and { { method = "EVOLVE_LEVEL", level = 16, into = into } } or {} }
end
species("CHIKORITA", "BAYLEEF"); species("BAYLEEF", "MEGANIUM"); species("MEGANIUM")
species("CYNDAQUIL"); species("TOTODILE")
species("GASTLY", "HAUNTER"); species("HAUNTER", "GENGAR"); species("GENGAR")
species("SCYTHER", "SCIZOR"); species("SCIZOR"); species("METAPOD"); species("KAKUNA")
species("SQUIRTLE", "WARTORTLE"); species("WARTORTLE", "BLASTOISE"); species("BLASTOISE")
species("CHARMANDER", "CHARMELEON"); species("CHARMELEON", "CHARIZARD"); species("CHARIZARD")
species("MAREEP"); species("AMPHAROS")
species("RATTATA"); species("ZUBAT", "GOLBAT"); species("GOLBAT"); species("DRAGONITE"); species("PIKACHU")

local function team(...)
  local out = {}
  for i, id in ipairs({ ... }) do
    out[i] = Mon.new(data, id, 20, { dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
  end
  return out
end
local function shinies(party)
  local out = {}
  for i, mon in ipairs(party) do if mon.shiny then out[#out + 1] = i end end
  return table.concat(out, ",")
end
local root = Trainers.roots(data.pokemon)

-- ------------------------------------------------------------ pure

T.eq(root("MEGANIUM"), "CHIKORITA", "a line's root, through two evolutions")
T.eq(root("GENGAR"), "GASTLY", "Gengar's line is Gastly's")
T.eq(root("RATTATA"), "RATTATA", "a Pokemon that evolves from nothing is its own root")

do
  local p = team("METAPOD", "KAKUNA", "SCYTHER")
  T.eq(Trainers.apply("BUGSY", "BUGSY1", p, { root = root }), 3, "Bugsy: his Scyther")
  local s = team("SCIZOR", "METAPOD")
  T.eq(Trainers.slot("BUGSY", "BUGSY_REMATCH", s, { root = root }), 1,
    "without a Scyther, the last of its line (a Scizor in a rematch)")
  local m = team("GASTLY", "HAUNTER", "GENGAR", "HAUNTER")
  T.eq(Trainers.slot("MORTY", "MORTY1", m, { root = root }), 3, "Morty: his Gengar, not the last Haunter")
  local h = team("GASTLY", "HAUNTER", "HAUNTER")
  T.eq(Trainers.slot("MORTY", "MORTY1", h, { root = root }), 3, "no Gengar: the last of the Gastly line")
end

do
  local cherrygrove = team("CHIKORITA")
  T.eq(Trainers.slot("RIVAL1", "RIVAL1_1_CHIKORITA", cherrygrove, { root = root }), 1,
    "Silver's starter from the first battle")
  local later = team("GOLBAT", "MEGANIUM", "HAUNTER")
  T.eq(Trainers.slot("RIVAL2", "RIVAL2_2_CHIKORITA", later, { root = root }), 2, "and through its evolutions")
  T.eq(Trainers.slot("KRIS", "KRIS4_TOTODILE", team("ZUBAT", "TOTODILE"), { root = root }), 2,
    "Gleaming Rivals' Kris carries her starter")
  T.eq(Trainers.slot("CHRIS", "CHRIS4_CYNDAQUIL", team("CYNDAQUIL", "ZUBAT"), { root = root }), 1, "and Chris his")
  T.eq(Trainers.slot("CAP", "CAP1", team("SQUIRTLE", "MAREEP"), { root = root }), 1, "Cap's Squirtle")
  T.eq(Trainers.slot("CAP", "CAP6", team("AMPHAROS", "BLASTOISE", "DRAGONITE"), { root = root }), 2,
    "and his Blastoise")
  T.eq(Trainers.slot("LASER", "LASER5", team("CHARIZARD", "GENGAR"), { root = root }), 1, "Laser's Charizard")
  T.eq(Trainers.slot("LASER", "GLEAMING_TRIAL_ISLE_BOSS", team("CHARIZARD"), { root = root }), nil,
    "not on Trial Isle")
end

do
  T.eq(Trainers.slot("CHAMPION", "LANCE", team("DRAGONITE"), { root = root }), nil, "Lance stays as Crystal has him")
  T.eq(Trainers.slot("RED", "RED1", team("PIKACHU"), { root = root }), nil, "and Red")
  T.eq(Trainers.slot("FALKNER", "FALKNER1", team("RATTATA"), { root = root }), nil, "a leader not on the list: none")
  T.eq(Trainers.slot("BUGSY", "GLEAMING_TRIAL_ISLE_BOSS", team("SCYTHER"), { root = root }), nil,
    "another mod's fighter (the frontier's bosses) is left out")
  T.eq(Trainers.slot("GRUNTM", "GLEAMING_ROCKETS_GRUNTM_1", team("RATTATA"), { root = root }), nil,
    "the Rockets' squads too")
  T.eq(Trainers.slot("BUGSY", 3, team("SCYTHER"), { root = root }), nil, "the Battle Tower's (no member id) too")
  local already = team("METAPOD", "SCYTHER")
  already[1].shiny = true
  T.eq(Trainers.slot("BUGSY", "BUGSY1", already, { root = root }), nil, "one shiny a team at most")
  T.eq(Trainers.slot("YOUNGSTER", "JOEY1", {}, { root = root }), nil, "an empty team: none")
  T.eq(Trainers.slot("FALKNER", "FALKNER1", team("RATTATA", "ZUBAT"), { force = true }), 2,
    "the debug row: the last Pokemon, whoever the trainer is")
end

-- Ordinary trainers: one in forty by a hash of class and name.
do
  local picked, total = 0, 4000
  for i = 1, total do
    if Trainers.picked("YOUNGSTER", "TRAINER" .. i) then picked = picked + 1 end
  end
  T.check(math.abs(picked - total / Trainers.RATE) <= 35,
    ("about one in forty (%d of %d)"):format(picked, total))
  -- A class with a picked name: its five phone rematches all agree.
  local name
  for i = 1, 2000 do
    if Trainers.picked("YOUNGSTER", "KID" .. i) then name = "KID" .. i break end
  end
  T.check(name ~= nil, "some name is picked")
  local class = { trainers = {} }
  for n = 1, 5 do class.trainers[n] = { id = name .. n, name = name } end
  class.trainers[6] = { id = "OTHER1", name = "OTHER" }
  local agree = true
  for n = 1, 5 do
    local p = team("RATTATA", "ZUBAT")
    if Trainers.slot("YOUNGSTER", name .. n, p, { root = root, class = class }) ~= 2 then agree = false end
  end
  T.check(agree, "every rematch of a picked trainer shows its last Pokemon shiny")
  -- A generic name (six or more in a class) is drawn by id.
  local grunts = { trainers = {} }
  for n = 1, 8 do grunts.trainers[n] = { id = "GRUNTM_" .. n, name = "GRUNT" } end
  T.eq(Trainers.key(grunts, "GRUNTM_3"), "#GRUNTM_3", "a generic name: drawn by id")
  T.eq(Trainers.key(class, name .. "2"), name, "an own name: drawn by name")
end

-- Looks only.
do
  local p = team("METAPOD", "KAKUNA", "SCYTHER")
  local before = {}
  for k, v in pairs(p[3].dvs) do before[k] = v end
  local stats = {}
  for k, v in pairs(p[3].stats) do stats[k] = v end
  Trainers.apply("BUGSY", "BUGSY1", p, { root = root })
  Mon.refreshStats(p[3], data)
  local same = true
  for k, v in pairs(before) do if p[3].dvs[k] ~= v then same = false end end
  for k, v in pairs(stats) do if p[3].stats[k] ~= v then same = false end end
  T.check(same, "the shiny's DVs and stats are untouched")
  T.check(p[3].shiny == true, "and it still reads shiny after its stats are worked out again")
end

-- ------------------------------------------------------------ the mod

data.trainers = data.trainers or {}
data.trainers.classes = data.trainers.classes or {}
data.trainers.classes.BUGSY = { id = "BUGSY", index = 3, trainers = { { id = "BUGSY1", name = "BUGSY" } } }
data.trainers.classes.YOUNGSTER = { id = "YOUNGSTER", index = 4,
  trainers = { { id = "YOUNGSTER_A", name = "ALBERT" } } }

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_shiny
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_shiny
T.eq(exports.trainers(), true, "SHINY TRAINERS is ON by default")
run.loader.events:emit("game.ready", { game = { data = data, save = { party = {} } } })

local player = Mon.new(data, "RATTATA", 50)
local function fight(classId, memberId, party)
  local b = Battle.new({ data = data, party = { player },
    trainer = { class = 3, classId = classId, memberId = memberId, party = party } })
  return b.enemyParty
end

T.eq(shinies(fight("BUGSY", "BUGSY1", team("METAPOD", "KAKUNA", "SCYTHER"))), "3",
  "a battle with Bugsy: his Scyther is shiny")
T.eq(shinies(fight("FALKNER", "FALKNER1", team("RATTATA"))), "", "Falkner: none")

run.loader.modOptions = run.loader.modOptions or {}
run.loader.modOptions.gleaming_shiny = run.loader.modOptions.gleaming_shiny or {}
run.loader.modOptions.gleaming_shiny.shinyTrainers = false
T.eq(exports.trainers(), false, "OFF")
T.eq(shinies(fight("BUGSY", "BUGSY1", team("METAPOD", "KAKUNA", "SCYTHER"))), "", "OFF: Crystal's Bugsy")
run.loader.modOptions.gleaming_shiny.shinyTrainers = true

run.release()
T.finish("gleaming_shiny trainers")
