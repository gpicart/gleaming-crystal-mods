-- Gleaming EVs on Gold and Silver (docs/dev/gold-silver-plan.md, PR 2):
-- gen1recomp's own loader loads the mod with Gold, Silver or Crystal as the
-- running game, and the EV formula is the same on all three (Gold and
-- Silver share Crystal's Gen 2 modules).  No ROM: the real games are the
-- drivers' (tests/drivers/*.lua with VERSION=gold or silver).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local ModTargets = require("src.mods.ModTargets")
local Mon = require("src.battle.gen2.Mon")

local MOD = "mods/gleaming_evs"

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_evs/meta.json")
local games, unknown = ModTargets.normalize(manifest.games)
T.eq(table.concat(games, ","), "gold,silver,crystal", "the manifest names Gold, Silver and Crystal")
T.eq(#unknown, 0, "every game it names is one gen1recomp knows")
T.eq(table.concat(listing.games, ","), table.concat(manifest.games, ","), "the index listing names the same games")

local before = GameVersion.get()
for _, version in ipairs({ "gold", "silver", "crystal" }) do
  GameVersion.set(version)
  local data = T.fixtures.fresh()
  data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
    growthRate = "MEDIUM_FAST", dex = 1,
    baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
  local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
  local entry = run.mods.gleaming_evs
  T.check(entry ~= nil and entry.state == "loaded",
    version .. ": the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  local exports = run.loader.exports.gleaming_evs
  T.eq(exports and (exports.MAX .. "/" .. exports.TOTAL), "252/510", version .. ": exports MAX and TOTAL")
  local base = data.pokemon.TESTMON.baseStats
  local dvs = { attack = 15, defense = 10, speed = 7, special = 12 }
  local s = Mon.stats(base, dvs, 100,
    { hp = 0, attack = 0, defense = 0, speed = 0, specialAttack = 252, specialDefense = 0 })
  T.eq(s.specialAttack - s.specialDefense, 63, version .. ": Special Attack trained apart from Special Defense")
  run.release()
end
GameVersion.set(before)

T.finish("gleaming_evs games")
