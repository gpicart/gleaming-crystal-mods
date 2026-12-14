-- Gleaming Comforts on Gold and Silver: gen1recomp's own loader loads the mod
-- with Gold, Silver or Crystal as the running game; every comfort reads the
-- game's own scripts, maps and items through the Gen 2 modules the three
-- games share (the Pokemon Center's nurse, Ilex Forest's Headbutt man, the
-- gift scripts).  No ROM: the real games are the drivers'
-- (tests/drivers/*.lua with VERSION=gold or silver).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local ModTargets = require("src.mods.ModTargets")

local MOD = "mods/gleaming_comforts"

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_comforts/meta.json")
local games, unknown = ModTargets.normalize(manifest.games)
T.eq(table.concat(games, ","), "gold,silver,crystal", "the manifest names Gold, Silver and Crystal")
T.eq(#unknown, 0, "every game it names is one gen1recomp knows")
T.eq(table.concat(listing.games, ","), table.concat(manifest.games, ","), "the index listing names the same games")

local before = GameVersion.get()
for _, version in ipairs({ "gold", "silver", "crystal" }) do
  GameVersion.set(version)
  local run = T.sdk.loadMods({ MOD }, { data = T.fixtures.fresh(), generation = 2 })
  local entry = run.mods.gleaming_comforts
  T.check(entry ~= nil and entry.state == "loaded",
    version .. ": the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  local exports = run.loader.exports.gleaming_comforts
  T.check(type(exports) == "table" and exports.GiftsToPc ~= nil and exports.treeMallet ~= nil,
    version .. ": GIFTS TO PC and the TREE MALLET are exported")
  run.release()
end
GameVersion.set(before)

T.finish("gleaming_comforts games")
