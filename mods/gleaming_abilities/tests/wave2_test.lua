-- Gleaming Abilities, wave 2 (docs/dev/abilities-plan.md, pull request 5):
-- moves stopped or drunk, status, stat drops, trapping and running, one
-- check per ability at least, on the engine's own battle (Battle.new) with
-- the mod loaded by gen1recomp's loader (tests/modkit).
--
-- No ROM: the moves below are made up in the shape gen1recomp's import
-- writes them; the species are Crystal's ids (the mod's table is keyed by
-- them) with made-up stats.  Status moves are always the PLAYER's: Crystal's
-- AI misses a quarter of its status moves at random, which this battle's
-- fixed dice would turn into always.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Battle = require("src.battle.gen2.Battle")
local Runtime = require("src.mods.Runtime")
local Species = require("mods.gleaming_abilities.src.Species")

local MOD = "mods/gleaming_abilities"

local data = require("mods.gleaming_abilities.tests.wave2_data")(T)

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
data = run.data
T.eq(run.mods.gleaming_abilities and run.mods.gleaming_abilities.state, "loaded",
  "the mod loads: " .. table.concat(run.errors, "; "))
local ab = run.loader.exports.gleaming_abilities

local WAVE2 = {
  "VOLT_ABSORB", "WATER_ABSORB", "LIGHTNING_ROD", "SAP_SIPPER", "FLASH_FIRE", "LEVITATE", "SOUNDPROOF",
  "OVERCOAT", "DAMP", "SUCTION_CUPS", "OBLIVIOUS", "LIMBER", "INSOMNIA", "VITAL_SPIRIT", "IMMUNITY",
  "MAGMA_ARMOR", "WATER_VEIL", "LEAF_GUARD", "OWN_TEMPO", "INNER_FOCUS", "SHIELD_DUST", "SERENE_GRACE",
  "SYNCHRONIZE", "EARLY_BIRD", "CLEAR_BODY", "HYPER_CUTTER", "BIG_PECKS", "KEEN_EYE", "ILLUMINATE",
  "DEFIANT", "COMPETITIVE", "SHADOW_TAG", "ARENA_TRAP", "MAGNET_PULL", "RUN_AWAY",
}
for _, id in ipairs(WAVE2) do T.eq(ab.works(id), true, id .. " works") end
T.eq(#WAVE2, 35, "35 abilities in wave 2")

-- A Pokemon of `id` with ability `ability` (its slot found in the table).
local function mon(id, ability, level)
  local m = Mon.new(data, id, level or 30, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  m.hp = m.maxHp
  m.abilitySlot = 1
  if ability then
    local slot
    for i, a in ipairs(Species.list(id)) do if a == ability and not slot then slot = i end end
    assert(slot, id .. " has no " .. ability)
    m.abilitySlot = slot
  end
  m.moves = { { id = "TACKLE", pp = 20 } }
  m.gender = "male"
  return m
end

local function texts(b)
  local out = {}
  for _, e in ipairs(b:takeEvents()) do
    if e.text then out[#out + 1] = (e.text:gsub("\n", " ")) end
  end
  return table.concat(out, " | ")
end
local function has(t, s) return t:find(s, 1, true) ~= nil end

local function battle(player, enemy, opts)
  opts = opts or {}
  local party = type(player) == "table" and player[1] and player or { player }
  local b = Battle.new({ data = data, party = party, wild = enemy,
    save = { player = { id = 1, badges = {} } },
    random = opts.random or function(n) return (n or 1) > 1 and 1 or 0 end })
  b:takeEvents()
  return b
end

-- The player's move at the foe.
local function use(b, moveId, attacker, defender)
  attacker = attacker or b.player
  defender = defender or b.enemy
  local known = false
  for _, m in ipairs(attacker.moves) do if m.id == moveId then known = true end end
  if not known then attacker.moves[#attacker.moves + 1] = { id = moveId, pp = 20 } end
  b:useMove(attacker, defender, moveId)
  return texts(b)
end
local function pp(m, moveId)
  for _, e in ipairs(m.moves) do if e.id == moveId then return e.pp end end
end

-- ------------------------------------------------------- moves stopped

do -- Volt Absorb: heals a quarter, drinks Thunder Wave too, PP spent.
  local b = battle(mon("MEOWTH"), mon("JOLTEON", "VOLT_ABSORB"))
  b.enemy.hp = b.enemy.maxHp - 30
  local before = b.enemy.hp
  local t = use(b, "THUNDERSHOCK")
  T.check(b.enemy.hp > before, "Volt Absorb: Thundershock heals (" .. b.enemy.hp .. " > " .. before .. ")")
  T.check(has(t, "Enemy JOLTEON's Volt Absorb!") and has(t, "regained health"), "with its line: " .. t)
  T.eq(pp(b.player, "THUNDERSHOCK"), 19, "the PP is spent")
  b.enemy.hp = b.enemy.maxHp
  t = use(b, "THUNDER_WAVE")
  T.eq(b.enemy.status, nil, "Thunder Wave is drunk: no paralysis")
  T.check(has(t, "Volt Absorb!"), "and says so: " .. t)
end

do -- Water Absorb at full HP.
  local b = battle(mon("MEOWTH"), mon("POLIWAG", "WATER_ABSORB"))
  local t = use(b, "WATER_GUN")
  T.eq(b.enemy.hp, b.enemy.maxHp, "Water Absorb: no damage")
  T.check(has(t, "Water Absorb!") and not has(t, "regained"), "HP full: " .. t)
end

do -- Lightning Rod: Special Attack up, even on a Ground type.
  local b = battle(mon("MEOWTH"), mon("RHYHORN", "LIGHTNING_ROD"))
  local t = use(b, "THUNDERSHOCK")
  T.eq(b.stages.enemy.specialAttack, 1, "Lightning Rod: Sp. Atk +1")
  T.check(has(t, "Lightning Rod!"), "its line: " .. t)
end

do -- Sap Sipper: Attack up from Vine Whip and from Sleep Powder.
  local b = battle(mon("MEOWTH"), mon("GIRAFARIG", "SAP_SIPPER"))
  use(b, "VINE_WHIP")
  T.eq(b.stages.enemy.attack, 1, "Sap Sipper: Vine Whip raises Attack")
  T.eq(b.enemy.hp, b.enemy.maxHp, "and does no damage")
  use(b, "SLEEP_POWDER")
  T.eq(b.enemy.status, nil, "Sleep Powder is drunk")
  T.eq(b.stages.enemy.attack, 2, "Attack +2 now")
end

do -- Flash Fire: no damage, no burn, its own Fire moves stronger.
  local vulpix = mon("VULPIX", "FLASH_FIRE")
  local b = battle(mon("MEOWTH"), vulpix)
  local function ember()
    return (b:hitOnce(vulpix, b.player, data.moves.EMBER, { moveId = "EMBER",
      calculateOnly = true, noVariation = true }))
  end
  local plain = ember()
  local t = use(b, "EMBER")
  T.eq(b.enemy.hp, b.enemy.maxHp, "Flash Fire: Ember does nothing")
  T.check(has(t, "Flash Fire!") and has(t, "FIRE moves powered up!"), "its lines: " .. t)
  use(b, "WILL_O_WISP")
  T.eq(b.enemy.status, nil, "Will-O-Wisp does nothing either")
  local boosted = ember()
  T.check(boosted > plain, ("its Ember is stronger (%d > %d)"):format(boosted, plain))
end

do -- Levitate: Earthquake misses it; Sand-Attack (a status move) does not.
  local b = battle(mon("MEOWTH"), mon("MISDREAVUS", "LEVITATE"))
  local t = use(b, "EARTHQUAKE")
  T.eq(b.enemy.hp, b.enemy.maxHp, "Levitate: no damage")
  T.check(has(t, "Levitate!") and has(t, "doesn't affect"), "its lines: " .. t)
  use(b, "SAND_ATTACK")
  T.eq(b.stages.enemy.accuracy, -1, "Sand-Attack still lands")
end

do -- Soundproof: Sing does nothing; Perish Song counts only for the user.
  local b = battle(mon("MEOWTH"), mon("VOLTORB", "SOUNDPROOF"))
  local t = use(b, "SING")
  T.eq(b.enemy.status, nil, "Soundproof: no sleep")
  T.check(has(t, "Soundproof!"), "its line: " .. t)
  use(b, "PERISH_SONG")
  T.eq(b:volatile(b.enemy).perish, nil, "it does not hear Perish Song")
  T.check(b:volatile(b.player).perish ~= nil, "the singer does")
end

do -- Overcoat: powder moves.
  local b = battle(mon("MEOWTH"), mon("PINECO", "OVERCOAT"))
  local t = use(b, "SLEEP_POWDER")
  T.eq(b.enemy.status, nil, "Overcoat: no sleep from Sleep Powder")
  T.check(has(t, "Overcoat!"), "its line: " .. t)
  use(b, "SING")
  T.eq(b.enemy.status, "sleep", "Sing is not a powder")
end

do -- Damp: nobody explodes, and the user keeps its HP.
  local b = battle(mon("MEOWTH"), mon("PSYDUCK", "DAMP"))
  local t = use(b, "EXPLOSION")
  T.eq(b.player.hp, b.player.maxHp, "Damp: the user keeps its HP")
  T.eq(b.enemy.hp, b.enemy.maxHp, "and nothing is hit")
  T.check(has(t, "Damp!") and has(t, "cannot use"), "its lines: " .. t)
  local own = battle(mon("PSYDUCK", "DAMP"), mon("MEOWTH"))
  use(own, "EXPLOSION")
  T.eq(own.player.hp, own.player.maxHp, "its own Damp stops it too")
end

do -- Suction Cups: Roar fails, the wild battle goes on.
  local b = battle(mon("MEOWTH", nil, 50), mon("OCTILLERY", "SUCTION_CUPS", 10))
  local t = use(b, "ROAR")
  T.check(not b.over, "Suction Cups: the battle goes on")
  local c = battle(mon("MEOWTH", nil, 50), mon("MEOWTH", nil, 10))
  use(c, "ROAR")
  T.check(c.over, "(without it, Roar ends a wild battle)")
  T.check(has(t, "Suction Cups!") and has(t, "anchors itself!"), "its lines: " .. t)
end

do -- Oblivious: Attract does nothing.
  local foe = mon("SLOWPOKE", "OBLIVIOUS")
  foe.gender = "female"
  local b = battle(mon("MEOWTH"), foe)
  local t = use(b, "ATTRACT")
  T.eq(b:volatile(b.enemy).attract, nil, "Oblivious: no love")
  T.check(has(t, "Oblivious!"), "its line: " .. t)
end

-- ------------------------------------------------------------- status

do -- Limber: Thunder Wave says so, Body Slam's paralysis does not land.
  local b = battle(mon("MEOWTH"), mon("PERSIAN", "LIMBER"))
  local t = use(b, "THUNDER_WAVE")
  T.eq(b.enemy.status, nil, "Limber: no paralysis")
  T.check(has(t, "Limber!") and has(t, "doesn't affect"), "its lines: " .. t)
  t = use(b, "BODY_SLAM")
  T.eq(b.enemy.status, nil, "Body Slam's paralysis does not land")
  T.check(not has(t, "Limber!"), "silently: " .. t)
  -- A paralyzed Limber Pokemon is cured as it enters.
  local para = mon("PERSIAN", "LIMBER")
  para.status = "paralyze"
  local c = Battle.new({ data = data, party = { para }, wild = mon("MEOWTH"),
    save = { player = { id = 1, badges = {} } }, random = function(n) return n > 1 and 1 or 0 end })
  T.eq(para.status, nil, "cured on entering")
  T.check(has(texts(c), "was cured!"), "and says so")
end

for _, case in ipairs({
  { "DROWZEE", "INSOMNIA", "SLEEP_POWDER", "sleep" },
  { "MANKEY", "VITAL_SPIRIT", "SING", "sleep" },
  { "SNORLAX", "IMMUNITY", "POISONPOWDER", "poison" },
  { "GOLDEEN", "WATER_VEIL", "WILL_O_WISP", "burn" },
}) do
  local b = battle(mon("MEOWTH"), mon(case[1], case[2]))
  local t = use(b, case[3])
  T.eq(b.enemy.status, nil, case[2] .. ": " .. case[3] .. " does not land")
  T.check(has(t, ab.name(case[2]) .. "!"), case[2] .. " says so: " .. t)
end

do -- Magma Armor: Ice Beam's freeze.
  local b = battle(mon("MEOWTH"), mon("SLUGMA", "MAGMA_ARMOR"))
  use(b, "ICE_BEAM")
  T.check(b.enemy.status ~= "freeze", "Magma Armor: never frozen")
  local c = battle(mon("MEOWTH"), mon("MEOWTH"))
  use(c, "ICE_BEAM")
  T.eq(c.enemy.status, "freeze", "(without it, frozen)")
end

do -- Insomnia and Vital Spirit: Rest fails.
  local b = battle(mon("DROWZEE", "INSOMNIA"), mon("MEOWTH"))
  b.player.hp = 10
  local t = use(b, "REST")
  T.eq(b.player.status, nil, "Insomnia: Rest fails")
  T.eq(b.player.hp, 10, "and heals nothing")
  T.check(has(t, "Insomnia!") and has(t, "But it failed"), "its lines: " .. t)
end

do -- Leaf Guard: in the sun only.
  local b = battle(mon("MEOWTH"), mon("CHIKORITA", "LEAF_GUARD"))
  b.weather = "sun"
  use(b, "THUNDER_WAVE")
  T.eq(b.enemy.status, nil, "Leaf Guard in the sun: no paralysis")
  b.weather = nil
  use(b, "THUNDER_WAVE")
  T.eq(b.enemy.status, "paralyze", "without sun it lands")
end

do -- Own Tempo: Confuse Ray says so; Swagger raises the Attack only.
  local b = battle(mon("MEOWTH"), mon("LICKITUNG", "OWN_TEMPO"))
  local t = use(b, "CONFUSE_RAY")
  T.eq(b:volatile(b.enemy).confuseCount, nil, "Own Tempo: not confused")
  T.check(has(t, "Own Tempo!"), "its line: " .. t)
  use(b, "SWAGGER")
  T.eq(b.stages.enemy.attack, 2, "Swagger still raises the Attack")
  T.eq(b:volatile(b.enemy).confuseCount, nil, "but does not confuse")
  -- A confusion that came some other way (Thrash's end) goes after a move.
  b:volatile(b.enemy).confuseCount = 3
  use(b, "SPLASH")
  T.eq(b:volatile(b.enemy).confuseCount, nil, "an Own Tempo Pokemon's confusion is cured")
end

do -- Inner Focus: never flinches, King's Rock included.
  local b = battle(mon("MEOWTH"), mon("ZUBAT", "INNER_FOCUS"))
  T.eq(b:flinch(b.enemy, true), false, "Inner Focus: no flinch")
  local c = battle(mon("MEOWTH"), mon("MEOWTH"))
  T.eq(c:flinch(c.enemy, true), true, "(without it, a flinch)")
end

do -- Shield Dust: no added effect on it; the user's own still happens.
  local b = battle(mon("MEOWTH"), mon("CATERPIE", "SHIELD_DUST"))
  use(b, "BODY_SLAM")
  T.eq(b.enemy.status, nil, "Shield Dust: no paralysis from Body Slam")
  use(b, "AURORA_BEAM")
  T.eq(b.stages.enemy.attack, 0, "no Attack drop from Aurora Beam")
  b.enemy.hp = b.enemy.maxHp
  use(b, "METAL_CLAW")
  T.eq(b.stages.player.attack, 1, "Metal Claw still raises its user's Attack")
end

do -- Serene Grace: twice the chance.  A 26/256 Thundershock, dice at 40.
  local dice = function(n) return n == 256 and 40 or ((n or 1) > 1 and 1 or 0) end
  local b = battle(mon("DUNSPARCE", "SERENE_GRACE"), mon("MEOWTH"), { random = dice })
  use(b, "THUNDERSHOCK")
  T.eq(b.enemy.status, "paralyze", "Serene Grace: 52/256 beats a 40")
  local c = battle(mon("MEOWTH"), mon("MEOWTH"), { random = dice })
  use(c, "THUNDERSHOCK")
  T.eq(c.enemy.status, nil, "(26/256 does not)")
end

do -- Synchronize: the foe gets the same.
  local b = battle(mon("MEOWTH"), mon("ABRA", "SYNCHRONIZE"))
  local t = use(b, "THUNDER_WAVE")
  T.eq(b.enemy.status, "paralyze", "the Abra is paralyzed")
  T.eq(b.player.status, "paralyze", "Synchronize: so is the foe")
  T.check(has(t, "Synchronize!"), "its line: " .. t)
  local c = battle(mon("MEOWTH"), mon("ABRA", "SYNCHRONIZE"))
  use(c, "SING")
  T.eq(c.player.status, nil, "sleep is not passed")
end

do -- Early Bird: half the sleep (Sleep Powder's 3 is 2; Rest's 3 is 2).
  local b = battle(mon("MEOWTH"), mon("KANGASKHAN", "EARLY_BIRD"))
  use(b, "SLEEP_POWDER")
  T.eq(b.enemy.status, "sleep", "asleep")
  T.eq(b.enemy.statusTurns, 2, "Early Bird: half the count")
  local c = battle(mon("KANGASKHAN", "EARLY_BIRD"), mon("MEOWTH"))
  c.player.hp = 10
  use(c, "REST")
  T.eq(c.player.statusTurns, 2, "Rest's count halved too")
end

-- ---------------------------------------------------------- stat drops

do -- Clear Body: Growl says so, Aurora Beam silently, Intimidate too.
  local b = battle(mon("MEOWTH"), mon("TENTACOOL", "CLEAR_BODY"))
  local t = use(b, "GROWL")
  T.eq(b.stages.enemy.attack, 0, "Clear Body: Growl does nothing")
  T.check(has(t, "Clear Body!") and has(t, "Its stats were not lowered!"), "its lines: " .. t)
  t = use(b, "AURORA_BEAM")
  T.eq(b.stages.enemy.attack, 0, "Aurora Beam's drop does not land")
  T.check(not has(t, "Clear Body!"), "silently: " .. t)
end

for _, case in ipairs({
  { "KRABBY", "HYPER_CUTTER", "GROWL", "attack", "LEER", "defense" },
  { "PIDGEY", "BIG_PECKS", "LEER", "defense", "GROWL", "attack" },
  { "PIDGEY", "KEEN_EYE", "SMOKESCREEN", "accuracy", "GROWL", "attack" },
  { "STARYU", "ILLUMINATE", "SMOKESCREEN", "accuracy", "LEER", "defense" },
}) do
  local b = battle(mon("MEOWTH"), mon(case[1], case[2]))
  local t = use(b, case[3])
  T.eq(b.stages.enemy[case[4]], 0, case[2] .. ": " .. case[3] .. " does nothing")
  T.check(has(t, ab.name(case[2]) .. "!") and has(t, "was not lowered!"), case[2] .. " says so: " .. t)
  use(b, case[5])
  T.check(b.stages.enemy[case[6]] < 0, case[2] .. ": " .. case[5] .. " still lowers " .. case[6])
end

do -- Defiant and Competitive: +2 after a foe's drop; not after its own.
  local b = battle(mon("MEOWTH"), mon("MANKEY", "DEFIANT"))
  local t = use(b, "GROWL")
  T.eq(b.stages.enemy.attack, 1, "Defiant: -1 then +2")
  T.check(has(t, "Defiant!"), "its line: " .. t)
  local c = battle(mon("MEOWTH"), mon("JIGGLYPUFF", "COMPETITIVE"))
  use(c, "LEER")
  T.eq(c.stages.enemy.defense .. "/" .. c.stages.enemy.specialAttack, "-1/2", "Competitive: Sp. Atk +2")
  local d = battle(mon("MANKEY", "DEFIANT"), mon("MEOWTH"))
  d:changeStageAgainstMist(d.player, d.player, "speed", -1)
  T.eq(d.stages.player.attack, 0, "its own drop: nothing")
end

-- ------------------------------------------------------ trapping, running

local function trainerBattle(player, enemies)
  local b = Battle.new({ data = data, party = { player },
    trainer = { name = "TEST", attributes = {}, party = enemies },
    save = { player = { id = 1, badges = {} } }, random = function(n) return n > 1 and 1 or 0 end })
  b:takeEvents()
  return b
end

do -- Shadow Tag: the player cannot switch or run; a Ghost can.
  local b = battle({ mon("MEOWTH"), mon("RATTATA") }, mon("WOBBUFFET", "SHADOW_TAG"))
  T.eq(b:switchLocked(), true, "Shadow Tag: no switching")
  T.eq(b:tryRun(), false, "nor running")
  T.check(not b.over, "the battle goes on")
  local g = battle(mon("MISDREAVUS", "LEVITATE"), mon("WOBBUFFET", "SHADOW_TAG"))
  T.eq(g:switchLocked(), false, "a Ghost is never trapped")
end

do -- Arena Trap: not a Flying or Levitate Pokemon.
  local b = battle(mon("MEOWTH"), mon("DIGLETT", "ARENA_TRAP"))
  T.eq(b:switchLocked(), true, "Arena Trap holds a Meowth")
  local f = battle(mon("PIDGEY"), mon("DIGLETT", "ARENA_TRAP"))
  T.eq(f:switchLocked(), false, "not a Pidgey")
end

do -- Magnet Pull: Steel only.
  local b = battle(mon("SKARMORY"), mon("MAGNEMITE", "MAGNET_PULL"))
  T.eq(b:switchLocked(), true, "Magnet Pull holds a Skarmory")
  local f = battle(mon("MEOWTH"), mon("MAGNEMITE", "MAGNET_PULL"))
  T.eq(f:switchLocked(), false, "not a Meowth")
end

do -- Run Away: gets away even from Shadow Tag.
  local b = battle(mon("RATTATA", "RUN_AWAY"), mon("WOBBUFFET", "SHADOW_TAG"))
  T.eq(b:tryRun(1), true, "Run Away: away")
  T.eq(b.outcome, "run", "the battle ended")
end

do -- The player's trapper keeps a wild Pokemon from fleeing.
  local b = battle(mon("WOBBUFFET", "SHADOW_TAG"), mon("MEOWTH"))
  T.eq(b:tryEnemyFlee(), false, "a held wild Pokemon does not flee")
end

do -- A trainer's held Pokemon is not switched out by its own choice.
  local b = trainerBattle(mon("WOBBUFFET", "SHADOW_TAG"), { mon("MEOWTH"), mon("RATTATA") })
  local spent = Runtime.call("battle.enemy_switch_or_item", function(battle_)
    return battle_:switchEnemy(2)
  end, b)
  T.eq(spent, false, "the switch is refused")
  T.eq(b.enemy.species, "MEOWTH", "the Meowth stays in")
  T.eq(b:switchEnemy(2), true, "a switch outside the trainer's choice (Roar) still works")
end

-- ---------------------------------------------------------------- OFF

do
  run.loader.modOptions.gleaming_abilities = run.loader.modOptions.gleaming_abilities or {}
  run.loader.modOptions.gleaming_abilities.abilities = false
  local b = battle(mon("MEOWTH"), mon("JOLTEON", "VOLT_ABSORB"))
  use(b, "THUNDER_WAVE")
  T.eq(b.enemy.status, "paralyze", "OFF: Thunder Wave paralyzes a Jolteon")
  local c = battle(mon("MEOWTH"), mon("WOBBUFFET", "SHADOW_TAG"))
  T.eq(c:switchLocked(), false, "OFF: no Shadow Tag")
  local d = battle(mon("MEOWTH"), mon("TENTACOOL", "CLEAR_BODY"))
  use(d, "GROWL")
  T.eq(d.stages.enemy.attack, -1, "OFF: Growl lowers a Tentacool")
  run.loader.modOptions.gleaming_abilities.abilities = true
end

run.release()
T.finish("gleaming_abilities wave 2")
