-- Wild Pokemon that think (src/Wild.lua, docs/dev/ai-gaps-plan.md PR 2) on
-- gen1recomp's real Crystal battle engine with the mod loaded through the
-- real loader.  No ROM: the moves, species and types are typed here.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Level = require("mods.gleaming_ai.src.Level")
local Wild = require("mods.gleaming_ai.src.Wild")
local Record = require("mods.gleaming_ai.src.Record")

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
    data.moves[id] = { id = id, index = crystalMoves[id] or 251, name = id, type = type_,
      power = power, accuracy = accuracy or 100, accuracyRaw = 255, pp = 20,
      effect = effect, effectChance = 0, effectChanceRaw = 0 }
  end
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  move("EARTHQUAKE", "GROUND", 100, "EFFECT_EARTHQUAKE")
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")
  move("EXPLOSION", "NORMAL", 250, "EFFECT_SELFDESTRUCT")
  move("SELFDESTRUCT", "NORMAL", 200, "EFFECT_SELFDESTRUCT")
  move("ROAR", "NORMAL", 0, "EFFECT_FORCE_SWITCH")
  move("WHIRLWIND", "NORMAL", 0, "EFFECT_FORCE_SWITCH")
  move("TELEPORT", "PSYCHIC_TYPE", 0, "EFFECT_TELEPORT")
  data.pokemon = {
    growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
      squared = 0, linear = 0, constant = 0 } },
    PLAIN = species("PLAIN", { "NORMAL", "NORMAL" }),
    BIRD = species("BIRD", { "NORMAL", "FLYING" }),
    LUGIA = species("LUGIA", { "PSYCHIC_TYPE", "FLYING" }),
    SNORLAX = species("SNORLAX", { "NORMAL", "NORMAL" }),
    ELECTRODE = species("ELECTRODE", { "ELECTRIC", "ELECTRIC" }),
  }
  data.items = {}
  data.text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  data.type_chart = { types = {}, matchups = {
    { attacker = "GROUND", defender = "FLYING", multiplier = 0 },
  }, battleRules = require("tests.gen2_battle_rules_fixture")() }
  for name, index in pairs(manifest.constants.types) do
    data.type_chart.types[name] = { index = index, name = name,
      category = index >= 20 and "special" or "physical" }
  end
  return data
end

-- Level by itself: which levels play which kind.
do
  local stub = { kind = function(b) return b.kind end, level = Wild.level }
  T.eq(Level.of({ wild = true, kind = "alpha" }, "improved", {}, stub), "improved", "IMPROVED plays the alpha")
  T.eq(Level.of({ wild = true, kind = "alpha" }, "crystal", {}, stub), "crystal", "CRYSTAL leaves the alpha random")
  T.eq(Level.of({ wild = true, kind = "static" }, "improved", {}, stub), "crystal",
    "IMPROVED leaves the legendaries as Crystal's")
  T.eq(Level.of({ wild = true, kind = "static" }, "improved", { function() return "sharp" end }, stub), "sharp",
    "Hard's SHARP request plays the legendaries")
  T.eq(Level.of({ wild = true }, "sharp", {}, stub), "crystal", "a plain wild Pokemon keeps Crystal's")
  T.eq(Level.of({ wild = true, kind = "alpha" }, "sharp"), "crystal", "without Wild, a wild battle is Crystal's")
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

local counter = 0
-- A wild battle against `foe` = { species, { moves } }; `alpha` marks it as
-- Gleaming Daily does, `script` as if a `loadwildmon` had run.
-- The player brings two Pokemon (Roar works) and the wild one is cornered
-- (a fifth of its HP: Explosion is allowed by IMPROVED's own rule).
local function wild(foe, player, opts)
  opts = opts or {}
  local mon = newMon(foe[1], foe[2])
  if opts.alpha then mon.gleamingDailyAlpha = true end
  if opts.cornered ~= false then mon.hp = math.max(1, math.floor(mon.maxHp / 5)) end
  Wild.markScript(opts.script == true)
  local b = Battle.new({ data = data, party = { newMon(player[1], player[2]), newMon("PLAIN", { "TACKLE" }) },
    wild = mon, random = function(n) counter = counter + 1 return counter % n end })
  if opts.playerHp then b.player.hp = opts.playerHp end
  return b
end

local function picks(make, n)
  local seen = {}
  for _ = 1, n or 40 do
    local b = make()
    local id = b:enemyMove()
    seen[id] = (seen[id] or 0) + 1
    T.check(rawget(b, "trainer") == nil, "the stand-in trainer is gone after the choice")
  end
  return seen
end

local LOUD = { "TACKLE", "EXPLOSION", "ROAR", "TELEPORT" }

-- The alpha on IMPROVED: never the moves that end the battle or the catch.
setLevel("improved")
do
  local seen = picks(function() return wild({ "PLAIN", LOUD }, { "PLAIN", { "TACKLE" } }, { alpha = true }) end)
  T.eq(seen.TACKLE, 40, "the alpha attacks every time (Explosion %d, Roar %d, Teleport %d)",
    seen.EXPLOSION or 0, seen.ROAR or 0, seen.TELEPORT or 0)
  -- The outer hook by itself: the list every layer reads has no Explosion,
  -- Roar or Teleport.
  local b0 = wild({ "PLAIN", LOUD }, { "PLAIN", { "TACKLE" } }, { alpha = true })
  local list = Wild.outerHook(function() return true end)(function(b) return b:usableMoves(b.enemy) end, b0)
  T.eq(#list, 1, "only Tackle is left for the layers")
  T.eq(list[1] and list[1].id, "TACKLE", "and it is Tackle")
  T.eq(#b0:usableMoves(b0.enemy), 4, "the battle's own list is back after the call")
  -- A knock-out in hand is taken with the attack, not with Explosion.
  local ko = picks(function()
    return wild({ "PLAIN", { "TACKLE", "EXPLOSION" } }, { "PLAIN", { "TACKLE" } }, { alpha = true, playerHp = 1 })
  end, 10)
  T.eq(ko.TACKLE, 10, "the knock-out comes from Tackle, not Explosion")
  -- A boss's word for Crystal's scoring: the stronger attack every time.
  local strong = picks(function()
    return wild({ "PLAIN", { "TACKLE", "EARTHQUAKE" } }, { "PLAIN", { "TACKLE" } }, { alpha = true, cornered = false })
  end)
  T.eq(strong.EARTHQUAKE, 40, "the alpha picks its strongest attack (Tackle %d)", strong.TACKLE or 0)
  -- And no move that cannot work: Earthquake into a Flying type.
  local quake = picks(function()
    return wild({ "PLAIN", { "TACKLE", "EARTHQUAKE" } }, { "BIRD", { "TACKLE" } }, { alpha = true })
  end)
  T.eq(quake.EARTHQUAKE, nil, "no Earthquake into a Flying type")
  -- Only avoided moves: it still acts.
  local only = picks(function()
    return wild({ "PLAIN", { "EXPLOSION", "ROAR" } }, { "PLAIN", { "TACKLE" } }, { alpha = true })
  end, 10)
  T.check((only.EXPLOSION or 0) + (only.ROAR or 0) == 10, "with nothing else it still acts")
  -- The kind is decided once per battle and exported.
  local b = wild({ "PLAIN", LOUD }, { "PLAIN", { "TACKLE" } }, { alpha = true })
  T.eq(Wild.kind(b), "alpha", "the alpha is named once per battle")
  -- No switch and no bag for a wild Pokemon.
  T.eq(b:enemyTrySwitchOrItem(), false, "a wild Pokemon neither switches nor uses an item")
  -- What the player shows is remembered, as in a trainer battle.
  Record.moveUsed({ battle = b, side = "player", user = b.player, moveId = "TACKLE" })
  T.check(Record.shownBy(b, Record.of(b)).TACKLE == true, "the alpha's battle remembers the player's moves")
end

-- Ordinary wild Pokemon stay Crystal's: random moves, Explosion and Roar too.
do
  local seen = picks(function() return wild({ "PLAIN", LOUD }, { "PLAIN", { "TACKLE" } }) end)
  T.check((seen.EXPLOSION or 0) > 0 and (seen.ROAR or 0) > 0, "a grass Pokemon still picks at random")
  -- A species of the list met in the grass (no `loadwildmon`) too.
  local grass = picks(function() return wild({ "SNORLAX", LOUD }, { "PLAIN", { "TACKLE" } }, { script = false }) end)
  T.check((grass.EXPLOSION or 0) > 0, "a Snorlax met in the grass is no static")
end

-- CRYSTAL: the alpha picks at random again.
setLevel("crystal")
do
  local seen = picks(function() return wild({ "PLAIN", LOUD }, { "PLAIN", { "TACKLE" } }, { alpha = true }) end)
  T.check((seen.EXPLOSION or 0) > 0, "CRYSTAL leaves the alpha random")
  local strong = picks(function()
    return wild({ "PLAIN", { "TACKLE", "EARTHQUAKE" } }, { "PLAIN", { "TACKLE" } }, { alpha = true, cornered = false })
  end)
  T.check((strong.TACKLE or 0) > 0, "CRYSTAL: Tackle too, at random")
end

-- The one-off legendaries: SHARP only.
setLevel("improved")
do
  local seen = picks(function() return wild({ "LUGIA", LOUD }, { "PLAIN", { "TACKLE" } }, { script = true }) end)
  T.check((seen.EXPLOSION or 0) > 0, "IMPROVED leaves Lugia as Crystal's")
end
setLevel("sharp")
do
  local seen = picks(function() return wild({ "LUGIA", LOUD }, { "PLAIN", { "TACKLE" } }, { script = true }) end)
  T.eq(seen.TACKLE, 40, "SHARP: Lugia attacks every time")
  local b = wild({ "LUGIA", LOUD }, { "PLAIN", { "TACKLE" } }, { script = true })
  T.eq(Wild.kind(b), "static", "a scripted Lugia is a static")
  -- The Rocket base's Electrode is a `loadwildmon` too, and not in the list.
  local e = wild({ "ELECTRODE", LOUD }, { "PLAIN", { "TACKLE" } }, { script = true })
  T.eq(Wild.kind(e), nil, "the Rocket base's Electrode keeps Crystal's")
  -- The script mark is spent by the battle it started.
  local after = wild({ "LUGIA", LOUD }, { "PLAIN", { "TACKLE" } }, { script = true })
  Wild.kind(after)
  local next = Battle.new({ data = data, party = { newMon("PLAIN", { "TACKLE" }) },
    wild = newMon("LUGIA", LOUD) })
  T.eq(Wild.kind(next), nil, "the next battle without `loadwildmon` is not a static")
end

-- The script hook: loadwildmon marks, randomwildmon clears.
do
  local hook = Wild.commandHook()
  local function pass() return nil end
  Wild.markScript(false)
  hook(pass, {}, "loadwildmon", {}, {})
  local b = Battle.new({ data = data, party = { newMon("PLAIN", { "TACKLE" }) }, wild = newMon("SNORLAX", LOUD) })
  T.eq(Wild.kind(b), "static", "loadwildmon SNORLAX marks a static")
  hook(pass, {}, "loadwildmon", {}, {})
  hook(pass, {}, "randomwildmon", {}, {})
  local c = Battle.new({ data = data, party = { newMon("PLAIN", { "TACKLE" }) }, wild = newMon("SNORLAX", LOUD) })
  T.eq(Wild.kind(c), nil, "randomwildmon clears the mark")
end

run.release()
T.finish("gleaming_ai wild")
