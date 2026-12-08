-- The TRAINER AI option and the level a battle is played at (src/Level.lua,
-- main.lua), on gen1recomp's real hook chain through FakeMod.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_ai/tests/FakeMod.lua")
local Level = require("mods.gleaming_ai.src.Level")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

-- Level by itself.
check(Level.normalize("sharp") == "sharp", "sharp stays sharp")
check(Level.normalize(nil) == Level.DEFAULT, "nothing stored reads as the default")
check(Level.normalize("hard") == Level.DEFAULT, "an unknown value reads as the default")
check(Level.DEFAULT == "improved", "IMPROVED is the default")
check(Level.atLeast("sharp", "improved") and not Level.atLeast("crystal", "improved"), "the levels are ordered")

local trainer = { trainer = { class = 1 } }
check(Level.of(trainer, "crystal") == "crystal", "CRYSTAL plays a trainer as Crystal")
check(Level.of(trainer, "sharp") == "sharp", "SHARP plays a trainer as SHARP")
check(Level.of({ wild = true }, "sharp") == "crystal", "a wild Pokemon keeps Crystal's AI")
check(Level.of({}, "sharp") == "crystal", "a battle with no trainer keeps Crystal's AI")
check(Level.of({ trainer = {}, inBattleTowerBattle = true }, "sharp") == "crystal",
  "the Battle Tower keeps Crystal's AI")
check(Level.of({ trainer = {}, link = true }, "sharp") == "crystal", "a link battle keeps Crystal's AI")
check(Level.of(trainer, "crystal", { function() return "sharp" end }) == "sharp", "a request raises the level")
check(Level.of(trainer, "sharp", { function() return "crystal" end }) == "sharp", "a request never lowers it")
check(Level.of(trainer, "improved", { function() error("boom") end, function() return "nonsense" end })
  == "improved", "a broken or unknown request is ignored")
check(Level.of({ wild = true }, "crystal", { function() return "sharp" end }) == "crystal",
  "a request does not reach a wild battle")

-- main.lua: the option row and the exports.
local mod = FakeMod.new()
local rows
local define = mod.options.define
mod.options.define = function(self, r) rows = r return define(self, r) end
dofile("mods/gleaming_ai/main.lua")(mod)
check(rows and #rows == 1 and rows[1].key == "trainerAi" and rows[1].label == "TRAINER AI",
  "one option row, TRAINER AI")
local labels = {}
for _, c in ipairs(rows and rows[1].choices or {}) do labels[#labels + 1] = c[1] .. "=" .. c[2] end
check(table.concat(labels, ",") == "CRYSTAL=crystal,IMPROVED=improved,SHARP=sharp",
  "its choices are CRYSTAL, IMPROVED and SHARP (%s)", table.concat(labels, ","))
local ex = mod.exports
check(ex.chosen() == "improved", "nothing chosen yet: IMPROVED")
mod.options:set("trainerAi", "crystal")
check(ex.chosen() == "crystal" and ex.level(trainer) == "crystal", "the player's choice applies at once")
ex.request(function(b) return b.hard and "sharp" or nil end)
check(ex.level({ trainer = {}, hard = true }) == "sharp", "a request through exports raises one battle")
check(ex.level(trainer) == "crystal", "and only the battles it asks for")
check(ex.LEVELS.SHARP == "sharp", "the level ids are exported")

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("level_test: %d checks passed"):format(checks))
