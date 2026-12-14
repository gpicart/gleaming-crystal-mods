-- Gleaming Runs, PR 1: the rules and the screen's arithmetic.
--
--   * src/Rules.lua: defaults, forced values (Hardcore holds the Nuzlocke,
--     All holds the starter, TYPE and SEED only where they apply), the
--     locks of the other mods, on(), the seed's digits;
--   * src/Screen.lua: the rows shown, a step on each, a held row that does
--     not step;
--   * loaded by gen1recomp's own loader: the exports read the save's bucket.
--
-- No ROM: the screen in the game is the driver's (tests/drivers/rules_screen.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")

local MOD = "mods/gleaming_runs"
package.path = MOD .. "/?.lua;" .. package.path
local Rules = require("src.Rules")
local Screen = require("src.Screen")

-- ------------------------------------------------------------ the rules
local d = Rules.normalize(nil)
T.eq(d.nuzlocke, false, "no Nuzlocke by default")
T.eq(d.challenge, "off", "no challenge by default")
T.eq(d.randomizer, "off", "no randomizer by default")
T.eq(d.starter, "classic", "Classic starter by default")
T.eq(d.type, nil, "no type without Monotype")
T.eq(d.seed, nil, "no seed without the randomizer")
T.eq(#Rules.TYPES, 17, "Gold, Silver and Crystal's 17 types")

local h = Rules.normalize({ challenge = "hardcore", nuzlocke = false })
T.eq(h.nuzlocke, true, "Hardcore holds the Nuzlocke on")
T.eq(Rules.on(h, "noItems"), true, "Hardcore counts as No Items")
T.eq(Rules.on(h, "hardcore"), true, "Hardcore is on")
T.eq(Rules.heldBy(h, {}, "nuzlocke"), "hardcore", "the Nuzlocke row is held by Hardcore")

local a = Rules.normalize({ randomizer = "all", starter = "any", seed = 123456 })
T.eq(a.starter, "classic", "All holds the starter at Classic")
T.eq(a.seed, 99999, "the seed is clamped to five digits")
T.eq(Rules.heldBy(a, {}, "starter"), "all", "the Starter row is held by All")

local m = Rules.normalize({ challenge = "monotype", type = "FIRE" })
T.eq(m.type, "FIRE", "Monotype keeps its type")
T.eq(Rules.normalize({ challenge = "monotype", type = "FAIRY" }).type, "NORMAL", "no Fairy: NORMAL")
T.eq(Rules.normalize({ challenge = "nonsense" }).challenge, "off", "an unknown challenge is off")

local locked = Rules.normalize({ nuzlocke = true, challenge = "solo", randomizer = "wild", seed = 5, starter = "any" },
  { nuzlocke = "nuzlocke", starter = "starter_picker" })
T.eq(locked.nuzlocke, false, "Stone696's Nuzlocke holds ours off")
T.eq(locked.challenge, "off", "... and the challenges")
T.eq(locked.randomizer, "off", "... and the randomizer")
T.eq(locked.starter, "classic", "Starter Picker holds the starter")
T.eq(Rules.heldBy(locked, { nuzlocke = "nuzlocke" }, "challenge"), "nuzlocke", "held by the other mod")

T.eq(Rules.on(nil, "nuzlocke"), false, "no rules: nothing on")
T.eq(Rules.on({ challenge = "off" }, "off"), false, "off is never a rule")
T.eq(Rules.step(Rules.CHALLENGES, "off", -1), "inverse", "left wraps to the last")
T.eq(Rules.label(Rules.CHALLENGES, "noItems"), "NO ITEMS", "a value's label")
T.eq(Rules.seedText(42), "00042", "five digits")
T.eq(Rules.seedDigit(42, 5, 1), 43, "the last digit up")
T.eq(Rules.seedDigit(42, 4, -1), 32, "a digit down")
T.eq(Rules.seedDigit(9, 5, 1), 0, "9 wraps to 0")
T.eq(table.concat(Rules.summary({ nuzlocke = true, challenge = "monotype", type = "FIRE", randomizer = "wild",
  seed = 7, starter = "any" }), ","), "NUZLOCKE,MONOTYPE FIRE,WILD 00007,ANY STARTER", "the summary")

-- ------------------------------------------------------------ the screen
T.eq(table.concat(Screen.keys(d), ","), "nuzlocke,challenge,randomizer,starter", "four rows by default")
local r = Screen.stepRule(d, {}, "challenge", 1)
T.eq(r.challenge, "monotype", "CHALLENGE steps to MONOTYPE")
T.eq(table.concat(Screen.keys(r), ","), "nuzlocke,challenge,type,randomizer,starter", "TYPE under Monotype")
r = Screen.stepRule(r, {}, "randomizer", 1, function() return 4242 end)
T.eq(r.seed, 4242, "the randomizer rolls a seed")
T.eq(table.concat(Screen.keys(r), ","), "nuzlocke,challenge,type,randomizer,seed,starter", "SEED with it")
T.eq(Screen.valueText(r, "seed"), "04242", "the seed's text")
T.eq(Screen.valueText(r, "seed", 2, true), "0 242", "the edited digit blinks")
r = Screen.stepRule(r, {}, "randomizer", -1)
T.eq(r.randomizer, "off", "back to off")
r = Screen.stepRule(r, {}, "randomizer", 1, function() return 1 end)
T.eq(r.seed, 4242, "the seed is kept while its row is hidden")
local hc = Screen.stepRule(Rules.normalize({ challenge = "hardcore" }), {}, "nuzlocke", 1)
T.eq(hc.nuzlocke, true, "a held row does not step")

-- ------------------------------------------------------------ in the loader
local GameVersion = require("src.core.GameVersion")
local before = GameVersion.get()
GameVersion.set("crystal")
local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
local exports = run.loader.exports.gleaming_runs
T.check(type(exports) == "table" and type(exports.rules) == "function", "rules() is exported")
T.eq(exports.rules(), nil, "a save without rules: nil")
T.eq(exports.on("nuzlocke"), false, "... and nothing on")
T.eq(exports.seed(), nil, "no seed")
T.eq(next(exports.completed()), nil, "nothing completed")
run.release()
GameVersion.set(before)

T.finish("gleaming_runs rules")
