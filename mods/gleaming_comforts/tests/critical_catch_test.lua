-- Gleaming Comforts: CRITICAL CATCH (docs/dev/helpers-plan.md, section 3).
-- The rule on its own, then the mod loaded by gen1recomp's own loader
-- (tests/modkit) with Crystal's catch roll and the battle screen's steps
-- called on stand-ins, as the engine calls them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local CriticalCatch = require("mods.gleaming_comforts.src.CriticalCatch")

local MOD = "mods/gleaming_comforts"

-- ------------------------------------------------------------------ the rule

do
  T.eq(CriticalCatch.factor(0), 0, "nothing caught: no critical capture")
  T.eq(CriticalCatch.factor(11), 0, "11 caught: still none")
  T.eq(CriticalCatch.factor(12), 0.5, "12 caught: x0.5 (Gen 5's 31 of 649)")
  T.eq(CriticalCatch.factor(57), 0.5, "57: x0.5")
  T.eq(CriticalCatch.factor(58), 1, "58: x1")
  T.eq(CriticalCatch.factor(116), 1.5, "116: x1.5")
  T.eq(CriticalCatch.factor(174), 2, "174: x2")
  T.eq(CriticalCatch.factor(231), 2, "231: x2")
  T.eq(CriticalCatch.factor(232), 2.5, "232: x2.5")
  T.eq(CriticalCatch.factor(251), 2.5, "the whole Pokedex: x2.5")

  T.eq(CriticalCatch.caughtCount({ pokedex = { caught = { A = true, B = true, C = false } } }), 2,
    "only species marked caught count")
  T.eq(CriticalCatch.caughtCount(nil), 0, "no save: none")

  T.eq(CriticalCatch.threshold(45, 1), 7, "rate 45 at x1: floor(45/6)")
  T.eq(CriticalCatch.threshold(45, 2.5), 18, "x2.5: floor(112.5/6)")
  T.eq(CriticalCatch.threshold(300, 1), 42, "the rate is capped at 255")
  T.eq(CriticalCatch.threshold(45, 0), 0, "factor 0: never")

  T.check(CriticalCatch.roll(function() return 6 end, 7), "a byte under the threshold: critical")
  T.check(not CriticalCatch.roll(function() return 7 end, 7), "the threshold itself: not")
  T.check(not CriticalCatch.roll(function() return 0 end, 0), "no threshold: never, not even a 0")

  local c = CriticalCatch.chance(50, 64)
  T.check(math.abs(c - 62.5) < 1e-9, "preview: a quarter critical, half of the rest by Crystal's roll = 62.5")
  T.eq(CriticalCatch.chance(30, 0), 30, "no critical capture: Crystal's number as it was")
  T.eq(CriticalCatch.chance(100, 64), 100, "a sure catch stays 100")
  T.eq(CriticalCatch.chance(nil, 64), nil, "no preview stays none")

  T.eq(CriticalCatch.starPositions(40, 30, -1), nil, "no stars before the ball shuts")
  local s = CriticalCatch.starPositions(40, 30, 0)
  T.eq(#s, 4, "four stars")
  T.eq(s[1][1] .. "," .. s[1][2] .. " " .. s[4][1] .. "," .. s[4][2], "37,27 43,33", "on the diagonals")
  local later = CriticalCatch.starPositions(40, 30, CriticalCatch.STAR_TIME)
  T.check(later[1][1] < s[1][1] and later[4][2] > s[4][2], "they fly outward")
  T.eq(CriticalCatch.starPositions(40, 30, CriticalCatch.STAR_TIME + 0.01), nil, "then they are gone")

  local runner = { objects = { structs = {
    { index = 0, func = "BATTLE_ANIM_FUNC_POKEBALL", jt = 5 },
    { index = 3, func = "BATTLE_ANIM_FUNC_POKEBALL", jt = 2 },
  } } }
  T.eq(CriticalCatch.shutBall(runner), nil, "a ball still open, or a free slot: not shut")
  runner.objects.structs[2].jt = 4
  T.eq(CriticalCatch.shutBall(runner), runner.objects.structs[2], "the ball past .three: shut")
end

-- ----------------------------------------------------------- the mod loaded

local data = T.fixtures.fresh()
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_comforts
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_comforts

local function setOption(key, value)
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts[key] = value
end

do
  local rows = loader.optionSchemas and loader.optionSchemas.gleaming_comforts or {}
  local seen, order = {}, {}
  for i, row in ipairs(rows) do seen[row.label], order[row.label] = row.default, i end
  T.eq(seen["CRITICAL CATCH"], true, "CRITICAL CATCH starts ON (the owner's pick)")
  T.eq(order["CRITICAL CATCH"], order["CATCH RATE"] + 1, "right under CATCH RATE")
end

local function caughtSave(n)
  local caught = {}
  for i = 1, n do caught["MON" .. i] = true end
  return { pokedex = { seen = {}, caught = caught } }
end
loader.events:emit("game.ready", { game = { data = data, save = caughtSave(0) } })

local Catching = require("src.battle.gen2.Catching")

-- A full-HP POKE BALL throw at a catch rate of 45: Crystal's final rate is 15
-- (max(1, (3*20 - 2*20) * 45 / 60)).  Bytes are handed out in order.
local function throw(caught, bytes, extra)
  local battle = { save = caughtSave(caught) }
  local k = 0
  local opts = {
    battle = battle, maxHp = 20, hp = 20, catchRate = 45, ball = "POKE_BALL",
    random = function() k = k + 1 return bytes[k] or 255 end,
  }
  for key, v in pairs(extra or {}) do opts[key] = v end
  local ok, rate = Catching.vanillaAttempt(opts)
  return ok, rate, battle, k
end

do
  local _
  local rate = Catching.rate({ maxHp = 20, hp = 20, catchRate = 45, ball = "POKE_BALL" })
  T.eq(rate, 15, "the stand-in's final rate is 15")

  -- 232 caught: floor(15 * 2.5 / 6) = 6.
  local ok, r, battle, used = throw(232, { 5 })
  T.check(ok, "a byte of 5 under 6: a critical capture")
  T.eq(r, 15, "the rate reported is Crystal's")
  T.check(exports.CriticalCatch.isCritical(battle), "the battle is marked critical")
  T.eq(used, 1, "one byte: Crystal's own roll never ran")

  ok, _, battle, used = throw(232, { 6, 200 })
  T.check(not ok, "6 is not under 6, and 200 misses Crystal's 15")
  T.check(not exports.CriticalCatch.isCritical(battle), "no mark")
  T.eq(used, 2, "the critical byte, then Crystal's")

  ok, _, battle = throw(232, { 6, 3 })
  T.check(ok and not exports.CriticalCatch.isCritical(battle), "Crystal's roll still catches, plainly")

  ok, _, _, used = throw(11, { 200, 0 })
  T.check(not ok, "11 caught: no critical capture, the first byte is Crystal's")
  T.eq(used, 1, "and no byte spent on one")

  -- 58 caught: floor(15 / 6) = 2.
  ok, _, battle = throw(58, { 1 })
  T.check(ok and exports.CriticalCatch.isCritical(battle), "58 caught: under 2 is critical")

  ok, _, _, used = throw(232, { 0 }, { ball = "MASTER_BALL" })
  T.check(ok and used == 0, "a MASTER BALL: no roll at all")

  setOption("criticalCatch", false)
  ok, _, battle, used = throw(232, { 200, 0 })
  T.check(not ok and not exports.CriticalCatch.isCritical(battle), "OFF: Crystal's single roll")
  T.eq(used, 1, "one byte")
  T.eq(exports.criticalCatchOn(), false, "the export answers OFF")
  setOption("criticalCatch", true)
end

do
  -- The preview CATCH RATE shows.
  local opts = { battle = { save = caughtSave(232) }, maxHp = 20, hp = 20, catchRate = 45, ball = "POKE_BALL" }
  local plain = 15 * 100 / 256
  local c = 6 / 256
  T.check(math.abs(Catching.chance(opts) - (c + (1 - c) * plain / 100) * 100) < 1e-9,
    "CATCH RATE counts the critical capture")
  opts.battle.save = caughtSave(3)
  T.check(math.abs(Catching.chance(opts) - plain) < 1e-9, "with too few caught it is Crystal's number")
end

-- ------------------------------------------------------- the battle screen

local BattleState = require("src.ui.gen2.BattleState")

do
  local _, _, battle = throw(232, { 0 })
  local screen = { battle = battle, ballThrow = { caught = true, rate = 15, wobble = 0 }, pushed = {} }
  screen.push = function(self, item) self.pushed[#self.pushed + 1] = item end
  local seq = {}
  for i = 1, 2 do seq[i] = BattleState.pokeballWobble(screen) end
  T.eq(table.concat(seq, ","), "0,1", "one shake, then the click")
  pcall(BattleState.pushCaught, screen, {}, "POKE_BALL")
  T.eq(screen.pushed[1] and screen.pushed[1].text, "A critical capture!", "the line comes before Gotcha!")

  local _, _, plainBattle = throw(232, { 200, 0 })
  local plain = { battle = plainBattle, ballThrow = { caught = true, rate = 15, wobble = 0 }, pushed = {} }
  plain.push = screen.push
  seq = {}
  for i = 1, 4 do seq[i] = BattleState.pokeballWobble(plain) end
  T.eq(table.concat(seq, ","), "0,0,0,1", "a plain catch keeps Crystal's three shakes")
  pcall(BattleState.pushCaught, plain, {}, "POKE_BALL")
  T.check(not (plain.pushed[1] and plain.pushed[1].text == "A critical capture!"), "and no line")
end

T.finish("gleaming_comforts CRITICAL CATCH")
