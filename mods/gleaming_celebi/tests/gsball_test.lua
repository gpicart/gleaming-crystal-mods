-- Gleaming Celebi, PR 1: the GS Ball unlocked after the Hall of Fame.
--
--   * src/GsBall.lua answers BATTLETOWERACTION_GSBALL with GS_BALL_AVAILABLE
--     only with the option on and the Hall of Fame entered, and leaves every
--     other action to the engine;
--   * its numbers are gen1recomp's own (BattleTower.ACTIONS.GSBALL,
--     BattleTower.GS_BALL_AVAILABLE);
--   * loaded by gen1recomp's own loader, the mod wraps the special the
--     script VM dispatches on: a new game before the Hall of Fame still hears
--     Crystal's "nothing", after it the ball; the option off silences it;
--     another action (the Battle Tower's own) reaches the engine untouched;
--   * the manifest plays Crystal only and declares the conflict with
--     gmarcs_gen2_celebi_time_travel, as its index listing does.
--
-- No ROM: the real receptionist, Kurt and the shrine are the driver's
-- (tests/drivers/gsball.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local BattleTower = require("src.core.gen2.BattleTower")

local MOD = "mods/gleaming_celebi"
package.path = MOD .. "/?.lua;" .. package.path
local GsBall = require("src.GsBall")

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

-- ------------------------------------------------------------ the decision
T.eq(GsBall.ACTION, BattleTower.ACTIONS.GSBALL, "the action is gen1recomp's BattleTower.ACTIONS.GSBALL")
T.eq(GsBall.AVAILABLE, BattleTower.GS_BALL_AVAILABLE, "the answer is gen1recomp's GS_BALL_AVAILABLE")

local A = GsBall.ACTION
T.eq(GsBall.answer(A, { on = true, hallOfFame = true }), GsBall.AVAILABLE, "on, after the Hall of Fame: the ball")
T.eq(GsBall.answer(A, { on = true, hallOfFame = false }), nil, "before the Hall of Fame: Crystal's own answer")
T.eq(GsBall.answer(A, { on = false, hallOfFame = true }), nil, "option off: Crystal's own answer")
T.eq(GsBall.answer(A, {}), nil, "no state at all: Crystal's own answer")
T.eq(GsBall.answer(nil, { on = true, hallOfFame = true }), nil, "no action: the engine's")
for id = 0, 0x1f do
  if id ~= A then
    T.eq(GsBall.answer(id, { on = true, hallOfFame = true }), nil, ("action %d is the engine's"):format(id))
  end
end
T.eq(GsBall.answer(7, { on = true, hallOfFame = true, ACTION = 7, AVAILABLE = 3 }), 3,
  "the engine's numbers win when given")

-- ------------------------------------------------------------ the manifest
local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_celebi/meta.json")
T.eq(table.concat(manifest.games, ","), "crystal", "Crystal only: Gold and Silver have no GS Ball event")
T.eq(table.concat(listing.games, ","), "crystal", "the index listing says the same")
T.eq(table.concat(manifest.conflicts, ","), "gmarcs_gen2_celebi_time_travel",
  "declares the conflict with Gmarc's Celebi time travel")
T.eq(table.concat(manifest.permissions, ","), "engine_internals", "wraps one engine function, so engine_internals")
local tagged = false
for _, tag in ipairs(listing.tags) do tagged = tagged or tag == "pack-collector" end
T.check(tagged, "tagged pack-collector: a member of Collector")

-- ------------------------------------------------------------ in the loader
local GameVersion = require("src.core.GameVersion")
local before = GameVersion.get()
GameVersion.set("crystal")
local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local entry = run.mods.gleaming_celebi
T.check(entry ~= nil and entry.state == "loaded",
  "the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
local exports = run.loader.exports.gleaming_celebi
T.check(type(exports) == "table" and type(exports.gsBallOpen) == "function", "gsBallOpen() is exported")
T.check(exports.enabled() == true, "CELEBI EVENT is on by default")

local Specials = require("src.script.gen2.Specials")
local Vm = require("src.script.gen2.Vm")
T.check(Vm.SPECIALS == Specials.ALL, "the VM dispatches on the table the mod wraps")

local save = { crystal = {} }
local function ask(action)
  local vm = { scriptVar = action, specials = { save = function() return save end } }
  Vm.SPECIALS.BattleTowerAction(vm)
  return vm.scriptVar
end
T.eq(ask(A), 0, "a new game: the receptionist hears nothing")
T.check(exports.gsBallOpen(save) == false, "gsBallOpen: closed before the Hall of Fame")
save.hallOfFame = { entered = true, count = 1, teams = {} }
T.eq(ask(A), BattleTower.GS_BALL_AVAILABLE, "after the Hall of Fame: the ball is offered")
T.check(exports.gsBallOpen(save) == true, "gsBallOpen: open after the Hall of Fame")

-- Another action still runs the engine's own arm.
save.battleTower = nil
ask(BattleTower.ACTIONS.SET_EXPLANATION_READ)
T.check(BattleTower.saveFileFlag(save, BattleTower.SAVEFILE_EXPLANATION) == BattleTower.SAVEFILE_EXPLANATION,
  "another action (SET_EXPLANATION_READ) reaches the engine")

local rows = run.loader.optionSchemas and run.loader.optionSchemas.gleaming_celebi or {}
local labels = {}
for _, row in ipairs(rows) do labels[#labels + 1] = tostring(row.label) end
T.eq(table.concat(labels, ","), "CELEBI EVENT", "one option row, CELEBI EVENT")
run.loader.modOptions = run.loader.modOptions or {}
run.loader.modOptions.gleaming_celebi = { celebi = false }
T.check(exports.enabled() == false, "the player's choice applies at once")
T.eq(ask(A), 0, "CELEBI EVENT off: silent again")
T.check(exports.gsBallOpen(save) == false, "gsBallOpen: closed with the option off")

run.release()
GameVersion.set(before)

T.finish("gleaming_celebi gsball")
