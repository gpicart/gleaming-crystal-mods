-- Gleaming Abilities as IMPROVED and SHARP read it (src/Ability.lua,
-- abilities PR 11), on gen1recomp's real Crystal battle engine with the mod
-- loaded through the real loader and a stand-in for that mod's exports.  No ROM: the moves, species and types are
-- typed here, with the effects and types Crystal gives them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Works = require("mods.gleaming_ai.src.Works")

local MOD = "mods/gleaming_ai"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves = {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end

local function species(id, types, speed)
  return { id = id, index = 1, name = id, baseStats = {
    hp = 100, attack = 100, defense = 100, speed = speed or 100,
    specialAttack = 100, specialDefense = 100 }, types = types,
    catchRate = 45, baseExp = 100, growthRate = "GROWTH_MEDIUM_FAST",
    genderRatio = 127, levelMoves = {}, evolutions = {} }
end

local function gameData()
  local data = T.fixtures.fresh()
  data.moves = { generation = 2, source = "ROM:Moves" }
  local function move(id, type_, power, effect, accuracy)
    data.moves[id] = { id = id, index = crystalMoves[id], name = id, type = type_,
      power = power, accuracy = accuracy or 100, accuracyRaw = 255, pp = 20,
      effect = effect, effectChance = 0, effectChanceRaw = 0 }
  end
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  move("EMBER", "FIRE", 40, "EFFECT_BURN_HIT")
  move("EARTHQUAKE", "GROUND", 100, "EFFECT_EARTHQUAKE")
  move("LICK", "GHOST", 20, "EFFECT_PARALYZE_HIT")
  move("NIGHT_SHADE", "GHOST", 1, "EFFECT_LEVEL_DAMAGE")
  move("THUNDER_WAVE", "ELECTRIC", 0, "EFFECT_PARALYZE")
  move("POISONPOWDER", "POISON", 0, "EFFECT_POISON")
  move("SING", "NORMAL", 0, "EFFECT_SLEEP")
  move("SUPERSONIC", "NORMAL", 0, "EFFECT_CONFUSE")
  move("GROWL", "NORMAL", 0, "EFFECT_ATTACK_DOWN")
  move("HARDEN", "NORMAL", 0, "EFFECT_DEFENSE_UP")
  move("TELEPORT", "PSYCHIC_TYPE", 0, "EFFECT_TELEPORT")
  move("DISABLE", "NORMAL", 0, "EFFECT_DISABLE")
  move("SPITE", "GHOST", 0, "EFFECT_SPITE")
  move("FORESIGHT", "NORMAL", 0, "EFFECT_FORESIGHT")
  move("PSYCH_UP", "NORMAL", 0, "EFFECT_PSYCH_UP")
  move("FOCUS_ENERGY", "NORMAL", 0, "EFFECT_FOCUS_ENERGY")
  move("SNORE", "NORMAL", 40, "EFFECT_SNORE")
  move("SLEEP_TALK", "NORMAL", 0, "EFFECT_SLEEP_TALK")
  move("REFLECT", "PSYCHIC_TYPE", 0, "EFFECT_REFLECT")
  move("SAFEGUARD", "NORMAL", 0, "EFFECT_SAFEGUARD")
  move("BELLY_DRUM", "NORMAL", 0, "EFFECT_BELLY_DRUM")
  move("RECOVER", "NORMAL", 0, "EFFECT_HEAL")
  move("COUNTER", "FIGHTING", 1, "EFFECT_COUNTER")
  move("MIRROR_COAT", "PSYCHIC_TYPE", 1, "EFFECT_MIRROR_COAT")
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")
  move("LEECH_SEED", "GRASS", 0, "EFFECT_LEECH_SEED")
  move("SANDSTORM", "ROCK", 0, "EFFECT_SANDSTORM")
  move("DREAM_EATER", "PSYCHIC_TYPE", 100, "EFFECT_DREAM_EATER")
  for _, m in pairs(data.moves) do
    if type(m) == "table" then m.accuracyRaw = math.floor(m.accuracy * 255 / 100) end
  end
  data.pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
      squared = 0, linear = 0, constant = 0 } },
    PLAIN = species("PLAIN", { "NORMAL", "NORMAL" }),
    SLOW = species("SLOW", { "NORMAL", "NORMAL" }, 20),
    FAST = species("FAST", { "NORMAL", "NORMAL" }, 200),
    BIRD = species("BIRD", { "NORMAL", "FLYING" }),
    MUD = species("MUD", { "GROUND", "GROUND" }),
    SPOOK = species("SPOOK", { "GHOST", "GHOST" }),
    WEED = species("WEED", { "GRASS", "POISON" }),
  }
  data.items = {}
  data.text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  data.type_chart = { types = {}, matchups = {
    { attacker = "GROUND", defender = "FLYING", multiplier = 0 },
    { attacker = "ELECTRIC", defender = "GROUND", multiplier = 0 },
    { attacker = "GHOST", defender = "NORMAL", multiplier = 0 },
    { attacker = "NORMAL", defender = "GHOST", multiplier = 0 },
    { attacker = "FIGHTING", defender = "GHOST", multiplier = 0 },
    { attacker = "GROUND", defender = "GHOST", multiplier = 20 },
    { attacker = "FIRE", defender = "GRASS", multiplier = 20 },
  }, battleRules = require("tests.gen2_battle_rules_fixture")() }
  for name, index in pairs(manifest.constants.types) do
    data.type_chart.types[name] = { index = index, name = name,
      category = index >= 20 and "special" or "physical" }
  end
  return data
end

local run = T.sdk.loadMods({ MOD }, { data = gameData(), generation = 2 })
local loaded = run.loader.mods.gleaming_ai
T.eq(loaded and loaded.state, "loaded", "the mod loads: "
  .. tostring(loaded and (loaded.failure or loaded.skipReason)))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
local data = run.data

local function setLevel(level)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_ai = run.loader.modOptions.gleaming_ai or {}
  run.loader.modOptions.gleaming_ai.trainerAi = level
end

local function newMon(id, moves, level)
  local mon = Mon.new(data, id, level or 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  mon.moves = {}
  for _, m in ipairs(moves) do mon.moves[#mon.moves + 1] = { id = m, pp = 20, maxPp = 20 } end
  return mon
end

-- A trainer battle: `enemies` and `players` are { species, { moves } } rows.
-- `flags` is the class's AI word (0: Crystal picks at random).
local counter = 0
local function battle(enemies, players, flags, rolls)
  local party, foes = {}, {}
  for i, row in ipairs(players) do party[i] = newMon(row[1], row[2], row[3]) end
  for i, row in ipairs(enemies) do foes[i] = newMon(row[1], row[2], row[3]) end
  local queue = rolls or {}
  return Battle.new({ data = data, party = party,
    trainer = { class = 1, classId = "TEST", name = "TEST", party = foes, items = {},
      attributes = { 0, 0, 0, (flags or 0) % 256, math.floor((flags or 0) / 256), 0, 0, 0 } },
    random = function(n)
      local value = table.remove(queue, 1)
      if value == nil then counter = counter + 1 value = counter end
      return value % n
    end })
end

local function why(b, id, mon) return Works.reason(b, mon or b.enemy, id) end

-- ------------------------------------------------------------------
-- Gleaming Abilities as IMPROVED and SHARP read it (src/Ability.lua,
-- abilities PR 11).  A stand-in for that mod's exports: each Pokemon
-- carries its ability in `fake`, the player's is shown once `seen` is set,
-- and `useless` answers by a small table of the real mod's rules.
local Ability = require("mods.gleaming_ai.src.Ability")
local Hits = require("mods.gleaming_ai.src.Hits")
local Value = require("mods.gleaming_ai.src.Value")

local DRINKS = { VOLT_ABSORB = "ELECTRIC", LEVITATE = "GROUND", FLASH_FIRE = "FIRE" }
local abilitiesOn = true
local fake = {
  on = function() return abilitiesOn end,
  active = function(_, mon) return mon.fake end,
  of = function(mon) return mon.fake end,
  seen = function(_, mon) return mon.seen == true end,
  useless = function(b, attacker, defender, id)
    local def = b:moveDef(id)
    if id == "REST" and attacker.fake == "INSOMNIA" then return "INSOMNIA" end
    local theirs = defender.fake
    if theirs and def and DRINKS[theirs] == def.type and ((def.power or 0) > 0 or theirs ~= "LEVITATE") then
      return theirs
    end
    if theirs == "INSOMNIA" and def and def.effect == "EFFECT_SLEEP" then return theirs end
    return nil
  end,
  weather = function(b)
    for _, m in ipairs({ b.player, b.enemy }) do if m.fake == "CLOUD_NINE" then return nil end end
    return b.weather
  end,
  traps = function(_, holder, foe)
    if holder.fake == "SHADOW_TAG" and foe.fake ~= "SHADOW_TAG" then return "SHADOW_TAG" end
    return nil
  end,
}
Ability.find = function(id)
  if id == "gleaming_abilities" then return { exports = fake } end
  return nil
end

do
  local extra = {}
  local function move(id, type_, power, effect)
    data.moves[id] = { id = id, index = crystalMoves[id], name = id, type = type_, power = power,
      accuracy = 100, accuracyRaw = 255, pp = 20, effect = effect, effectChance = 0, effectChanceRaw = 0 }
    extra[#extra + 1] = id
  end
  move("THUNDERSHOCK", "ELECTRIC", 40, "EFFECT_PARALYZE_HIT")
  move("REST", "PSYCHIC_TYPE", 0, "EFFECT_HEAL")
  move("RAIN_DANCE", "WATER", 0, "EFFECT_RAIN_DANCE")
  move("MEAN_LOOK", "NORMAL", 0, "EFFECT_MEAN_LOOK")
end

local function with(mon, ability, seen)
  mon.fake, mon.seen = ability, seen
  return mon
end

-- A move the player's ability stops: IMPROVED once shown, SHARP always.
do
  setLevel("improved")
  local b = battle({ { "PLAIN", { "THUNDERSHOCK", "TACKLE", "SING", "EARTHQUAKE" } } },
    { { "PLAIN", { "TACKLE" } } })
  with(b.player, "VOLT_ABSORB", false)
  T.eq(why(b, "THUNDERSHOCK"), nil, "IMPROVED: Volt Absorb not shown yet, ThunderShock may be tried")
  b.player.seen = true
  T.eq(why(b, "THUNDERSHOCK"), "ability", "IMPROVED: Volt Absorb shown, ThunderShock does not work")
  T.eq(why(b, "TACKLE"), nil, "Tackle still works against Volt Absorb")
  T.eq(Hits.damage(b, b.enemy, b.player, "THUNDERSHOCK"), 0, "ThunderShock reads as no damage once shown")
  setLevel("sharp")
  b.player.seen = false
  T.eq(why(b, "THUNDERSHOCK"), "ability", "SHARP knows Volt Absorb before it is shown")
  with(b.player, "INSOMNIA")
  T.eq(why(b, "SING"), "ability", "SHARP: Sing into Insomnia")
  with(b.player, "LEVITATE")
  T.eq(why(b, "EARTHQUAKE"), "ability", "SHARP: Earthquake into Levitate")
  abilitiesOn = false
  T.eq(why(b, "EARTHQUAKE"), nil, "ABILITIES OFF: Earthquake works")
  abilitiesOn = true
  setLevel("crystal")
end

-- Its own ability, always known: Rest under Insomnia; and the player's
-- threat into its own Volt Absorb is none.
do
  setLevel("improved")
  local b = battle({ { "PLAIN", { "REST", "TACKLE" } } }, { { "PLAIN", { "THUNDERSHOCK" } } })
  with(b.enemy, "INSOMNIA")
  b.enemy.hp = 1
  T.eq(why(b, "REST"), "ability", "Rest under its own Insomnia")
  with(b.enemy, "VOLT_ABSORB")
  b.enemy.hp = b.enemy.maxHp
  T.eq(Hits.damage(b, b.player, b.enemy, "THUNDERSHOCK", "max"), 0,
    "the player's ThunderShock into its own Volt Absorb does nothing")
  T.eq(Ability.stopsDef(b, b.enemy, { type = "ELECTRIC", power = 60 }), "VOLT_ABSORB",
    "an assumed Electric move of the player's into Volt Absorb")
  with(b.enemy, nil)
  T.check((Hits.damage(b, b.player, b.enemy, "THUNDERSHOCK", "max") or 0) > 0, "with no ability it hurts")
  setLevel("crystal")
end

-- Cloud Nine: a weather move does nothing; the weather the damage reads.
do
  setLevel("improved")
  local b = battle({ { "PLAIN", { "RAIN_DANCE", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  T.eq(why(b, "RAIN_DANCE"), nil, "Rain Dance works with no Cloud Nine")
  with(b.enemy, "CLOUD_NINE")
  T.eq(why(b, "RAIN_DANCE"), "cloudnine", "Rain Dance with its own Cloud Nine out")
  with(b.enemy, nil)
  with(b.player, "CLOUD_NINE", false)
  T.eq(why(b, "RAIN_DANCE"), nil, "the player's Cloud Nine, not shown, is not known on IMPROVED")
  b.player.seen = true
  T.eq(why(b, "RAIN_DANCE"), "cloudnine", "the player's Cloud Nine once shown")
  b.weather = "rain"
  T.eq(Ability.weather(b), nil, "the damage reads no weather under Cloud Nine")
  with(b.player, nil)
  T.eq(Ability.weather(b), "rain", "and the rain without it")
  setLevel("crystal")
end

-- Trapping: held by the player's Shadow Tag; Mean Look while its own holds.
do
  setLevel("improved")
  local b = battle({ { "PLAIN", { "MEAN_LOOK", "TACKLE" } }, { "PLAIN", { "TACKLE" } } },
    { { "PLAIN", { "TACKLE" } } })
  T.eq(Works.trapped(b), false, "free with no ability")
  with(b.player, "SHADOW_TAG")
  T.eq(Works.trapped(b), true, "held by the player's Shadow Tag")
  with(b.player, nil)
  T.eq(why(b, "MEAN_LOOK"), nil, "Mean Look works")
  with(b.enemy, "SHADOW_TAG")
  T.eq(why(b, "MEAN_LOOK"), "already", "Mean Look while its own Shadow Tag holds the player")
  setLevel("crystal")
end

-- Intimidate on a switch or a replacement.
do
  setLevel("sharp")
  local b = battle({ { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } }, { "PLAIN", { "TACKLE" } } },
    { { "PLAIN", { "TACKLE" } } })
  b.player.stats.attack, b.player.stats.specialAttack = 200, 50
  local plain, scary = b.enemyParty[2], b.enemyParty[3]
  with(scary, "INTIMIDATE")
  local r = require("mods.gleaming_ai.src.Record").of(b)
  r.shown = r.shown or {}
  T.check(Ability.intimidates(b, scary), "Intimidate lowers a plain player's Attack")
  T.check(not Ability.intimidates(b, plain), "no Intimidate, no drop")
  local a, c = Value.threat(b, plain), Value.threat(b, scary)
  T.check(c < a, ("the player's threat is lower into Intimidate (%d < %d)"):format(c, a))
  T.eq(Works.bestBench(b), 3, "IMPROVED's pick between two alike: the one with Intimidate")
  with(b.player, "CLEAR_BODY")
  T.check(not Ability.intimidates(b, scary), "SHARP knows Clear Body keeps the Attack")
  with(b.player, "DEFIANT")
  T.check(not Ability.intimidates(b, scary), "nor into Defiant")
  T.eq(Works.bestBench(b), 2, "into Defiant the first of the two")
  with(b.player, nil)
  T.eq(((b.stages.player or {}).attack or 0), 0, "the reading puts the player's Attack back")
  setLevel("crystal")
end

-- Sturdy at full HP is not a knock-out in one hit.
do
  setLevel("sharp")
  local b = battle({ { "PLAIN", { "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  b.player.hp = 1
  b.player.maxHp = 1
  b.player.stats.hp = 1
  T.eq(#Hits.knockOuts(b, b:usableMoves(b.enemy)), 1, "a 1 HP Pokemon falls to Tackle")
  with(b.player, "STURDY")
  T.eq(#Hits.knockOuts(b, b:usableMoves(b.enemy)), 0, "with Sturdy at full HP it does not")
  setLevel("crystal")
end

Ability.find = nil
T.finish("gleaming_ai reads abilities")
