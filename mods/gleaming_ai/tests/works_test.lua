-- Moves that cannot work (src/Works.lua) and the two hooks that act on them
-- (src/Moves.lua), on gen1recomp's real Crystal battle engine with the mod
-- loaded through the real loader.  No ROM: the moves, species and types are
-- typed here, with the effects and types Crystal gives them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Works = require("mods.gleaming_ai.src.Works")
local Moves = require("mods.gleaming_ai.src.Moves")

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
  move("FLASH", "NORMAL", 0, "EFFECT_ACCURACY_DOWN", 70)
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

-- Immunities.
do
  local b = battle({ { "PLAIN", { "EARTHQUAKE", "THUNDER_WAVE", "LICK", "NIGHT_SHADE", "TACKLE" } } },
    { { "BIRD", { "TACKLE" } } })
  T.eq(why(b, "EARTHQUAKE"), "immune", "Earthquake into a Flying type")
  T.eq(why(b, "LICK"), "immune", "Lick into a Normal type")
  T.eq(why(b, "NIGHT_SHADE"), "immune", "Night Shade into a Normal type")
  T.eq(why(b, "TACKLE"), nil, "Tackle into a Normal and Flying type works")
  T.eq(why(b, "THUNDER_WAVE"), nil, "Thunder Wave into a Flying type works")
  b:volatile(b.player).identified = true
  T.eq(why(b, "TACKLE"), nil, "Foresight does not stop a Normal move")

  local mud = battle({ { "PLAIN", { "THUNDER_WAVE", "TACKLE" } } }, { { "MUD", { "TACKLE" } } })
  T.eq(why(mud, "THUNDER_WAVE"), "immune", "Thunder Wave into a Ground type")

  local weed = battle({ { "PLAIN", { "POISONPOWDER", "LEECH_SEED" } } }, { { "WEED", { "TACKLE" } } })
  T.eq(why(weed, "POISONPOWDER"), "immune", "PoisonPowder into a Poison type")
  T.eq(why(weed, "LEECH_SEED"), "immune", "Leech Seed into a Grass type")

  local ghost = battle({ { "PLAIN", { "TACKLE", "COUNTER" } } }, { { "SPOOK", { "LICK" } } })
  T.eq(why(ghost, "TACKLE"), "immune", "Tackle into a Ghost type")
  ghost:volatile(ghost.player).identified = true
  if data.type_chart.foresightMatchups then
    T.eq(why(ghost, "TACKLE"), nil, "after Foresight Tackle hits a Ghost type")
  end
end

-- A move that fails in this state.
do
  local b = battle({ { "FAST", { "TELEPORT", "DISABLE", "SPITE", "FORESIGHT", "PSYCH_UP",
      "FOCUS_ENERGY", "SNORE", "SLEEP_TALK", "REFLECT", "SAFEGUARD", "BELLY_DRUM", "RECOVER",
      "SING", "SUPERSONIC", "GROWL", "HARDEN", "SPLASH", "SANDSTORM", "DREAM_EATER" } } },
    { { "PLAIN", { "TACKLE", "EMBER" } } })
  T.eq(why(b, "TELEPORT"), "trainer", "Teleport against a trainer")
  T.eq(why(b, "DISABLE"), "nolast", "Disable from ahead before the player has moved")
  T.eq(why(b, "SPITE"), "nolast", "Spite from ahead before the player has moved")
  T.eq(why(b, "FORESIGHT"), "useless", "Foresight on a Normal type with no evasion")
  T.eq(why(b, "PSYCH_UP"), "nothing", "Psych Up with nothing to copy")
  T.eq(why(b, "SNORE"), "awake", "Snore awake")
  T.eq(why(b, "SLEEP_TALK"), "awake", "Sleep Talk awake")
  T.eq(why(b, "RECOVER"), "full", "Recover at full HP")
  T.eq(why(b, "SPLASH"), "nothing", "Splash")
  T.eq(why(b, "DREAM_EATER"), "awake", "Dream Eater on a target that is awake")
  for _, id in ipairs({ "FOCUS_ENERGY", "REFLECT", "SAFEGUARD", "BELLY_DRUM", "SING", "SUPERSONIC",
      "GROWL", "HARDEN", "SANDSTORM" }) do
    T.eq(why(b, id), nil, id .. " works in a fresh battle")
  end

  b:volatile(b.player).lastMove = "TACKLE"
  T.eq(why(b, "DISABLE"), nil, "Disable once the player has moved")
  T.eq(why(b, "SPITE"), nil, "Spite once the player has moved")
  b:volatile(b.player).disabled = "EMBER"
  T.eq(why(b, "DISABLE"), "already", "Disable with a move already disabled")
  b.stages.player.evasion = 1
  T.eq(why(b, "FORESIGHT"), nil, "Foresight against raised evasion")
  T.eq(why(b, "PSYCH_UP"), nil, "Psych Up with something to copy")
  b:volatile(b.player).identified = true
  T.eq(why(b, "FORESIGHT"), "already", "Foresight already in place")

  b:volatile(b.enemy).focusEnergy = true
  T.eq(why(b, "FOCUS_ENERGY"), "already", "Focus Energy a second time")
  b.screens.enemy.reflect = 3
  T.eq(why(b, "REFLECT"), "already", "Reflect already up")
  b.screens.enemy.safeguard = 2
  T.eq(why(b, "SAFEGUARD"), "already", "Safeguard already up")
  b.weather = "sandstorm"
  T.eq(why(b, "SANDSTORM"), "already", "Sandstorm already blowing")
  b.enemy.hp = math.floor(b.enemy.maxHp / 2)
  T.eq(why(b, "BELLY_DRUM"), "hp", "Belly Drum at half HP")
  T.eq(why(b, "RECOVER"), nil, "Recover below full HP")
  b.stages.enemy.defense = 6
  T.eq(why(b, "HARDEN"), "maxed", "Harden at +6 Defense")
  b.stages.player.attack = -6
  T.eq(why(b, "GROWL"), "maxed", "Growl on -6 Attack")

  b.player.status = "paralyze"
  T.eq(why(b, "SING"), "has", "Sing on a paralyzed target")
  T.eq(why(b, "SUPERSONIC"), nil, "Supersonic on a paralyzed target works")
  T.eq(why(b, "DREAM_EATER"), "awake", "Dream Eater on a paralyzed target")
  b.player.status = "sleep"
  T.eq(why(b, "DREAM_EATER"), nil, "Dream Eater on a sleeping target")
  b:volatile(b.player).confuseCount = 2
  T.eq(why(b, "SUPERSONIC"), "has", "Supersonic on a confused target")

  b.enemy.status = "sleep"
  T.eq(why(b, "SNORE"), nil, "Snore asleep")
  T.eq(why(b, "SLEEP_TALK"), nil, "Sleep Talk asleep")

  -- From behind, the player's move of this turn is the one Disable answers.
  local slow = battle({ { "SLOW", { "DISABLE", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  T.eq(why(slow, "DISABLE"), nil, "Disable from behind before the player has moved")
end

-- Substitute and Safeguard on the player's side.
do
  local b = battle({ { "PLAIN", { "SING", "GROWL", "TACKLE" } } }, { { "PLAIN", { "TACKLE" } } })
  b.screens.player.safeguard = 3
  T.eq(why(b, "SING"), "safeguard", "Sing into Safeguard")
  b.screens.player.safeguard = nil
  b:volatile(b.player).substitute = 10
  T.eq(why(b, "SING"), "substitute", "Sing into a Substitute")
  T.eq(why(b, "GROWL"), "substitute", "Growl into a Substitute")
end

-- Counter and Mirror Coat read the player's last move.
do
  local b = battle({ { "PLAIN", { "COUNTER", "MIRROR_COAT", "TACKLE" } } }, { { "PLAIN", { "TACKLE", "EMBER" } } })
  T.eq(why(b, "COUNTER"), "counter", "Counter before the player has attacked")
  b:volatile(b.player).lastMove = "TACKLE"
  T.eq(why(b, "COUNTER"), nil, "Counter after a physical move")
  T.eq(why(b, "MIRROR_COAT"), "counter", "Mirror Coat after a physical move")
  b:volatile(b.player).lastMove = "EMBER"
  T.eq(why(b, "COUNTER"), "counter", "Counter after a special move")
  T.eq(why(b, "MIRROR_COAT"), nil, "Mirror Coat after a special move")
end

-- The hooks: IMPROVED never picks a move that cannot work; CRYSTAL still
-- does, as the game does.  A class with no AI flags picks at random among
-- what is left.
local function picks(level, flags)
  setLevel(level)
  local seen = {}
  for _ = 1, 40 do
    local b = battle({ { "PLAIN", { "EARTHQUAKE", "TACKLE", "TELEPORT", "SPLASH" } } },
      { { "BIRD", { "TACKLE" } } }, flags)
    local id = b:enemyMove()
    seen[id] = (seen[id] or 0) + 1
  end
  return seen
end
for _, flags in ipairs({ 0, 0x0001 + 0x0004 + 0x0010 }) do
  local crystal = picks("crystal", flags)
  T.check((crystal.EARTHQUAKE or 0) + (crystal.TELEPORT or 0) + (crystal.SPLASH or 0) > 0,
    ("CRYSTAL (flags %d) still picks a move that cannot work"):format(flags))
  local improved = picks("improved", flags)
  T.eq(improved.TACKLE, 40, ("IMPROVED (flags %d) always picks the one move that works"):format(flags))
end
setLevel("improved")
do
  local b = battle({ { "PLAIN", { "EARTHQUAKE", "TACKLE" } } }, { { "BIRD", { "TACKLE" } } })
  local own = rawget(b, "usableMoves")
  b:enemyMove()
  T.eq(rawget(b, "usableMoves"), own, "the battle's move list is put back after the choice")
  T.eq(#b:usableMoves(b.enemy), 2, "and reads every move again")
end
do
  -- Nothing works and nobody can switch in: Crystal's own choice stands.
  local b = battle({ { "PLAIN", { "EARTHQUAKE", "SPLASH" } } }, { { "BIRD", { "TACKLE" } } })
  local id = b:enemyMove()
  T.check(id == "EARTHQUAKE" or id == "SPLASH", "with nothing that works the move is Crystal's")
  T.eq(b:enemyTrySwitchOrItem(), false, "and with no bench there is no switch")
end

-- Nothing works: out, to the bench Pokemon with an attack that works,
-- whatever the class's switch style (here: none).
do
  setLevel("improved")
  local b = battle({ { "PLAIN", { "EARTHQUAKE", "SPLASH" } }, { "PLAIN", { "HARDEN" } },
      { "PLAIN", { "EARTHQUAKE" } }, { "PLAIN", { "TACKLE" } } },
    { { "BIRD", { "TACKLE" } } })
  T.eq(Works.nothingWorks(b, b.enemy), true, "Earthquake and Splash against a Flying type: nothing works")
  local before = Moves.stats.stuckSwitches
  T.eq(b:enemyTrySwitchOrItem(), true, "the turn goes to a switch")
  T.eq(b.enemyIndex, 4, "to the one with an attack that works (not Harden, not Earthquake)")
  T.eq(Moves.stats.stuckSwitches, before + 1, "counted")
  T.eq(Works.nothingWorks(b, b.enemy), false, "the new one has something that works")
  T.eq(b:enemyTrySwitchOrItem(), false, "and stays")

  -- The one switched out is not brought back by this rule.
  b.stages.player = Battle.newStages()
  b.enemy.moves = { { id = "EARTHQUAKE", pp = 20, maxPp = 20 } }
  T.eq(b:enemyTrySwitchOrItem(), false, "the first one is not sent back in")

  setLevel("crystal")
  local c = battle({ { "PLAIN", { "EARTHQUAKE", "SPLASH" } }, { "PLAIN", { "TACKLE" } } },
    { { "BIRD", { "TACKLE" } } })
  T.eq(c:enemyTrySwitchOrItem(), false, "CRYSTAL keeps the class's switch style")

  setLevel("improved")
  local locked = battle({ { "PLAIN", { "EARTHQUAKE", "SPLASH" } }, { "PLAIN", { "TACKLE" } } },
    { { "BIRD", { "TACKLE" } } })
  locked:volatile(locked.player).trapsTarget = true
  T.eq(locked:enemyTrySwitchOrItem(), false, "Mean Look holds it in")
end

-- All that works is a spent stat-down move (a scaled Kadabra left with
-- Teleport and Flash, the player's accuracy at -2): out, to one that hits.
do
  setLevel("improved")
  local b = battle({ { "PLAIN", { "TELEPORT", "FLASH" } }, { "PLAIN", { "TACKLE" } } },
    { { "PLAIN", { "TACKLE" } } })
  b.stages.player.accuracy = -1
  T.eq(Works.onlySpentDrops(b, b.enemy), false, "Flash at -1 still has a use")
  T.eq(b:enemyTrySwitchOrItem(), false, "and the Pokemon stays")
  b.stages.player.accuracy = -2
  T.eq(Works.onlySpentDrops(b, b.enemy), true, "Flash at -2 is spent")
  T.eq(b:enemyTrySwitchOrItem(), true, "the turn goes to a switch")
  T.eq(b.enemyIndex, 2, "to the one with Tackle")

  local alone = battle({ { "PLAIN", { "TELEPORT", "FLASH" } } }, { { "PLAIN", { "TACKLE" } } })
  alone.stages.player.accuracy = -2
  T.eq(alone:enemyTrySwitchOrItem(), false, "with no bench it keeps flashing")
  T.eq(alone:enemyMove(), "FLASH", "the only move that works")
end

-- A wild Pokemon keeps Crystal's AI whatever the option says.
do
  setLevel("sharp")
  local wild = Battle.new({ data = data, party = { newMon("BIRD", { "TACKLE" }) },
    wild = newMon("PLAIN", { "EARTHQUAKE", "SPLASH", "TELEPORT" }), random = function() return 0 end })
  local id = wild:enemyMove()
  T.check(id == "EARTHQUAKE" or id == "SPLASH" or id == "TELEPORT", "a wild Pokemon picks as Crystal")
end

run.release()
T.finish("gleaming_ai works")
