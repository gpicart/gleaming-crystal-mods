-- Gleaming Abilities, pull request 9 (docs/dev/abilities-plan.md): the
-- trainers' slot and the layer on Crystal's trainer AI, on the engine's own
-- battle (Battle.new) with the mod loaded by gen1recomp's loader.  The data
-- is wave 2's made-up fixture (tests/wave2_data.lua).  No ROM.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Ai = require("src.battle.gen2.Ai")
local Species = require("mods.gleaming_abilities.src.Species")
local TrainerAi = require("mods.gleaming_abilities.src.TrainerAi")

local MOD = "mods/gleaming_abilities"
local data = require("mods.gleaming_abilities.tests.wave2_data")(T)
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
data = run.data
T.eq(run.mods.gleaming_abilities and run.mods.gleaming_abilities.state, "loaded",
  "the mod loads: " .. table.concat(run.errors, "; "))
local ab = run.loader.exports.gleaming_abilities
T.check(type(ab.seen) == "function" and type(ab.useless) == "function", "seen and useless exported")
local layer = data.gen2AiClasses and data.gen2AiClasses[TrainerAi.ID]
T.check(layer ~= nil and type(layer.score) == "function", "the AI layer is registered")
T.eq(layer and layer.flag, nil, "with no flag: every class that runs AI runs it")

local function mon(id, ability, moves)
  local m = Mon.new(data, id, 30, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  m.hp = m.maxHp
  m.abilitySlot = nil
  if ability then
    for i, a in ipairs(Species.list(id)) do if a == ability and not m.abilitySlot then m.abilitySlot = i end end
    assert(m.abilitySlot, id .. " has no " .. ability)
  end
  m.moves = {}
  for i, mv in ipairs(moves or { "TACKLE" }) do m.moves[i] = { id = mv, pp = 20 } end
  m.gender = "male"
  return m
end

-- BASIC only: AI word 0x0001 in bytes 4 and 5.
local function trainer(party, class, member)
  return { classId = class or "YOUNGSTER", memberId = member or 1, party = party, name = "JOEY",
    attributes = { 0, 0, 10, 1, 0, 0, 0, 0 } }
end

local function newBattle(party, enemyParty, class, member)
  return Battle.new({ data = data, party = party, trainer = trainer(enemyParty, class, member),
    save = { player = { id = 1, badges = {} } },
    random = function(n) if n == 256 then return 100 end return 0 end })
end

local function score(b, moveId)
  return layer.score({ move = { id = moveId } }, b:moveDef(moveId), 20)
end

-- ------------------------------------------------------------- the slot

do
  local a = TrainerAi.slot("YOUNGSTER", 1, 1)
  T.eq(a, TrainerAi.slot("YOUNGSTER", 1, 1), "the same trainer and place: the same slot")
  local seenSlots = {}
  for i = 1, 6 do seenSlots[TrainerAi.slot("BUG_CATCHER", 3, i)] = true end
  T.check(seenSlots[1] and seenSlots[2], "a team of six is not all one slot")
  local ones = 0
  for c = 1, 200 do
    for i = 1, 6 do if TrainerAi.slot("CLASS" .. c, c % 7, i) == 1 then ones = ones + 1 end end
  end
  T.check(ones > 500 and ones < 700, "about half of 1200 Pokemon get slot 1: " .. ones)

  -- Every Pokemon of a team gets its slot on battle.started; one a mod
  -- wrote is kept.
  local party = { mon("RATTATA"), mon("PIDGEY"), mon("ZUBAT") }
  party[3].abilitySlot = 3
  local b = newBattle({ mon("SNORLAX") }, party, "BUG_CATCHER", 3)
  T.eq(party[1].abilitySlot, TrainerAi.slot("BUG_CATCHER", 3, 1), "the first one's slot")
  T.eq(party[2].abilitySlot, TrainerAi.slot("BUG_CATCHER", 3, 2), "the second one's slot")
  T.eq(party[3].abilitySlot, 3, "a written slot is kept")
  T.check(b.trainer ~= nil, "a trainer battle")
  -- A rematch with fresh Pokemon: the same answer.
  local again = { mon("RATTATA"), mon("PIDGEY") }
  newBattle({ mon("SNORLAX") }, again, "BUG_CATCHER", 3)
  T.eq(again[1].abilitySlot, party[1].abilitySlot, "a rematch: the same slot")
  -- A wild Pokemon is not a trainer's.
  local wild = mon("RATTATA")
  Battle.new({ data = data, party = { mon("SNORLAX") }, wild = wild, save = { player = { id = 1, badges = {} } },
    random = function() return 0 end })
  T.check(wild.abilitySlot ~= nil, "a wild one still gets its own roll")
end

-- --------------------------------------------------------- useless

do
  local b = newBattle({ mon("GASTLY", "LEVITATE") }, { mon("RHYHORN", nil, { "EARTHQUAKE", "TACKLE" }) })
  local function u(defId, ability, moveId, attacker)
    local d = mon(defId, ability)
    return ab.useless(b, attacker or b.enemy, d, moveId)
  end
  T.eq(u("GASTLY", "LEVITATE", "EARTHQUAKE"), "LEVITATE", "Levitate: a Ground attack")
  T.eq(u("GASTLY", "LEVITATE", "SAND_ATTACK"), nil, "Levitate: not a Ground status move")
  T.eq(u("JOLTEON", "VOLT_ABSORB", "THUNDERSHOCK"), "VOLT_ABSORB", "Volt Absorb")
  T.eq(u("JOLTEON", "VOLT_ABSORB", "THUNDER_WAVE"), "VOLT_ABSORB", "Volt Absorb: Thunder Wave too")
  T.eq(u("POLIWAG", "WATER_ABSORB", "WATER_GUN"), "WATER_ABSORB", "Water Absorb")
  T.eq(u("DROWZEE", "INSOMNIA", "SING"), "INSOMNIA", "Insomnia: a sleep move")
  T.eq(u("DROWZEE", "INSOMNIA", "TACKLE"), nil, "Insomnia: an attack is fine")
  T.eq(u("TENTACOOL", "CLEAR_BODY", "GROWL"), "CLEAR_BODY", "Clear Body: Growl")
  T.eq(u("TENTACOOL", "CLEAR_BODY", "AURORA_BEAM"), nil, "Clear Body: an attack with a drop still hurts")
  T.eq(u("KRABBY", "HYPER_CUTTER", "LEER"), nil, "Hyper Cutter: Defense can drop")
  T.eq(u("KRABBY", "HYPER_CUTTER", "CHARM"), "HYPER_CUTTER", "Hyper Cutter: Attack cannot")
  T.eq(u("SLOWPOKE", "OWN_TEMPO", "CONFUSE_RAY"), "OWN_TEMPO", "Own Tempo: Confuse Ray")
  T.eq(u("SLOWPOKE", "OWN_TEMPO", "SWAGGER"), "OWN_TEMPO", "Own Tempo: Swagger")
  T.eq(u("PSYDUCK", "DAMP", "EXPLOSION"), "DAMP", "Damp: Explosion")
  T.eq(u("SKARMORY", "STURDY", "TACKLE"), nil, "Sturdy: an attack is fine")
  T.eq(u("PIDGEY", "KEEN_EYE", "SAND_ATTACK"), "KEEN_EYE", "Keen Eye: an accuracy drop")
  -- Rest under the user's own Insomnia.
  local drowzee = mon("DROWZEE", "INSOMNIA")
  T.eq(ab.useless(b, drowzee, mon("RATTATA"), "REST"), "INSOMNIA", "Rest under the user's Insomnia")
  -- The attacker's Mold Breaker: Levitate does not count (Pinsir is not in
  -- the fixture: a battle-written ability stands in).
  local breaker = mon("RHYHORN")
  breaker.volatile = { gleamingAbility = "MOLD_BREAKER" }
  T.eq(u("GASTLY", "LEVITATE", "EARTHQUAKE", breaker), nil, "Mold Breaker's Earthquake hits a Levitate")
  T.eq(rawget(b, "gleamingBreaker"), nil, "and the battle is left as it was")
  -- A bench Pokemon on either side.
  local bench = mon("JOLTEON", "VOLT_ABSORB")
  T.eq(ab.useless(b, mon("RATTATA"), bench, "THUNDERSHOCK"), "VOLT_ABSORB", "two bench Pokemon")
end

-- ------------------------------------------------------------- the layer

do
  local gastly = mon("GASTLY", "LEVITATE")
  local rhyhorn = mon("RHYHORN", nil, { "EARTHQUAKE", "TACKLE" })
  local b = newBattle({ gastly }, { rhyhorn })
  T.eq(score(b, "EARTHQUAKE"), 20, "not seen yet: the trainer can walk into it")
  T.eq(ab.seen(b, gastly), false, "nothing seen")
  T.eq(b:enemyMove(), "EARTHQUAKE", "so Crystal's AI can still pick Earthquake")
  b.firstMover = "enemy"
  b:useMove(rhyhorn, gastly, "EARTHQUAKE")
  T.eq(ab.seen(b, gastly, "LEVITATE"), true, "Levitate's line was shown")
  T.eq(score(b, "EARTHQUAKE"), 20 + TrainerAi.DISMISS, "seen: Earthquake is dismissed")
  T.eq(score(b, "TACKLE"), 20, "Tackle is not")
  for _ = 1, 5 do
    T.eq(b:enemyMove(), "TACKLE", "Crystal's AI now picks Tackle")
  end
  -- A new battle forgets.
  local b2 = newBattle({ gastly }, { mon("RHYHORN", nil, { "EARTHQUAKE", "TACKLE" }) })
  T.eq(score(b2, "EARTHQUAKE"), 20, "a new battle: not seen")
  -- ABILITIES OFF: the layer does nothing.
  run.loader.modOptions.gleaming_abilities = run.loader.modOptions.gleaming_abilities or {}
  run.loader.modOptions.gleaming_abilities.abilities = false
  T.eq(score(b, "EARTHQUAKE"), 20, "ABILITIES OFF: nothing dismissed")
  T.eq(ab.useless(b, rhyhorn, gastly, "EARTHQUAKE"), nil, "and nothing is useless")
  run.loader.modOptions.gleaming_abilities.abilities = true
end

-- The user's own ability: known from the start.
do
  local drowzee = mon("DROWZEE", "INSOMNIA", { "REST", "TACKLE" })
  local b = newBattle({ mon("RATTATA") }, { drowzee })
  T.eq(score(b, "REST"), 20 + TrainerAi.DISMISS, "Rest under its own Insomnia is dismissed at once")
end

-- With an AI word of zero the layer never runs (Crystal picks at random).
T.eq(Ai.flagsOf(trainer({}).attributes), 1, "the test trainer runs BASIC")

run.release()
T.finish("gleaming_abilities trainers")
