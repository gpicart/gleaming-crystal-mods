-- Gleaming Difficulty on Gold and Silver (docs/dev/gold-silver-ai-plan.md,
-- PR 4): gen1recomp's own loader loads the mod, with Gleaming AI and
-- Gleaming EVs, with Gold, Silver or Crystal as the running game.  No ROM:
-- the real games are tests/drivers/difficulty.lua's and
-- tools/boss_report.sh's (VERSION=gold or silver).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local ModTargets = require("src.mods.ModTargets")

local MOD = "mods/gleaming_difficulty"

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_difficulty/meta.json")
local games, unknown = ModTargets.normalize(manifest.games)
T.eq(table.concat(games, ","), "gold,silver,crystal", "the manifest names Gold, Silver and Crystal")
T.eq(#unknown, 0, "every game it names is one gen1recomp knows")
T.eq(table.concat(listing.games, ","), table.concat(manifest.games, ","), "the index listing names the same games")
for _, dep in ipairs({ "gleaming_ai", "gleaming_evs" }) do
  local depManifest = readJson("mods/" .. dep .. "/manifest.json")
  T.eq(table.concat(depManifest.games, ","), "gold,silver,crystal", dep .. " (needed) runs on the same games")
end

local before = GameVersion.get()
for _, version in ipairs({ "gold", "silver", "crystal" }) do
  GameVersion.set(version)
  local run = T.sdk.loadMods({ "mods/gleaming_ai", "mods/gleaming_evs", MOD },
    { data = T.fixtures.fresh(), generation = 2 })
  local entry = run.mods.gleaming_difficulty
  T.check(entry ~= nil and entry.state == "loaded",
    version .. ": the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  run.release()
end
GameVersion.set(before)

T.finish("gleaming_difficulty games")
