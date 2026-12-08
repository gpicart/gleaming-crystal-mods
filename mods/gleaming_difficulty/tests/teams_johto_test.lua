-- Gleaming Difficulty PR 3 (docs/dev/ai-scaling-difficulty-plan.md): the
-- wave 1 boss teams.  The loader (src/Teams.lua), the stages of the early
-- bosses, the rules every team of wave 1 (src/teams/johto.lua) keeps, and
-- main.lua putting a team in on Hard and Ultra only.  Whether each move is
-- one Crystal gives the species is checked on the real game by
-- tools/boss_report.sh (it needs the player's ROM); here, what needs none.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_difficulty/tests/FakeMod.lua")
local Teams = require("mods.gleaming_difficulty.src.Teams")
local Johto = require("mods.gleaming_difficulty.src.teams.johto")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end
local function eq(got, want, what)
  check(got == want, "%s: got %s, want %s", what, tostring(got), tostring(want))
end

-- ------------------------------------------------------------ wave 1's rules

local LUCK = { KINGS_ROCK = true, BRIGHTPOWDER = true, QUICK_CLAW = true, FOCUS_BAND = true }
local VARIABLE = { RETURN = true, FRUSTRATION = true, HIDDEN_POWER = true }
-- Moves SHARP does not weigh (gleaming_ai's docs/dev/ai-baseline.md).
local UNWEIGHED = { PROTECT = true, DETECT = true, ENDURE = true, SUBSTITUTE = true, MEAN_LOOK = true,
  SPIDER_WEB = true, PERISH_SONG = true, LOCK_ON = true, MIND_READER = true, SPIKES = true, BATON_PASS = true,
  DOUBLE_TEAM = true, MINIMIZE = true, SUNNY_DAY = true, RAIN_DANCE = true, SANDSTORM = true }
local SLEEP = { HYPNOSIS = true, SING = true, SLEEP_POWDER = true, LOVELY_KISS = true, SPORE = true }
-- Crystal's team size of each boss (Hard keeps it; Ultra's extras: src/teams/ultra.lua).
local SIZE = { FALKNER1 = 2, BUGSY1 = 3, WHITNEY1 = 2, MORTY1 = 4, CHUCK1 = 2, JASMINE1 = 3, PRYCE1 = 3,
  CLAIR1 = 4, RIVAL1_2_ = 3, RIVAL1_3_ = 4, RIVAL1_4_ = 5, RIVAL1_5_ = 6, RIVAL2_1_ = 6, RIVAL2_2_ = 6 }
-- The iconic Pokemon each leader keeps.
local ICONS = { FALKNER1 = "PIDGEOTTO", BUGSY1 = "SCYTHER", WHITNEY1 = "MILTANK", MORTY1 = "GENGAR",
  CHUCK1 = "POLIWRATH", JASMINE1 = "STEELIX", PRYCE1 = "PILOSWINE", CLAIR1 = "KINGDRA" }
local STARTER_LINE = { CHIKORITA = { BAYLEEF = true, MEGANIUM = true },
  CYNDAQUIL = { QUILAVA = true, TYPHLOSION = true }, TOTODILE = { CROCONAW = true, FERALIGATR = true } }

local count = 0
for member, team in pairs(Johto) do
  count = count + 1
  check(member:sub(1, 9) ~= "RIVAL1_1_", "%s: the rival's first battle stays Crystal's", member)
  local size = SIZE[member] or SIZE[member:match("^(RIVAL%d_%d_)")]
  eq(#team, size, member .. ": Crystal's team size")
  local sleepers, mean, perish = 0, false, false
  for i, row in ipairs(team) do
    local where = ("%s slot %d"):format(member, i)
    check(type(row.species) == "string" and row.species:match("^[A-Z_]+$") ~= nil, "%s: a species id", where)
    check(type(row.moves) == "table" and #row.moves >= 1 and #row.moves <= 4, "%s: one to four moves", where)
    local seen, sleeps = {}, false
    for _, id in ipairs(row.moves or {}) do
      check(not seen[id], "%s: %s twice", where, id)
      seen[id] = true
      check(not VARIABLE[id], "%s: %s hangs on happiness or DVs", where, id)
      check(not UNWEIGHED[id], "%s: SHARP does not weigh %s", where, id)
      if SLEEP[id] then sleeps = true end
      if id == "MEAN_LOOK" then mean = true end
      if id == "PERISH_SONG" then perish = true end
    end
    if sleeps then sleepers = sleepers + 1 end
    check(row.item == nil or (type(row.item) == "string" and not LUCK[row.item]), "%s: no luck item", where)
    check(row.evs == nil, "%s: wave 1 keeps the spread rule", where)
  end
  check(sleepers <= 1, "%s: one sleeper at most (%d)", member, sleepers)
  check(not (mean and perish), "%s: no Mean Look + Perish Song", member)
  if ICONS[member] then
    local has = false
    for _, row in ipairs(team) do if row.species == ICONS[member] then has = true end end
    check(has, "%s keeps %s", member, ICONS[member])
  end
  local starter = member:match("^RIVAL%d_%d_(%u+)$")
  if starter then
    check(STARTER_LINE[starter][team[#team].species] == true, "%s: his starter's line last", member)
  end
end
eq(count, 26, "wave 1: 8 leaders and the rival's 6 battles x 3 starters")

-- ------------------------------------------------------------ the stages

eq(Teams.stage("FALKNER1").cap, 60, "Falkner: power 60")
eq(Teams.stage("BUGSY1").badges, 1, "Bugsy is met with one badge")
eq(Teams.stage("WHITNEY1").cap, 65, "Whitney: 65")
eq(Teams.stage("MORTY1").cap, 80, "Morty: 80")
eq(Teams.stage("RIVAL1_2_TOTODILE").cap, 60, "the rival in Azalea: 60")
eq(Teams.stage("RIVAL1_3_CYNDAQUIL").badges, 3, "the rival in the Burned Tower: three badges")
eq(Teams.stage("CHUCK1"), nil, "free from Chuck on")
eq(Teams.stage("RIVAL1_4_CHIKORITA"), nil, "and for the rival after Morty")
eq(Teams.stage(3), nil, "a Battle Tower id has none")

-- ------------------------------------------------------------ the loader

Teams.register(Johto)
check(Teams.of("FALKNER1") == Johto.FALKNER1, "the loader reads wave 1")
eq(Teams.of("YOUNGSTER_JOEY"), nil, "no team for an ordinary trainer")

local Mon = require("src.battle.gen2.Mon")
local function base(hp)
  return { hp = hp, attack = 60, defense = 55, speed = 71, specialAttack = 50, specialDefense = 50 }
end
local data = {
  moves = { TACKLE = { pp = 35, power = 35 }, GUST = { pp = 35, power = 40 }, SWIFT = { pp = 20, power = 60 },
    MUD_SLAP = { pp = 10, power = 20 }, FAINT_ATTACK = { pp = 20, power = 60 }, PURSUIT = { pp = 20, power = 40 },
    GROWL = { pp = 40, power = 0 } },
  pokemon = {
    PIDGEY = { baseStats = base(40), evolutions = { { into = "PIDGEOTTO" } } },
    PIDGEOTTO = { baseStats = base(63), evolutions = { { into = "PIDGEOT" } } },
    PIDGEOT = { baseStats = base(83) },
  },
}
local env = { pokemon = data.pokemon, build = function(species, level, moves, item)
  local list = {}
  for _, id in ipairs(moves or {}) do list[#list + 1] = { id = id, pp = data.moves[id].pp } end
  return Mon.new(data, species, level, { moves = list, item = item,
    dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
end }
local function crystal(species, level)
  return Mon.new(data, species, level, { moves = { { id = "GROWL", pp = 40 } },
    dvs = { attack = 9, defense = 8, speed = 8, special = 8 } })
end

local party = { crystal("PIDGEY", 7), crystal("PIDGEOTTO", 9) }
eq(Teams.apply("FALKNER1", party, env), 2, "both of Falkner's slots written")
eq(party[1].species, "PIDGEY", "slot 1's species")
eq(party[1].item, "BERRY", "its item")
eq(party[1].moves[1].id .. "," .. party[1].moves[2].id .. "," .. party[1].moves[3].id, "TACKLE,MUD_SLAP,PURSUIT",
  "its moves")
eq(party[1].moves[1].pp, 35, "with their PP")
eq(party[2].level, 9, "the level that arrived")
eq(party[2].dvs.defense, 8, "Crystal's DVs (PR 1 raises them after)")
check(party[2].gleamingTeamRow == Johto.FALKNER1[2], "marked with its row")

-- gleaming_scaling raised and evolved the team: the evolution stays.
party = { crystal("PIDGEOTTO", 30), crystal("PIDGEOT", 40) }
Teams.apply("FALKNER1", party, env)
eq(party[1].species, "PIDGEOTTO", "a Pidgey row on an evolved slot keeps Pidgeotto")
eq(party[2].species, "PIDGEOT", "a Pidgeotto row keeps Pidgeot")
eq(party[2].level, 40, "at its raised level")
eq(party[2].moves[1].id, "GUST", "with the row's moves")

party = { crystal("PIDGEY", 7) }
eq(Teams.apply("JOEY1", party, env), 0, "a member with no team is left alone")
eq(party[1].moves[1].id, "GROWL", "as Crystal built it")

-- ------------------------------------------------------------ main.lua

local save = { player = { badges = {}, kantoBadges = {} }, party = {} }
local fakeAi = { LEVELS = { SHARP = "sharp" }, request = function() end }
local fakeEvs = { set = function(mon, evs) mon.statExp = evs end }
local mod = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs })
dofile("mods/gleaming_difficulty/main.lua")(mod)
data.type_chart = { types = { NORMAL = { category = "physical" }, FLYING = { category = "physical" },
  GROUND = { category = "physical" }, DARK = { category = "special" } } }
for _, def in pairs(data.moves) do def.type = def.type or "NORMAL" end
mod.events:emit("game.ready", { game = { data = data, save = save } })
local function battle(classId, memberId)
  return mod.hooks:call("trainer.party", function(_, _, p) return p end, classId, memberId,
    { crystal("PIDGEY", 7), crystal("PIDGEOTTO", 9) })
end

mod.options:set("difficulty", "normal")
eq(battle("FALKNER", "FALKNER1")[1].moves[1].id, "GROWL", "Normal: Crystal's team")
mod.options:set("difficulty", "hard")
local team = battle("FALKNER", "FALKNER1")
eq(team[1].moves[1].id, "TACKLE", "Hard: Falkner's own team")
eq(team[1].statExp.hp, 84, "and trained at his share")
mod.options:set("difficulty", "ultra")
team = battle("FALKNER", "FALKNER1")
eq(team[2].item, "SHARP_BEAK", "Ultra: his own team too")
eq(team[2].statExp.attack, 252, "with the whole spread")
eq(battle("RIVAL1", "RIVAL1_1_CHIKORITA")[1].moves[1].id, "GROWL", "the rival's first battle stays Crystal's")

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("teams_test: %d checks passed"):format(checks))
