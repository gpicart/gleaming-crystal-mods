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
    T.eq(item.bagPocket, "HELD", e.id .. ": in the bag's Held items pocket (Gleaming Menus)")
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

-- ---------------------------------------------------------- PR 2

T.eq(Items.helmetCost(100), 16, "Rocky Helmet: a sixth of the attacker's max HP")
T.eq(Items.bellHeal(80) .. "," .. Items.bellHeal(3) .. "," .. Items.bellHeal(0), "10,1,0",
  "Shell Bell: an eighth of the damage, at least 1, nothing for nothing")
T.check(Items.sashHolds(50, 50, 80) and Items.sashHolds(50, 50, 50), "Focus Sash: full HP, a knockout")
T.check(not Items.sashHolds(49, 50, 80), "not below full HP")
T.check(not Items.sashHolds(50, 50, 49), "not on a hit it survives anyway")
T.check(not Items.sashHolds(1, 1, 5), "not on 1 HP (nothing to keep)")
T.eq(Items.lockOf("CHOICE_BAND", "TACKLE", "KARATE_CHOP"), "choice", "Choice: another move is locked out")
T.eq(Items.lockOf("CHOICE_BAND", "KARATE_CHOP", "KARATE_CHOP"), nil, "the locked move is free")
T.eq(Items.lockOf("CHOICE_SCARF", "TACKLE", nil), nil, "nothing locked before the first move")
T.eq(Items.lockOf("ASSAULT_VEST", "GROWL", nil, true), "vest", "Assault Vest: a status move")
T.eq(Items.lockOf("ASSAULT_VEST", "TACKLE", nil, false), nil, "not an attack")

local Contact = require("mods.gleaming_items.src.Contact")
T.check(Contact.has("TACKLE") and Contact.has("CLOSE_COMBAT") and not Contact.has("EMBER"),
  "contact: Tackle and Close Combat touch, Ember does not")

data.moves.GROWL = { id = "GROWL", name = "GROWL", power = 0, type = "NORMAL", accuracy = 100, accuracyRaw = 255,
  pp = 40, effect = "EFFECT_ATTACK_DOWN" }

local function moves(mon, list)
  mon.moves = {}
  for i, id in ipairs(list) do mon.moves[i] = { id = id, pp = 20 } end
end

-- The Choice lock.
do
  local b, mon, foe = battle()
  moves(mon, { "TACKLE", "KARATE_CHOP" })
  mon.item = "CHOICE_BAND"
  T.check(not b:moveDisabled(mon, "KARATE_CHOP"), "Choice: free before the first move")
  b:useMove(mon, foe, "TACKLE")
  b:takeEvents()
  T.check(b:moveDisabled(mon, "KARATE_CHOP"), "Choice: Karate Chop locked out after a Tackle")
  T.check(not b:moveDisabled(mon, "TACKLE"), "Tackle still free")
  T.eq(#b:usableMoves(mon), 1, "usableMoves narrows to the locked move (what the AI reads)")
  mon.moves[1].pp = 0
  T.check(not b:hasUsableMoves(mon), "the locked move out of PP: nothing usable (Struggle)")
  mon.moves[1].pp = 20
  mon.item = "LEFTOVERS"
  T.check(not b:moveDisabled(mon, "KARATE_CHOP"), "the lock goes with the item")
  mon.item = "CHOICE_BAND"
  b:clearVolatile(mon)
  T.check(not b:moveDisabled(mon, "KARATE_CHOP"), "a switch clears the lock")
end

-- The Assault Vest.
do
  local b, mon = battle()
  moves(mon, { "TACKLE", "GROWL" })
  mon.item = "ASSAULT_VEST"
  T.check(b:moveDisabled(mon, "GROWL") and not b:moveDisabled(mon, "TACKLE"), "Assault Vest: no Growl, Tackle ok")
  mon.moves[1].pp = 0
  T.check(not b:hasUsableMoves(mon), "only a status move left: Struggle")
end

-- Shell Bell.
do
  local b, mon, foe = battle()
  mon.item = "SHELL_BELL"
  mon.hp = 10
  local foeHp = foe.hp
  b:useMove(mon, foe, "TACKLE")
  b:takeEvents()
  local dealt = foeHp - foe.hp
  T.eq(mon.hp, 10 + Items.bellHeal(dealt), ("Shell Bell healed an eighth of %d"):format(dealt))
end

-- Focus Sash.
do
  local b, mon, foe = battle()
  foe.item = "FOCUS_SASH"
  b:takeEvents()
  b:dealDamage(mon, foe, 9999, {})
  local said = false
  for _, ev in ipairs(b:takeEvents()) do
    if ev.kind == "message" and tostring(ev.text):find("FOCUS SASH") then said = true end
  end
  T.eq(foe.hp, 1, "Focus Sash: on 1 HP")
  T.check(said, "with its line")
  T.eq(foe.item, nil, "the sash is used up")
  b:dealDamage(mon, foe, 9999, {})
  T.eq(foe.hp, 0, "the next hit knocks it out")
  T.eq(Rules.giveBackSashes(), 1, "given back after the battle")
  T.eq(foe.item, "FOCUS_SASH", "the holder has it again")
  foe.hp = 10
  b:dealDamage(mon, foe, 9999, {})
  T.eq(foe.hp, 0, "not below full HP")
end

-- Rocky Helmet.
do
  local b, mon, foe = battle()
  foe.item = "ROCKY_HELMET"
  local hp = mon.hp
  b:useMove(mon, foe, "TACKLE")
  b:takeEvents()
  T.eq(hp - mon.hp, Items.helmetCost(mon.maxHp or mon.stats.hp), "Rocky Helmet: Tackle costs a sixth")
  hp = mon.hp
  b:useMove(mon, foe, "EMBER")
  b:takeEvents()
  T.eq(mon.hp, hp, "Ember makes no contact")
  T.eq(Rules.rockyHelmet({ battle = b, user = mon, target = foe, moveId = "TACKLE", damage = 5 },
    function() return true end, function() return true end), 0, "Magic Guard spares it")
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
