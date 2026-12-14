-- Gleaming Comforts: LOW HP BEEP.  The rule on its own, then the mod loaded
-- by gen1recomp's loader with the engine's own battle.low_health_alarm hook.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local LowHpBeep = require("mods.gleaming_comforts.src.LowHpBeep")

local MOD = "mods/gleaming_comforts"

-- ---------------------------------------------------------------- the rule

local function sounding(mode, battle, steps)
  local n = 0
  for _ = 1, steps do
    if LowHpBeep.allow(mode, battle, true) then n = n + 1 end
  end
  return n
end

do
  T.eq(LowHpBeep.STEPS, 180, "three seconds: six cycles of 30 steps")
  local battle = {}
  T.eq(sounding(LowHpBeep.SHORT, battle, 600), 180, "SHORT: three seconds, then quiet with the bar still red")
  T.eq(LowHpBeep.allow(LowHpBeep.SHORT, battle, false), false, "the bar leaves the red: quiet")
  T.eq(LowHpBeep.steps(battle), 0, "and the count starts again")
  T.eq(sounding(LowHpBeep.SHORT, battle, 600), 180, "red again: three more seconds")
  T.eq(sounding(LowHpBeep.SHORT, {}, 100), 100, "a new battle starts from zero")
  T.eq(sounding(LowHpBeep.ALWAYS, {}, 600), 600, "ALWAYS: Crystal's, for as long as the bar is red")
  T.eq(sounding(LowHpBeep.OFF, {}, 600), 0, "OFF: never")
  T.eq(LowHpBeep.allow(LowHpBeep.ALWAYS, {}, false), false, "no red bar: no alarm in any mode")
end

-- ---------------------------------------------------- the mod in the engine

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
  local row
  for _, r in ipairs(rows) do if r.key == "lowHpBeep" then row = r end end
  T.check(row ~= nil, "a LOW HP BEEP row")
  T.eq(row and row.default, "short", "SHORT by default, as in Gleaming")
  T.eq(exports.lowHpBeep(), "short", "the export answers SHORT")
end

-- The engine's own site: vanilla starts the loop when ctx.on.
local Runtime = require("src.mods.Runtime")
local function step(battle)
  local started
  Runtime.call("battle.low_health_alarm", function(ctx) started = ctx.on end, { on = true, battle = battle })
  return started
end

do
  T.check(Runtime.wantsHook("battle.low_health_alarm"), "the mod answers battle.low_health_alarm")
  local battle, n = {}, 0
  for _ = 1, 400 do if step(battle) then n = n + 1 end end
  T.eq(n, 180, "SHORT through the hook: three seconds")
  setOption("lowHpBeep", "always")
  battle, n = {}, 0
  for _ = 1, 400 do if step(battle) then n = n + 1 end end
  T.eq(n, 400, "ALWAYS through the hook")
  setOption("lowHpBeep", "off")
  T.eq(step({}), false, "OFF through the hook")
  setOption("lowHpBeep", "short")
end

T.finish("gleaming_comforts low hp beep")
