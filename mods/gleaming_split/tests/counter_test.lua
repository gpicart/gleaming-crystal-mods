-- Counter and Mirror Coat follow the category of the move that hit
-- (src/Counter.lua), on gen1recomp's real gen2 Battle with Crystal's
-- Counter rule (MoveRules.lua) in place, in the engine's own test fixture
-- shape (tests/engine/gen2_crystal_move_rules_test.lua).
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local EngineDamage = require("src.battle.gen2.Damage")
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
  SHADOW_BALL = move("SHADOW_BALL", "EFFECT_NORMAL_HIT", 80, "GHOST"),
}
local text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
  require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
for _, label in ipairs({ "AttackMissedText", "AttackMissed2Text", "DoesntAffectText",
    "ButItFailedText" }) do text[label] = label end
local data = { pokemon = pokemon, moves = moves, items = {}, text = text,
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

-- `a` answers with `counter` after `b` hit it for 12 with `hit`; returns
-- the HP `b` lost.
local function answer(counter, hit)
  local a = Mon.new(data, "TEST", 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  local b = Mon.new(data, "TEST", 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  a.moves = { { id = counter, pp = 20, maxPp = 20 } }
  b.moves = { { id = hit, pp = 20, maxPp = 20 } }
  local battle = Battle.new({ data = data, party = { a }, wild = b, random = function() return 0 end })
  battle.accuracyRoll = function() return true end
  battle.turn, battle.moveRuleFirstSide = 1, "enemy"
  battle:volatile(b).lastMove = hit
  -- The kind Battle:hitOnce works out, by the type rule.
  local kind = EngineDamage.isPhysical(moves[hit].type, data.type_chart.types) and "physical" or "special"
  battle:dealDamage(b, a, 12, { move = moves[hit], moveId = hit, kind = kind })
  local recorded = battle:volatile(a).tookKind
  local before = b.hp
  battle:useMove(a, b, counter)
  return before - b.hp, recorded
end

local isPhysical = EngineDamage.isPhysical

-- SPLIT on.
local lost, kind = answer("COUNTER", "CRUNCH")
check(kind == "physical", "Crunch's hit is recorded as physical (%s)", tostring(kind))
check(lost == 24, "Counter answers Crunch at double: lost %d", lost)
lost = answer("MIRROR_COAT", "CRUNCH")
check(lost == 0, "Mirror Coat fails on Crunch: lost %d", lost)
lost, kind = answer("MIRROR_COAT", "SHADOW_BALL")
check(kind == "special", "Shadow Ball's hit is recorded as special")
check(lost == 24, "Mirror Coat answers Shadow Ball at double: lost %d", lost)
lost = answer("COUNTER", "SHADOW_BALL")
check(lost == 0, "Counter fails on Shadow Ball: lost %d", lost)
-- Moves that keep their type's category behave as in Crystal.
check(answer("COUNTER", "TACKLE") == 24, "Counter answers Tackle")
check(answer("MIRROR_COAT", "EMBER") == 24, "Mirror Coat answers Ember")
check(answer("COUNTER", "EMBER") == 0, "Counter fails on Ember")
check(EngineDamage.isPhysical == isPhysical, "Damage.isPhysical is put back")
check(isPhysical("DARK", data.type_chart.types) == false, "Dark is still special for everything else")

-- SPLIT off: Crystal's own rule, by type.
mod.options:set("split", false)
lost, kind = answer("COUNTER", "CRUNCH")
check(kind == "special" and lost == 0, "with SPLIT off Counter fails on Crunch")
check(answer("MIRROR_COAT", "CRUNCH") == 24, "with SPLIT off Mirror Coat answers Crunch")
check(answer("COUNTER", "SHADOW_BALL") == 24, "with SPLIT off Counter answers Shadow Ball")
mod.options:set("split", true)

-- Loading the mod again does not stack a second wrapper.
local useMove = Battle.useMove
dofile("mods/gleaming_split/main.lua")(FakeMod.new())
check(Battle.useMove == useMove, "a second load leaves the wrapper as it was")

-- An error inside useMove, after the swap, still puts Damage.isPhysical
-- back: the wrapper here looks COUNTER up once, Crystal's rule a second time.
local moveDef = Battle.moveDef
Battle.moveDef = function(self, id)
  if id == "COUNTER" and self.explode then
    self.lookups = (self.lookups or 0) + 1
    if self.lookups == 2 then
      self.swapped = EngineDamage.isPhysical ~= isPhysical
      error("boom", 0)
    end
  end
  return moveDef(self, id)
end
do
  local a = Mon.new(data, "TEST", 50, {})
  local b = Mon.new(data, "TEST", 50, {})
  local battle = Battle.new({ data = data, party = { a }, wild = b, random = function() return 0 end })
  battle:volatile(b).lastMove = "CRUNCH"
  battle.explode = true
  local ok = pcall(battle.useMove, battle, a, b, "COUNTER")
  check(not ok, "the error goes through")
  check(battle.swapped == true, "the error came while the swap was on")
  check(EngineDamage.isPhysical == isPhysical, "Damage.isPhysical is put back after an error")
end
Battle.moveDef = moveDef

print(("%d checks, %d failed"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
