-- Gleaming Abilities, pull request 12 (docs/dev/abilities-plan.md): the
-- abilities outside battle, with fixed rolls.  The rules alone first, then
-- installed on stand-ins for the engine's World, Mon and Breeding (the
-- engine's own wrap shapes) and hook chain, then with the mod loaded by
-- gen1recomp's loader on the real engine modules.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Field = require("mods.gleaming_abilities.src.Field")
local Patch = require("mods.gleaming_abilities.src.Patch")

-- A roll that answers from a list, in order.
local function rolls(list)
  local i = 0
  return function(n)
    i = i + 1
    local v = list[i]
    assert(v ~= nil, "ran out of rolls")
    assert(v < n, ("roll %d out of range (%d of %d)"):format(i, v, n))
    return v
  end
end
local function isEgg(mon) return mon.isEgg == true end

-- ------------------------------------------------------------ the lead

local egg, a, b = { isEgg = true }, { name = "A" }, { name = "B" }
T.eq(Field.lead({ egg, a, b }, isEgg), a, "the lead skips an Egg")
T.eq(Field.lead({ a, b }, isEgg), a, "the lead is the first")
T.eq(Field.lead({ egg }, isEgg), nil, "only Eggs: no lead")
T.eq(Field.lead(nil, isEgg), nil, "no party: no lead")

-- ------------------------------------------------------------ the rate

T.eq(Field.rate(25, "STENCH"), 12, "Stench halves")
T.eq(Field.rate(25, "QUICK_FEET"), 12, "Quick Feet halves")
T.eq(Field.rate(25, "INFILTRATOR"), 12, "Infiltrator halves")
T.eq(Field.rate(25, "ILLUMINATE"), 50, "Illuminate doubles")
T.eq(Field.rate(25, "ARENA_TRAP"), 50, "Arena Trap doubles")
T.eq(Field.rate(25, "NO_GUARD"), 50, "No Guard doubles")
T.eq(Field.rate(200, "ILLUMINATE"), 255, "a doubled rate stops at 255")
T.eq(Field.rate(25, "OVERGROW"), 25, "another ability changes nothing")
T.eq(Field.rate(nil, "STENCH"), nil, "no rate stays none")

-- ------------------------------------------------------------ the shape

local pokemon = {
  PIDGEY = { types = { "NORMAL", "FLYING" } }, PIKACHU = { types = { "ELECTRIC", "ELECTRIC" } },
  MAGNEMITE = { types = { "ELECTRIC", "STEEL" } }, VULPIX = { types = { "FIRE", "FIRE" } },
  ODDISH = { types = { "GRASS", "POISON" } },
}
local slots = {
  { species = "PIDGEY", level = 3 }, { species = "PIDGEY", level = 4 }, { species = "PIKACHU", level = 5 },
  { species = "PIDGEY", level = 4 }, { species = "MAGNEMITE", level = 6 }, { species = "PIDGEY", level = 3 },
  { species = "PIDGEY", level = 7 },
}
local enc = { species = "PIDGEY", level = 3, slot = 1 }
local out = Field.shape(enc, "STATIC", slots, pokemon, rolls({ 0, 1 }))
T.eq(out.species .. "/" .. out.level .. "/" .. out.slot, "MAGNEMITE/6/5", "Static pulls an Electric slot")
out = Field.shape(enc, "STATIC", slots, pokemon, rolls({ 1 }))
T.eq(out, enc, "Static's half that does nothing")
out = Field.shape(enc, "MAGNET_PULL", slots, pokemon, rolls({ 0, 0 }))
T.eq(out.species, "MAGNEMITE", "Magnet Pull pulls Steel")
out = Field.shape(enc, "FLASH_FIRE", slots, pokemon, rolls({ 0 }))
T.eq(out, enc, "Flash Fire on a table with no Fire: unchanged")
out = Field.shape(enc, "LIGHTNING_ROD", slots, pokemon, rolls({ 0, 0 }))
T.eq(out.species, "PIKACHU", "Lightning Rod pulls Electric too")
T.eq(enc.species .. "/" .. enc.level, "PIDGEY/3", "the roll's own table is not changed")
out = Field.shape(enc, "HUSTLE", slots, pokemon, rolls({ 0 }))
T.eq(out.species .. "/" .. out.level, "PIDGEY/7", "Hustle: the table's top level")
out = Field.shape(enc, "PRESSURE", slots, pokemon, rolls({ 1 }))
T.eq(out.level, 3, "Pressure's other half: the slot's own")
out = Field.shape({ species = "PIDGEY", level = 9, slot = 1 }, "VITAL_SPIRIT", slots, pokemon, rolls({ 0 }))
T.eq(out.level, 9, "never lowered")
T.eq(Field.shape(enc, "HUSTLE", nil, pokemon, rolls({})), enc, "no slots known: unchanged")

-- ------------------------------------------------------------ turned away

local lead = { level = 20 }
T.check(Field.turnsAway({ level = 15 }, "INTIMIDATE", lead, rolls({ 0 })), "Intimidate turns a level 15 away")
T.check(not Field.turnsAway({ level = 15 }, "INTIMIDATE", lead, rolls({ 1 })), "half the time")
T.check(not Field.turnsAway({ level = 16 }, "KEEN_EYE", lead, rolls({})), "four levels below: never")
T.check(Field.turnsAway({ level = 2 }, "KEEN_EYE", lead, rolls({ 0 })), "Keen Eye too")
T.check(not Field.turnsAway({ level = 2 }, "STENCH", lead, rolls({})), "another ability: never")

-- ------------------------------------------------------------ held items

local def = { items = { "BERRY", "GOLD_BERRY" } }
T.eq(Field.wildItem(def, rolls({ 0 })), "GOLD_BERRY", "Compound Eyes: 20 in 100 the second item")
T.eq(Field.wildItem(def, rolls({ 19 })), "GOLD_BERRY", "(the 20th)")
T.eq(Field.wildItem(def, rolls({ 20 })), "BERRY", "60 in 100 the first")
T.eq(Field.wildItem(def, rolls({ 79 })), "BERRY", "(the 60th)")
T.eq(Field.wildItem(def, rolls({ 80 })), nil, "20 in 100 none")
T.eq(Field.wildItem({}, rolls({ 50 })), nil, "a species with no items: none")

-- ------------------------------------------------------------ Cute Charm

local tries = 0
local dvs = Field.charmDVs("female", function(v) return v.attack < 8 and "female" or "male" end, function()
  tries = tries + 1
  return { attack = tries < 4 and 15 or 2 }
end)
T.eq(dvs and dvs.attack, 2, "Cute Charm rolls DVs until the gender is the other one")
T.eq(Field.charmDVs("female", function() return "unknown" end, function() return {} end), nil,
  "no gender: gives up")

-- ------------------------------------------------------------ Pickup

T.eq(Field.pickupItem(5, rolls({ 1 })), nil, "nine in ten: nothing")
T.eq(Field.pickupItem(5, rolls({ 0, 0 })), "POTION", "level 5: Potion most of the time")
T.eq(Field.pickupItem(5, rolls({ 0, 30 })), "POKE_BALL", "then a Poke Ball")
T.eq(Field.pickupItem(5, rolls({ 0, 96 })), "HYPER_POTION", "level 5's last common item")
T.eq(Field.pickupItem(5, rolls({ 0, 98 })), "HYPER_POTION", "its first rare one")
T.eq(Field.pickupItem(5, rolls({ 0, 99 })), "NUGGET", "its second rare one")
T.eq(Field.pickupItem(100, rolls({ 0, 0 })), "ULTRA_BALL", "level 100's band starts at the Ultra Ball")
T.eq(Field.pickupItem(100, rolls({ 0, 97 })), "MAX_ELIXER", "and ends at the Max Elixer")
T.eq(Field.pickupItem(100, rolls({ 0, 99 })), "PP_UP", "its rare one")
T.eq(Field.pickupItem(55, rolls({ 0, 0 })), "REPEL", "level 55: the sixth band")
local total = 0
for _, w in ipairs(Field.PICKUP_WEIGHTS) do total = total + w end
T.eq(total, 98, "nine common weights + two rare in a hundred")
T.eq(#Field.PICKUP_COMMON, 18, "ten bands of nine reach 18 common items")
T.eq(#Field.PICKUP_RARE, 11, "ten bands of two reach 11 rare items")
for _, id in ipairs(Field.PICKUP_COMMON) do T.check(id ~= "MASTER_BALL", "never a Master Ball") end

local picker = { level = 30 }
local holder = { level = 30, item = "BERRY" }
local eggy = { level = 1, isEgg = true }
local other = { level = 30 }
local abilityOf = function(mon) return (mon == other) and "RUN_AWAY" or "PICKUP" end
local found = Field.pickup({ picker, holder, eggy, other }, abilityOf, isEgg, rolls({ 0, 0 }))
T.eq(#found, 1, "only the empty-handed Pickup Pokemon looks")
T.eq(picker.item, "ANTIDOTE", "and finds its band's first item")
T.eq(holder.item, "BERRY", "a held item is kept")
T.eq(other.item, nil, "another ability finds nothing")

-- ------------------------------------------------------------ Eggs

local warm = function(mon) return mon.ability end
T.check(Field.warmsEggs({ { isEgg = true }, { ability = "MAGMA_ARMOR" } }, warm, isEgg), "Magma Armor anywhere")
T.check(Field.warmsEggs({ { ability = "FLAME_BODY" } }, warm, isEgg), "Flame Body")
T.check(not Field.warmsEggs({ { ability = "BLAZE" } }, warm, isEgg), "another ability does not")

-- ------------------------------------------------------------ installed

local World = {
  musicEncounterRate = function(rate) return rate end,
  rollFishing = function(self) self.casts = (self.casts or 0) + 1; return self.answers[self.casts] end,
}
local Mon = {
  wildItem = function() return "VANILLA" end,
  new = function(_, species, level, opts) return { species = species, level = level, dvs = opts.dvs } end,
  partySpecies = function(mon) return mon.species end,
  gender = function(_, v) return (v.attack or 0) < 8 and "female" or "male" end,
  randomDVs = function() return { attack = 2 } end,
}
local Breeding = {
  isEgg = isEgg,
  doEggStep = function(save)
    for _, mon in ipairs(save.party) do
      if mon.isEgg then
        mon.eggSteps = mon.eggSteps - 1
        if mon.eggSteps == 0 then return true end
      end
    end
    return false
  end,
}
local chains = {}
local hooks = { wrap = function(_, name, fn, priority)
  local chain = chains[name] or {}
  chains[name] = chain
  chain[#chain + 1] = { fn = fn, priority = priority or 0 }
  table.sort(chain, function(x, y) return x.priority > y.priority end)
end }
local function call(name, vanilla, ...)
  local chain = chains[name] or {}
  local function run(i, ...)
    if i > #chain then return vanilla(...) end
    return chain[i].fn(function(...) return run(i + 1, ...) end, ...)
  end
  return run(1, ...)
end
local listeners = {}
local events = { on = function(_, name, fn) listeners[name] = fn end }
local on, abilities = true, {}
local leadMon = { species = "PIDGEY", level = 20, dvs = { attack = 15 } }
local game = { save = { party = { leadMon } }, data = { pokemon = pokemon } }
local queue = {}
Field.install({
  on = function() return on end,
  of = function(mon) return abilities[mon] end,
  hooks = hooks, events = events, Patch = Patch, World = World, Mon = Mon, Breeding = Breeding,
  game = function() return game end,
  roll = function(n)
    local v = table.remove(queue, 1)
    assert(v ~= nil and v < n, "installed roll")
    return v
  end,
})

abilities[leadMon] = "STENCH"
T.eq(World.musicEncounterRate(25, "x"), 12, "installed: a Stench lead halves the rate")
abilities[leadMon] = "ILLUMINATE"
T.eq(World.musicEncounterRate(25, "x"), 50, "an Illuminate lead doubles it")
on = false
T.eq(World.musicEncounterRate(25, "x"), 25, "ABILITIES OFF: Crystal's")
on = true

local tables = { grass = { ROUTE_1 = { slots = { DAY = slots } } } }
local info = { kind = "wild", mapId = "ROUTE_1", terrain = "grass", daytime = "DAY", tables = tables }
abilities[leadMon] = "STATIC"
queue = { 0, 0 }
local got = call("encounter.roll", function() return { species = "PIDGEY", level = 3, slot = 1 } end, tables, info)
T.eq(got.species, "PIKACHU", "installed: Static pulls the table's Electric slot")
abilities[leadMon] = "INTIMIDATE"
queue = { 0 }
got = call("encounter.roll", function() return { species = "PIDGEY", level = 3, slot = 1 } end, tables, info)
T.eq(got, nil, "Intimidate turns away a level 3 from a level 20 lead")
info.kind = "sweet_scent"
got = call("encounter.roll", function() return { species = "PIDGEY", level = 3, slot = 1 } end, tables, info)
T.eq(got and got.species, "PIDGEY", "but never Sweet Scent's")
info.kind = "script"
abilities[leadMon] = "HUSTLE"
got = call("encounter.roll", function() return { species = "PIDGEY", level = 3, slot = 1 } end, tables, info)
T.eq(got and got.level, 3, "a script's Pokemon is not changed")
info.kind = "wild"
queue = { 0 }
got = call("encounter.roll", function() return { species = "PIDGEY", level = 3, slot = 1 } end, tables, info)
T.eq(got and got.level, 7, "Hustle on the step's roll")

abilities[leadMon] = "COMPOUND_EYES"
queue = { 30 }
T.eq(Mon.wildItem({ items = { "BERRY" } }), "BERRY", "installed: Compound Eyes rolls its own odds")
T.eq(Mon.wildItem({ items = { "BERRY" } }, true), "VANILLA", "a forced item is Crystal's")
abilities[leadMon] = "OVERGROW"
T.eq(Mon.wildItem({ items = { "BERRY" } }), "VANILLA", "another lead: Crystal's")

abilities[leadMon] = "CUTE_CHARM"
queue = { 0 }
local wild = Mon.new(game.data, "PIDGEY", 5, { wild = true })
T.eq(wild.dvs and wild.dvs.attack, 2, "installed: a male Cute Charm lead meets a female")
queue = { 2 }
wild = Mon.new(game.data, "PIDGEY", 5, { wild = true })
T.eq(wild.dvs, nil, "one time in three it does nothing")
wild = Mon.new(game.data, "PIDGEY", 5, { wild = true, dvs = { attack = 15 } })
T.eq(wild.dvs.attack, 15, "forced DVs are kept")

abilities[leadMon] = "SUCTION_CUPS"
local world = { answers = { "nibble", "battle" } }
T.eq(World.rollFishing(world, "OLD_ROD"), "battle", "installed: Suction Cups tries a missed bite again")
T.eq(world.casts, 2, "once")
abilities[leadMon] = "OVERGROW"
world = { answers = { "nibble", "battle" } }
T.eq(World.rollFishing(world, "OLD_ROD"), "nibble", "another lead: Crystal's miss")

local eggMon = { isEgg = true, eggSteps = 10 }
local warmMon = { species = "MAGBY" }
local s = { party = { leadMon, eggMon, warmMon } }
abilities[warmMon] = "FLAME_BODY"
Breeding.doEggStep(s)
T.eq(eggMon.eggSteps, 8, "installed: Flame Body ticks the Egg twice")
abilities[warmMon] = nil
Breeding.doEggStep(s)
T.eq(eggMon.eggSteps, 7, "without it once")
abilities[warmMon] = "MAGMA_ARMOR"
eggMon.eggSteps = 1
T.check(Breeding.doEggStep(s), "a hatch on the first tick stops there")
T.eq(eggMon.eggSteps, 0, "(not ticked past 0)")

local pick = { species = "MEOWTH", level = 10 }
game.save.party = { leadMon, pick }
abilities[pick] = "PICKUP"
queue = { 0, 0 }
listeners["battle.ended"]({ battle = {}, result = "win" })
T.eq(pick.item, "POTION", "installed: Pickup after a battle won")
pick.item = nil
listeners["battle.ended"]({ battle = {}, result = "lose" })
T.eq(pick.item, nil, "never after a battle lost")
on = false
listeners["battle.ended"]({ battle = {}, result = "win" })
T.eq(pick.item, nil, "nor with ABILITIES OFF")
on = true

-- ------------------------------------------------------------ the mod

local data = require("mods.gleaming_abilities.tests.wave2_data")(T)
local run = T.sdk.loadMods({ "mods/gleaming_abilities" }, { data = data, generation = 2 })
T.eq(run.mods.gleaming_abilities and run.mods.gleaming_abilities.state, "loaded",
  "the mod loads: " .. table.concat(run.errors, "; "))
local ex = run.loader.exports.gleaming_abilities
T.check(ex.works("PICKUP"), "Pickup works")
T.check(ex.works("HONEY_GATHER"), "Honey Gather counts as done")
run.release()

T.finish("gleaming_abilities field")
