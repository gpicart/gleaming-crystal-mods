-- Gleaming EVs, PR 5 (docs/dev/evs-plan.md): FRESH MOCHI, the item that
-- clears a Pokemon's EVs, and its place in the marts, through the engine's
-- own item use (ItemEffects.useOnMon) with the mod loaded by gen1recomp's
-- loader (tests/modkit).
--
-- No ROM: Crystal's CALCIUM record and its two vitamin marts are typed
-- below, in the shape gen1recomp's import writes them.  The real game is
-- the driver's (tests/drivers/clear.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local ItemEffects = require("src.core.gen2.ItemEffects")
local Evs = require("mods.gleaming_evs.src.Evs")
local Clear = require("mods.gleaming_evs.src.Clear")

local MOD = "mods/gleaming_evs"

local function evs(hp, atk, def, spe, spa, spd)
  return { hp = hp, attack = atk, defense = def, speed = spe, specialAttack = spa, specialDefense = spd }
end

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

local item = data.items[Clear.ID]
T.check(item ~= nil, "FRESH_MOCHI is an item")
T.eq(item and item.name, "FRESH MOCHI", "named FRESH MOCHI")
T.check(#item.name <= 12, "in Crystal's twelve letters")
T.eq(item and item.price, 5000, "at its own price")
T.eq(item and (item.pocket .. "/" .. item.fieldMenu), "ITEM/ITEMMENU_PARTY", "used from the pack on a party Pokemon")
T.check(item and item.index ~= data.items.CALCIUM.index and item.index ~= data.items.ZINC.index,
  "with an index of its own")
T.eq(item and item.description, Clear.DESCRIPTION, "its words")

local save = { party = {} }
run.loader.events:emit("game.ready", { game = { data = data, save = save } })
T.eq(table.concat(data.gen2Marts.lists[2], ","), "PROTEIN,IRON,CARBOS,CALCIUM,ZINC,FRESH_MOCHI,HP_UP",
  "sold right after ZINC")
T.eq(table.concat(data.gen2Marts.lists[3], ","), "PROTEIN,IRON,CARBOS,CALCIUM,ZINC,FRESH_MOCHI",
  "in both vitamin marts")
T.eq(table.concat(data.gen2Marts.lists[1], ","), "POTION,ANTIDOTE", "and nowhere else")
run.loader.events:emit("game.ready", { game = { data = data, save = save } })
T.eq(#data.gen2Marts.lists[2], 7, "a second ready adds no second one")
T.eq(ItemEffects.partyAction(Clear.ID, data), "vitamin", "used like a vitamin")

-- Without ZINC in a list, it goes right after CALCIUM.
local only = { gen2Marts = { lists = { { "IRON", "CALCIUM", "HP_UP" } } } }
T.eq(Clear.stockMarts(only), 1, "a list with CALCIUM and no ZINC gets it")
T.eq(table.concat(only.gen2Marts.lists[1], ","), "IRON,CALCIUM,FRESH_MOCHI,HP_UP", "right after CALCIUM")

local DVS = { attack = 15, defense = 10, speed = 7, special = 12 }
local base = data.pokemon.TESTMON.baseStats

-- A trained Pokemon.
local mon = Mon.new(data, "TESTMON", 100, { dvs = DVS })
mon.statExp = evs(252, 0, 0, 252, 6, 0)
Mon.refreshStats(mon, data)
mon.hp = mon.maxHp
local maxBefore = mon.maxHp
local r = ItemEffects.useOnMon(Clear.ID, mon, data)
T.check(r.used, "FRESH MOCHI is used")
T.check(Evs.isEvs(mon.statExp) and Evs.total(mon.statExp) == 0, "all six EVs are 0")
T.eq(mon.stats.speed, Mon.stats(base, DVS, 100, evs(0, 0, 0, 0, 0, 0)).speed, "the stats are worked out again")
T.check(mon.maxHp < maxBefore and mon.hp == mon.maxHp, "max HP drops, current HP down to it ("
  .. mon.hp .. "/" .. mon.maxHp .. ", was " .. maxBefore .. ")")
T.check(type(r.text) == "string" and r.text:find("EVs", 1, true) ~= nil,
  "the line says EVs (" .. tostring(r.text) .. ")")

r = ItemEffects.useOnMon(Clear.ID, mon, data)
T.check(not r.used, "a Pokemon with no EVs refuses it, not spent")

-- Hurt: current HP stays when under the new maximum.
mon.statExp = evs(252, 0, 0, 0, 0, 0)
Mon.refreshStats(mon, data)
mon.hp = 10
ItemEffects.useOnMon(Clear.ID, mon, data)
T.eq(mon.hp, 10, "a hurt Pokemon keeps its HP")

-- A Pokemon caught since the last save (Crystal's five words) is converted first.
local fresh = Mon.new(data, "TESTMON", 100, { dvs = DVS })
fresh.statExp = { hp = 0, attack = 2500, defense = 0, speed = 0, special = 0 }
r = ItemEffects.useOnMon(Clear.ID, fresh, data)
T.check(r.used and Evs.isEvs(fresh.statExp) and Evs.total(fresh.statExp) == 0,
  "Crystal's stat experience: cleared too")
local untrained = Mon.new(data, "TESTMON", 100, { dvs = DVS })
T.check(not ItemEffects.useOnMon(Clear.ID, untrained, data).used, "a new Pokemon (five zeros) refuses it")

local egg = Mon.new(data, "TESTMON", 5, { dvs = DVS })
egg.isEgg = true
egg.statExp = evs(10, 0, 0, 0, 0, 0)
T.check(not ItemEffects.useOnMon(Clear.ID, egg, data).used, "not on an Egg (the engine's own refusal)")

run.release()
T.finish("gleaming_evs clear")
