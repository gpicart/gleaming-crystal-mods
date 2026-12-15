-- Gleaming Comforts: TRADE EVOS.  The rule on its own, then the mod loaded
-- by gen1recomp's loader, answering the engine's own Evolution.check through
-- the evolution.check hook, the bag use and Evolution.apply.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local TradeEvos = require("mods.gleaming_comforts.src.TradeEvos")

local MOD = "mods/gleaming_comforts"

local CORD = { method = "EVOLVE_TRADE", into = "ALAKAZAM" }
local COAT = { method = "EVOLVE_TRADE", item = "METAL_COAT", into = "STEELIX" }
local LEVEL = { method = "EVOLVE_LEVEL", level = 16, into = "KADABRA" }

local function mon(species, level, extra)
  local m = { species = species, level = level, hp = 50, maxHp = 50 }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end

-- ---------------------------------------------------------------- the rule

do
  T.eq(TradeEvos.decide(CORD, mon("KADABRA", 36), {}), false, "KADABRA 36: not yet")
  T.eq(TradeEvos.decide(CORD, mon("KADABRA", 37), {}), true, "KADABRA 37: evolves on its level up")
  T.eq(TradeEvos.decide(CORD, mon("KADABRA", 50), {}), true, "past 37 (cancelled with B): the next level")
  T.eq(TradeEvos.decide(CORD, mon("KADABRA", 50, { item = "EVERSTONE" }), {}), false, "an EVERSTONE stops it")
  T.eq(TradeEvos.decide(CORD, mon("KADABRA", 50), { force = true, item = "FIRE_STONE" }), false,
    "a stone used on it does nothing")
  T.eq(TradeEvos.decide(CORD, mon("KADABRA", 20), { link = true }), nil, "a real trade: Crystal decides")
  T.eq(TradeEvos.decide(COAT, mon("ONIX", 20), {}), false, "ONIX on a level up: no")
  T.eq(TradeEvos.decide(COAT, mon("ONIX", 20, { item = "METAL_COAT" }), {}), false,
    "holding the METAL COAT does nothing by itself")
  T.eq(TradeEvos.decide(COAT, mon("ONIX", 20), { force = true, item = "METAL_COAT" }), true,
    "the METAL COAT used from the bag")
  T.eq(TradeEvos.decide(COAT, mon("ONIX", 20), { force = true, item = "KINGS_ROCK" }), false, "another item: no")
  T.eq(TradeEvos.decide(COAT, mon("ONIX", 20, { item = "EVERSTONE" }), { force = true, item = "METAL_COAT" }),
    false, "an EVERSTONE stops the item too")
  T.eq(TradeEvos.decide(COAT, mon("ONIX", 20, { item = "METAL_COAT" }), { link = true }), nil,
    "a real trade holding it: Crystal decides")
  T.eq(TradeEvos.decide(LEVEL, mon("ABRA", 20), {}), nil, "another method: Crystal decides")
  T.eq(TradeEvos.decide(CORD, mon("KADABRA", 40, { isEgg = true }), {}), false, "an Egg: never")
end

do
  local before = mon("ONIX", 20, { item = "LEFTOVERS" })
  local evolved = mon("STEELIX", 20)
  TradeEvos.fromBag[before] = true
  T.eq(TradeEvos.keepItem(before, COAT, evolved).item, "LEFTOVERS", "from the bag: the held item stays")
  T.eq(TradeEvos.fromBag[before], nil, "and the note is gone")
  local traded = mon("STEELIX", 20)
  T.eq(TradeEvos.keepItem(mon("ONIX", 20, { item = "METAL_COAT" }), COAT, traded).item, nil,
    "a real trade: the item is used up, as in Crystal")
end

do
  local items = { KINGS_ROCK = { fieldMenu = "ITEMMENU_NOUSE" }, METAL_COAT = { fieldMenu = "ITEMMENU_NOUSE" },
    DRAGON_SCALE = { fieldMenu = "ITEMMENU_NOUSE" }, UP_GRADE = { fieldMenu = "ITEMMENU_NOUSE" } }
  local original = {}
  T.eq(TradeEvos.applyItems(items, true, original), 4, "the four trade items")
  T.eq(items.UP_GRADE.fieldMenu, "ITEMMENU_PARTY", "ON: USE on a Pokemon")
  TradeEvos.applyItems(items, false, original)
  T.eq(items.UP_GRADE.fieldMenu, "ITEMMENU_NOUSE", "OFF: Crystal's own")
end

-- ---------------------------------------------------- the mod in the engine

local data = T.fixtures.fresh()
data.pokemon.KADABRA = { id = "KADABRA", name = "KADABRA", evolutions = { CORD } }
data.pokemon.ONIX = { id = "ONIX", name = "ONIX", evolutions = { COAT } }
data.pokemon.ALAKAZAM = { id = "ALAKAZAM", name = "ALAKAZAM", evolutions = {} }
data.pokemon.STEELIX = { id = "STEELIX", name = "STEELIX", evolutions = {} }
data.items.METAL_COAT = data.items.METAL_COAT or { id = "METAL_COAT", name = "METAL COAT",
  fieldMenu = "ITEMMENU_NOUSE", pocket = "ITEM" }
data.text = data.text or {}
data.text._ItemWontHaveEffectText = "It won't have any\neffect.{PROMPT}"
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_comforts
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_comforts

local function setOption(key, value)
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts[key] = value
end

local Evolution = require("src.core.gen2.Evolution")
local ItemEffects = require("src.core.gen2.ItemEffects")
local Runtime = require("src.mods.Runtime")

do
  T.check(Runtime.wantsHook("evolution.check"), "the mod answers evolution.check")
  T.eq(exports.tradeEvos(), true, "TRADE EVOS is on by default")
  T.eq(Evolution.checkMon(data, mon("KADABRA", 37), {}), CORD, "Crystal's check: KADABRA 37 evolves")
  T.eq(Evolution.checkMon(data, mon("KADABRA", 36), {}), nil, "KADABRA 36 does not")
  T.eq(Evolution.checkMon(data, mon("ONIX", 20), { force = true, item = "METAL_COAT" }), COAT,
    "ONIX with the METAL COAT used on it")
  local e, eats = Evolution.checkMon(data, mon("ONIX", 20, { item = "METAL_COAT" }), { link = true })
  T.eq(e, COAT, "a real trade holding the METAL COAT still evolves it")
  T.eq(eats, true, "and uses the item up")

  local record = ItemEffects.recordFor("METAL_COAT", data)
  T.check(record ~= nil and record.action == "stone", "the METAL COAT is a stone to the party menu")
  local onix = mon("ONIX", 20, { item = "LEFTOVERS" })
  local result = ItemEffects.useOnMon("METAL_COAT", onix, data)
  T.eq(result.used, true, "used on ONIX")
  T.eq(result.evolution, COAT, "it evolves into STEELIX")
  local evolved = Evolution.apply(data, onix, result.evolution)
  T.eq(evolved and evolved.species, "STEELIX", "Evolution.apply builds STEELIX")
  T.eq(evolved and evolved.item, "LEFTOVERS", "holding its LEFTOVERS still")
  local kadabra = ItemEffects.useOnMon("METAL_COAT", mon("KADABRA", 40), data)
  T.eq(kadabra.used, false, "on KADABRA it has no effect")
  T.eq(ItemEffects.useOnMon("METAL_COAT", mon("ONIX", 20, { item = "EVERSTONE" }), data).used, false,
    "nor on an ONIX holding an EVERSTONE")

  local CanEvolve = require("mods.gleaming_comforts.src.CanEvolve")
  T.eq(CanEvolve.now(data, mon("KADABRA", 37), {}, "DAY"), "level", "CAN EVOLVE: KADABRA 37 is marked")
  T.eq(CanEvolve.now(data, mon("KADABRA", 30), {}, "DAY"), nil, "KADABRA 30 is not")
  T.eq(CanEvolve.now(data, mon("ONIX", 20), { METAL_COAT = 1 }, "DAY"), "stone",
    "ONIX with a METAL COAT in the bag is marked")

  setOption("tradeEvos", false)
  T.eq(CanEvolve.now(data, mon("KADABRA", 50), { METAL_COAT = 1 }, "DAY"), nil, "OFF: no mark")
  T.eq(CanEvolve.now(data, mon("ONIX", 20), { METAL_COAT = 1 }, "DAY"), nil, "OFF: no mark for ONIX")
  T.eq(Evolution.checkMon(data, mon("KADABRA", 50), {}), nil, "OFF: KADABRA 50 waits for a trade, as in Crystal")
  T.eq(Evolution.checkMon(data, mon("ONIX", 20), { force = true, item = "METAL_COAT" }), nil,
    "OFF: the item does nothing")
  T.eq(ItemEffects.useOnMon("METAL_COAT", mon("ONIX", 20), data).used, false, "OFF: the bag use refuses")
  T.eq((Evolution.checkMon(data, mon("KADABRA", 20), { link = true })), CORD, "OFF: a trade still evolves it")
  setOption("tradeEvos", true)
end

T.finish("gleaming_comforts trade evos")
