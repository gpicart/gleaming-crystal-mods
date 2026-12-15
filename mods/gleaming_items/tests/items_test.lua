-- Gleaming Items PR 1 (docs/dev/items-plan.md): the twelve items, their
-- numbers on the damage formula and the Speed, and Life Orb's cost, with
-- the mod loaded by gen1recomp's own loader (tests/modkit) and the real
-- Battle and Damage modules.
--
-- No ROM: the species, moves and items are typed below in the shape
-- gen1recomp's import writes them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Items = require("mods.gleaming_items.src.Items")
local Rules = require("mods.gleaming_items.src.Rules")
local Debug = require("mods.gleaming_items.src.Debug")

local MOD = "mods/gleaming_items"

-- ---------------------------------------------------------- the list

T.eq(#Items.LIST, 12, "twelve items")
for _, entry in ipairs(Items.LIST) do
  T.check(#entry.name <= 12, entry.id .. ": a name of 12 letters at most")
  local a, b = entry.description:match("^(.-)<NEXT>(.*)$")
  T.check(a and #a <= 18 and #b <= 18, entry.id .. ": two lines of 18 at most")
  T.check(entry.price >= 2000, entry.id .. ": a price")
end
T.eq(Items.BY_ID.ASSAULT_VEST.price, 4000, "Assault Vest at 4000, not Polished's 1000")
T.eq(Items.BY_ID.EVIOLITE.price, 2000, "Eviolite at Polished's 2000")

-- ---------------------------------------------------------- pure rules

local function f(x) return x and (x[1] .. "/" .. x[2]) or "-" end
T.eq(f(Items.attackFactor("MUSCLE_BAND", true)), "11/10", "Muscle Band: physical x1.1")
T.eq(f(Items.attackFactor("MUSCLE_BAND", false)), "-", "Muscle Band: not special")
T.eq(f(Items.attackFactor("WISE_GLASSES", false)), "11/10", "Wise Glasses: special x1.1")
T.eq(f(Items.attackFactor("WISE_GLASSES", true)), "-", "Wise Glasses: not physical")
T.eq(f(Items.attackFactor("CHOICE_BAND", true)), "3/2", "Choice Band: physical x1.5")
T.eq(f(Items.attackFactor("CHOICE_BAND", false)), "-", "Choice Band: not special")
T.eq(f(Items.attackFactor("CHOICE_SPECS", false)), "3/2", "Choice Specs: special x1.5")
T.eq(f(Items.attackFactor("CHOICE_SCARF", true)), "-", "Choice Scarf: no damage")
T.eq(f(Items.attackFactor("LIFE_ORB", false)), "13/10", "Life Orb: x1.3")
T.eq(f(Items.attackFactor("EXPERT_BELT", true, 20)), "6/5", "Expert Belt: super effective x1.2")
T.eq(f(Items.attackFactor("EXPERT_BELT", true, 10)), "-", "Expert Belt: not on a neutral hit")
T.eq(f(Items.defenseFactor("ASSAULT_VEST", false)), "2/3", "Assault Vest: special hits x2/3")
T.eq(f(Items.defenseFactor("ASSAULT_VEST", true)), "-", "Assault Vest: not physical ones")
T.eq(Items.speed("CHOICE_SCARF", 101), 151, "Choice Scarf: Speed x1.5")
T.eq(Items.speed("LIFE_ORB", 101), 101, "other items leave Speed")
T.eq(Items.lifeOrbCost(155), 15, "Life Orb: a tenth of the max HP")
T.eq(Items.lifeOrbCost(5), 1, "at least 1")
T.check(Items.canEvolve({ evolutions = { { kind = "level" } } }), "a species with an evolution")
T.check(not Items.canEvolve({ evolutions = {} }), "one without")

-- ---------------------------------------------------------- the mod

local function species(id, index, types, evolutions)
  return {
    id = id, index = index, name = id,
    baseStats = { hp = 80, attack = 80, defense = 80, speed = 80, specialAttack = 80, specialDefense = 80 },
    types = types, catchRate = 45, baseExp = 100, growthRate = "GROWTH_SLOW",
    genderRatio = 127, levelMoves = { { level = 1, move = "TACKLE" } }, evolutions = evolutions or {},
  }
end

local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
    MACHOKE = species("MACHOKE", 67, { "FIGHTING", "FIGHTING" }, { { kind = "trade", species = "MACHAMP" } }),
    SNORLAX = species("SNORLAX", 143, { "NORMAL", "NORMAL" }),
  },
  moves = {
    TACKLE = { id = "TACKLE", name = "TACKLE", power = 40, type = "NORMAL", accuracy = 100, accuracyRaw = 255, pp = 35,
      effect = "EFFECT_NORMAL_HIT" },
    EMBER = { id = "EMBER", name = "EMBER", power = 40, type = "FIRE", accuracy = 100, accuracyRaw = 255, pp = 25,
      effect = "EFFECT_NORMAL_HIT" },
    KARATE_CHOP = { id = "KARATE_CHOP", name = "KARATE CHOP", power = 50, type = "FIGHTING",
      accuracy = 100, accuracyRaw = 255,
      pp = 25, effect = "EFFECT_NORMAL_HIT" },
  },
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = {
      NORMAL = { id = "NORMAL", index = 0, category = "physical" },
      FIGHTING = { id = "FIGHTING", index = 1, category = "physical" },
      FIRE = { id = "FIRE", index = 20, category = "special" },
    },
    matchups = { { attacker = "FIGHTING", defender = "NORMAL", multiplier = 20 } } },
  items = {
    EXP_SHARE = { id = "EXP_SHARE", name = "EXP.SHARE", index = 57, price = 3000, pocket = "ITEM",
      pocketId = 1, fieldMenu = "ITEMMENU_NOUSE", battleMenu = "ITEMMENU_NOUSE", canToss = true,
      canSelect = false, heldEffect = "HELD_NONE", heldParameter = 0,
      description = "Shares battle EXP.<NEXT>Points." },
  },
}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_items
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
data = run.data or data
local exports = run.loader.exports.gleaming_items
T.eq(#exports.ITEMS, 12, "the twelve ids are exported")
T.eq(exports.BY_ID.LIFE_ORB.price, 4000, "with their prices")

for _, e in ipairs(Items.LIST) do
  local item = data.items[e.id]
  T.check(item ~= nil, e.id .. " is an item")
  if item then
    T.eq(item.name .. "/" .. item.price, e.name .. "/" .. e.price, e.id .. ": its name and price")
    T.eq(item.pocket .. "/" .. item.fieldMenu, "ITEM/ITEMMENU_NOUSE", e.id .. ": held, not used from the pack")
    T.check(item.index ~= nil and item.index ~= data.items.EXP_SHARE.index, e.id .. ": an index of its own")
  end
end

local perfect = { attack = 15, defense = 15, speed = 15, special = 15 }
perfect.hp = Mon.hpDV(perfect)

local function battle(userSpecies, foeSpecies)
  local mon = Mon.new(data, userSpecies or "MACHOKE", 50, { dvs = perfect })
  mon.otId = 1
  local foe = Mon.new(data, foeSpecies or "SNORLAX", 50, { dvs = perfect })
  local b = Battle.new({ data = data, party = { mon }, wild = foe,
    save = { player = { id = 1, badges = {} } },
    -- No critical, no miss, the highest roll.
    random = function(n) return (n or 1) - 1 end })
  return b, mon, foe
end

-- One hit's damage, no critical, the top roll.
local function hit(attackerItem, defenderItem, moveId, swap)
  local b, mon, foe = battle(swap and "SNORLAX" or "MACHOKE", swap and "MACHOKE" or "SNORLAX")
  mon.item, foe.item = attackerItem, defenderItem
  local dealt = b:hitOnce(mon, foe, b:moveDef(moveId), { moveId = moveId })
  b:takeEvents()
  return dealt
end

do
  local plain = hit(nil, nil, "TACKLE")
  T.check(plain > 0, "a plain Tackle deals damage (" .. plain .. ")")
  local function near(got, want, what)
    T.check(math.abs(got - want) <= 1, ("%s: %d, about %d"):format(what, got, want))
  end
  near(hit("MUSCLE_BAND", nil, "TACKLE"), plain * 11 / 10, "Muscle Band on Tackle")
  T.eq(hit("WISE_GLASSES", nil, "TACKLE"), plain, "Wise Glasses does nothing for Tackle")
  near(hit("CHOICE_BAND", nil, "TACKLE"), plain * 3 / 2, "Choice Band on Tackle")
  near(hit("LIFE_ORB", nil, "TACKLE"), plain * 13 / 10, "Life Orb on Tackle")
  T.eq(hit("EXPERT_BELT", nil, "TACKLE"), plain, "Expert Belt: Tackle is neutral")
  local chop = hit(nil, nil, "KARATE_CHOP")
  near(hit("EXPERT_BELT", nil, "KARATE_CHOP"), chop * 6 / 5, "Expert Belt on a super effective Karate Chop")
  T.eq(hit(nil, "ASSAULT_VEST", "TACKLE"), plain, "Assault Vest: not on a physical hit")
  local ember = hit(nil, nil, "EMBER")
  near(hit("WISE_GLASSES", nil, "EMBER"), ember * 11 / 10, "Wise Glasses on Ember")
  near(hit("CHOICE_SPECS", nil, "EMBER"), ember * 3 / 2, "Choice Specs on Ember")
  near(hit(nil, "ASSAULT_VEST", "EMBER"), ember * 2 / 3, "Assault Vest on Ember")
  -- Eviolite: Machoke can evolve, Snorlax cannot.
  local onMachoke = hit(nil, nil, "TACKLE", true)
  local eviolite = hit(nil, "EVIOLITE", "TACKLE", true)
  T.check(eviolite < onMachoke and eviolite >= math.floor(onMachoke * 2 / 3) - 2,
    ("Eviolite on Machoke: %d of %d"):format(eviolite, onMachoke))
  T.eq(hit(nil, "EVIOLITE", "TACKLE"), plain, "Eviolite on Snorlax (no evolution) does nothing")
end

-- Speed.
do
  local b, mon = battle()
  local base = b:effectiveSpeed(mon)
  mon.item = "CHOICE_SCARF"
  T.eq(b:effectiveSpeed(mon), math.floor(base * 3 / 2), "Choice Scarf: Speed x1.5 in battle")
  mon.item = "CHOICE_BAND"
  T.eq(b:effectiveSpeed(mon), base, "Choice Band leaves Speed")
end

-- Life Orb's cost, once a move, after it.
do
  local b, mon, foe = battle()
  mon.item = "LIFE_ORB"
  local hp, foeHp = mon.hp, foe.hp
  b:useMove(mon, foe, "TACKLE")
  local events = b:takeEvents()
  T.check(foe.hp < foeHp, "the Tackle landed")
  T.eq(hp - mon.hp, Items.lifeOrbCost(mon.maxHp or mon.stats.hp), "Life Orb took a tenth of the max HP")
  local said = false
  for _, ev in ipairs(events) do
    if ev.kind == "message" and tostring(ev.text):find("lost some of its") then said = true end
  end
  T.check(said, "with its line")
  mon.item = "MUSCLE_BAND"
  hp = mon.hp
  b:useMove(mon, foe, "TACKLE")
  b:takeEvents()
  T.eq(mon.hp, hp, "another item costs nothing")
end

do
  local b, mon = battle()
  T.eq(Rules.lifeOrb(b, mon, 0, nil), 0, "Life Orb: nothing when no damage was dealt")
  mon.item = "LIFE_ORB"
  T.eq(Rules.lifeOrb(b, mon, 10, function() return true end), 0, "Magic Guard spares it")
end

-- The debug rows.
do
  local inv = { LEFTOVERS = 1, LIFE_ORB = 2 }
  T.eq(Debug.fill(inv, Items.LIST, true), 11, "All battle items: eleven rows added")
  T.eq(inv.LIFE_ORB .. "," .. inv.FOCUS_SASH, "2,1", "one of each, what was there kept")
  Debug.fill(inv, Items.LIST, false)
  T.check(inv.LIFE_ORB == nil and inv.LEFTOVERS == 1, "No battle items takes only the twelve")
end

run.release()
T.finish("gleaming_items items")
