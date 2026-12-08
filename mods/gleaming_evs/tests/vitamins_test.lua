-- Gleaming EVs, PR 3 (docs/dev/evs-plan.md): the vitamins on EVs, Calcium
-- to Special Attack, the new Zinc for Special Defense and its place in the
-- marts, through the engine's own item use (ItemEffects.useOnMon) with the
-- mod loaded by gen1recomp's loader (tests/modkit).
--
-- No ROM: Crystal's CALCIUM record and its two vitamin marts are typed
-- below, in the shape gen1recomp's import writes them.  The real game is
-- the driver's (tests/drivers/vitamins.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local ItemEffects = require("src.core.gen2.ItemEffects")
local Evs = require("mods.gleaming_evs.src.Evs")
local Vitamins = require("mods.gleaming_evs.src.Vitamins")

local MOD = "mods/gleaming_evs"

local function evs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end

-- ---------------------------------------------------------- the rule

T.eq(Vitamins.gain(Evs, evs(0, 0, 0, 0, 0, 0), "attack"), 10, "a vitamin gives 10")
T.eq(Vitamins.gain(Evs, evs(0, 100, 0, 0, 0, 0), "attack"), 10, "past 100 too: no old ceiling")
T.eq(Vitamins.gain(Evs, evs(0, 246, 0, 0, 0, 0), "attack"), 6, "246: only the 6 left to 252")
T.eq(Vitamins.gain(Evs, evs(0, 252, 0, 0, 0, 0), "attack"), 0, "252 in the stat: refused")
T.eq(Vitamins.gain(Evs, evs(252, 252, 0, 0, 0, 0), "defense"), 6, "504 in all: only the 6 left to 510")
T.eq(Vitamins.gain(Evs, evs(252, 252, 6, 0, 0, 0), "speed"), 0, "510 in all: refused")
T.eq(Vitamins.STAT.CALCIUM, "specialAttack", "CALCIUM trains Special Attack")
T.eq(Vitamins.STAT.ZINC, "specialDefense", "ZINC trains Special Defense")

-- ---------------------------------------------------------- the mod

local data = T.fixtures.fresh()
data.pokemon.TESTMON = { id = "TESTMON", name = "TESTMON", types = { "NORMAL", "NORMAL" },
  growthRate = "MEDIUM_FAST", dex = 1,
  baseStats = { hp = 80, attack = 82, defense = 83, speed = 80, specialAttack = 100, specialDefense = 100 } }
data.moves.TACKLE = data.moves.TACKLE or { id = "TACKLE", name = "TACKLE", type = "NORMAL", power = 35,
  accuracy = 95, pp = 35, effect = "EFFECT_NORMAL_HIT" }
data.items.CALCIUM = { id = "CALCIUM", name = "CALCIUM", index = 31, price = 9800, pocket = "ITEM",
  pocketId = 1, fieldMenu = "ITEMMENU_PARTY", battleMenu = "ITEMMENU_NOUSE", canToss = true,
  canSelect = false, heldEffect = "HELD_NONE", heldParameter = 0,
  description = "Ups SPECIAL stats<NEXT>of one POKéMON." }
data.text = data.text or {}
data.text._ItemStatRoseText = "{STRBUF}'s\n{STRBUF} rose.{PROMPT}"
data.text._ItemWontHaveEffectText = "It won't have any\neffect.{PROMPT}"
data.text["StatStrings.attack"] = "ATTACK"
data.text["StatStrings.health"] = "HEALTH"
data.text["StatStrings.defense"] = "DEFENSE"
data.text["StatStrings.speed"] = "SPEED"
data.text._ItemCantUseOnEggText = "That can't be used\non an EGG.{PROMPT}"
-- Goldenrod 4F's list and Celadon 5F's second clerk (Crystal's two vitamin
-- marts), and one that sells none.
data.gen2Marts = { lists = {
  { "POTION", "ANTIDOTE" },
  { "PROTEIN", "IRON", "CARBOS", "CALCIUM", "HP_UP" },
  { "PROTEIN", "IRON", "CARBOS", "CALCIUM" },
} }

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_evs
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
data = run.data or data

local zinc = data.items.ZINC
T.check(zinc ~= nil, "ZINC is an item")
T.eq(zinc and zinc.price, 9800, "at CALCIUM's price")
T.eq(zinc and (zinc.pocket .. "/" .. zinc.fieldMenu), "ITEM/ITEMMENU_PARTY", "used from the pack on a party Pokemon")
T.check(zinc and zinc.index ~= data.items.CALCIUM.index, "with an index of its own")
T.eq(data.items.CALCIUM.description, Vitamins.DESCRIPTION.CALCIUM, "CALCIUM's words say Special Attack")

local save = { party = {} }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })
T.eq(table.concat(data.gen2Marts.lists[2], ","), "PROTEIN,IRON,CARBOS,CALCIUM,ZINC,FRESH_MOCHI,HP_UP",
  "ZINC is sold right after CALCIUM")
T.eq(table.concat(data.gen2Marts.lists[3], ","), "PROTEIN,IRON,CARBOS,CALCIUM,ZINC,FRESH_MOCHI",
  "in both vitamin marts")
T.eq(table.concat(data.gen2Marts.lists[1], ","), "POTION,ANTIDOTE", "and nowhere else")
run.loader.events:emit("game.ready", { game = { data = data, save = save } })
T.eq(#data.gen2Marts.lists[2], 7, "a second ready adds no second ZINC")

for id in pairs(Vitamins.STAT) do
  T.eq(ItemEffects.partyAction(id, data), "vitamin", id .. " is used as a vitamin")
end

local DVS = { attack = 15, defense = 10, speed = 7, special = 12 }
local base = data.pokemon.TESTMON.baseStats

-- A Pokemon caught since the last save (Crystal's five words).
local mon = Mon.new(data, "TESTMON", 100, { dvs = DVS })
mon.hp = 50
local hpBefore = mon.hp
local r = ItemEffects.useOnMon("CALCIUM", mon, data)
T.check(r.used, "CALCIUM is used")
T.check(Evs.isEvs(mon.statExp), "the Pokemon is converted to EVs first")
T.eq(mon.statExp.specialAttack .. "," .. mon.statExp.specialDefense, "10,0",
  "CALCIUM: 10 Special Attack, no Special Defense")
T.check(type(r.text) == "string" and r.text:find("SPCL.ATK", 1, true) ~= nil,
  "the line says SPCL.ATK (" .. tostring(r.text) .. ")")
T.eq(mon.stats.specialAttack, Mon.stats(base, DVS, 100, evs(0, 0, 0, 0, 10, 0)).specialAttack,
  "the stats are worked out again")
T.eq(mon.hp, hpBefore, "current HP is not raised (Crystal's VitaminEffect)")

r = ItemEffects.useOnMon("ZINC", mon, data)
T.check(r.used and mon.statExp.specialDefense == 10, "ZINC: 10 Special Defense")
T.check(r.text:find("SPCL.DEF", 1, true) ~= nil, "the line says SPCL.DEF")

for _ = 1, 30 do ItemEffects.useOnMon("PROTEIN", mon, data) end
T.eq(mon.statExp.attack, 252, "PROTEIN up to 252, past the old 100")
r = ItemEffects.useOnMon("PROTEIN", mon, data)
T.check(not r.used, "a 26th PROTEIN is refused, not spent")
T.eq(mon.statExp.attack, 252, "and changes nothing")

mon.statExp = evs(252, 252, 0, 0, 0, 0)
r = ItemEffects.useOnMon("IRON", mon, data)
T.check(r.used and mon.statExp.defense == 6, "504 in all: IRON gives the 6 left")
r = ItemEffects.useOnMon("HP_UP", mon, data)
T.check(not r.used and Evs.total(mon.statExp) == 510, "510 in all: refused")
r = ItemEffects.useOnMon("CARBOS", mon, data)
T.check(not r.used and mon.statExp.speed == 0, "any vitamin at 510: refused")

local egg = Mon.new(data, "TESTMON", 5, { dvs = DVS })
egg.isEgg = true
T.check(not ItemEffects.useOnMon("ZINC", egg, data).used, "not on an Egg (the engine's own refusal)")

run.release()
T.finish("gleaming_evs vitamins")
