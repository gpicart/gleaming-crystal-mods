-- Gleaming AI on Gold and Silver (docs/dev/gold-silver-ai-plan.md, PR 1):
-- gen1recomp's own loader loads the mod with Gold, Silver or Crystal as the
-- running game, and TRAINER AI names the game's own AI after it (CRYSTAL on
-- Crystal, ORIGINAL on Gold and Silver; the value stays "crystal").  No
-- ROM: the real games are the drivers' (tests/drivers/debug.lua and
-- tools/ai_report.sh with VERSION=gold or silver).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local ModTargets = require("src.mods.ModTargets")
local Level = require("mods.gleaming_ai.src.Level")

local MOD = "mods/gleaming_ai"

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_ai/meta.json")
local games, unknown = ModTargets.normalize(manifest.games)
T.eq(table.concat(games, ","), "gold,silver,crystal", "the manifest names Gold, Silver and Crystal")
T.eq(#unknown, 0, "every game it names is one gen1recomp knows")
T.eq(table.concat(listing.games, ","), table.concat(manifest.games, ","), "the index listing names the same games")

T.eq(Level.originalLabel("gold"), "ORIGINAL", "Gold: ORIGINAL")
T.eq(Level.originalLabel("silver"), "ORIGINAL", "Silver: ORIGINAL")
T.eq(Level.originalLabel("crystal"), "CRYSTAL", "Crystal: CRYSTAL")
T.eq(Level.originalLabel(nil), "CRYSTAL", "unknown: CRYSTAL")

local before = GameVersion.get()
for _, version in ipairs({ "gold", "silver", "crystal" }) do
  GameVersion.set(version)
  local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
  local entry = run.mods.gleaming_ai
  T.check(entry ~= nil and entry.state == "loaded",
    version .. ": the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  local exports = run.loader.exports.gleaming_ai
  T.eq(exports and exports.LEVELS and exports.LEVELS.CRYSTAL, "crystal",
    version .. ": the game's own AI is still \"crystal\"")
  T.eq(exports and exports.chosen and exports.chosen(), "improved", version .. ": IMPROVED by default")
  run.release()
end
GameVersion.set(before)

T.finish("gleaming_ai games")
