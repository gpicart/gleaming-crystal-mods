-- Gleaming Natures on Gold and Silver (docs/dev/gold-silver-plan.md, PR 2):
-- gen1recomp's own loader loads the mod with Gold, Silver or Crystal as the
-- running game, and the nature formula is the same on all three (Gold and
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

local MOD = "mods/gleaming_natures"

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/gleaming_natures/meta.json")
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
  local entry = run.mods.gleaming_natures
  T.check(entry ~= nil and entry.state == "loaded",
    version .. ": the mod loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  local save = { party = {}, boxes = {}, player = { name = "GOLD", id = 1 } }
  run.loader.events:emit("game.ready", { game = { data = data, save = save } })
  local exports = run.loader.exports.gleaming_natures
  T.eq(exports and #exports.NAMES, 25, version .. ": exports the 25 natures")
  local base = data.pokemon.TESTMON.baseStats
  local dvs = { attack = 15, defense = 10, speed = 7, special = 12 }
  local plain = Mon.stats(base, dvs, 50)
  -- Adamant: +Attack, -Special Attack.
  local natured = { attack = 15, defense = 10, speed = 7, special = 12, natUp = 0, natDown = 3 }
  local adamant = Mon.stats(base, natured, 50)
  T.eq(adamant.attack, math.floor(plain.attack * 1.1), version .. ": Adamant raises Attack by a tenth")
  T.eq(adamant.specialAttack, math.floor(plain.specialAttack * 0.9), version .. ": and lowers Special Attack")
  T.eq(adamant.hp, plain.hp, version .. ": HP untouched")
  local maps = { GOLDENROD_FLOWER_SHOP = { objects = {} } }
  local Tea = exports.Tea
  T.check(Tea.apply({ gen2Maps = maps }, version), version .. ": the tea lady goes in the Flower Shop")
  local lady = maps.GOLDENROD_FLOWER_SHOP.objects[1]
  T.eq(lady and (lady.x .. "," .. lady.y), "4,1", version .. ": between the flower boxes")
  T.eq(Tea.version(), version, version .. ": her place follows the game running")
  run.release()
end
GameVersion.set(before)

T.finish("gleaming_natures games")
