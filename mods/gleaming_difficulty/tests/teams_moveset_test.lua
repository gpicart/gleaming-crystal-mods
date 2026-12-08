-- Gleaming Difficulty PR 6 (docs/dev/ai-scaling-difficulty-plan.md): the
-- bosses' moves with gleaming_moveset (src/teams/moveset.lua) and how a
-- written row takes them.  Legality with Moveset's lists and the stage caps
-- on its numbers are tools/boss_report.sh's (it needs the ROM: run it with
-- gleaming_split and gleaming_moveset in --mods); these checks need none.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Teams = require("mods.gleaming_difficulty.src.Teams")
local Johto = require("mods.gleaming_difficulty.src.teams.johto")
local League = require("mods.gleaming_difficulty.src.teams.league")
local Ultra = require("mods.gleaming_difficulty.src.teams.ultra")
local Moveset = require("mods.gleaming_difficulty.src.teams.moveset")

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

Teams.WAVES, Teams.EXTRAS, Teams.MOVESET = {}, {}, {}
Teams.register(Johto)
Teams.register(League)
Teams.registerExtras(Ultra)
Teams.registerMoveset(Moveset)

-- ------------------------------------------------------------ the table

local UNWEIGHED = { DOUBLE_TEAM = true, MINIMIZE = true, SPIKES = true, BATON_PASS = true, MEAN_LOOK = true,
  SPIDER_WEB = true, PERISH_SONG = true, LOCK_ON = true, MIND_READER = true, HORN_DRILL = true, FISSURE = true,
  GUILLOTINE = true, SUNNY_DAY = true, RAIN_DANCE = true, SANDSTORM = true, SUBSTITUTE = true, PROTECT = true,
  RETURN = true, FRUSTRATION = true, HIDDEN_POWER = true }
local SLEEP = { HYPNOSIS = true, SLEEP_POWDER = true, LOVELY_KISS = true, SING = true, SPORE = true }

-- Every written team a key covers: the member id, or the rival's three.
local function teamsOf(key)
  local out = {}
  for _, wave in ipairs({ Johto, League }) do
    for id, rows in pairs(wave) do
      if id == key or (key:sub(-1) == "_" and id:sub(1, #key) == key) then out[id] = rows end
    end
  end
  return out
end

local function checkMoves(at, moves)
  eq(#moves, 4, at .. " moves")
  local seen = {}
  for _, m in ipairs(moves) do
    check(type(m) == "string", "%s: a move id", at)
    check(not seen[m], "%s repeats %s", at, tostring(m))
    check(not UNWEIGHED[m], "%s carries %s", at, tostring(m))
    seen[m] = true
  end
end

local keys, lists = 0, 0
for key, bySpecies in pairs(Moveset) do
  keys = keys + 1
  local teams = teamsOf(key)
  check(next(teams) ~= nil, "%s has a written team", key)
  for id, rows in pairs(teams) do
    -- Every species the table names is in the team (written or Ultra's),
    -- as many times as its lists.
    local count = {}
    local all = {}
    for _, row in ipairs(rows) do all[#all + 1] = row end
    for _, row in ipairs(Teams.extrasOf(id) or {}) do all[#all + 1] = row end
    for _, row in ipairs(all) do count[row.species] = (count[row.species] or 0) + 1 end
    for species, entry in pairs(bySpecies) do
      local at = id .. " " .. species
      if key:sub(-1) ~= "_" then check(count[species] ~= nil, "%s: no such Pokemon in the team", at) end
      if type(entry[1]) == "table" then
        if count[species] then eq(#entry, count[species], at .. ": one list a slot") end
        for i, moves in ipairs(entry) do checkMoves(at .. " " .. i, moves) end
      else
        checkMoves(at, entry)
        if count[species] then eq(count[species], 1, at .. ": once in the team") end
      end
    end
    -- One sleeper a team, with Moveset's moves.
    local seen, sleepers = {}, 0
    for _, row in ipairs(all) do
      for _, m in ipairs(Teams.movesFor(id, row, true, seen)) do
        if SLEEP[m] then sleepers = sleepers + 1 break end
      end
    end
    check(sleepers <= 1, "%s: %d sleepers with Moveset, one at most", id, sleepers)
    lists = lists + 1
  end
end
check(keys >= 30, "every boss: %d keys", keys)
check(lists >= 40, "every written team: %d", lists)

-- ------------------------------------------------------------ Teams.movesFor

local miltank = Johto.WHITNEY1[2]
eq(miltank.species, "MILTANK", "Whitney's Miltank")
eq(Teams.movesFor("WHITNEY1", miltank, false), miltank.moves, "off: the row's own moves")
eq(Teams.movesFor("WHITNEY1", miltank, true)[1], Moveset.WHITNEY1.MILTANK[1], "on: Moveset's")
local pidgey = Johto.FALKNER1[1]
eq(Teams.movesFor("FALKNER1", pidgey, true), pidgey.moves, "a row the table leaves out keeps its moves")
eq(Teams.movesFor("BOGUS", pidgey, true), pidgey.moves, "a boss with no entry")
-- The rival's prefix.
local quilava = Johto.RIVAL1_2_CYNDAQUIL[#Johto.RIVAL1_2_CYNDAQUIL]
eq(Teams.movesFor("RIVAL1_2_CYNDAQUIL", quilava, true)[2], Moveset.RIVAL1_2_.QUILAVA[2], "the rival's prefix")
-- A species twice: in slot order.
local seen = {}
local first = Teams.movesFor("CLAIR1", { species = "DRAGONAIR", moves = {} }, true, seen)
local second = Teams.movesFor("CLAIR1", { species = "DRAGONAIR", moves = {} }, true, seen)
eq(first, Moveset.CLAIR1.DRAGONAIR[1], "the first Dragonair")
eq(second, Moveset.CLAIR1.DRAGONAIR[2], "the second")

-- ------------------------------------------------------------ apply and fill

local function build(species, level, moves, item)
  return { species = species, level = level, moves = moves, item = item }
end
local party = { { species = "CLEFAIRY", level = 18 }, { species = "MILTANK", level = 20 } }
Teams.apply("WHITNEY1", party, { build = build, moveset = true, seen = {} })
eq(party[2].moves, Moveset.WHITNEY1.MILTANK, "apply: Moveset's moves")
eq(party[2].item, miltank.item, "the held item stays")
party = { { species = "CLEFAIRY", level = 18 }, { species = "MILTANK", level = 20 } }
Teams.apply("WHITNEY1", party, { build = build })
eq(party[2].moves, miltank.moves, "apply without Moveset: Crystal's")

-- Clair's three Dragonair on Ultra, with the extras before Kingdra.
party = { { species = "DRAGONAIR", level = 37 }, { species = "DRAGONAIR", level = 37 },
  { species = "DRAGONAIR", level = 37 }, { species = "KINGDRA", level = 40 } }
local env = { build = build, moveset = true, seen = {} }
Teams.apply("CLAIR1", party, env)
Teams.fill("CLAIR1", party, env)
eq(party[3].moves, Moveset.CLAIR1.DRAGONAIR[3], "the third Dragonair")
eq(party[4].moves, Moveset.CLAIR1.GYARADOS, "an Ultra extra takes Moveset's moves")
eq(party[6].moves, Moveset.CLAIR1.KINGDRA, "the ace too")

if failures > 0 then
  io.stderr:write(("teams_moveset_test: %d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("teams_moveset_test: %d checks passed"):format(checks))
