-- Gleaming Moveset, PR 5 (docs/dev/moveset-plan.md): the small-rule moves
-- (src/SmallRules.lua) on gen1recomp's real Gen 2 battle with Crystal's
-- rules, the mods loaded by the engine's own loader so the battle.damage
-- and battle.accuracy hooks are the real chain, and the AI layers
-- (src/SmallRulesAi.lua) through the engine's own Ai.choose.
--
-- No ROM: the few Crystal records the battle reads are typed below, in the
-- engine's test fixture shape (tests/gen2_battle_rules_fixture.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local Ai = require("src.battle.gen2.Ai")
local Moves = require("mods.gleaming_moveset.src.Moves")
local SmallRules = require("mods.gleaming_moveset.src.SmallRules")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end

-- Crystal's type categories (special: the eight special types).
local SPECIAL = { FIRE = true, WATER = true, GRASS = true, ELECTRIC = true,
  PSYCHIC_TYPE = true, ICE = true, DRAGON = true, DARK = true }

local function crystalData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  local types = {}
  for name, index in pairs(manifest.constants.types) do
    types[name] = { index = index, name = name, category = SPECIAL[name] and "special" or "physical" }
  end
  data.type_chart = { types = types, matchups = {}, battleRules = require("tests.gen2_battle_rules_fixture")() }
  local function move(id, type_, power, effect)
    data.moves[id] = { id = id, index = 1, name = id, type = type_, power = power,
      accuracy = 100, accuracyRaw = 255, pp = 20, effect = effect,
      effectChance = 0, effectChanceRaw = 0 }
  end
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  -- One Crystal move per Crystal effect the new moves stand on, as the
  -- game has.
  local crystalEffects = {}
  for _, id in ipairs(manifest.constants.moveEffectOrder) do crystalEffects[id] = true end
  for _, id in ipairs(Moves.ORDER) do
    local effect = Moves.LIST[id].effect
    if crystalEffects[effect] and not data.moves["STAND_IN_" .. effect] and effect ~= "EFFECT_SP_ATK_UP_2" then
      move("STAND_IN_" .. effect, "NORMAL", 0, effect)
    end
  end
  data.pokemon.TEST = { id = "TEST", index = 1, name = "TEST", baseStats = {
    hp = 100, attack = 100, defense = 100, speed = 100,
    specialAttack = 100, specialDefense = 100 }, types = { "NORMAL", "NORMAL" },
    catchRate = 45, baseExp = 100, growthRate = "GROWTH_MEDIUM_FAST",
    genderRatio = 127, levelMoves = {}, evolutions = {} }
  data.pokemon.growthRates = data.pokemon.growthRates or { GROWTH_MEDIUM_FAST = {
    numerator = 1, denominator = 1, squared = 0, linear = 0, constant = 0 } }
  local text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  for _, label in ipairs({ "AttackMissedText", "AttackMissed2Text", "DoesntAffectText",
      "ButItFailedText" }) do text[label] = text[label] or label end
  data.text = text
  data.items = data.items or {}
  return data
end

local run = T.sdk.loadMods({ SPLIT, MOD }, { data = crystalData(), generation = 2 })
local entry = run.loader.mods.gleaming_moveset
T.eq(entry and entry.state, "loaded", "the mod loads: " .. tostring(entry and (entry.failure or entry.skipReason)))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
local data = run.data

-- ------------------------------------------------------------ the records

for _, id in ipairs({ "FIRE_FANG", "ICE_FANG", "THUNDER_FANG", "DRACO_METEOR", "CLOSE_COMBAT",
    "CALM_MIND", "BULK_UP", "DRAGON_DANCE", "HONE_CLAWS", "SHELL_SMASH", "NASTY_PLOT",
    "FLAME_CHARGE", "FLARE_BLITZ", "FOUL_PLAY", "WILL_O_WISP", "HEX", "VENOSHOCK",
    "ACROBATICS", "GYRO_BALL", "PSYSTRIKE", "HURRICANE" }) do
  T.check(data.moves[id] ~= nil and data.moves[id].index > 251, id .. " is a move of the game")
end
T.eq(data.moves.FIRE_FANG.effectChanceRaw, 25, "10% is Crystal's 25 out of 256")
T.eq(data.moves.HURRICANE.accuracyRaw, math.floor(70 * 255 / 100), "Hurricane's 70% accuracy byte")

-- ------------------------------------------------------------- a battle

local roll = "high"   -- "low": every roll succeeds (crits too); "high": none
local function random(n) return roll == "low" and 0 or n - 1 end

local function mon(opts)
  opts = opts or {}
  local m = Mon.new(data, "TEST", 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  m.wanted = opts.stats or {}
  m.moves = { { id = opts.move or "TACKLE", pp = 20, maxPp = 20 } }
  m.item = opts.item
  m.status = opts.status
  return m
end

-- Battle.new works the stats out from the species; the test's own numbers
-- (and a deep HP pool, so no hit faints) go on after it.
local function setStats(m)
  m.stats.hp, m.maxHp, m.hp = 999, 999, 999
  for k, v in pairs(m.wanted or {}) do m.stats[k] = v end
end

-- The player (`a`) uses `moveId` on the wild mon (`b`).
local function battleOf(a, b, opts)
  opts = opts or {}
  local battle = Battle.new({ data = data, party = { a }, wild = b, random = random })
  setStats(a)
  setStats(b)
  battle.turn = 1
  battle.firstMover = "player"
  if opts.types then battle:volatile(b).types = opts.types end
  if opts.userTypes then battle:volatile(a).types = opts.userTypes end
  if not opts.realAccuracy then
    battle.vanillaAccuracyRoll = function() return opts.miss ~= true end
  end
  return battle
end

local function use(moveId, opts)
  opts = opts or {}
  local a = opts.user or mon({ move = moveId, item = opts.item })
  a.moves = { { id = moveId, pp = 20, maxPp = 20 } }
  local b = opts.target or mon()
  local battle = battleOf(a, b, opts)
  if opts.before then opts.before(battle, a, b) end
  local hp = b.hp
  battle:useMove(a, b, moveId)
  return battle, a, b, hp - b.hp
end

local function stage(battle, side, stat) return battle.stages[side][stat] or 0 end

-- The fangs: Crystal's status at 10% and a flinch at another 10%.
roll = "low"
do
  local battle, _, b = use("FIRE_FANG")
  T.eq(b.status, "burn", "Fire Fang burns on a good roll")
  T.eq(battle:volatile(b).flinched, true, "and makes the target flinch")
  battle, _, b = use("THUNDER_FANG")
  T.eq(b.status, "paralyze", "Thunder Fang paralyses")
  T.eq(battle:volatile(b).flinched, true, "and flinches")
  battle, _, b = use("ICE_FANG", { before = function(bt) bt.firstMover = "enemy" end })
  T.eq(battle:volatile(b).flinched, nil, "no flinch on a target that already moved")
  battle, _, b = use("FIRE_FANG", { before = function(bt, _, t) bt:volatile(t).substitute = 500 end })
  T.eq(battle:volatile(b).flinched, nil, "no flinch through a Substitute")
  T.eq(b.status, nil, "and no burn")
end
roll = "high"
do
  local battle, _, b, lost = use("FIRE_FANG")
  T.check(lost > 0, "Fire Fang hits")
  T.eq(b.status, nil, "no burn on a bad roll")
  T.eq(battle:volatile(b).flinched, nil, "no flinch on a bad roll")
  battle, _, b = use("FIRE_FANG", { miss = true })
  T.eq(battle:volatile(b).flinched, nil, "a miss flinches nothing")
end

-- The user's own drops and raises after a hit.
do
  local battle = use("DRACO_METEOR")
  T.eq(stage(battle, "player", "specialAttack"), -2, "Draco Meteor: the user's SPCL.ATK falls two")
  battle = use("DRACO_METEOR", { miss = true })
  T.eq(stage(battle, "player", "specialAttack"), 0, "not after a miss")
  battle = use("CLOSE_COMBAT")
  T.eq(stage(battle, "player", "defense"), -1, "Close Combat: the user's DEFENSE falls one")
  T.eq(stage(battle, "player", "specialDefense"), -1, "and its SPCL.DEF")
  T.eq(stage(battle, "enemy", "defense"), 0, "the target's stages untouched")
  battle = use("FLAME_CHARGE")
  T.eq(stage(battle, "player", "speed"), 1, "Flame Charge: the user's SPEED rises one")
  battle = use("FLAME_CHARGE", { types = { "GHOST", "GHOST" } })
  T.eq(stage(battle, "player", "speed"), 1, "Fire hits a Ghost, so Speed rises")
end

-- The set-up moves: every stat once, Crystal's own change not doubled.
local SETUP = {
  CALM_MIND = { specialAttack = 1, specialDefense = 1 },
  BULK_UP = { attack = 1, defense = 1 },
  DRAGON_DANCE = { attack = 1, speed = 1 },
  HONE_CLAWS = { attack = 1, accuracy = 1 },
  SHELL_SMASH = { attack = 2, specialAttack = 2, speed = 2, defense = -1, specialDefense = -1 },
  NASTY_PLOT = { specialAttack = 2 },
}
for moveId, want in pairs(SETUP) do
  local battle = use(moveId)
  for _, stat in ipairs({ "attack", "defense", "speed", "specialAttack", "specialDefense", "accuracy", "evasion" }) do
    T.eq(stage(battle, "player", stat), want[stat] or 0, moveId .. ": " .. stat)
  end
  T.eq(stage(battle, "enemy", "attack"), 0, moveId .. " touches only the user")
  T.check(not battle.moveEvent.missed, moveId .. " plays its animation")
end
do
  -- Calm Mind with SPCL.ATK at the top still raises SPCL.DEF.
  local battle = use("CALM_MIND", { before = function(bt) bt.stages.player.specialAttack = 6 end })
  T.eq(stage(battle, "player", "specialDefense"), 1, "Calm Mind at +6 SPCL.ATK still raises SPCL.DEF")
  T.check(not battle.moveEvent.missed, "and animates")
  battle = use("CALM_MIND", { before = function(bt)
    bt.stages.player.specialAttack, bt.stages.player.specialDefense = 6, 6 end })
  T.eq(battle.moveEvent.missed, true, "with both at the top it fails, with no animation")
  battle = use("NASTY_PLOT", { before = function(bt) bt.stages.player.specialAttack = 6 end })
  T.eq(battle.moveEvent.missed, true, "Nasty Plot at the top fails")
  -- The foe's Protect does not stop a move on the user itself.
  battle = use("DRAGON_DANCE", { before = function(bt, _, t) bt:volatile(t).protect = true end })
  T.eq(stage(battle, "player", "speed"), 1, "Dragon Dance goes through the foe's Protect")
end

-- Flare Blitz: recoil, a burn at 10%, a frozen user thaws.
roll = "low"
do
  local _, a, b, lost = use("FLARE_BLITZ")
  T.check(lost > 0 and a.hp < 999, "Flare Blitz hits and the user takes recoil")
  T.eq(a.hp, 999 - math.floor(lost / 4), "a quarter of the damage (Crystal's recoil)")
  T.eq(b.status, "burn", "and burns on a good roll")
  _, _, b = use("FLARE_BLITZ", { types = { "FIRE", "FIRE" } })
  T.eq(b.status, nil, "never a Fire type")
  local frozen = mon({ move = "FLARE_BLITZ", status = "freeze" })
  local battle = battleOf(frozen, mon())
  T.eq(battle:canAct(frozen, "FLARE_BLITZ"), true, "a frozen user can use Flare Blitz")
  T.eq(frozen.status, nil, "and thaws out")
  local still = mon({ move = "TACKLE", status = "freeze" })
  battle = battleOf(still, mon())
  T.eq(battle:canAct(still, "TACKLE"), false, "any other move stays frozen")
end
roll = "high"
do
  local _, _, b = use("FLARE_BLITZ")
  T.eq(b.status, nil, "no burn on a bad roll")
end

-- Will-O-Wisp: Crystal's primary status path, with a burn.
do
  local _, _, b = use("WILL_O_WISP")
  T.eq(b.status, "burn", "Will-O-Wisp burns")
  _, _, b = use("WILL_O_WISP", { types = { "FIRE", "FIRE" } })
  T.eq(b.status, nil, "not a Fire type")
  _, _, b = use("WILL_O_WISP", { target = mon({ status = "paralyze" }) })
  T.eq(b.status, "paralyze", "not a target with a status")
  _, _, b = use("WILL_O_WISP", { miss = true })
  T.eq(b.status, nil, "it can miss")
end

-- The damage rules, read off the HP lost (no crit, top roll).
local function damage(moveId, user, target, opts)
  opts = opts or {}
  opts.user, opts.target = user, target
  local _, _, _, lost = use(moveId, opts)
  return lost
end
do
  local weak = { attack = 50, specialAttack = 50, defense = 100, specialDefense = 100, speed = 100 }
  local strong = { attack = 200, specialAttack = 200, defense = 100, specialDefense = 100, speed = 100 }
  local hard = { attack = 100, defense = 250, specialDefense = 50, speed = 100 }
  local soft = { attack = 100, defense = 50, specialDefense = 250, speed = 100 }

  local vsStrong = damage("FOUL_PLAY", mon({ stats = weak }), mon({ stats = strong }))
  local vsWeak = damage("FOUL_PLAY", mon({ stats = strong }), mon({ stats = weak }))
  T.check(vsStrong > vsWeak * 2, ("Foul Play uses the target's Attack (%d against a strong one, %d a weak one)")
    :format(vsStrong, vsWeak))
  local boosted = damage("FOUL_PLAY", mon({ stats = weak }), mon({ stats = weak }),
    { before = function(bt) bt.stages.enemy.attack = 2 end })
  local plain = damage("FOUL_PLAY", mon({ stats = weak }), mon({ stats = weak }))
  T.check(boosted > plain, "and the target's Attack stage")
  local mine = damage("FOUL_PLAY", mon({ stats = weak }), mon({ stats = weak }),
    { before = function(bt) bt.stages.player.attack = 6 end })
  T.eq(mine, plain, "not the user's own Attack stage")

  local onHard = damage("PSYSTRIKE", mon(), mon({ stats = hard }))
  local onSoft = damage("PSYSTRIKE", mon(), mon({ stats = soft }))
  T.check(onSoft > onHard * 2, ("Psystrike hits the target's Defense (%d vs %d)"):format(onSoft, onHard))

  local function doubled(moveId, plainOpts, doubleOpts)
    local a = damage(moveId, plainOpts.user or mon(), plainOpts.target or mon())
    local b = damage(moveId, doubleOpts.user or mon(), doubleOpts.target or mon())
    return b >= a * 2 - 2 and b <= a * 2 + 2, a, b
  end
  local ok, a, b = doubled("HEX", {}, { target = mon({ status = "sleep" }) })
  T.check(ok, ("Hex doubles against a status (%d -> %d)"):format(a, b))
  ok, a, b = doubled("VENOSHOCK", { target = mon({ status = "burn" }) }, { target = mon({ status = "poison" }) })
  T.check(ok, ("Venoshock doubles against poison only (%d -> %d)"):format(a, b))
  ok = doubled("VENOSHOCK", {}, { target = mon({ status = "toxic" }) })
  T.check(ok, "and against bad poison")
  ok, a, b = doubled("ACROBATICS", { user = mon({ item = "LEFTOVERS" }) }, { user = mon() })
  T.check(ok, ("Acrobatics doubles with no held item (%d -> %d)"):format(a, b))

  T.eq(SmallRules.gyroPower(100, 100), 26, "Gyro Ball at equal Speed: 26")
  T.eq(SmallRules.gyroPower(50, 200), 101, "four times slower: 101")
  T.eq(SmallRules.gyroPower(10, 300), 150, "never above 150")
  T.eq(SmallRules.gyroPower(300, 10), 1, "never below 1")
  local slow = damage("GYRO_BALL", mon({ stats = { speed = 30 } }), mon({ stats = { speed = 200 } }))
  local fast = damage("GYRO_BALL", mon({ stats = { speed = 200 } }), mon({ stats = { speed = 30 } }))
  T.check(slow > fast * 5, ("Gyro Ball hits harder from the slower side (%d vs %d)"):format(slow, fast))
  local para = damage("GYRO_BALL", mon({ stats = { speed = 100 }, status = "paralyze" }),
    mon({ stats = { speed = 100 } }))
  local free = damage("GYRO_BALL", mon({ stats = { speed = 100 } }), mon({ stats = { speed = 100 } }))
  T.check(para > free * 2, "a paralysed user is slower, so it hits harder")
end

-- Hurricane: Thunder's weather rule and it reaches a flying target.
do
  local seen
  local function capture(bt)
    bt.vanillaAccuracyRoll = function(_, _, _, _, raw) seen = raw return false end
  end
  local _, _, _, lost = use("HURRICANE", { realAccuracy = true, before = function(bt)
    capture(bt) bt.weather = "rain" end })
  T.check(lost > 0, "Hurricane never misses in rain")
  seen = nil
  use("HURRICANE", { realAccuracy = true, before = function(bt) capture(bt) bt.weather = "sun" end })
  T.check(seen ~= nil and seen < data.moves.HURRICANE.accuracyRaw, "in sun it rolls a lower byte: " .. tostring(seen))
  seen = nil
  use("HURRICANE", { realAccuracy = true, before = capture })
  T.eq(seen, data.moves.HURRICANE.accuracyRaw, "with no weather, its own 70%")
  _, _, _, lost = use("HURRICANE", { before = function(bt, _, t)
    bt:volatile(t).chargeMove, bt:volatile(t).vanished = "FLY", true end })
  T.check(lost > 0, "it reaches a target up with Fly")
  _, _, _, lost = use("TACKLE", { before = function(bt, _, t)
    bt:volatile(t).chargeMove, bt:volatile(t).vanished = "FLY", true end })
  T.eq(lost, 0, "Tackle still does not")
end

-- ------------------------------------------------------------------- AI

local BASIC, SMART = Ai.FLAGS.BASIC, Ai.FLAGS.SMART
local function choose(moves, opts)
  opts = opts or {}
  local list = {}
  for i, id in ipairs(moves) do list[i] = { id = id, pp = 10 } end
  local _, scores = Ai.choose({
    moves = list, moveDef = function(id) return data.moves[id] end,
    attacker = { level = 50, stats = opts.attackerStats or { attack = 100 }, types = { "NORMAL" } },
    defender = { hp = 999, stats = opts.defenderStats or { attack = 100 }, status = opts.status,
      types = opts.types or { "NORMAL" } },
    typeChart = data.type_chart, data = data, flags = opts.flags or BASIC,
    enemyHp = opts.enemyHp or 100, enemyMaxHp = 100, enemyTurns = 1, playerTurns = 1,
    smart = opts.smart or {}, attackerStages = opts.stages or {}, defenderStages = {},
    random = function() return 0 end,
  })
  local byId = {}
  for i, id in ipairs(moves) do byId[id] = scores[i] end
  return byId
end
do
  T.check(data.gen2AiClasses and data.gen2AiClasses.GLEAMING_MOVESET_BASIC, "the BASIC layer is registered")
  local s = choose({ "WILL_O_WISP", "TACKLE" }, { types = { "FIRE", "FIRE" } })
  T.check(s.WILL_O_WISP >= s.TACKLE + 10, "never Will-O-Wisp on a Fire type")
  s = choose({ "WILL_O_WISP", "TACKLE" })
  T.check(s.WILL_O_WISP < s.TACKLE + 10, "but on a Normal type it may")
  s = choose({ "WILL_O_WISP", "TACKLE" }, { status = "sleep" })
  T.check(s.WILL_O_WISP > s.TACKLE, "nor on a target with a status (Crystal's own AI_Basic)")
  s = choose({ "SHELL_SMASH", "TACKLE" }, { stages = { attack = 6, specialAttack = 6, speed = 6 } })
  T.check(s.SHELL_SMASH >= s.TACKLE + 10, "never a set-up move with its stats at the top")
  s = choose({ "SHELL_SMASH", "TACKLE" }, { stages = { attack = 6, specialAttack = 6 } })
  T.check(s.SHELL_SMASH < s.TACKLE + 10, "while one can still rise, it may")
  s = choose({ "CALM_MIND", "TACKLE" }, { stages = { specialAttack = 6, specialDefense = 6 } })
  T.check(s.CALM_MIND >= s.TACKLE + 10, "Calm Mind at the top neither")

  local plain = choose({ "HEX" }, { flags = SMART }).HEX
  T.eq(choose({ "HEX" }, { flags = SMART, status = "paralyze" }).HEX, plain - 1, "SMART: Hex on a status")
  T.eq(choose({ "VENOSHOCK" }, { flags = SMART, status = "poison" }).VENOSHOCK, plain - 1, "Venoshock on poison")
  T.eq(choose({ "VENOSHOCK" }, { flags = SMART, status = "burn" }).VENOSHOCK, plain, "not on a burn")
  T.check(choose({ "GYRO_BALL" }, { flags = SMART, smart = { enemyFaster = false } }).GYRO_BALL
    < choose({ "GYRO_BALL" }, { flags = SMART, smart = { enemyFaster = true } }).GYRO_BALL,
    "Gyro Ball rather when slower")
  T.check(choose({ "HURRICANE" }, { flags = SMART, smart = { weather = "rain" } }).HURRICANE
    < choose({ "HURRICANE" }, { flags = SMART, smart = { weather = "sun" } }).HURRICANE,
    "Hurricane rather in rain than in sun")
  T.check(choose({ "FOUL_PLAY" }, { flags = SMART, defenderStats = { attack = 300 } }).FOUL_PLAY
    < choose({ "FOUL_PLAY" }, { flags = SMART, defenderStats = { attack = 50 } }).FOUL_PLAY,
    "Foul Play rather on a strong attacker")
  T.check(choose({ "DRACO_METEOR" }, { flags = SMART, stages = { specialAttack = -2 } }).DRACO_METEOR
    > choose({ "DRACO_METEOR" }, { flags = SMART }).DRACO_METEOR, "no second Draco Meteor at -2")
  T.check(choose({ "DRAGON_DANCE" }, { flags = SMART, enemyHp = 30 }).DRAGON_DANCE
    > choose({ "DRAGON_DANCE" }, { flags = SMART, enemyHp = 100 }).DRAGON_DANCE, "no set-up below half HP")
end

-- Moves of Crystal's own keep their rules: Tackle has none of these.
do
  local battle, _, b = use("TACKLE")
  T.eq(stage(battle, "player", "speed"), 0, "Tackle changes no stage")
  T.eq(battle:volatile(b).flinched, nil, "and flinches nothing")
end

run.release()
T.finish("gleaming_moveset small rules")
