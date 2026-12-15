-- Gleaming Difficulty: the bosses' bags on HARD and ULTRA
-- (docs/dev/boss-bags-plan.md, PR 1): src/Bag.lua's rules, and main.lua's
-- `battle.started` listener and exports on a fake mod (tests/FakeMod.lua).
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_difficulty/tests/FakeMod.lua")
local Bag = require("mods.gleaming_difficulty.src.Bag")
local Debug = require("mods.gleaming_difficulty.src.Debug")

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
local function text(items) return table.concat(items, ",") end
local function filled(items, ctx)
  local copy = {}
  for i, id in ipairs(items) do copy[i] = id end
  Bag.fill(copy, ctx)
  return text(copy)
end

-- ------------------------------------------------------------ the potion

eq(Bag.potionFor(12), "SUPER_POTION", "level 12: Super Potion")
eq(Bag.potionFor(19), "SUPER_POTION", "level 19: still Super")
eq(Bag.potionFor(20), "HYPER_POTION", "level 20: Hyper")
eq(Bag.potionFor(39), "HYPER_POTION", "level 39: still Hyper")
eq(Bag.potionFor(40), "MAX_POTION", "level 40: Max")
eq(Bag.potionFor(54), "MAX_POTION", "level 54: still Max")
eq(Bag.potionFor(55), "FULL_RESTORE", "level 55: Full Restore")
eq(Bag.potionFor(100), "FULL_RESTORE", "level 100: Full Restore")

-- ------------------------------------------------------------ how many

eq(Bag.heals("normal", 8), 0, "NORMAL: none")
eq(Bag.heals(nil, 8), 0, "no option: none")
eq(Bag.heals("hard", 0), 1, "HARD, no badge: 1")
eq(Bag.heals("hard", 4), 1, "HARD, 4 badges: 1")
eq(Bag.heals("hard", 5), 2, "HARD, 5 badges: 2")
eq(Bag.heals("hard", 16), 2, "HARD, 16 badges: 2")
eq(Bag.heals("ultra", 0), 2, "ULTRA, no badge: 2")
eq(Bag.heals("ultra", 5), 3, "ULTRA, 5 badges: 3")

-- ------------------------------------------------------------ the fill

eq(filled({}, { difficulty = "normal", badges = 3, top = 25 }), "", "NORMAL: Falkner's empty bag stays empty")
eq(filled({ "HYPER_POTION" }, { difficulty = "normal", badges = 8, top = 60 }), "HYPER_POTION",
  "NORMAL: Crystal's bag as it is, never lifted")
eq(filled({}, { difficulty = "hard", badges = 0, top = 13 }), "SUPER_POTION", "HARD Falkner: one Super Potion")
eq(filled({}, { difficulty = "ultra", badges = 0, top = 13 }), "SUPER_POTION,SUPER_POTION", "ULTRA Falkner: two")
eq(filled({}, { difficulty = "hard", badges = 3, top = 25 }), "HYPER_POTION", "HARD Morty: one Hyper Potion")
eq(filled({ "HYPER_POTION" }, { difficulty = "hard", badges = 4, top = 31 }), "HYPER_POTION",
  "HARD Jasmine, 4 badges: her Hyper Potion is the heal")
eq(filled({ "HYPER_POTION" }, { difficulty = "hard", badges = 5, top = 31 }), "HYPER_POTION,HYPER_POTION",
  "HARD Pryce after 5 badges: one more")
eq(filled({ "FULL_HEAL" }, { difficulty = "hard", badges = 4, top = 30 }), "FULL_HEAL,HYPER_POTION",
  "HARD Chuck: a Full Heal is not a heal, it stays")
eq(filled({ "FULL_HEAL", "HYPER_POTION" }, { difficulty = "hard", badges = 7, top = 41 }),
  "FULL_HEAL,MAX_POTION,MAX_POTION", "HARD Clair at 41: Hyper lifted to Max, one more")
eq(filled({ "MAX_POTION" }, { difficulty = "hard", badges = 8, top = 50 }), "MAX_POTION,MAX_POTION",
  "HARD Will: Max and one more")
eq(filled({ "FULL_RESTORE" }, { difficulty = "hard", badges = 8, top = 40 }), "FULL_RESTORE,MAX_POTION",
  "a better potion is never lowered")
eq(filled({ "FULL_RESTORE", "FULL_RESTORE" }, { difficulty = "hard", badges = 16, top = 81 }),
  "FULL_RESTORE,FULL_RESTORE", "HARD Red: his two Full Restores stay two")
eq(filled({ "FULL_RESTORE", "FULL_RESTORE" }, { difficulty = "ultra", badges = 16, top = 81 }),
  "FULL_RESTORE,FULL_RESTORE,FULL_RESTORE", "ULTRA Red: three")
eq(filled({ "DIRE_HIT" }, { difficulty = "hard", badges = 10, top = 38 }), "DIRE_HIT,HYPER_POTION,HYPER_POTION",
  "HARD Janine: her Dire Hit stays, two heals")
eq(filled({ "POTION" }, { difficulty = "hard", badges = 0, top = 10 }), "SUPER_POTION", "a Potion lifted to Super")

-- Cap and Laser: their own bag.
eq(filled({ "HYPER_POTION" }, { difficulty = "hard", badges = 6, top = 40, ownBag = true }), "HYPER_POTION",
  "HARD own bag: as written")
eq(filled({ "HYPER_POTION" }, { difficulty = "ultra", badges = 6, top = 40, ownBag = true }),
  "HYPER_POTION,HYPER_POTION", "ULTRA own bag: one more of its heal")
eq(filled({ "FULL_HEAL", "SUPER_POTION", "HYPER_POTION" },
  { difficulty = "ultra", badges = 6, top = 30, ownBag = true }),
  "FULL_HEAL,SUPER_POTION,HYPER_POTION,HYPER_POTION", "ULTRA own bag: its best heal")
eq(filled({}, { difficulty = "ultra", badges = 1, top = 15, ownBag = true }), "SUPER_POTION",
  "ULTRA own bag with no heal: the level's potion")
eq(filled({ "POTION" }, { difficulty = "normal", badges = 1, top = 15, ownBag = true }), "POTION", "NORMAL own bag")

eq(Bag.topLevel({ { level = 12 }, { level = 15 }, "x" }), 15, "top level")
eq(Bag.topLevel(nil), 0, "no party")

-- ------------------------------------------------------------ the debug line

eq(Debug.bagText({ "MAX_POTION", "FULL_HEAL", "MAX_POTION" }), "Max Potion x2, Full Heal", "debug: bag in one line")
eq(Debug.bagText({}), "-", "debug: empty bag")

-- ------------------------------------------------------------ main.lua

local fakeAi = { LEVELS = { SHARP = "sharp" }, request = function() end }
local fakeEvs = { set = function() end }
local mod = FakeMod.new({ gleaming_ai = fakeAi, gleaming_evs = fakeEvs })
dofile("mods/gleaming_difficulty/main.lua")(mod)
local save = { player = { badges = { ZEPHYR = true, HIVE = true, PLAIN = true, FOG = true, STORM = true } } }
local classes = { FALKNER = { items = {} }, JASMINE = { items = { "HYPER_POTION" } } }
mod.events:emit("game.ready", { game = { data = { trainers = { classes = classes } }, save = save } })

check(mod.exports.Bag == Bag, "exports.Bag")
check(mod.exports.Difficulty.OWN_BAG_CLASSES == Bag.OWN_BAG_CLASSES, "Difficulty.OWN_BAG_CLASSES is Bag's")
check(mod.exports.OWN_BAG_CLASSES == Bag.OWN_BAG_CLASSES, "exports.OWN_BAG_CLASSES")

local function battle(classId, memberId, items, party, kind)
  local trainer = { classId = classId, memberId = memberId, items = items }
  mod.events:emit("battle.started", { kind = kind or "trainer", trainer = trainer,
    battle = { enemyParty = party or { { level = 30 } } } })
  return text(trainer.items or {})
end

eq(battle("JASMINE", "JASMINE_1", { "HYPER_POTION" }), "HYPER_POTION", "NORMAL (default): Crystal's bag")
mod.options:set("difficulty", "hard")
eq(battle("JASMINE", "JASMINE_1", { "HYPER_POTION" }), "HYPER_POTION,HYPER_POTION", "HARD, 5 badges: two heals")
eq(battle("YOUNGSTER", "YOUNGSTER_JOEY", {}), "", "an ordinary trainer keeps Crystal's empty bag")
eq(battle("RIVAL1", "RIVAL1_1_CHIKORITA", {}), "", "the rival's first battle untouched")
eq(battle("RIVAL1", "RIVAL1_2_CHIKORITA", {}, { { level = 18 } }), "SUPER_POTION,SUPER_POTION", "the rival's second")
eq(battle("FALKNER", 3, {}), "", "the Battle Tower (no member id) untouched")
eq(battle("FALKNER", "FALKNER_1", nil, { { level = 13 } }), "SUPER_POTION,SUPER_POTION", "a missing bag gets one")
eq(battle("JASMINE", "JASMINE_1", {}, nil, "wild"), "", "a wild battle: nothing")
check(#classes.JASMINE.items == 1, "the class record keeps Crystal's bag")
mod.exports.Difficulty.OWN_BAG_CLASSES.CAP = true
mod.exports.Difficulty.BOSS_CLASSES.CAP = true
eq(battle("CAP", "CAP3", { "SUPER_POTION" }), "SUPER_POTION", "HARD Cap: his own bag")
mod.options:set("difficulty", "ultra")
eq(battle("CAP", "CAP3", { "SUPER_POTION" }), "SUPER_POTION,SUPER_POTION", "ULTRA Cap: one more")
Bag.OWN_BAG_CLASSES.CAP = nil
mod.exports.Difficulty.BOSS_CLASSES.CAP = nil

print(("bag_test: %d checks, %d failures"):format(checks, failures))
if failures > 0 then os.exit(1) end
