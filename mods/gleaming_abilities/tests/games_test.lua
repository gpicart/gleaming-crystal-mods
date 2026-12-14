-- Gleaming Abilities on Gold and Silver (docs/dev/gold-silver-plan.md,
-- PR 2): gen1recomp's own loader loads the mod with Gold, Silver or Crystal
-- as the running game, and a Pokemon gets its ability the same way on all
-- three (Gold and Silver share Crystal's Gen 2 modules).  No ROM: the real
-- games are the drivers' (tests/drivers/*.lua with VERSION=gold or silver).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local ModTargets = require("src.mods.ModTargets")
local Mon = require("src.battle.gen2.Mon")

local MOD = "mods/gleaming_abilities"

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_abilities/meta.json")
local games, unknown = ModTargets.normalize(manifest.games)
T.eq(table.concat(games, ","), "gold,silver,crystal", "the manifest names Gold, Silver and Crystal")
T.eq(#unknown, 0, "every game it names is one gen1recomp knows")
T.eq(table.concat(listing.games, ","), table.concat(manifest.games, ","), "the index listing names the same games")

local before = GameVersion.get()
for _, version in ipairs({ "gold", "silver", "crystal" }) do
  GameVersion.set(version)
  local data = T.fixtures.fresh()
  data.pokemon.GYARADOS = { id = "GYARADOS", name = "GYARADOS", types = { "WATER", "FLYING" },
    growthRate = "SLOW", dex = 130, baseExp = 214, eggGroups = { "WATER_2", "DRAGON" }, genderRatio = 127,
    eggSteps = 5, evolutions = {}, learnset = {}, eggMoves = {},
    baseStats = { hp = 95, attack = 125, defense = 79, speed = 81, specialAttack = 60, specialDefense = 100 } }
  local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
  local entry = run.mods.gleaming_abilities
  T.check(entry ~= nil and entry.state == "loaded",
    version .. ": the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  local exports = run.loader.exports.gleaming_abilities
  T.check(exports ~= nil, version .. ": exports are there")
  if exports then
    T.eq(exports.on(), true, version .. ": ABILITIES is ON by default")
    local mon = Mon.new(data, "GYARADOS", 30, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
    T.eq(exports.of(mon), "INTIMIDATE", version .. ": a Gyarados has Intimidate")
  end
  run.release()
end
GameVersion.set(before)

T.finish("gleaming_abilities games")
