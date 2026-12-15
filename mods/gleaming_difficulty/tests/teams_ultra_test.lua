-- Gleaming Difficulty PR 5 (docs/dev/ai-scaling-difficulty-plan.md): ULTRA's
-- extra Pokemon (src/teams/ultra.lua) and how they fill a team.  Legality
-- and the stage caps against the game's own records are
-- tools/boss_report.sh's (it needs the ROM); these checks need none.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Teams = require("mods.gleaming_difficulty.src.Teams")
local Johto = require("mods.gleaming_difficulty.src.teams.johto")
local League = require("mods.gleaming_difficulty.src.teams.league")
local Ultra = require("mods.gleaming_difficulty.src.teams.ultra")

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

-- ------------------------------------------------------------ the table

local LUCK = { KINGS_ROCK = true, BRIGHTPOWDER = true, QUICK_CLAW = true, FOCUS_BAND = true, SCOPE_LENS = true }
local UNWEIGHED = { DOUBLE_TEAM = true, MINIMIZE = true, SPIKES = true, BATON_PASS = true, MEAN_LOOK = true,
  SPIDER_WEB = true, PERISH_SONG = true, LOCK_ON = true, MIND_READER = true, HORN_DRILL = true, FISSURE = true,
  GUILLOTINE = true, SUNNY_DAY = true, RAIN_DANCE = true, SANDSTORM = true, SUBSTITUTE = true, PROTECT = true }
local SLEEP = { HYPNOSIS = true, SLEEP_POWDER = true, LOVELY_KISS = true, SING = true, SPORE = true }

-- A key's written team: a member id, or the Chikorita team of a rival prefix.
local function written(key)
  local id = key:sub(-1) == "_" and key .. "CHIKORITA" or key
  return Johto[id] or League[id], id
end

local keys, added = 0, 0
for key, rows in pairs(Ultra) do
  keys = keys + 1
  local team, id = written(key)
  check(team ~= nil, "%s has a written team", key)
  team = team or {}
  eq(#team + #rows, 6, key .. " reaches six")
  local sleepers = 0
  for _, row in ipairs(team) do
    for _, m in ipairs(row.moves) do if SLEEP[m] then sleepers = sleepers + 1 break end end
  end
  for i, row in ipairs(rows) do
    added = added + 1
    local at = key .. " extra " .. i
    check(type(row.species) == "string", "%s has a species", at)
    eq(#row.moves, 4, at .. " moves")
    local seen = {}
    for _, m in ipairs(row.moves) do
      check(not seen[m], "%s repeats %s", at, m)
      check(not UNWEIGHED[m], "%s carries %s, a tactic SHARP does not weigh", at, m)
      seen[m] = true
    end
    for _, m in ipairs(row.moves) do if SLEEP[m] then sleepers = sleepers + 1 break end end
    check(type(row.item) == "string" and not LUCK[row.item], "%s holds %s", at, tostring(row.item))
    check(row.evs == nil, "%s: the spread is the rule's", at)
  end
  check(sleepers <= 1, "%s: %d sleepers, one at most", id, sleepers)
end
eq(keys, 27, "teams short of six")
eq(added, 65, "extra Pokemon")
-- Every written team short of six has its extras (the rival's first
-- battle is never touched, and has no written team).
for _, wave in ipairs({ Johto, League }) do
  for id, rows in pairs(wave) do
    if #rows < 6 then
      local prefix = id:match("^(RIVAL%d_%d_)")
      check(Ultra[id] ~= nil or (prefix and Ultra[prefix] ~= nil), "%s has ULTRA extras", id)
    end
  end
end

-- ------------------------------------------------------------ Teams.fill

Teams.EXTRAS = {}
Teams.registerExtras(Ultra)
local function build(species, level, moves, item)
  return { species = species, level = level, moves = moves, item = item }
end
local env = { build = build }

local party = { { species = "PIDGEY", level = 7 }, { species = "PIDGEOTTO", level = 9 } }
eq(Teams.fill("FALKNER1", party, env), 4, "Falkner gets four")
eq(#party, 6, "Falkner brings six")
eq(party[1].species, "PIDGEY", "the lead stays first")
eq(party[6].species, "PIDGEOTTO", "the ace stays last")
eq(party[2].species, Ultra.FALKNER1[1].species, "extras in the table's order")
eq(party[3].level, 7, "extras at the team's lowest level")
check(party[2].gleamingUltraExtra == true, "an extra is marked")
check(party[2].gleamingTeamRow == Ultra.FALKNER1[1], "its row rides on it for the checks")

-- The rival's prefix covers his three teams.
party = { { species = "GASTLY", level = 12 }, { species = "ZUBAT", level = 14 }, { species = "QUILAVA", level = 16 } }
eq(Teams.fill("RIVAL1_2_CYNDAQUIL", party, env), 3, "the rival's prefix")
eq(party[6].species, "QUILAVA", "his starter stays last")

-- Raised by gleaming_scaling: the extras follow the raised level.
party = { { species = "GOLBAT", level = 40 } }
eq(Teams.fill("EXECUTIVEM_2", party, env), 5, "the lone Golbat gets five")
eq(party[3].level, 40, "at the raised level")
eq(party[6].species, "GOLBAT", "the Golbat last")

-- A team already of six, a boss with no extras, an empty team.
party = {}
for i = 1, 6 do party[i] = { species = "PIKACHU", level = 80 } end
eq(Teams.fill("RED1", party, env), 0, "six stays six")
eq(Teams.fill("LANCE", { { species = "DRAGONITE", level = 50 } }, env), 0, "no extras, nothing added")
eq(Teams.fill("FALKNER1", {}, env), 0, "an empty team stays empty")
-- More Pokemon than the table expects (another mod added one): six at most.
party = { { species = "PIDGEY", level = 7 }, { species = "RATTATA", level = 7 }, { species = "PIDGEOTTO", level = 9 } }
eq(Teams.fill("FALKNER1", party, env), 3, "only what six needs")
eq(#party, 6, "never more than six")

-- ------------------------------------------------------------ HARD's rows
-- gpicart (2026-12-15): HARD brings Polished's team size, the rows marked
-- `hard`, which come first so ULTRA has them too.
local HARD_SIZE = {
  FALKNER1 = 3, BUGSY1 = 5, WHITNEY1 = 6, MORTY1 = 6, CHUCK1 = 6, JASMINE1 = 6, PRYCE1 = 6, CLAIR1 = 6,
  RIVAL1_2_ = 4, RIVAL1_3_ = 6, RIVAL1_4_ = 6,
  EXECUTIVEM_4 = 4, EXECUTIVEF_2 = 3, EXECUTIVEM_2 = 4, EXECUTIVEF_1 = 3, EXECUTIVEM_1 = 5,
  BROCK1 = 6, MISTY1 = 6, LT_SURGE1 = 6, ERIKA1 = 6, JANINE1 = 6, SABRINA1 = 6, BLAINE1 = 6,
  WILL1 = 6, KOGA1 = 6, BRUNO1 = 6, KAREN1 = 6,
}
for key, rows in pairs(Ultra) do
  local team = written(key) or {}
  local n, gap = 0, false
  for _, row in ipairs(rows) do
    if row.hard then
      check(not gap, "%s: the hard rows come first", key)
      n = n + 1
    else
      gap = true
    end
  end
  eq(#team + n, HARD_SIZE[key], key .. " on HARD")
end

party = { { species = "PIDGEY", level = 7 }, { species = "PIDGEOTTO", level = 9 } }
eq(Teams.fill("FALKNER1", party, env, true), 1, "HARD: Falkner gets one")
eq(#party, 3, "HARD: Falkner brings three")
eq(party[2].species, "HOOTHOOT", "HARD: Polished's Hoothoot")
eq(party[3].species, "PIDGEOTTO", "HARD: the ace stays last")
check(party[2].gleamingHardExtra == true and not party[2].gleamingUltraExtra,
  "HARD: the extra is HARD's")
party = { { species = "GOLBAT", level = 36 } }
eq(Teams.fill("EXECUTIVEM_2", party, env, true), 3, "HARD: the lone Golbat gets three")
eq(party[4].species, "GOLBAT", "HARD: the Golbat last")
party = { { species = "ARBOK", level = 32 }, { species = "VILEPLUME", level = 32 },
  { species = "MURKROW", level = 32 } }
eq(Teams.fill("EXECUTIVEF_1", party, env, true), 0, "HARD: no hard rows, nothing added")

if failures > 0 then
  io.stderr:write(("teams_ultra_test: %d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("teams_ultra_test: %d checks passed"):format(checks))
