-- Gleaming Scaling on Gold and Silver (docs/dev/gold-silver-ai-plan.md,
-- PR 2): gen1recomp's own loader loads the mod with Gold, Silver or Crystal
-- as the running game, and WILD SCALING knows Gold's and Silver's Ho-Oh and
-- Lugia rows (40 and 70) besides Crystal's (60).  No ROM: the real games
-- are the driver's (tests/drivers/scaling.lua with VERSION=gold or silver).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local ModTargets = require("src.mods.ModTargets")
local Scaling = require("mods.gleaming_scaling.src.Scaling")

local MOD = "mods/gleaming_scaling"

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_scaling/meta.json")
local games, unknown = ModTargets.normalize(manifest.games)
T.eq(table.concat(games, ","), "gold,silver,crystal", "the manifest names Gold, Silver and Crystal")
T.eq(#unknown, 0, "every game it names is one gen1recomp knows")
T.eq(table.concat(listing.games, ","), table.concat(manifest.games, ","), "the index listing names the same games")

for _, species in ipairs({ "HO_OH", "LUGIA" }) do
  for _, level in ipairs({ 40, 60, 70 }) do
    T.check(Scaling.isScripted(species, level), species .. " " .. level .. " is raised")
  end
  T.check(not Scaling.isScripted(species, 50), species .. " 50 is not a row of any of the three games")
end

local before = GameVersion.get()
for _, version in ipairs({ "gold", "silver", "crystal" }) do
  GameVersion.set(version)
  local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
  local entry = run.mods.gleaming_scaling
  T.check(entry ~= nil and entry.state == "loaded",
    version .. ": the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  local exports = run.loader.exports.gleaming_scaling
  T.check(exports ~= nil and type(exports.mode) == "function", version .. ": exports mode")
  run.release()
end
GameVersion.set(before)

T.finish("gleaming_scaling games")
