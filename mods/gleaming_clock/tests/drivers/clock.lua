-- Gleaming Clock PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader, a new game played from the intro.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_clock \
--     tools/driver.sh mods/gleaming_clock/tests/drivers/clock.lua
--
-- Checks: the mod loaded and DAY LENGTH reads 72 MIN; the time set as
-- Oak's question sets it is the game's clock, kept in the save;
-- the world's hour, minute, weekday and Crystal's VAR_HOUR read it; 24 MIN
-- makes a game hour of a real minute of frames; the world's time of day turns
-- to night with the game's night; a game midnight moves the day counter and the
-- weekday, raises clock.day_changed and rolls Crystal's daily reset (Kurt,
-- the fruit trees); the Bug-Catching Contest's stopwatch stays on the
-- computer's clock.  Screenshots in SHOT_DIR (clock-*.png).
local U = require("tests.drivers.util")
local Clock = require("src.core.gen2.Clock")
local BugContest = require("src.core.gen2.BugContest")
local Apricorns = require("src.core.gen2.Apricorns")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[clock] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[clock] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_clock
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader.exports and loader.exports.gleaming_clock
  ok(exports and exports.length() == 72, "DAY LENGTH is 72 MIN by default (%s)", tostring(exports and exports.length()))

  local function setLength(value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_clock = loader.modOptions.gleaming_clock or {}
    loader.modOptions.gleaming_clock.dayLength = value
  end

  if not (game.save and game.world) then U.newGame(game) end
  U.wait(30)
  local world, save = game.world, game.save
  if not ok(world and world.map and save, "the Crystal world booted") then return finish() end
  local bucket = save.modData and save.modData.gleaming_clock
  ok(bucket and type(bucket.clock) == "table", "the clock is in the save's mod data")
  -- Oak's question sets it (Clock.setTime, as InitClock answers).
  Clock.setTime(save, 10, 0)
  U.wait(30)
  local h, m = Clock.hour(save), Clock.minute(save)
  ok(h == 10 and m < 2, "set to 10:00, the game's clock reads %d:%02d", h, m)
  ok(bucket.clock.seconds >= 36000 and bucket.clock.seconds < 36120, "and the save's clock holds it (%s s)",
    tostring(bucket.clock.seconds))
  ok(world:hour() == h and world:minute() == m, "the world reads the game's hour (%d:%02d)",
    world:hour(), world:minute())
  ok(exports.hour() == h and exports.weekday() == Clock.weekday(save), "the exports agree")
  local VAR_HOUR = 0x0a -- engine/overworld/variables.asm .VarActionTable
  ok(world:readVar(VAR_HOUR) == world:hour(), "Crystal's VAR_HOUR reads it (%s)", tostring(world:readVar(VAR_HOUR)))

  -- 24 MIN: a real minute of frames is a game hour.
  setLength(24)
  Clock.setTime(save, 12, 0)
  U.wait(60 * 60 + 30)
  ok(Clock.hour(save) == 13, "24 MIN: 3600 frames later it is 13:xx (%d:%02d)", Clock.hour(save), Clock.minute(save))
  U.shot(game, out .. "/clock-1-day.png")

  -- The night comes with the game's night.
  Clock.setTime(save, 19, 58)
  U.wait(60 * 5)
  for _ = 1, 600 do
    if world.tod == "NITE" then break end
    U.wait(1)
  end
  -- world.tod is the clock's time of day (indoor maps pin their own palette).
  ok(world.tod == "NITE", "after 20:00 the world's time of day is night (%s at %d:%02d)", tostring(world.tod),
    Clock.hour(save), Clock.minute(save))
  U.shot(game, out .. "/clock-2-night.png")

  -- A game midnight.
  local changed = {}
  loader.events:on("clock.day_changed", function(p) changed[#changed + 1] = p end)
  local day, weekday = exports.day(), Clock.weekday(save)
  Apricorns.checkDailyResetTimer(save, nil)
  local KURT = EngineFlags.id("ENGINE_KURT_MAKING_BALLS")
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[KURT] = true
  Clock.setTime(save, 23, 58)
  U.wait(60 * 5)
  ok(exports.day() == day + 1, "a midnight moves the day counter (%s -> %s)", tostring(day), tostring(exports.day()))
  ok(Clock.weekday(save) == (weekday + 1) % 7 and world:weekday() == Clock.weekday(save),
    "and the weekday (%d -> %d)", weekday, Clock.weekday(save))
  ok(#changed == 1 and changed[1].day == (weekday + 1) % 7 and changed[1].reason == "rollover",
    "clock.day_changed once (%d)", #changed)
  ok(BugContest.now().day == exports.day() % 140, "the engine's daily timers read the game's day")
  Apricorns.checkDailyResetTimer(save, nil)
  ok(not save.engineFlags[KURT], "Crystal's daily reset rolls at the game's midnight (Kurt's balls are ready)")

  -- The contest's stopwatch stays on the computer.
  local real = os.date("*t")
  BugContest.start(save)
  local stamp = save.bugContest and save.bugContest.startTime
  ok(stamp and stamp.hour == real.hour, "the Bug-Catching Contest's stopwatch reads the computer (%s vs %d)",
    tostring(stamp and stamp.hour), real.hour)
  save.bugContest.active = nil

  -- The title: the clock stops.
  setLength(72)
  local before = bucket.clock.seconds
  game.phase = "boot"
  U.wait(120)
  ok(bucket.clock.seconds == before, "no world standing, no time")
  game.phase = "play"
  finish()
end
