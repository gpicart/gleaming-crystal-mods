-- Gleaming Abilities, pull request 8 (docs/dev/abilities-plan.md): ABILITY
-- CAP and ABILITYPATCH, their place in the marts, and their use through the
-- engine's own item use (ItemEffects.useOnMon), with the mod loaded by
-- gen1recomp's loader.  No ROM: CALCIUM's record and the two vitamin marts
-- are typed below in the shape gen1recomp's import writes them; the species
-- are wave 2's made-up fixture (tests/wave2_data.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local ItemEffects = require("src.core.gen2.ItemEffects")
local Items = require("mods.gleaming_abilities.src.Items")

local MOD = "mods/gleaming_abilities"
local data = require("mods.gleaming_abilities.tests.wave2_data")(T)
data.items = data.items or {}
data.items.CALCIUM = { id = "CALCIUM", name = "CALCIUM", index = 31, price = 9800, pocket = "ITEM",
  pocketId = 1, fieldMenu = "ITEMMENU_PARTY", battleMenu = "ITEMMENU_NOUSE", canToss = true,
  canSelect = false, heldEffect = "HELD_NONE", heldParameter = 0,
  description = "Ups SPECIAL stats<NEXT>of one POKéMON." }
data.text._ItemWontHaveEffectText = "It won't have any\neffect.{PROMPT}"
data.text._ItemCantUseOnEggText = "That can't be used\non an EGG.{PROMPT}"
data.gen2Marts = { lists = {
  { "POTION", "ANTIDOTE" },
  { "PROTEIN", "IRON", "CARBOS", "CALCIUM", "HP_UP" },
  { "PROTEIN", "IRON", "CARBOS", "CALCIUM" },
} }

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
T.eq(run.mods.gleaming_abilities and run.mods.gleaming_abilities.state, "loaded",
  "the mod loads: " .. table.concat(run.errors, "; "))
data = run.data or data

-- ------------------------------------------------------------ the items

for _, e in ipairs(Items.LIST) do
  local item = data.items[e.id]
  T.check(item ~= nil, e.id .. " is an item")
  T.eq(item and item.name, e.name, e.id .. "'s name")
  T.check(item and #item.name <= 12, e.name .. " fits Crystal's twelve letters")
  T.eq(item and (item.pocket .. "/" .. item.fieldMenu), "ITEM/ITEMMENU_PARTY", e.name .. ": used on a party Pokemon")
  T.check(item and item.index ~= data.items.CALCIUM.index, e.name .. " has an index of its own")
  for line in (e.description .. "<NEXT>"):gmatch("(.-)<NEXT>") do
    T.check(#line:gsub("\195\169", "e") <= 18, e.name .. "'s words fit a line: " .. line)
  end
end
T.eq(data.items.ABILITY_CAP.price, 6000, "ABILITY CAP: ¥6000")
T.eq(data.items.ABILITYPATCH.price, 14000, "ABILITYPATCH: ¥14000")

-- ------------------------------------------------------------ the marts

run.loader.events:emit("game.ready", { game = { data = data, save = { party = {} } } })
T.eq(table.concat(data.gen2Marts.lists[2], ","), "PROTEIN,IRON,CARBOS,CALCIUM,ABILITY_CAP,ABILITYPATCH,HP_UP",
  "sold after the vitamins")
T.eq(table.concat(data.gen2Marts.lists[3], ","), "PROTEIN,IRON,CARBOS,CALCIUM,ABILITY_CAP,ABILITYPATCH",
  "in both vitamin marts")
T.eq(table.concat(data.gen2Marts.lists[1], ","), "POTION,ANTIDOTE", "and nowhere else")
run.loader.events:emit("game.ready", { game = { data = data, save = { party = {} } } })
T.eq(#data.gen2Marts.lists[2], 7, "a second ready adds nothing")
T.eq(ItemEffects.partyAction(Items.CAP, data), "vitamin", "used like a vitamin")
-- Beside Gleaming EVs: after FRESH MOCHI, whichever mod stocks first.
local lists = { lists = { { "IRON", "CALCIUM", "ZINC", "FRESH_MOCHI", "HP_UP" } } }
Items.stockMarts({ gen2Marts = lists })
T.eq(table.concat(lists.lists[1], ","), "IRON,CALCIUM,ZINC,FRESH_MOCHI,ABILITY_CAP,ABILITYPATCH,HP_UP",
  "after FRESH MOCHI")

-- ------------------------------------------------------------ the rule

local three = { "ILLUMINATE", "NATURAL_CURE", "ANALYTIC" }
T.eq(Items.target(Items.CAP, 1, three), 2, "a cap: 1 to 2")
T.eq(Items.target(Items.CAP, 2, three), 1, "and 2 to 1")
T.eq(Items.target(Items.CAP, 3, three), nil, "a hidden ability refuses the cap")
T.eq(Items.target(Items.CAP, 1, { "VOLT_ABSORB", "VOLT_ABSORB", "QUICK_FEET" }), nil,
  "two equal ordinary abilities refuse the cap")
T.eq(Items.target(Items.PATCH, 1, three), 3, "a patch: 1 to the hidden one")
T.eq(Items.target(Items.PATCH, 2, three), 3, "and 2")
T.eq(Items.target(Items.PATCH, 3, three), 1, "and the hidden one back to 1")
T.eq(Items.target(Items.PATCH, 1, { "LEVITATE", "LEVITATE" }), nil, "no hidden ability refuses the patch")
T.eq(Items.target(Items.PATCH, 1, { "A", "B", "A" }), nil, "a patch that changes nothing refuses")

-- ------------------------------------------------------------ the use

local function mon(id, slot)
  local m = Mon.new(data, id, 30, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  m.abilitySlot = slot
  return m
end
local ab = run.loader.exports.gleaming_abilities

local staryu = mon("STARYU", 1)
local r = ItemEffects.useOnMon(Items.CAP, staryu, data)
T.check(r.used, "the cap is used")
T.eq(staryu.abilitySlot, 2, "Staryu now has slot 2")
T.eq((ab.of(staryu)), "NATURAL_CURE", "Natural Cure")
T.eq(r.text, "Its ability is now\nNatural Cure!", "its line")
r = ItemEffects.useOnMon(Items.PATCH, staryu, data)
T.check(r.used and staryu.abilitySlot == 3, "the patch gives the hidden one")
T.eq((ab.of(staryu)), "ANALYTIC", "Analytic")
r = ItemEffects.useOnMon(Items.CAP, staryu, data)
T.check(not r.used and staryu.abilitySlot == 3, "the cap is refused and kept on a hidden ability")
T.check(r.text:find("won't have any", 1, true) ~= nil, "with Crystal's line: " .. tostring(r.text))
r = ItemEffects.useOnMon(Items.PATCH, staryu, data)
T.check(r.used and staryu.abilitySlot == 1, "the patch again takes it back to 1")

local gastly = mon("GASTLY", 1)
T.check(not ItemEffects.useOnMon(Items.PATCH, gastly, data).used, "no hidden ability: the patch is kept")
T.check(not ItemEffects.useOnMon(Items.CAP, gastly, data).used, "one ordinary ability: the cap is kept")
local jolteon = mon("JOLTEON", nil)
r = ItemEffects.useOnMon(Items.PATCH, jolteon, data)
T.check(r.used and jolteon.abilitySlot == 3, "a Pokemon with no slot written yet takes the patch")

local egg = mon("STARYU", 1)
egg.isEgg = true
T.check(not ItemEffects.useOnMon(Items.CAP, egg, data).used, "not on an Egg (the engine's own refusal)")

run.release()
T.finish("gleaming_abilities items")
