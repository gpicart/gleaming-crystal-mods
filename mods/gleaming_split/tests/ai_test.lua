-- What Crystal's trainer AI reads about the player's moves follows their
-- category (src/Ai.lua), on gen1recomp's real gen2 Battle:smartAiState and
-- the real AI_Smart handlers for Counter and Mirror Coat (Ai.SMART).
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local EngineAi = require("src.battle.gen2.Ai")
local FakeMod = dofile("mods/gleaming_split/tests/FakeMod.lua")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

local pokemon = {
  growthRates = { GROWTH_MEDIUM_FAST = { numerator = 1, denominator = 1,
    squared = 0, linear = 0, constant = 0 } },
  TEST = { id = "TEST", index = 1, name = "TEST", baseStats = {
    hp = 100, attack = 100, defense = 100, speed = 100,
    specialAttack = 100, specialDefense = 100 }, types = { "NORMAL", "NORMAL" },
    catchRate = 45, baseExp = 100, growthRate = "GROWTH_MEDIUM_FAST",
    genderRatio = 127, levelMoves = {}, evolutions = {} },
}
local function move(id, effect, power, moveType)
  return { id = id, name = id, effect = effect, power = power, accuracy = 100,
    accuracyRaw = 255, pp = 20, type = moveType }
end
local moves = {
  COUNTER = move("COUNTER", "EFFECT_COUNTER", 1, "FIGHTING"),
  MIRROR_COAT = move("MIRROR_COAT", "EFFECT_MIRROR_COAT", 1, "PSYCHIC_TYPE"),
  TACKLE = move("TACKLE", "EFFECT_NORMAL_HIT", 35, "NORMAL"),
  EMBER = move("EMBER", "EFFECT_NORMAL_HIT", 40, "FIRE"),
  CRUNCH = move("CRUNCH", "EFFECT_NORMAL_HIT", 80, "DARK"),
  BITE = move("BITE", "EFFECT_NORMAL_HIT", 60, "DARK"),
  FAINT_ATTACK = move("FAINT_ATTACK", "EFFECT_NORMAL_HIT", 60, "DARK"),
  SHADOW_BALL = move("SHADOW_BALL", "EFFECT_NORMAL_HIT", 80, "GHOST"),
  GROWL = move("GROWL", "EFFECT_ATTACK_DOWN", 0, "NORMAL"),
}
local data = { pokemon = pokemon, moves = moves, items = {}, text = {},
  type_chart = { types = {
    NORMAL = { index = 0, name = "NORMAL", category = "physical" },
    FIGHTING = { index = 1, name = "FIGHTING", category = "physical" },
    GHOST = { index = 8, name = "GHOST", category = "physical" },
    FIRE = { index = 20, name = "FIRE", category = "special" },
    PSYCHIC_TYPE = { index = 24, name = "PSYCHIC", category = "special" },
    DARK = { index = 27, name = "DARK", category = "special" } },
    matchups = {}, battleRules = {} } }
for key, value in pairs(require("tests.gen2_battle_rules_fixture")()) do
  data.type_chart.battleRules[key] = value
end

local mod = FakeMod.new()
dofile("mods/gleaming_split/main.lua")(mod)

-- The AI's view after the player used `used` (in order; the last is the
-- last move), against an enemy that knows Counter and Mirror Coat.
local function view(used)
  local player = Mon.new(data, "TEST", 50, {})
  local enemy = Mon.new(data, "TEST", 50, {})
  player.moves = {}
  for _, id in ipairs(used) do player.moves[#player.moves + 1] = { id = id, pp = 20, maxPp = 20 } end
  enemy.moves = { { id = "COUNTER", pp = 20, maxPp = 20 }, { id = "MIRROR_COAT", pp = 20, maxPp = 20 } }
  local battle = Battle.new({ data = data, party = { player }, wild = enemy, random = function() return 0 end })
  local state = battle:volatile(battle.player)
  state.usedMoves = {}
  for _, id in ipairs(used) do state.usedMoves[#state.usedMoves + 1] = id end
  state.lastMove = used[#used]
  return battle:smartAiState()
end

-- SPLIT on.
local st = view({ "CRUNCH", "SHADOW_BALL", "GROWL", "EMBER" })
check(st.playerPhysicalMoves == 1 and st.playerSpecialMoves == 2,
  "Crunch physical, Shadow Ball and Ember special, Growl neither: %s/%s",
  tostring(st.playerPhysicalMoves), tostring(st.playerSpecialMoves))
check(st.playerLastMoveSpecial == true, "Ember last: special")
st = view({ "SHADOW_BALL", "CRUNCH" })
check(st.playerLastMoveSpecial == nil, "Crunch last: not special")

-- The real handlers read it: a player who only used Dark moves is physical
-- now, so Counter is encouraged and Mirror Coat discouraged.
local dark = view({ "BITE", "CRUNCH", "FAINT_ATTACK" })
check(dark.playerPhysicalMoves == 3 and dark.playerSpecialMoves == 0, "three Dark moves are physical")
check(EngineAi.SMART.EFFECT_COUNTER({}, dark) == -1, "Counter is encouraged against Dark moves")
check(EngineAi.SMART.EFFECT_MIRROR_COAT({ random = function() return 0 end }, dark, nil, nil, 80) == 1,
  "Mirror Coat is discouraged against Dark moves")

-- SPLIT off: Crystal's own count, by type.
mod.options:set("split", false)
dark = view({ "BITE", "CRUNCH", "FAINT_ATTACK" })
check(dark.playerPhysicalMoves == 0 and dark.playerSpecialMoves == 3, "with SPLIT off Dark moves are special")
check(dark.playerLastMoveSpecial == true, "with SPLIT off Faint Attack last is special")
check(EngineAi.SMART.EFFECT_COUNTER({}, dark) == 1, "with SPLIT off Counter is discouraged")
mod.options:set("split", true)

print(("%d checks, %d failed"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
