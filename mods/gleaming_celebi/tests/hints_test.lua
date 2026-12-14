-- Gleaming Celebi, PR 5: the hints and the debug rows.
--
--   * src/Progress.lua: the stage from the facts, every step of the event
--     in order;
--   * src/Hints.lua: the GUIDE entries and Kris's calls, added to a stand-in
--     of Gleaming Agenda's registry (API 1), shown and due at the right
--     stages; the RECORDS mark (the trip won) and Celebi counted with a
--     stand-in of Gleaming Records;
--   * src/Debug.lua: each jump sets facts whose stage is the one jumped to;
--     the trip cycles; the rows on a stand-in of Gleaming Debug's API;
--   * loaded by gen1recomp's own loader: the exports read the save.
--
-- No ROM: the real hints are the driver's (tests/drivers/hints.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_celebi"
package.path = MOD .. "/?.lua;" .. package.path
local Progress = require("src.Progress")
local Hints = require("src.Hints")
local Debug = require("src.Debug")

-- ------------------------------------------------------------ the stages
local function stage(f) return Progress.stage(f) end
T.eq(stage({ on = false, hof = true }), "off", "option off")
T.eq(stage({ on = true }), "wait", "before the Hall of Fame")
T.eq(stage({ on = true, hof = true }), "ball", "the receptionist has the ball")
T.eq(stage({ on = true, hof = true, gotBall = true, ballInBag = true }), "kurt", "the ball in the bag: to Kurt")
T.eq(stage({ on = true, hof = true, gotBall = true }), "kurt", "Kurt keeps it")
T.eq(stage({ on = true, hof = true, gotBall = true, ballInBag = true, restless = true }), "shrine",
  "handed back, the forest restless: to the shrine")
T.eq(stage({ on = true, hof = true, gotBall = true, seen = true }), "gone", "met at the shrine, not caught")
T.eq(stage({ on = true, hof = true, gotBall = true, seen = true, caught = true }), "again",
  "caught: the shrine again")
T.eq(stage({ on = true, hof = true, gotBall = true, seen = true, caught = true, trip = "lost" }), "again",
  "a lost trip stays open")
T.eq(stage({ on = true, hof = true, gotBall = true, caught = true, trip = "won" }), "done", "the trip won")
T.eq(stage({ on = true, hof = true, caught = true }), "ball", "a traded Celebi before the ball: still the receptionist")
T.check(Progress.atLeast("again", "ball") and not Progress.atLeast("kurt", "again"), "atLeast follows ORDER")
for _, s in ipairs(Progress.ORDER) do T.check(Progress.TEXT[s] ~= nil, "debug text for " .. s) end

-- ------------------------------------------------------------ the agenda
local current, trip = "wait", nil
local deps = {
  stage = function() return current end,
  trip = function() return trip end,
  enabled = function() return true end,
}
local added = {}
local agenda = { API = 1, add = function(spec) added[spec.id] = spec return true end }
T.eq(Hints.agenda(agenda, deps), 4, "two GUIDE entries and two calls")
T.eq(Hints.agenda({ API = 2, add = agenda.add }), 0, "another API: nothing")
local guide, guideAgain = added["gleaming_celebi.guide"], added["gleaming_celebi.guide_again"]
local callBall, callAgain = added["gleaming_celebi.call_ball"], added["gleaming_celebi.call_again"]
T.check(guide and guide.kind == "guide" and guide.title == "Celebi", "GUIDE: Celebi")
T.check(guideAgain and guideAgain.kind == "guide" and guideAgain.title == "The shrine again", "GUIDE: The shrine again")
T.check(callBall and callBall.kind == "call" and callAgain and callAgain.kind == "call", "two calls")
local function shown()
  return (guide.shown() and "C" or "-") .. (guideAgain.shown() and "S" or "-")
    .. (callBall.when() and "c" or "-") .. (callAgain.when() and "s" or "-")
end
local want = { wait = "----", ball = "C-c-", kurt = "C---", shrine = "C---", gone = "C---",
  again = "CS-s", done = "CS--" }
for s, w in pairs(want) do
  current = s
  T.eq(shown(), w, "at " .. s .. ": GUIDE and calls")
end
current, trip = "again", "lost"
T.eq(shown(), "CS--", "the trip tried and lost: no second call")
trip = nil
for _, list in ipairs({ Hints.GUIDE_BALL, Hints.GUIDE_AGAIN, Hints.CALL_BALL, Hints.CALL_AGAIN }) do
  for _, line in ipairs(list) do
    T.check(not line:find("[^%w%s%p]"), "plain text: " .. line:sub(1, 30))
  end
end

-- ------------------------------------------------------------ the records
local marks, counted = {}, {}
local records = {
  addMark = function(m) marks[#marks + 1] = m return true end,
  countEventSpecies = function(id, when) counted[id] = when return true end,
}
T.eq(Hints.records(records, deps), 2, "the mark and Celebi counted")
T.eq(Hints.records({}, deps), 0, "an older Records: nothing")
T.check(marks[1].key == "celebi" and marks[1].label == "Celebi" and marks[1].after == "hoOh",
  "CELEBI after HO-OH")
trip = nil
T.check(not marks[1].met(), "no mark before the trip")
trip = "lost"
T.check(not marks[1].met(), "no mark for a lost trip")
trip = "won"
T.check(marks[1].met(), "the mark once Giovanni is beaten")
T.check(counted.CELEBI == deps.enabled, "Celebi counted while the event is on")

-- ------------------------------------------------------------ the debug rows
-- A jump's plan, read back as the facts main.lua would read.
local function factsOf(plan)
  return {
    on = true, hof = plan.hof,
    gotBall = plan.events[Progress.EVENT_GOT_BALL],
    ballInBag = plan.ball, restless = plan.engine[Progress.ENGINE_RESTLESS],
    seen = plan.celebi, caught = plan.celebi, trip = plan.trip,
  }
end
for _, s in ipairs(Debug.JUMPS) do
  T.eq(Progress.stage(factsOf(Debug.jump(s))), s, "jump to " .. s)
end
T.check(Debug.jump("shrine").events[Progress.EVENT_FOREST_RESTLESS] == true,
  "the shrine's own check (EVENT_FOREST_IS_RESTLESS) is set")
T.eq(Debug.nextTrip(nil), "lost", "trip: none -> lost")
T.eq(Debug.nextTrip("lost"), "won", "lost -> won")
T.eq(Debug.nextTrip("won"), nil, "won -> none")

local page
local api = { addPage = function(p) page = p end, list = function() end }
local applied
Debug.register(api, {
  stage = deps.stage, trip = deps.trip, setTrip = function(v) trip = v end,
  apply = function(plan) applied = plan return true end, places = {}, calls = {}, ring = function() return true end,
})
T.check(page and page.id == "gleaming_celebi" and page.title == "Celebi", "the Celebi tab")
T.check(Debug.add({ label = "Go to the past", action = function() end }), "a later row added")
local labels = {}
for _, r in ipairs(page.rows()) do labels[#labels + 1] = r.label end
T.eq(table.concat(labels, ","), "Event now,Jump to,Trip,Go to,Ring a call,Go to the past", "the rows")
Debug.extra = {}
current = "again"
T.eq(page.rows()[1].value(), "Shrine again", "Event now")
local ctx = { touch = function() end, say = function() end }
trip = "lost"
page.rows()[3].action(ctx)
T.eq(trip, "won", "A on Trip cycles it")
T.eq(applied, nil, "nothing applied without a pick")

-- ------------------------------------------------------------ in the loader
local GameVersion = require("src.core.GameVersion")
local before = GameVersion.get()
GameVersion.set("crystal")
local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local exports = run.loader.exports.gleaming_celebi
T.check(type(exports) == "table" and type(exports.stage) == "function", "stage() is exported")
local save = { hallOfFame = { entered = true, count = 1, teams = {} }, pokedex = { seen = {}, caught = {} } }
T.eq(exports.stage(save), "ball", "a save after the Hall of Fame: the receptionist")
save.pokedex.caught.CELEBI = true
T.eq(exports.facts(save).caught, true, "a Celebi in the Pokedex counts as caught")
T.eq(exports.trip(), nil, "no trip yet")
exports.setTrip("won")
T.eq(exports.trip(), "won", "the trip kept in the mod's save")
exports.setTrip(nil)
run.loader.modOptions = run.loader.modOptions or {}
run.loader.modOptions.gleaming_celebi = { celebi = false }
T.eq(exports.stage(save), "off", "CELEBI EVENT off")
run.release()
GameVersion.set(before)

T.finish("gleaming_celebi hints")
