-- Gleaming Moveset, PR 7 (docs/dev/moveset-plan.md, "Mechanics II"): Hail,
-- Toxic Spikes and Trick Room, loaded by gen1recomp's own loader as if
-- Crystal were running (tests/modkit), then played on the engine's real
-- gen2 Battle: the moves through Battle:useMove, the turns through
-- Battle:takeTurn, the trainer AI through Ai.choose.
--
-- No ROM: the few Crystal records these battles need are typed below in
-- the import's shape, and the battle lines are the engine's own test
-- fixture (tests/fixture_data).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Ai = require("src.battle.gen2.Ai")
local Hail = require("mods.gleaming_moveset.src.Hail")
local ToxicSpikes = require("mods.gleaming_moveset.src.ToxicSpikes")
local TrickRoom = require("mods.gleaming_moveset.src.TrickRoom")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalMoves = {}
for i, id in ipairs(manifest.constants.moveOrder) do crystalMoves[id] = i end

-- ------------------------------------------------------------ the dataset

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
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")
  move("RAPID_SPIN", "NORMAL", 20, "EFFECT_RAPID_SPIN")
  move("BLIZZARD", "ICE", 120, "EFFECT_FREEZE_HIT", 70)
  move("ROAR", "NORMAL", 0, "EFFECT_FORCE_SWITCH")
  move("SPIKES", "GROUND", 0, "EFFECT_SPIKES")
  move("SANDSTORM", "ROCK", 0, "EFFECT_SANDSTORM")
  move("BARRIER", "PSYCHIC_TYPE", 0, "EFFECT_DEFENSE_UP_2")
  move("WATERFALL", "WATER", 80, "EFFECT_NORMAL_HIT")
  move("TAKE_DOWN", "NORMAL", 90, "EFFECT_RECOIL_HIT")
  move("DYNAMICPUNCH", "FIGHTING", 100, "EFFECT_CONFUSE_HIT", 50)
  -- Crystal moves on the effects the other new moves stand on (the
  -- registry knows an effect from the moves that carry it).
  move("IRON_TAIL", "STEEL", 100, "EFFECT_DEFENSE_DOWN_HIT", 75)
  move("ICY_WIND", "ICE", 55, "EFFECT_SPEED_DOWN_HIT", 95)
  move("QUICK_ATTACK", "NORMAL", 40, "EFFECT_PRIORITY_HIT")
  move("DOUBLE_KICK", "FIGHTING", 30, "EFFECT_DOUBLE_HIT")
  move("OCTAZOOKA", "WATER", 65, "EFFECT_ACCURACY_DOWN_HIT", 85)
  move("TRIPLE_KICK", "FIGHTING", 10, "EFFECT_TRIPLE_KICK", 90)
  move("FLY", "FLYING", 70, "EFFECT_FLY", 95)
  move("FLAMETHROWER", "FIRE", 95, "EFFECT_BURN_HIT")
  move("SLUDGE_BOMB", "POISON", 90, "EFFECT_POISON_HIT")
  move("THUNDERBOLT", "ELECTRIC", 95, "EFFECT_PARALYZE_HIT")
  for _, m in pairs(data.moves) do
    if type(m) == "table" then m.accuracyRaw = math.floor(m.accuracy * 255 / 100) end
  end
  data.pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
      squared = 0, linear = 0, constant = 0 } },
    PLAIN = species("PLAIN", { "NORMAL", "NORMAL" }),
    SLOW = species("SLOW", { "NORMAL", "NORMAL" }, 20),
    FAST = species("FAST", { "NORMAL", "NORMAL" }, 200),
    ICY = species("ICY", { "ICE", "ICE" }),
    BIRD = species("BIRD", { "NORMAL", "FLYING" }),
    TOXIC = species("TOXIC", { "POISON", "POISON" }),
    METAL = species("METAL", { "STEEL", "STEEL" }),
  }
  data.items = {}
  data.text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  data.type_chart = { types = {}, matchups = {
    { attacker = "POISON", defender = "STEEL", multiplier = 0 },
  }, battleRules = require("tests.gen2_battle_rules_fixture")() }
  for name, index in pairs(manifest.constants.types) do
    data.type_chart.types[name] = { index = index, name = name,
      category = index >= 20 and "special" or "physical" }
  end
  data.gen2BattleAnims = { moves = { BLIZZARD = "pool:blizzard", SPIKES = "pool:spikes",
    BARRIER = "pool:barrier", WATERFALL = "pool:waterfall" }, scripts = {} }
  return data
end

local run = T.sdk.loadMods({ SPLIT, MOD }, { data = gameData(), generation = 2 })
local mod = run.loader.mods.gleaming_moveset
T.eq(mod and mod.state, "loaded", "the mod loads with its mechanics: "
  .. tostring(mod and (mod.failure or mod.skipReason)))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
local data = run.data

-- ------------------------------------------------------------- the moves

for id, want in pairs({ HAIL = { "ICE", "EFFECT_HAIL", 10 },
    TOXIC_SPIKES = { "POISON", "EFFECT_TOXIC_SPIKES", 20 },
    TRICK_ROOM = { "PSYCHIC_TYPE", "EFFECT_TRICK_ROOM", 5 } }) do
  local m = data.moves[id]
  T.check(m ~= nil and m.index > 251, id .. " is in the game, above Crystal's 251")
  if m then
    T.eq(m.type, want[1], id .. "'s type")
    T.eq(m.effect, want[2], id .. "'s own effect")
    T.eq(m.pp, want[3], id .. "'s PP")
    T.eq(m.power, 0, id .. " does no damage")
  end
  T.check(data.gen2MoveEffects[want[2]] and data.gen2MoveEffects[want[2]].run,
    want[2] .. " is in the move_effects registry with a handler")
  T.eq(run.loader.exports.gleaming_split.registered[id], "status", id .. " is a status move for the split")
end
T.eq(data.gen2BattleAnims.moves.HAIL, "pool:blizzard", "Hail plays Blizzard's animation for now")
T.eq(data.gen2BattleAnims.moves.TOXIC_SPIKES, "pool:spikes", "Toxic Spikes plays Spikes'")
T.eq(data.gen2BattleAnims.moves.TRICK_ROOM, "pool:barrier", "Trick Room plays Barrier's")

-- Every line is in the game's text and fits Crystal's box: 18 across, and
-- {USER}/{TARGET} as long as "Enemy " and a ten-letter name.
for _, module in ipairs({ Hail, ToxicSpikes, TrickRoom }) do
  for label, line in pairs(module.TEXT) do
    T.eq(data.text[label], line, label .. " is in the game's text")
    local body = line:gsub("{PROMPT}", ""):gsub("{USER}", "Enemy ABCDEFGHIJ"):gsub("{TARGET}", "Enemy ABCDEFGHIJ")
    for piece in (body .. "\n"):gmatch("(.-)[\n\v]") do
      T.check(#piece <= 18, label .. ": a line fits the box: " .. piece)
    end
  end
end

-- ------------------------------------------------------------ the battles

local function newMon(id, level)
  local mon = Mon.new(data, id, level or 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  mon.moves = {}
  for _, m in ipairs({ "TACKLE", "SPLASH", "HAIL", "TOXIC_SPIKES", "TRICK_ROOM", "RAPID_SPIN",
      "BLIZZARD", "ROAR" }) do
    mon.moves[#mon.moves + 1] = { id = m, pp = 20, maxPp = 20 }
  end
  return mon
end

-- A wild battle: `party` the player's species, `wild` the enemy's.
local function battle(party, wild, rolls)
  local mons = {}
  for i, id in ipairs(party) do mons[i] = newMon(id) end
  local queue = rolls or {}
  local b = Battle.new({ data = data, party = mons, wild = newMon(wild),
    random = function(n)
      local value = table.remove(queue, 1)
      if value == nil then return 0 end
      return value % n
    end })
  return b
end

local function texts(events)
  local out = {}
  for _, ev in ipairs(events or {}) do
    if ev.text then out[#out + 1] = ev.text end
  end
  return table.concat(out, " | ")
end
local function says(events, line)
  return texts(events):find(line, 1, true) ~= nil
end

-- Hail.
do
  local b = battle({ "PLAIN" }, "ICY")
  b:takeEvents()
  b:useMove(b.player, b.enemy, "HAIL")
  local events = b:takeEvents()
  T.eq(b.weather, "hail", "Hail starts hail")
  T.eq(b.weatherTurns, 5, "for five turns")
  T.check(says(events, "It started to"), "and says it started to hail: " .. texts(events))
  b:useMove(b.enemy, b.player, "HAIL")
  events = b:takeEvents()
  T.check(says(events, "failed"), "Hail fails while it already hails: " .. texts(events))
  T.eq(b.weatherTurns, 5, "and the count does not start again")

  local before, icy = b.player.hp, b.enemy.hp
  b:tickWeather()
  events = b:takeEvents()
  local sixteenth = math.floor(b.player.maxHp / 16)
  T.eq(before - b.player.hp, sixteenth, "the end of a turn takes a sixteenth off a Normal-type")
  T.eq(b.enemy.hp, icy, "and nothing off an Ice-type")
  T.check(says(events, "HAIL continues"), "it says it keeps falling: " .. texts(events))
  T.check(says(events, "The HAIL hits"), "and who it hits")
  T.eq(b.weatherTurns, 4, "four turns left")
  for _ = 1, 3 do b:tickWeather() end
  b:takeEvents()
  T.eq(b.weather, "hail", "still hailing after four ends of turn")
  b:tickWeather()
  events = b:takeEvents()
  T.eq(b.weather, nil, "the fifth ends it")
  T.check(says(events, "The HAIL stopped") or says(events, "The HAIL\nstopped"),
    "and says so: " .. texts(events))

  -- Blizzard never misses in hail; without hail it rolls as ever.
  b.weather, b.weatherTurns = "hail", 3
  local def = b:moveDef("BLIZZARD")
  b.random = function() return 255 end
  T.eq(b:accuracyRoll(def, b.player, b.enemy), true, "Blizzard never misses in hail")
  b.weather = nil
  T.eq(b:accuracyRoll(def, b.player, b.enemy), false, "and misses on a bad roll without it")
  b.weather = "hail"
  T.eq(b:accuracyRoll(b:moveDef("DYNAMICPUNCH"), b.player, b.enemy), false, "other moves roll as ever in hail")

  -- Sandstorm replaces hail and runs Crystal's own way.
  b.weather, b.weatherTurns = "hail", 3
  b.random = function() return 0 end
  b:useMove(b.player, b.enemy, "SANDSTORM")
  b:takeEvents()
  T.eq(b.weather, "sandstorm", "Sandstorm replaces hail")
  b:tickWeather()
  events = b:takeEvents()
  T.check(says(events, "SANDSTORM"), "and Crystal's sandstorm still ticks: " .. texts(events))
end

-- Hail through a whole turn, to a faint.
do
  local b = battle({ "PLAIN" }, "ICY")
  b:takeEvents()
  b.weather, b.weatherTurns = "hail", 5
  b.enemy.moves = { { id = "SPLASH", pp = 20, maxPp = 20 } }
  b.player.hp = 1
  local events = b:takeTurn({ kind = "move", move = "SPLASH" })
  T.eq(b.player.hp, 0, "hail can make a mon faint at the end of a turn")
  T.check(says(events, "The HAIL hits"), "with its line: " .. texts(events))
end

-- Toxic Spikes.
do
  local b = battle({ "PLAIN", "PLAIN", "BIRD", "TOXIC", "METAL", "PLAIN" }, "PLAIN")
  b:takeEvents()
  b:useMove(b.enemy, b.player, "TOXIC_SPIKES")
  local events = b:takeEvents()
  T.eq(ToxicSpikes.layers(b, "player"), 1, "one layer on the player's side")
  T.check(says(events, "TOXIC SPIKES were"), "with its line: " .. texts(events))
  T.eq(ToxicSpikes.layers(b, "enemy"), 0, "none on the user's own")

  T.check(b:switch(2), "a switch")
  b:takeEvents()
  T.eq(b.player.status, "poison", "one layer poisons what walks in")
  T.check(b:switch(3), "a Flying-type walks in")
  T.eq(b.player.status, nil, "and floats over them")
  T.check(b:switch(5), "a Steel-type walks in")
  T.eq(b.player.status, nil, "and is not poisoned")

  b:useMove(b.enemy, b.player, "TOXIC_SPIKES")
  T.eq(ToxicSpikes.layers(b, "player"), 2, "a second layer")
  b:useMove(b.enemy, b.player, "TOXIC_SPIKES")
  events = b:takeEvents()
  T.eq(ToxicSpikes.layers(b, "player"), 2, "never a third")
  T.check(says(events, "failed"), "the third fails: " .. texts(events))

  T.check(b:switch(6), "a fresh mon walks in on two layers")
  T.eq(b.player.status, "toxic", "and is badly poisoned")
  T.check(b:switch(2), "the poisoned one comes back")
  T.eq(b.player.status, "poison", "and keeps its own status")

  b.screens.player.safeguard = 3
  b.party[1].status = nil
  T.check(b:switch(1), "under Safeguard")
  T.eq(b.player.status, nil, "Safeguard keeps them off")
  b.screens.player.safeguard = nil

  T.check(b:switch(4), "a Poison-type walks in")
  events = b:takeEvents()
  T.eq(b.player.status, nil, "and is not poisoned")
  T.eq(ToxicSpikes.layers(b, "player"), 0, "it takes them all away")
  T.check(says(events, "absorbed"), "with its line: " .. texts(events))

  -- Rapid Spin clears its user's side; Spikes too, as Crystal's.
  b:useMove(b.enemy, b.player, "TOXIC_SPIKES")
  b:useMove(b.enemy, b.player, "SPIKES")
  b:takeEvents()
  T.check(b:switch(1), "a mon walks in on Spikes and Toxic Spikes")
  T.eq(b.player.status, "poison", "poisoned")
  T.check(b.player.hp < b.player.maxHp, "and hurt by Spikes")
  b.random = function() return 0 end
  b:useMove(b.player, b.enemy, "RAPID_SPIN")
  events = b:takeEvents()
  T.eq(ToxicSpikes.layers(b, "player"), 0, "Rapid Spin blows Toxic Spikes away")
  T.eq(b.spikes.player, false, "and Spikes")
  T.check(says(events, "blew away TOXIC"), "with its line: " .. texts(events))

  -- A new battle starts clean.
  local fresh = battle({ "PLAIN" }, "PLAIN")
  T.eq(ToxicSpikes.layers(fresh, "player"), 0, "a new battle has no layers")
end

-- Roar drags a mon in on them, as Spikes.
do
  local b = battle({ "PLAIN", "PLAIN" }, "PLAIN")
  b:takeEvents()
  b:useMove(b.enemy, b.player, "TOXIC_SPIKES")
  local before = b.player
  -- The trainer arm of Roar (a wild one only flees): the user moving second.
  b.wild = nil
  b.firstMover = "player"
  b:useMove(b.enemy, b.player, "ROAR")
  b:takeEvents()
  if b.player ~= before then
    T.eq(b.player.status, "poison", "a mon Roar drags in is poisoned")
  else
    T.check(false, "Roar did not switch in this fixture")
  end
end

-- Trick Room.
do
  -- The player is the faster: without Trick Room it goes first.
  local b = battle({ "FAST" }, "SLOW")
  b:takeEvents()
  T.eq(b.player.stats.speed > b.enemy.stats.speed, true, "the player's mon is the faster")
  local function order(playerMove, enemyMove)
    b.pendingEnemyMove = enemyMove
    local events = b:takeTurn({ kind = "move", move = playerMove })
    return b.firstMover, events
  end
  b.enemy.moves = { { id = "SPLASH", pp = 20, maxPp = 20 } }
  T.eq(order("SPLASH", "SPLASH"), "player", "faster first without Trick Room")

  b.enemy.moves = { { id = "TRICK_ROOM", pp = 20, maxPp = 20 } }
  local first, events = order("SPLASH", "TRICK_ROOM")
  T.eq(first, "player", "Trick Room (-7) goes last")
  T.check(TrickRoom.active(b), "and twists the dimensions")
  T.check(says(events, "twisted the"), "with its line: " .. texts(events))
  T.eq(TrickRoom.turnsLeft(b), 4, "the turn it was used counts as one of five")

  b.enemy.moves = { { id = "SPLASH", pp = 20, maxPp = 20 } }
  T.eq(order("SPLASH", "SPLASH"), "enemy", "under Trick Room the slower goes first")
  T.eq(order("TACKLE", "SPLASH"), "enemy", "whatever the move, at the same priority")
  T.eq(TrickRoom.turnsLeft(b), 2, "two turns left")
  T.eq(order("SPLASH", "SPLASH"), "enemy", "fourth turn")
  first, events = order("SPLASH", "SPLASH")
  T.eq(first, "enemy", "fifth turn")
  T.check(not TrickRoom.active(b), "then it ends")
  T.check(says(events, "normal again"), "and says so: " .. texts(events))
  T.eq(order("SPLASH", "SPLASH"), "player", "the faster first again")

  -- Used again while it lasts, it ends it.
  b.enemy.moves = { { id = "TRICK_ROOM", pp = 20, maxPp = 20 } }
  order("SPLASH", "TRICK_ROOM")
  T.check(TrickRoom.active(b), "twisted again")
  b:useMove(b.player, b.enemy, "TRICK_ROOM")
  T.check(not TrickRoom.active(b), "a second Trick Room puts it back")

  -- Quick Claw still wins under Trick Room.
  TrickRoom.effect().run(b, b.enemy)
  T.check(TrickRoom.active(b), "twisted once more")
  b.heldEffect = function(_, mon, trigger)
    if mon == b.player and trigger == "priority" then return "HELD_QUICK_CLAW", 60 end
    return nil, 0
  end
  b.random = function() return 0 end
  T.eq(TrickRoom.playerFirst(b, "SPLASH", "SPLASH", b:roller()), true,
    "a Quick Claw that triggers goes first under Trick Room")
  b.random = function(n) return n - 1 end
  T.eq(TrickRoom.playerFirst(b, "SPLASH", "SPLASH", b:roller()), false,
    "one that does not leaves it to Speed, reversed")
  b.heldEffect = nil
end

-- ---------------------------------------------------------------- the AI

do
  local layer = data.gen2AiClasses.GLEAMING_MOVESET_FIELD
  T.check(layer and layer.score, "the AI layer is registered")
  local layers = Ai.layersFor(data, Ai.FLAGS.BASIC)
  local found = false
  for _, record in ipairs(layers) do if record == layer then found = true end end
  T.check(found, "and runs for a trainer class with any AI")

  local b = battle({ "FAST", "PLAIN" }, "SLOW")
  run.loader.events:emit("battle.started", { battle = b })
  local function score(moveId, attackerTypes, defenderTypes)
    local view = { context = { smart = { weather = b.weather }, enemyTurns = 1 },
      attacker = { types = attackerTypes or { "NORMAL" }, stats = b.enemy.stats },
      defender = { types = defenderTypes or { "NORMAL" }, stats = b.player.stats } }
    return layer.score(view, data.moves[moveId], 20)
  end
  T.eq(score("TACKLE"), 20, "the layer leaves other moves alone")

  T.check(score("TRICK_ROOM") < 20, "a slower trainer mon wants Trick Room")
  TrickRoom.effect().run(b, b.enemy)
  T.check(score("TRICK_ROOM") >= 30, "but never undoes its own")
  b.player, b.enemy = b.enemy, b.player
  T.check(score("TRICK_ROOM") < 20, "a faster one undoes the player's")
  b.player, b.enemy = b.enemy, b.player

  T.check(score("HAIL", { "ICE" }, { "NORMAL" }) < 20, "an Ice-type wants hail against a mon it hurts")
  T.check(score("HAIL", { "NORMAL" }, { "ICE" }) > 20, "a mon hail hurts does not want it against an Ice-type")
  b.weather = "hail"
  T.check(score("HAIL", { "ICE" }, { "NORMAL" }) >= 30, "nobody starts hail while it hails")
  b.weather = nil

  T.check(score("TOXIC_SPIKES") <= 20, "Toxic Spikes while the player has a bench")
  ToxicSpikes.effect().run(b, b.enemy, b.player)
  ToxicSpikes.effect().run(b, b.enemy, b.player)
  T.check(score("TOXIC_SPIKES") >= 30, "never a third layer")
  local lone = battle({ "PLAIN" }, "SLOW")
  run.loader.events:emit("battle.started", { battle = lone })
  T.check(score("TOXIC_SPIKES") >= 30, "never against a player with no mon left to send in")
  run.loader.events:emit("battle.ended", { battle = lone })

  -- Through Ai.choose: a slow trainer mon with Trick Room and Splash picks
  -- Trick Room; once it is up, Splash.
  local trainer = battle({ "FAST", "PLAIN" }, "SLOW")
  run.loader.events:emit("battle.started", { battle = trainer })
  local function choose()
    return Ai.choose({ moves = { { id = "SPLASH", pp = 5 }, { id = "TRICK_ROOM", pp = 5 } },
      moveDef = function(id) return data.moves[id] end,
      attacker = { types = { "NORMAL" }, stats = trainer.enemy.stats },
      defender = { types = { "NORMAL" }, stats = trainer.player.stats, hp = trainer.player.hp },
      data = data, flags = Ai.FLAGS.BASIC, random = function() return 0 end,
      smart = {}, enemyTurns = 1 })
  end
  T.eq(choose(), "TRICK_ROOM", "Ai.choose: the slower trainer mon sets Trick Room")
  TrickRoom.effect().run(trainer, trainer.enemy)
  T.eq(choose(), "SPLASH", "and does not use it again while it lasts")
end

run.release()
T.finish("gleaming_moveset field")
