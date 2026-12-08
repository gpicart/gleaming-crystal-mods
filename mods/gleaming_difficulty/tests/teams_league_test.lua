-- Gleaming Difficulty PR 4 (docs/dev/ai-scaling-difficulty-plan.md): the
-- wave 2 boss teams (src/teams/league.lua) and their spreads.  Legality
-- against the game's own records is tools/boss_report.sh's (it needs the
-- ROM); these checks need none.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Difficulty = require("mods.gleaming_difficulty.src.Difficulty")
local Teams = require("mods.gleaming_difficulty.src.Teams")
local League = require("mods.gleaming_difficulty.src.teams.league")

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

-- Crystal's team sizes: the table keeps them (Ultra's extras: src/teams/ultra.lua).
local SIZES = {
  WILL1 = 5, KOGA1 = 5, BRUNO1 = 5, KAREN1 = 5, LANCE = 6,
  EXECUTIVEM_1 = 3, EXECUTIVEM_2 = 1, EXECUTIVEM_3 = 6, EXECUTIVEM_4 = 3, EXECUTIVEF_1 = 3, EXECUTIVEF_2 = 3,
  BROCK1 = 5, MISTY1 = 4, LT_SURGE1 = 5, ERIKA1 = 4, JANINE1 = 5, SABRINA1 = 3, BLAINE1 = 3, BLUE1 = 6, RED1 = 6,
}
local LUCK = { KINGS_ROCK = true, BRIGHTPOWDER = true, QUICK_CLAW = true, FOCUS_BAND = true, SCOPE_LENS = true }
-- Tactics SHARP does not weigh (gleaming_ai's docs/dev/ai-baseline.md, PR 4).
local UNWEIGHED = { DOUBLE_TEAM = true, MINIMIZE = true, SPIKES = true, BATON_PASS = true, MEAN_LOOK = true,
  SPIDER_WEB = true, PERISH_SONG = true, LOCK_ON = true, MIND_READER = true, HORN_DRILL = true, FISSURE = true,
  GUILLOTINE = true, SUNNY_DAY = true, RAIN_DANCE = true, SANDSTORM = true, SUBSTITUTE = true, PROTECT = true }

local members = 0
for member, rows in pairs(League) do
  members = members + 1
  check(SIZES[member] ~= nil, "%s is a wave 2 boss", member)
  eq(#rows, SIZES[member], member .. " keeps Crystal's team size")
  for i, row in ipairs(rows) do
    local at = member .. " " .. i
    check(type(row.species) == "string", "%s has a species", at)
    eq(#row.moves, 4, at .. " moves")
    local seen = {}
    for _, m in ipairs(row.moves) do
      check(not seen[m], "%s repeats %s", at, m)
      check(not UNWEIGHED[m], "%s carries %s, a tactic SHARP does not weigh", at, m)
      seen[m] = true
    end
    check(type(row.item) == "string" and not LUCK[row.item], "%s holds %s", at, tostring(row.item))
    local total = 0
    for _, key in ipairs(Difficulty.STATS) do
      local v = row.evs[key] or 0
      check(v <= Difficulty.MAX_EV, "%s %s %d over 252", at, key, v)
      total = total + v
    end
    for key in pairs(row.evs) do
      local known = false
      for _, k in ipairs(Difficulty.STATS) do known = known or k == key end
      check(known, "%s spread key %s", at, key)
    end
    eq(total, Difficulty.TOTAL_EV, at .. " spread total")
  end
end
eq(members, 20, "wave 2 teams")

-- Red's six are Crystal's, in Crystal's order (gpicart: his species never change).
local red = {}
for i, row in ipairs(League.RED1) do red[i] = row.species end
eq(table.concat(red, ","), "PIKACHU,ESPEON,SNORLAX,VENUSAUR,CHARIZARD,BLASTOISE", "Red's species")
-- gpicart's pick on the review (2026-12-08): Bruno's Onix is a Steelix.
eq(League.BRUNO1[4].species, "STEELIX", "Bruno's fourth")

-- ------------------------------------------------------------ the spread

local spread, first = Difficulty.ownSpread({ speed = 252, specialAttack = 252, hp = 6 })
eq(spread.specialAttack, 252, "own spread Sp. Atk")
eq(spread.attack, 0, "own spread Attack")
eq(first[3], "hp", "the six come last")
eq(#first, 3, "only the stats with EVs are kept first")
spread = Difficulty.ownSpread({ attack = 999 })
eq(spread.attack, 252, "a written stat is cut to 252")

-- A written row's spread is the one trainTeam scales by the share.
local mon = { species = "XATU", level = 42,
  dvs = { attack = 9, defense = 8, speed = 8, special = 8 },
  moves = { { id = "PSYCHIC_M" } }, gleamingTeamRow = League.WILL1[5] }
local got
Difficulty.trainTeam("WILL", "WILL1", { mon }, {
  difficulty = "hard", badges = 1,
  base = function()
    return { hp = 65, attack = 75, defense = 70, speed = 95, specialAttack = 95, specialDefense = 70 }
  end,
  categoryOf = function() return "special" end,
  moves = { PSYCHIC_M = { power = 90 } },
  setEvs = function(_, evs) got = evs end,
})
eq(got.specialAttack, 84, "a third of the written Sp. Atk with one badge")
eq(got.speed, 84, "a third of the written Speed")
eq(got.attack, 0, "nothing written, nothing given")

-- ------------------------------------------------------------ Teams.apply

Teams.WAVES = {}
Teams.register(League)
local pokemon = {
  ONIX = { evolutions = { { into = "STEELIX" } } }, STEELIX = {},
  HITMONTOP = {}, HITMONLEE = {}, HITMONCHAN = {}, MACHAMP = {},
}
local built = {}
local function build(species, level, moves, item)
  built[#built + 1] = species
  return { species = species, level = level, moves = moves, item = item }
end
local party = {}
for i, s in ipairs({ "HITMONTOP", "HITMONLEE", "HITMONCHAN", "ONIX", "MACHAMP" }) do
  party[i] = { species = s, level = 40 + i }
end
eq(Teams.apply("BRUNO1", party, { pokemon = pokemon, build = build }), 5, "Bruno's five written")
eq(party[4].species, "STEELIX", "Onix became the written Steelix")
eq(party[4].level, 44, "the level that arrived stays")
eq(party[5].item, "MINT_BERRY", "Machamp's item")
check(party[1].gleamingTeamRow == League.BRUNO1[1], "the row rides on the Pokemon for its spread")
eq(Teams.apply("FALKNER1", { { species = "PIDGEY", level = 9 } }, { pokemon = pokemon, build = build }), 0,
  "a boss of another wave is left alone here")

if failures > 0 then
  io.stderr:write(("teams_league_test: %d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("teams_league_test: %d checks passed"):format(checks))
