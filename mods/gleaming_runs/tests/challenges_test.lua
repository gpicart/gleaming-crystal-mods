-- Gleaming Runs, PR 3: the challenges' rules (src/Challenges.lua), alone.
--
--   * Monotype: evolution lines' types, a Pokemon that fits, the sweep's
--     choice (never the starter, an Egg or the last Pokemon);
--   * Solo: the solo's identity, Battle.firstHealthy's answer, the
--     experience pass;
--   * Inverse: the chart turned over;
--   * in the loader: the mod loads with the challenges wired.
--
-- No ROM: the battles are the driver's (tests/drivers/challenges.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_runs"
package.path = MOD .. "/?.lua;" .. package.path
local C = require("src.Challenges")

-- A small species table in the game's shape.
local P = {
  PIDGEY = { types = { "NORMAL", "FLYING" }, evolutions = { { into = "PIDGEOTTO" } } },
  PIDGEOTTO = { types = { "NORMAL", "FLYING" }, evolutions = { { into = "PIDGEOT" } } },
  PIDGEOT = { types = { "NORMAL", "FLYING" } },
  AZURILL = { types = { "NORMAL" }, evolutions = { { into = "MARILL" } } },
  MARILL = { types = { "WATER" }, evolutions = { { into = "AZUMARILL" } } },
  AZUMARILL = { types = { "WATER" } },
  SENTRET = { types = { "NORMAL" }, evolutions = { { into = "FURRET" } } },
  FURRET = { types = { "NORMAL" } },
  EEVEE = { types = { "NORMAL" }, evolutions = { { into = "VAPOREON" }, { into = "UMBREON" } } },
  VAPOREON = { types = { "WATER" } },
  UMBREON = { types = { "DARK" } },
  CYNDAQUIL = { types = { "FIRE" } },
}

-- ------------------------------------------------------------ Monotype
local F = C.families(P)
T.check(F.PIDGEY.FLYING and F.PIDGEOT.NORMAL, "a line's types are every stage's")
T.check(F.AZURILL.WATER and F.AZUMARILL.NORMAL, "Azurill's line is Water and Normal")
T.check(F.EEVEE.DARK and F.VAPOREON.DARK and F.UMBREON.WATER, "Eevee's branches are one line")
T.eq(F.SENTRET.FLYING, nil, "Sentret's line is not Flying")
T.eq(C.fits({ species = "PIDGEY" }, "FLYING", F, P), true, "Pidgey fits FLYING")
T.eq(C.fits("SENTRET", "FLYING", F, P), false, "Sentret does not")
T.eq(C.fits("AZURILL", "WATER", F, P), true, "Azurill fits WATER by its line")
T.eq(C.fits("MISSINGNO", "FIRE", F, P), false, "an unknown species fits nothing")

local function mon(species, ot, atk, extra)
  local m = { species = species, otId = ot or 1, hp = 20,
    dvs = { attack = atk or 1, defense = 2, speed = 3, special = 4 } }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local starter = mon("CYNDAQUIL", 1, 9)
T.eq(C.id(starter), "1:9.2.3.4", "an identity is the OT ID and the DVs")
T.eq(C.id({ species = "X" }), nil, "no DVs, no identity")
local party = { starter, mon("PIDGEY", 1, 1), mon("SENTRET", 1, 2), mon("TOGEPI", 0, 3, { isEgg = true }),
  mon("FURRET", 1, 4) }
T.eq(table.concat(C.offType(party, "FLYING", F, P, C.id(starter)), ","), "5,3",
  "the sweep boxes Furret and Sentret, not the starter, Pidgey or the Egg")
T.eq(#C.offType({ mon("SENTRET"), mon("FURRET", 1, 5, { isEgg = true }) }, "FLYING", F, P, nil), 0,
  "the last Pokemon that is not an Egg stays")
T.eq(table.concat(C.offType({ mon("SENTRET", 1, 1), mon("FURRET", 1, 2) }, "FLYING", F, P, nil), ","), "2",
  "of two off-type Pokemon, one stays")

-- ------------------------------------------------------------ Solo
local solo = mon("CYNDAQUIL", 7, 15)
local team = { mon("PIDGEY", 7, 1), solo, mon("SENTRET", 7, 2) }
T.eq(C.find(team, C.id(solo)), 2, "the solo is found by its identity")
T.eq(C.soloFirstHealthy(team, C.id(solo)), 2, "the first healthy Pokemon is the solo")
solo.hp = 0
T.eq(C.soloFirstHealthy(team, C.id(solo)), nil, "a fainted solo: nobody (the battle is lost)")
T.eq(C.soloFirstHealthy(team, "9:0.0.0.0"), false, "no solo in this party: the engine's own answer")
T.eq(C.soloFirstHealthy({ mon("RATTATA", nil, 1) }, C.id(solo)), false, "a foe's party is never the solo's")
solo.hp = 20
local only, half = C.soloPass(team, { 1, 2 }, false, C.id(solo))
local _
T.eq(table.concat(only, ","), "2", "the pass pays the solo alone")
T.eq(half, false, "... not halved")
_, half = C.soloPass(team, { 2 }, true, C.id(solo))
T.eq(half, false, "another's EXP.SHARE does not halve the solo")
solo.item = "EXP_SHARE"
_, half = C.soloPass(team, { 2 }, true, C.id(solo))
T.eq(half, true, "the solo's own EXP.SHARE halves both passes")
T.eq(C.soloPass(team, { 1, 3 }, true, C.id(solo)), nil, "a pass without the solo pays nobody")
local same = C.soloPass(team, { 1 }, false, nil)
T.eq(same[1], 1, "no solo yet: the engine's own pass")

-- ------------------------------------------------------------ Inverse
local chart = { names = { "x" }, matchups = {
  { attacker = "FIRE", defender = "GRASS", multiplier = 20 },
  { attacker = "FIRE", defender = "WATER", multiplier = 5 },
  { attacker = "NORMAL", defender = "GHOST", multiplier = 0 },
  { attacker = "GROUND", defender = "FLYING", multiplier = 0 },
  { attacker = "FIRE", defender = "GRASS", multiplier = 20 },
}, foresightMatchups = { { attacker = "NORMAL", defender = "GHOST", multiplier = 0 } } }
local inv = C.inverseChart(chart)
local function m(a, d)
  for _, row in ipairs(inv.matchups) do
    if row.attacker == a and row.defender == d then return row.multiplier end
  end
  return 10
end
T.eq(m("FIRE", "GRASS"), 5, "x2 becomes x0.5")
T.eq(m("FIRE", "WATER"), 20, "x0.5 becomes x2")
T.eq(m("NORMAL", "GHOST"), 20, "no effect becomes x2")
T.eq(m("GROUND", "FLYING"), 20, "Ground hits Flying x2")
T.eq(#inv.matchups, 4, "each row once")
T.eq(#inv.foresightMatchups, 0, "Foresight changes nothing on the inverse chart")
T.eq(inv.names[1], "x", "the chart's other fields read through")
T.eq(chart.matchups[1].multiplier, 20, "the game's chart is not changed")

-- ------------------------------------------------------------ in the loader
local GameVersion = require("src.core.GameVersion")
local before = GameVersion.get()
GameVersion.set("crystal")
local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local exports = run.loader.exports.gleaming_runs
T.check(type(exports) == "table" and type(exports.challenges) == "table", "the challenges are wired")
T.eq(exports.on("monotype"), false, "no rules: no Monotype")
run.release()
GameVersion.set(before)

T.finish("gleaming_runs challenges")
