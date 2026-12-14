-- Gleaming Comforts' LOW HP BEEP in the real game, from the player's own ROM
-- (Crystal, Gold or Silver: VERSION).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/low_hp_beep.lua
--
-- A Typhlosion in the red meets a wild Geodude.  The alarm is watched where
-- the engine plays it (Sound.startLoop / Sound.stopLoop of
-- "Low_Health_Alarm"), counted on every step of the battle screen
-- (BattleState:updateAlarm).  Checks:
--   * SHORT (the default): 180 steps (three seconds), then quiet with the
--     bar still red;
--   * ALWAYS: Crystal's, sounding on every step;
--   * OFF: never;
--   * SHORT again after the bar left the red: three more seconds.
-- Screenshot in SHOT_DIR (low-hp-beep.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Sound = require("src.core.Sound")
local BattleState = require("src.ui.gen2.BattleState")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local version = (require("src.core.GameVersion").get and require("src.core.GameVersion").get())
    or os.getenv("GLEAMING_DRIVER_VERSION") or "crystal"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[beep] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[beep] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " on " .. tostring(version)
      .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  -- The alarm as the engine plays it, whether or not this machine has sound.
  local playing = false
  local start0, stop0 = Sound.startLoop, Sound.stopLoop
  Sound.startLoop = function(data, name, ...)
    if name == "Low_Health_Alarm" then playing = true end
    return start0(data, name, ...)
  end
  Sound.stopLoop = function(name, ...)
    if name == "Low_Health_Alarm" then playing = false end
    return stop0(name, ...)
  end
  -- One count per step of the battle screen.
  local steps, sounding = 0, 0
  local update0 = BattleState.updateAlarm
  BattleState.updateAlarm = function(self, ...)
    local r = update0(self, ...)
    steps = steps + 1
    if playing then sounding = sounding + 1 end
    return r
  end
  local function count(n)
    local from, heard = steps, sounding
    for _ = 1, n * 4 do
      if steps - from >= n then break end
      U.wait(1)
    end
    return sounding - heard, steps - from
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_comforts
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader.exports.gleaming_comforts
  ok(exports and exports.lowHpBeep() == "short", "LOW HP BEEP is SHORT by default")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data, "the world booted") then return finish() end
  local function setOption(key, value)
    loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
    loader.modOptions.gleaming_comforts[key] = value
  end

  local lead = Mon.new(data, "TYPHLOSION", 40, {})
  Mon.stampOT(save, lead)
  lead.moves = { { id = "SURF", pp = 15, maxPp = 15 } }
  local red = math.max(1, math.floor(lead.maxHp / 10))
  lead.hp = red
  save.party = { lead }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local heardBefore = sounding
  ok(world:startBattle({ wild = Mon.new(data, "GEODUDE", 20, { wild = true }) }), "a wild Geodude battle starts")
  local screen
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then screen = top break end
  end
  if not ok(screen ~= nil, "the battle opened") then return finish() end
  for _ = 1, 900 do
    if screen.phase == "menu" and (screen.messageTimer or 0) <= 0 then break end
    U.tap(game, "a")
    U.wait(3)
  end
  local player = screen.battle and screen.battle.player
  ok(player and player.hp == red, "the Typhlosion is in the red (%s/%s)", tostring(player and player.hp),
    tostring(player and player.maxHp))
  -- How long the alarm has already sounded while the battle opened.
  local before = sounding - heardBefore
  ok(before > 0, "the alarm started with the bar red (%d steps heard)", before)
  local heard, ran = count(600)
  ok(before + heard == 180, "SHORT: %d + %d = 180 steps of alarm (three seconds) in %d steps", before, heard, ran)
  ok(not playing, "SHORT: quiet with the bar still red")
  U.still(game, out .. "/low-hp-beep.png")

  setOption("lowHpBeep", "always")
  heard, ran = count(600)
  ok(heard == ran and ran >= 600, "ALWAYS: the alarm on every step (%d of %d)", heard, ran)

  setOption("lowHpBeep", "off")
  heard, ran = count(120)
  ok(heard == 0 and not playing, "OFF: no alarm (%d of %d)", heard, ran)

  setOption("lowHpBeep", "short")
  heard = count(120)
  ok(heard == 0, "SHORT again, the bar never left the red: still quiet (%d)", heard)
  player.hp = player.maxHp
  if screen.shownHp then screen.shownHp.player = nil end
  heard = count(30)
  ok(heard == 0 and exports.LowHpBeep.steps(screen) == 0, "the bar out of the red: quiet, the count back to zero")
  player.hp = red
  if screen.shownHp then screen.shownHp.player = nil end
  heard, ran = count(600)
  ok(heard == 180 and not playing, "red again: three more seconds (%d of %d)", heard, ran)

  setOption("lowHpBeep", nil)
  return finish()
end
