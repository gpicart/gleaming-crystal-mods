-- Gleaming Abilities, PR 4 (docs/dev/abilities-plan.md): wave 1, the
-- abilities that change a number, on the engine's own battle (Battle.new)
-- with the mod loaded by gen1recomp's loader (tests/modkit).  One check per
-- ability at least; the ability is set on the battler for the battle
-- (volatile.gleamingAbility, what active() reads first), so the species
-- table does not matter here.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local NumberRules = require("mods.gleaming_abilities.src.NumberRules")

local MOD = "mods/gleaming_abilities"

local function species(id, index, types, speed)
  return {
    id = id, index = index, name = id,
    baseStats = { hp = 100, attack = 100, defense = 100, speed = speed or 80, specialAttack = 100,
      specialDefense = 100 },
    types = types, catchRate = 45, baseExp = 100, growthRate = "GROWTH_SLOW",
    genderRatio = 127, levelMoves = {}, evolutions = {},
  }
end

local function move(id, kind, power, effect, raw)
  return { id = id, name = id, power = power, type = kind, accuracy = 100, accuracyRaw = raw or 255, pp = 20,
    effect = effect or "EFFECT_NORMAL_HIT" }
end

local data = {
  pokemon = {
    growthRates = { GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } },
    PIDGEY = species("PIDGEY", 16, { "NORMAL", "FLYING" }),
    RATTATA = species("RATTATA", 19, { "NORMAL", "NORMAL" }),
    GASTLY = species("GASTLY", 92, { "GHOST", "POISON" }),
    SQUIRTLE = species("SQUIRTLE", 7, { "WATER", "WATER" }),
    GEODUDE = species("GEODUDE", 74, { "ROCK", "GROUND" }),
    SLOWPOKE = species("SLOWPOKE", 79, { "WATER", "PSYCHIC_TYPE" }, 30),
  },
  moves = {
    TACKLE = move("TACKLE", "NORMAL", 40),
    STRENGTH = move("STRENGTH", "NORMAL", 80),
    DIZZY_PUNCH = move("DIZZY_PUNCH", "NORMAL", 70),
    DOUBLE_EDGE = move("DOUBLE_EDGE", "NORMAL", 120, "EFFECT_RECOIL_HIT"),
    STRUGGLE = move("STRUGGLE", "NORMAL", 50, "EFFECT_RECOIL_HIT"),
    ROCK_THROW = move("ROCK_THROW", "ROCK", 50),
    EMBER = move("EMBER", "FIRE", 40),
    WATER_GUN = move("WATER_GUN", "WATER", 40),
    GROWL = move("GROWL", "NORMAL", 0, "EFFECT_ATTACK_DOWN"),
    FISSURE = move("FISSURE", "GROUND", 0, "EFFECT_OHKO", 76),
    SHAKY = move("SHAKY", "NORMAL", 80, nil, 200),
  },
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = {
      NORMAL = { id = "NORMAL", index = 0, category = "physical" },
      FIGHTING = { id = "FIGHTING", index = 1, category = "physical" },
      FLYING = { id = "FLYING", index = 2, category = "physical" },
      POISON = { id = "POISON", index = 3, category = "physical" },
      GROUND = { id = "GROUND", index = 4, category = "physical" },
      ROCK = { id = "ROCK", index = 5, category = "physical" },
      GHOST = { id = "GHOST", index = 8, category = "physical" },
      FIRE = { id = "FIRE", index = 20, category = "special" },
      WATER = { id = "WATER", index = 21, category = "special" },
      PSYCHIC_TYPE = { id = "PSYCHIC_TYPE", index = 24, category = "special" },
    },
    matchups = {
      { attacker = "NORMAL", defender = "GHOST", multiplier = 0 },
      { attacker = "NORMAL", defender = "ROCK", multiplier = 5 },
      { attacker = "WATER", defender = "ROCK", multiplier = 20 },
      { attacker = "WATER", defender = "WATER", multiplier = 5 },
      { attacker = "ROCK", defender = "FLYING", multiplier = 20 },
    } },
  items = {},
}

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_abilities
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local ab = run.loader.exports.gleaming_abilities
for _, id in ipairs(NumberRules.WORKS) do T.eq(ab.works(id), true, id .. " works") end
T.eq(#NumberRules.WORKS, 34, "34 abilities in wave 1")
for _, id in ipairs(NumberRules.WORKS) do
  T.check(ab.Abilities.exists(id), id .. " is in the table")
end

local EVEN = { attack = 15, defense = 15, speed = 15, special = 15 }
local function mon(id, level)
  local m = Mon.new(data, id, level or 50, { dvs = EVEN })
  m.hp = m.maxHp
  m.abilitySlot = 1
  m.moves = { { id = "TACKLE", pp = 35 } }
  return m
end

-- Every roll in these battles is `roll` (or the top of a smaller range):
-- 100 never lands a critical (17/256 at the first rung), always hits a
-- 255 move, and the damage roll is its highest.
local function roller(roll)
  return function(n) return (n or 1) > 1 and math.min(roll, n - 1) or 0 end
end
local function newBattle(p, e)
  return Battle.new({ data = data, party = { p }, wild = e,
    save = { player = { id = 1, badges = {} } }, random = roller(100) })
end
local function crits(b) b.random = roller(1) end

local function texts(battle)
  local out = {}
  for _, e in ipairs(battle:takeEvents()) do
    if e.text then out[#out + 1] = (e.text:gsub("\n", " ")) end
  end
  return table.concat(out, " | ")
end

-- A battle of `p` against `e`, with these abilities for it ("" for none:
-- RUN_AWAY does nothing in battle).
local function setup(pid, pab, eid, eab)
  local p, e = mon(pid), mon(eid)
  local b = newBattle(p, e)
  b:takeEvents()
  b:volatile(b.player).gleamingAbility = pab or "RUN_AWAY"
  b:volatile(b.enemy).gleamingAbility = eab or "RUN_AWAY"
  return b, b.player, b.enemy
end

local function dmg(b, user, target, moveId)
  local d, info = b:hitOnce(user, target, data.moves[moveId], { moveId = moveId, calculateOnly = true })
  return d, info
end

-- `with` / `without` near `ratio` (the rounding of a few floors).
local function near(with, without, ratio, label)
  local want = without * ratio
  T.check(math.abs(with - want) <= math.max(2, want * 0.04),
    ("%s: %d vs %d (x%.2f wanted, got x%.2f)"):format(label, with, without, ratio, with / math.max(1, without)))
end

-- Compares one hit with the ability against the same hit without.
local function compare(pid, eid, moveId, pab, eab, ratio, label, tweak)
  local b0, u0, t0 = setup(pid, nil, eid, nil)
  if tweak then tweak(b0, u0, t0) end
  local base = dmg(b0, u0, t0, moveId)
  local b1, u1, t1 = setup(pid, pab, eid, eab)
  if tweak then tweak(b1, u1, t1) end
  local with = dmg(b1, u1, t1, moveId)
  near(with, base, ratio, label)
  return with, base
end

-- Damage dealt.
compare("RATTATA", "PIDGEY", "TACKLE", "HUGE_POWER", nil, 2, "Huge Power doubles Attack")
compare("RATTATA", "PIDGEY", "TACKLE", "HUSTLE", nil, 1.5, "Hustle: Attack x1.5")
compare("RATTATA", "PIDGEY", "WATER_GUN", "HUSTLE", nil, 1, "Hustle: not special moves")
compare("RATTATA", "PIDGEY", "TACKLE", "GUTS", nil, 1, "Guts: nothing without a status")
do
  local b, u, t = setup("RATTATA", nil, "PIDGEY", nil)
  local healthy = dmg(b, u, t, "TACKLE")
  u.status = "burn"
  T.check(dmg(b, u, t, "TACKLE") < healthy, "(a burn halves the Attack)")
  b, u, t = setup("RATTATA", "GUTS", "PIDGEY", nil)
  u.status = "burn"
  near(dmg(b, u, t, "TACKLE"), healthy, 1.5, "Guts: burned, x1.5 of the healthy hit, no halving")
end
compare("RATTATA", "PIDGEY", "TACKLE", "TECHNICIAN", nil, 1.5, "Technician: 40 power x1.5")
compare("RATTATA", "PIDGEY", "STRENGTH", "TECHNICIAN", nil, 1, "Technician: not 80 power")
compare("RATTATA", "PIDGEY", "DIZZY_PUNCH", "IRON_FIST", nil, 1.2, "Iron Fist: punches x1.2")
compare("RATTATA", "PIDGEY", "TACKLE", "IRON_FIST", nil, 1, "Iron Fist: not Tackle")
compare("RATTATA", "PIDGEY", "DOUBLE_EDGE", "RECKLESS", nil, 1.2, "Reckless: Double-Edge x1.2")
compare("RATTATA", "PIDGEY", "STRUGGLE", "RECKLESS", nil, 1, "Reckless: not Struggle")
compare("GEODUDE", "RATTATA", "ROCK_THROW", "SAND_FORCE", nil, 1.3, "Sand Force: Rock x1.3 in sand",
  function(b) b.weather = "sandstorm" end)
compare("GEODUDE", "RATTATA", "ROCK_THROW", "SAND_FORCE", nil, 1, "Sand Force: nothing without sand")
compare("RATTATA", "PIDGEY", "TACKLE", "RIVALRY", nil, 1.25, "Rivalry: same gender x1.25",
  function(_, u, t) u.gender, t.gender = "male", "male" end)
compare("RATTATA", "PIDGEY", "TACKLE", "RIVALRY", nil, 0.75, "Rivalry: other gender x0.75",
  function(_, u, t) u.gender, t.gender = "male", "female" end)
compare("RATTATA", "PIDGEY", "TACKLE", "RIVALRY", nil, 1, "Rivalry: nothing against no gender",
  function(_, u, t) u.gender, t.gender = "male", "unknown" end)
compare("RATTATA", "PIDGEY", "TACKLE", "ANALYTIC", nil, 1.3, "Analytic: moving last x1.3",
  function(b) b.firstMover = "enemy" end)
compare("RATTATA", "PIDGEY", "TACKLE", "ANALYTIC", nil, 1, "Analytic: not moving first",
  function(b) b.firstMover = "player" end)
compare("RATTATA", "PIDGEY", "TACKLE", "ADAPTABILITY", nil, 4 / 3, "Adaptability: same type x2 (not x1.5)")
compare("RATTATA", "PIDGEY", "WATER_GUN", "ADAPTABILITY", nil, 1, "Adaptability: other types untouched")
compare("RATTATA", "PIDGEY", "TACKLE", "SNIPER", nil, 1.5, "Sniper: a critical x1.5 more", crits)
compare("RATTATA", "PIDGEY", "TACKLE", "SNIPER", nil, 1, "Sniper: nothing without a critical")
compare("RATTATA", "GEODUDE", "TACKLE", "TINTED_LENS", nil, 2, "Tinted Lens: resisted x2")
compare("RATTATA", "PIDGEY", "TACKLE", "TINTED_LENS", nil, 1, "Tinted Lens: neutral untouched")

-- Damage taken.
compare("PIDGEY", "RATTATA", "EMBER", nil, "THICK_FAT", 0.5, "Thick Fat: Fire at half")
compare("PIDGEY", "RATTATA", "TACKLE", nil, "THICK_FAT", 1, "Thick Fat: not Normal")
compare("PIDGEY", "RATTATA", "TACKLE", nil, "MARVEL_SCALE", 2 / 3, "Marvel Scale: Defense x1.5 with a status",
  function(_, _, t) t.status = "poison" end)
compare("PIDGEY", "GEODUDE", "WATER_GUN", nil, "FILTER", 0.75, "Filter: super effective x0.75")
compare("PIDGEY", "RATTATA", "WATER_GUN", nil, "FILTER", 1, "Filter: neutral untouched")
compare("PIDGEY", "RATTATA", "TACKLE", nil, "MULTISCALE", 0.5, "Multiscale: half at full HP")
compare("PIDGEY", "RATTATA", "TACKLE", nil, "MULTISCALE", 1, "Multiscale: nothing below full",
  function(_, _, t) t.hp = t.hp - 1 end)

-- Scrappy: Normal hits a Ghost.
do
  local b, u, t = setup("RATTATA", nil, "GASTLY", nil)
  T.eq((dmg(b, u, t, "TACKLE")), 0, "Tackle does not touch a Ghost")
  b, u, t = setup("RATTATA", "SCRAPPY", "GASTLY", nil)
  T.check(dmg(b, u, t, "TACKLE") > 0, "with Scrappy it does")
end

-- Sturdy: a full-HP hit leaves 1 HP, with its line; not below full.
do
  local b, u, t = setup("RATTATA", nil, "GEODUDE", "STURDY")
  b:dealDamage(u, t, 9999, {})
  T.eq(t.hp, 1, "Sturdy: on 1 HP")
  local line = texts(b)
  T.check(line:find("GEODUDE's Sturdy!", 1, true) ~= nil, "Sturdy says so: " .. line)
  b:dealDamage(u, t, 9999, {})
  T.eq(t.hp, 0, "not when it is not at full HP")
  b, u, t = setup("RATTATA", nil, "GEODUDE", "STURDY")
  b:volatile(t).substitute = 10
  b:dealDamage(u, t, 9999, {})
  T.eq(t.hp, t.maxHp, "a Substitute takes the hit first")
  -- The one-hit KO moves do not affect it.
  b, u, t = setup("RATTATA", nil, "GEODUDE", "STURDY")
  b:useMove(u, t, "FISSURE")
  line = texts(b)
  T.eq(t.hp, t.maxHp, "Fissure: no KO")
  T.check(line:find("Sturdy!", 1, true) and line:find("doesn't affect", 1, true),
    "Sturdy, then it doesn't affect: " .. line)
end

-- Rock Head: no recoil, no recoil line; Struggle's still hurts.
do
  local b, u, t = setup("RATTATA", "ROCK_HEAD", "PIDGEY", nil)
  local hp = u.hp
  b:useMove(u, t, "DOUBLE_EDGE")
  local line = texts(b)
  T.check(t.hp < t.maxHp, "Double-Edge hit")
  T.eq(u.hp, hp, "Rock Head: no recoil")
  T.eq(line:lower():find("recoil", 1, true), nil, "and no recoil line: " .. line)
  b, u, t = setup("RATTATA", nil, "PIDGEY", nil)
  b:useMove(u, t, "DOUBLE_EDGE")
  T.check(u.hp < u.maxHp, "without it, recoil")
  b, u, t = setup("RATTATA", "ROCK_HEAD", "PIDGEY", nil)
  u.moves = { { id = "STRUGGLE", pp = 1 } }
  b:useMove(u, t, "STRUGGLE")
  T.check(u.hp < u.maxHp, "Struggle still hurts a Rock Head")
end

-- Criticals.
do
  local b, u, t = setup("RATTATA", nil, "GEODUDE", nil)
  crits(b)
  local _, info = dmg(b, u, t, "TACKLE")
  T.eq(info.critical, true, "(a roll of 1 lands a critical)")
  b, u, t = setup("RATTATA", nil, "GEODUDE", "BATTLE_ARMOR")
  crits(b)
  _, info = dmg(b, u, t, "TACKLE")
  T.eq(info.critical, false, "Battle Armor: no critical")
  b, u, t = setup("RATTATA", nil, "GEODUDE", "SHELL_ARMOR")
  crits(b)
  _, info = dmg(b, u, t, "TACKLE")
  T.eq(info.critical, false, "Shell Armor: no critical")
  -- Super Luck: one rung up.
  local hook = NumberRules.critHook(function() return true end, ab.active)
  b, u = setup("RATTATA", "SUPER_LUCK", "GEODUDE", nil)
  local c = { battle = b, attacker = u, criticalLevel = 0 }
  hook(function(ctx) return ctx.criticalLevel end, c)
  T.eq(c.criticalLevel, 1, "Super Luck: ladder +1")
end

-- Accuracy: a roll of `roll` against SHAKY (accuracy byte 200).
local function hits(pab, eab, roll, moveId, tweak)
  local b, u, t = setup("RATTATA", pab, "PIDGEY", eab)
  if tweak then tweak(b, u, t) end
  b.random = roller(roll)
  return b:accuracyRoll(data.moves[moveId or "SHAKY"], u, t)
end
T.eq(hits(nil, nil, 199), true, "(200: a roll of 199 hits)")
T.eq(hits(nil, nil, 200), false, "(and 200 misses)")
T.eq(hits("COMPOUND_EYES", nil, 250), true, "Compound Eyes: 200 -> 255")
T.eq(hits("HUSTLE", nil, 170), false, "Hustle: 200 -> 160, a 170 misses")
T.eq(hits("HUSTLE", nil, 150), true, "and a 150 hits")
T.eq(hits("NO_GUARD", nil, 255), true, "No Guard: always")
T.eq(hits(nil, "NO_GUARD", 255), true, "No Guard on the target: always")
T.eq(hits(nil, "SAND_VEIL", 170, nil, function(b) b.weather = "sandstorm" end), false, "Sand Veil in sand: x0.8")
T.eq(hits(nil, "SAND_VEIL", 170), true, "Sand Veil without sand: nothing")
T.eq(hits(nil, "SNOW_CLOAK", 170, nil, function(b) b.weather = "hail" end), false, "Snow Cloak in hail: x0.8")
T.eq(hits(nil, "TANGLED_FEET", 120, nil, function(b, _, t) b:volatile(t).confuseCount = 2 end), false,
  "Tangled Feet confused: x0.5")
T.eq(hits(nil, "TANGLED_FEET", 120), true, "Tangled Feet not confused: nothing")
T.eq(hits(nil, "WONDER_SKIN", 130, "GROWL"), false, "Wonder Skin: Growl at half")
T.eq(hits(nil, "WONDER_SKIN", 130, "TACKLE"), true, "Wonder Skin: not attacks")
T.eq(hits(nil, nil, 190, nil, function(b) b.stages.enemy.evasion = 1 end), false, "(+1 evasion: 190 misses)")
T.eq(hits("KEEN_EYE", nil, 190, nil, function(b) b.stages.enemy.evasion = 1 end), true,
  "Keen Eye: the raised evasion ignored")
do
  local b = setup("RATTATA", "KEEN_EYE", "PIDGEY", nil)
  b.stages.enemy.evasion = 2
  b:accuracyRoll(data.moves.SHAKY, b.player, b.enemy)
  T.eq(b.stages.enemy.evasion, 2, "Keen Eye: the stage is put back")
end
-- Cloud Nine turns the weather off for these rules.
T.eq(hits(nil, "SAND_VEIL", 170, nil, function(b)
  b.weather = "sandstorm"
  b:volatile(b.player).gleamingAbility = "CLOUD_NINE"
end), true, "Cloud Nine: no Sand Veil")

-- No Guard reaches Fly.
do
  local b, u, t = setup("RATTATA", "NO_GUARD", "PIDGEY", nil)
  b:volatile(t).vanished, b:volatile(t).chargeMove = true, "FLY"
  b:useMove(u, t, "TACKLE")
  T.check(t.hp < t.maxHp, "No Guard hits a flying Pokemon")
  b, u, t = setup("RATTATA", nil, "PIDGEY", nil)
  b:volatile(t).vanished, b:volatile(t).chargeMove = true, "FLY"
  b:useMove(u, t, "TACKLE")
  T.eq(t.hp, t.maxHp, "(without it, it misses)")
end

-- Speed.
local function speedOf(id, ab2, tweak)
  local b, u = setup("SLOWPOKE", id, "PIDGEY", ab2)
  if tweak then tweak(b, u) end
  return b:effectiveSpeed(u)
end
local base = speedOf(nil)
T.eq(speedOf("SWIFT_SWIM", nil, function(b) b.weather = "rain" end), base * 2, "Swift Swim: x2 in rain")
T.eq(speedOf("SWIFT_SWIM"), base, "Swift Swim: dry, nothing")
T.eq(speedOf("CHLOROPHYLL", nil, function(b) b.weather = "sun" end), base * 2, "Chlorophyll: x2 in sun")
T.eq(speedOf("SAND_RUSH", nil, function(b) b.weather = "sandstorm" end), base * 2, "Sand Rush: x2 in sand")
T.eq(speedOf("SWIFT_SWIM", "CLOUD_NINE", function(b) b.weather = "rain" end), base,
  "Swift Swim under Cloud Nine: nothing")
T.eq(speedOf("QUICK_FEET", nil, function(_, u) u.status = "paralyze" end), math.floor(base * 3 / 2),
  "Quick Feet: paralyzed, x1.5 and no quartering")
T.eq(speedOf(nil, nil, function(_, u) u.status = "paralyze" end) < base, true, "(paralysis cuts it without)")

-- Prankster: a status move goes one step sooner.
do
  local hook = NumberRules.orderHook(function() return true end, ab.active)
  local b, u, t = setup("SLOWPOKE", "PRANKSTER", "PIDGEY", nil)
  local function order(pm, em)
    return hook(function() return "speed" end, u, data.moves[pm], t, data.moves[em],
      { battle = b, playerMove = pm, enemyMove = em })
  end
  T.eq(order("GROWL", "TACKLE"), true, "Prankster Growl beats a faster Tackle")
  T.eq(order("TACKLE", "TACKLE"), "speed", "an attack: Speed decides")
  b.movePriority = function(_, id) return id == "SHAKY" and 1 or 0 end
  T.eq(order("GROWL", "SHAKY"), "speed", "against a +1 move: a tie, Speed decides")
  b.movePriority = nil
  T.eq(rawget(b, "movePriority"), nil, "the battle's own priority is back")
end

-- ABILITIES OFF: nothing.
do
  run.loader.modOptions.gleaming_abilities = run.loader.modOptions.gleaming_abilities or {}
  run.loader.modOptions.gleaming_abilities.abilities = false
  compare("RATTATA", "PIDGEY", "TACKLE", "HUGE_POWER", nil, 1, "OFF: no Huge Power")
  T.eq(hits("COMPOUND_EYES", nil, 250), false, "OFF: no Compound Eyes")
  T.eq(speedOf("SWIFT_SWIM", nil, function(b) b.weather = "rain" end), base, "OFF: no Swift Swim")
  local b, u, t = setup("RATTATA", nil, "GEODUDE", "STURDY")
  b:dealDamage(u, t, 9999, {})
  T.eq(t.hp, 0, "OFF: no Sturdy")
  run.loader.modOptions.gleaming_abilities.abilities = true
end

run.release()
T.finish("gleaming_abilities numbers")
