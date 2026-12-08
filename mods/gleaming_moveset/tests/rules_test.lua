-- Gleaming Moveset, PR 2 (docs/dev/moveset-plan.md): Gleaming Crystal's own
-- moves that are data only, through gen1recomp's own loader and its real
-- Gen 2 battle (src/battle/gen2/Battle.lua): every record as the game gets
-- it, and the small rules src/Rules.lua adds (high critical moves, Phantom
-- Force's first line, the Sp. Atk drop of Struggle Bug and Snarl).
--
-- No ROM: the Crystal records the battle reads are typed below in the
-- import's shape, with the engine's own test fixtures for the battle rules
-- and the ROM texts.  The real game is the driver's
-- (tests/drivers/moves_pr2.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local EngineDamage = require("src.battle.gen2.Damage")
local Effects = require("src.battle.gen2.Effects")
local CommonText = require("src.core.gen2.CommonText")
local Moves = require("mods.gleaming_moveset.src.Moves")
local Rules = require("mods.gleaming_moveset.src.Rules")

local MOD = "mods/gleaming_moveset"
local SPLIT = "mods/gleaming_moveset/tests/fixtures/gleaming_split"

local manifest
do
  local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "r"))
  manifest = Json.decode(f:read("*a"))
  f:close()
end
local crystalEffects = {}
for _, id in ipairs(manifest.constants.moveEffectOrder) do crystalEffects[id] = true end

-- What PR 2 adds, as the later games (and Gleaming Crystal) have them:
-- type, power, accuracy, PP, effect and chance, category.
local EXPECTED = {
  LIQUIDATION = { "WATER", 85, 100, 10, "EFFECT_DEFENSE_DOWN_HIT", 20, "physical" },
  LAVA_PLUME = { "FIRE", 80, 100, 15, "EFFECT_BURN_HIT", 30, "special" },
  MUD_SHOT = { "GROUND", 55, 95, 15, "EFFECT_SPEED_DOWN_HIT", 100, "special" },
  POISON_FANG = { "POISON", 50, 100, 15, "EFFECT_POISON_HIT", 50, "physical" },
  DISCHARGE = { "ELECTRIC", 80, 100, 15, "EFFECT_PARALYZE_HIT", 30, "special" },
  LEAF_BLADE = { "GRASS", 90, 100, 15, "EFFECT_NORMAL_HIT", 0, "physical" },
  SHADOW_SNEAK = { "GHOST", 40, 100, 30, "EFFECT_PRIORITY_HIT", 0, "physical" },
  DUAL_CHOP = { "DRAGON", 40, 90, 15, "EFFECT_DOUBLE_HIT", 0, "physical" },
  STRUGGLE_BUG = { "BUG", 50, 100, 20, "EFFECT_SP_ATK_DOWN_HIT", 100, "special" },
  SIGNAL_BEAM = { "BUG", 75, 100, 15, "EFFECT_CONFUSE_HIT", 10, "special" },
  SNARL = { "DARK", 55, 95, 15, "EFFECT_SP_ATK_DOWN_HIT", 100, "special" },
  MIRROR_SHOT = { "STEEL", 65, 85, 10, "EFFECT_ACCURACY_DOWN_HIT", 30, "special" },
  PSYCHO_CUT = { "PSYCHIC_TYPE", 70, 100, 20, "EFFECT_NORMAL_HIT", 0, "physical" },
  VACUUM_WAVE = { "FIGHTING", 40, 100, 30, "EFFECT_PRIORITY_HIT", 0, "special" },
  TRIPLE_AXEL = { "ICE", 20, 90, 10, "EFFECT_TRIPLE_KICK", 0, "physical" },
  PHANTOM_FORCE = { "GHOST", 90, 100, 10, "EFFECT_FLY", 0, "physical" },
}
local HIGH_CRIT = { LEAF_BLADE = true, PSYCHO_CUT = true }

-- ------------------------------------------------------------ the records

local count = 0
for id, want in pairs(EXPECTED) do
  count = count + 1
  local m = Moves.LIST[id]
  T.check(m ~= nil, "PR 2 adds " .. id)
  if m then
    T.eq(m.type, want[1], id .. " type")
    T.eq(m.power, want[2], id .. " power")
    T.eq(m.accuracy, want[3], id .. " accuracy")
    T.eq(m.pp, want[4], id .. " PP")
    T.eq(m.effect, want[5], id .. " effect")
    T.eq(m.effectChance, want[6], id .. " effect chance")
    T.eq(m.category, want[7], id .. " category")
    T.check(crystalEffects[m.effect], id .. ": an effect in Crystal's list")
    T.eq(m.highCrit == true, HIGH_CRIT[id] == true, id .. ": high critical or not")
  end
end
T.eq(count, 16, "sixteen moves")

-- ----------------------------------------------------------- the dataset

-- The engine's battle fixtures: a plain species, the ROM texts the lines
-- need, Crystal's battle rules.
local function battleData()
  local data = T.fixtures.fresh()
  data.moves.generation, data.moves.source = 2, "ROM:Moves"
  local function move(id, type_, power, effect, chance)
    data.moves[id] = { id = id, index = 1, name = id, type = type_, power = power,
      accuracy = 100, accuracyRaw = 255, pp = 20, effect = effect,
      effectChance = chance or 0, effectChanceRaw = math.floor((chance or 0) * 255 / 100) }
  end
  -- Crystal's moves on the effects PR 2 stands on, and the few the checks use.
  move("TACKLE", "NORMAL", 35, "EFFECT_NORMAL_HIT")
  move("TAKE_DOWN", "NORMAL", 90, "EFFECT_RECOIL_HIT")
  move("SLASH", "NORMAL", 70, "EFFECT_NORMAL_HIT")
  move("IRON_TAIL", "STEEL", 100, "EFFECT_DEFENSE_DOWN_HIT", 30)
  move("FLAMETHROWER", "FIRE", 95, "EFFECT_BURN_HIT", 10)
  move("ICY_WIND", "ICE", 55, "EFFECT_SPEED_DOWN_HIT", 100)
  move("SLUDGE_BOMB", "POISON", 90, "EFFECT_POISON_HIT", 30)
  move("THUNDERBOLT", "ELECTRIC", 95, "EFFECT_PARALYZE_HIT", 10)
  move("QUICK_ATTACK", "NORMAL", 40, "EFFECT_PRIORITY_HIT")
  move("DOUBLE_KICK", "FIGHTING", 30, "EFFECT_DOUBLE_HIT")
  move("PSYBEAM", "PSYCHIC_TYPE", 65, "EFFECT_CONFUSE_HIT", 10)
  move("OCTAZOOKA", "WATER", 65, "EFFECT_ACCURACY_DOWN_HIT", 50)
  move("TRIPLE_KICK", "FIGHTING", 10, "EFFECT_TRIPLE_KICK")
  -- The effects PR 3's modern moves stand on.
  move("SWIFT", "NORMAL", 60, "EFFECT_ALWAYS_HIT")
  move("BITE", "DARK", 60, "EFFECT_FLINCH_HIT", 30)
  move("PSYCHIC_M", "PSYCHIC_TYPE", 90, "EFFECT_SP_DEF_DOWN_HIT", 10)
  move("GIGA_DRAIN", "GRASS", 60, "EFFECT_LEECH_HIT")
  move("HYPER_BEAM", "NORMAL", 150, "EFFECT_HYPER_BEAM")
  move("SPIKE_CANNON", "NORMAL", 20, "EFFECT_MULTI_HIT")
  move("RECOVER", "NORMAL", 0, "EFFECT_HEAL")
  move("FLY", "FLYING", 70, "EFFECT_FLY")
  move("GUST", "FLYING", 40, "EFFECT_GUST")
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")
  data.pokemon.growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
    squared = 0, linear = 0, constant = 0 } }
  data.pokemon.TEST = { id = "TEST", index = 1, name = "TEST", baseStats = {
    hp = 200, attack = 100, defense = 100, speed = 100,
    specialAttack = 100, specialDefense = 100 }, types = { "NORMAL", "NORMAL" },
    catchRate = 45, baseExp = 100, growthRate = "GROWTH_MEDIUM_FAST",
    genderRatio = 127, levelMoves = {}, evolutions = {} }
  data.type_chart.types = {}
  -- Crystal decides by type: the first ten (Normal to Steel) are physical.
  local physical = { NORMAL = true, FIGHTING = true, FLYING = true, POISON = true, GROUND = true,
    ROCK = true, BIRD = true, BUG = true, GHOST = true, STEEL = true }
  for id, index in pairs(manifest.constants.types) do
    data.type_chart.types[id] = { name = id, index = index,
      category = physical[id] and "physical" or "special" }
  end
  data.type_chart.battleRules = require("tests.gen2_battle_rules_fixture")()
  data.text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  for _, label in ipairs({ "AttackMissedText", "AttackMissed2Text", "DoesntAffectText",
      "ButItFailedText" }) do data.text[label] = data.text[label] or label end
  data.gen2BattleAnims = { moves = { FLY = "pool:fly" }, scripts = {} }
  return data
end

local run = T.sdk.loadMods({ SPLIT, MOD }, { data = battleData(), generation = 2 })
local entry = run.loader.mods.gleaming_moveset
T.eq(entry and entry.state, "loaded", "the mod loads: " .. tostring(entry and (entry.failure or entry.skipReason)))
T.eq(#run.errors, 0, "with no load error: " .. table.concat(run.errors, "; "))
local data = run.data

for id, want in pairs(EXPECTED) do
  local m = data.moves[id]
  T.check(m ~= nil and m.index > 251, id .. " is a move of the game, above Crystal's 251")
  if m then
    T.eq(m.effectChanceRaw, math.floor(want[6] * 255 / 100), id .. ": the chance byte follows")
    T.eq(m.chargeLine, nil, id .. ": the record carries none of the mod's own fields")
  end
  T.eq(run.loader.exports.gleaming_split.registered[id], want[7], id .. ": the split has its category")
end
T.eq(data.gen2BattleAnims.moves.PHANTOM_FORCE, "pool:fly", "Phantom Force plays Fly's animation")

-- The high critical table is filled when the game is ready.
T.eq(data.type_chart.battleRules.highCriticalMoves.LEAF_BLADE, nil, "nothing before the game is ready")
run.loader.events:emit("game.ready", { game = { data = data } })
for id in pairs(EXPECTED) do
  T.eq(data.type_chart.battleRules.highCriticalMoves[id] == true, HIGH_CRIT[id] == true,
    id .. ": in Crystal's high critical table or not")
end
T.eq(data.type_chart.battleRules.highCriticalMoves.KARATE_CHOP, true, "Crystal's own stay")
T.eq(#Rules.highCritical(data, Moves), 0, "a second game.ready adds nothing")

-- ------------------------------------------------------------- the battle

local DVS = { attack = 15, defense = 15, speed = 15, special = 15 }
local function battle(userMove, foeMove)
  local a = Mon.new(data, "TEST", 50, { dvs = DVS })
  local b = Mon.new(data, "TEST", 50, { dvs = DVS })
  a.moves = { { id = userMove, pp = 20, maxPp = 20 } }
  b.moves = { { id = foeMove or "SPLASH", pp = 20, maxPp = 20 } }
  local bt = Battle.new({ data = data, party = { a }, wild = b, random = function() return 0 end })
  bt.accuracyRoll = function() return true end
  local said = {}
  local emit = bt.emit
  bt.emit = function(self, ev)
    if type(ev) == "table" and ev.text then said[#said + 1] = CommonText.plain(tostring(ev.text)) end
    return emit(self, ev)
  end
  return bt, a, b, said
end

-- High critical: the battle asks for the critical rung with the move flagged.
do
  local seen = {}
  local criticalLevel = EngineDamage.criticalLevel
  EngineDamage.criticalLevel = function(opts)
    seen[#seen + 1] = opts.highCritMove
    return criticalLevel(opts)
  end
  for _, id in ipairs({ "LEAF_BLADE", "PSYCHO_CUT", "LIQUIDATION", "TACKLE" }) do
    seen = {}
    local bt, a, b = battle(id)
    bt:useMove(a, b, id)
    T.eq(seen[1], HIGH_CRIT[id] == true, id .. ": rolled as a high critical move or not")
  end
  EngineDamage.criticalLevel = criticalLevel
end

-- Priority: Crystal gives it by effect.
do
  local bt = battle("SHADOW_SNEAK")
  T.eq(bt:movePriority("SHADOW_SNEAK"), 1, "Shadow Sneak goes first as Quick Attack")
  T.eq(bt:movePriority("VACUUM_WAVE"), 1, "Vacuum Wave goes first as Mach Punch")
  T.eq(bt:movePriority("DUAL_CHOP"), 0, "Dual Chop does not")
end

-- Struggle Bug and Snarl lower the foe's Sp. Atk after the hit; Crystal's
-- own drops are untouched.
for _, id in ipairs({ "STRUGGLE_BUG", "SNARL" }) do
  local bt, a, b, said = battle(id)
  local hp = b.hp
  bt:useMove(a, b, id)
  T.check(b.hp < hp, id .. " hits")
  T.eq(bt.stages[bt:sideOf(b)].specialAttack, -1, id .. " lowers the foe's Sp. Atk a stage: "
    .. table.concat(said, " | "))
  T.eq(bt.stages[bt:sideOf(b)].specialDefense or 0, 0, id .. " and nothing else")
end
do
  local bt, a, b = battle("MUD_SHOT")
  bt:useMove(a, b, "MUD_SHOT")
  T.eq(bt.stages[bt:sideOf(b)].speed, -1, "Mud Shot lowers Speed (Crystal's own drop)")
end
T.eq(Effects.STAT_CHANGES_ON_HIT.EFFECT_SP_DEF_DOWN_HIT[1], "specialDefense", "the engine's own rows stay")

-- Phantom Force: gone on the first turn with its own line, nothing reaches
-- it, and it strikes on the second.
do
  local bt, a, b, said = battle("PHANTOM_FORCE", "GUST")
  local hp = b.hp
  bt:useMove(a, b, "PHANTOM_FORCE")
  local line = table.concat(said, " | ")
  T.check(line:find("vanished at once!", 1, true) ~= nil, "turn one says it vanished: " .. line)
  T.check(not line:find("flew", 1, true), "and not that it flew")
  T.eq(b.hp, hp, "turn one does no damage")
  T.eq(bt:volatile(a).vanished, true, "the user is gone")
  local userHp = a.hp
  bt.accuracyRoll = nil
  bt:useMove(b, a, "GUST")
  T.eq(a.hp, userHp, "Gust, which reaches a flying Pokemon, does not reach it")
  bt.accuracyRoll = function() return true end
  bt:useMove(a, b, "PHANTOM_FORCE")
  T.check(b.hp < hp, "turn two strikes")
  T.eq(bt:volatile(a).vanished, nil, "and the user is back")
end
do
  local bt, a, b, said = battle("FLY")
  bt:useMove(a, b, "FLY")
  local line = table.concat(said, " | ")
  T.check(line:find("flew up high!", 1, true) ~= nil, "Fly still flies: " .. line)
  local userHp = a.hp
  bt.accuracyRoll = nil
  bt:useMove(b, a, "GUST")
  T.check(a.hp < userHp, "and Gust reaches it there (so the check above means something)")
end

-- Dual Chop hits twice, as Double Kick's effect does.
do
  local bt, a, b = battle("DUAL_CHOP")
  local hits = 0
  local deal = bt.dealDamage
  bt.dealDamage = function(self, ...) hits = hits + 1 return deal(self, ...) end
  bt:useMove(a, b, "DUAL_CHOP")
  T.eq(hits, 2, "Dual Chop hits twice")
end

-- Triple Axel: three kicks (20, 40, 60), each after the first rolling its
-- own accuracy and the move stopping at the first miss; Triple Kick keeps
-- Crystal's random count.
local function kicks(moveId, rolls)
  local bt, a, b, said = battle(moveId)
  local i = 0
  bt.accuracyRoll = function()
    i = i + 1
    if rolls[i] == nil then return true end
    return rolls[i]
  end
  local seen = {}
  bt.dealDamage = (function(deal)
    return function(self, att, def_, amount, o)
      seen[#seen + 1] = amount
      return deal(self, att, def_, amount, o)
    end
  end)(bt.dealDamage)
  local hp = b.hp
  bt:useMove(a, b, moveId)
  local line = table.concat(said, " | ")
  return #seen, hp - b.hp, line, i
end
do
  local landed, dealt, line, rolled = kicks("TRIPLE_AXEL", {})
  T.eq(landed, 3, "Triple Axel kicks three times when every roll hits")
  T.eq(rolled, 3, "rolling accuracy once before the kicks and once for each later kick")
  T.check(dealt > 0 and line:find("Hit 3 times!", 1, true) ~= nil, "and says so: " .. line)
  landed, dealt, line = kicks("TRIPLE_AXEL", { true, true, false })
  T.check(dealt > 0, "two kicks do damage")
  T.eq(landed, 2, "the third kick misses: two land")
  T.check(line:find("Hit 2 times!", 1, true) ~= nil, "the line counts the kicks that landed: " .. line)
  landed, dealt, line, rolled = kicks("TRIPLE_AXEL", { true, false })
  T.check(dealt > 0, "one kick does damage")
  T.eq(landed, 1, "the second kick misses: the move stops")
  T.eq(rolled, 2, "and the third kick rolls nothing")
  T.check(line:find("Hit 1 times!", 1, true) ~= nil, "one landed: " .. line)
  landed, dealt = kicks("TRIPLE_AXEL", { false })
  T.eq(landed, 0, "a miss before the kicks is a miss")
  T.eq(dealt, 0, "with no damage")
  landed = kicks("TRIPLE_KICK", {})
  T.eq(landed, 1, "Crystal's Triple Kick keeps its random count (the roll here gives one)")
  -- The kicks grow: 20, 40, 60, through the engine's own multiplier.
  local seen = {}
  local bt, a, b = battle("TRIPLE_AXEL")
  local hitOnce = bt.hitOnce
  bt.hitOnce = function(self, att, def_, d, o)
    seen[#seen + 1] = (o and o.damageMultiplier) or 1
    return hitOnce(self, att, def_, d, o)
  end
  bt:useMove(a, b, "TRIPLE_AXEL")
  T.eq(table.concat(seen, ","), "1,2,3", "each kick harder than the last")
  T.eq(bt.kickRun, nil, "nothing left on the battle after the move")
  T.check(bt.random(3) == 0, "and the battle's own random is back")
end

-- Loading again stacks nothing.
do
  local chargeText, useMove = Effects.chargeText, Battle.useMove
  local again = T.sdk.loadMods({ SPLIT, MOD }, { data = battleData(), generation = 2 })
  T.check(Effects.chargeText == chargeText, "a second load leaves the line's wrapper as it was")
  T.check(Battle.useMove == useMove, "and the kicks' wrapper")
  again.release()
end
run.release()

T.finish("gleaming_moveset rules")
