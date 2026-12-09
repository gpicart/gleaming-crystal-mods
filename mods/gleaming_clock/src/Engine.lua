-- Where the game's clock meets the engine (permission engine_internals).
--
-- gen1recomp's Clock (src/core/gen2/Clock.lua) reads the computer's clock
-- through locals, and no public hook hands over the hour or the day, so its
-- public functions are wrapped: minutes, hour, minute, weekday (every reader
-- of the time goes through them: the world's hour and weekday, `world.tod`,
-- the Pokegear, the title's CONTINUE card, Crystal's scripts), setTime and
-- setWeekday (Oak's and Mom's questions), isSet.  A call without a save
-- (no game) keeps the engine's answer.
--
-- BugContest.now is the day every daily timer of the engine stamps and
-- compares (Kurt's balls, the fruit trees, the daily flags, Pokerus, the
-- Lucky Number): it answers the game's day, folded to Crystal's 0 .. 139.
-- What stays on real time: the Bug-Catching Contest's twenty minutes (its
-- start and its tick are handed the computer's reading) and the phone's
-- waits (src/core/gen2/Phone.lua reads the computer itself).
--
-- Palettes.clockDaytime() with no hour (the battle's time of day, the
-- Magnet Train) reads the computer's hour raw: it is handed the game's.
--
-- The clock ticks in Game2.update, on the frame's real `dt` (never the
-- logic clock: GAME SPEED does not make days shorter), only while a world
-- stands (the overworld, its menus and battles), not on the title.  A
-- driver steps Game:update(1/60), so under a driver it follows the steps.
-- The public `core.update` hook is not used: drivers skip it.
--
-- The engine's own offset (save.rtc) is still written by setTime and
-- setWeekday, so a save played without the mod reads a clock the engine
-- knows.
local Engine = {}

local TAG = "gleaming_clock.clock"

-- `ctx`: { GameClock, Patch, game = function() -> the running game }.
-- `engine` (tests may pass their own tables): Clock, BugContest, Palettes,
-- Game2.
function Engine.install(ctx, engine)
  engine = engine or {}
  local GameClock, Patch = ctx.GameClock, ctx.Patch
  local Clock = engine.Clock or require("src.core.gen2.Clock")
  local Contest = engine.BugContest or require("src.core.gen2.BugContest")
  local Palettes = engine.Palettes or require("src.world.gen2.Palettes")
  local Game2 = engine.Game2 or require("src.core.Game2")

  -- The engine's readings without the mod, for a save's first seed.
  local rawMinutes, rawWeekday, rawNow = Clock.minutes, Clock.weekday, Contest.now
  GameClock.engine = { minutes = rawMinutes, weekday = rawWeekday }

  local function current()
    local game = ctx.game()
    local save = game and game.save
    return type(save) == "table" and save or nil
  end

  if not Patch.wrap(Clock, "minutes", TAG, function(original, save)
    if type(save) ~= "table" then return original(save) end
    return GameClock.minutes(save)
  end) then return false end
  Patch.wrap(Clock, "hour", TAG, function(original, save)
    if type(save) ~= "table" then return original(save) end
    return GameClock.hour(save)
  end)
  Patch.wrap(Clock, "minute", TAG, function(original, save)
    if type(save) ~= "table" then return original(save) end
    return GameClock.minute(save)
  end)
  Patch.wrap(Clock, "weekday", TAG, function(original, save)
    if type(save) ~= "table" then return original(save) end
    return GameClock.weekday(save)
  end)
  Patch.wrap(Clock, "setTime", TAG, function(original, save, hour, minute)
    if type(save) ~= "table" then return original(save, hour, minute) end
    original(save, hour, minute)
    return GameClock.setTime(save, hour, minute)
  end)
  Patch.wrap(Clock, "setWeekday", TAG, function(original, save, day)
    if type(save) ~= "table" then return original(save, day) end
    original(save, day)
    return GameClock.setWeekday(save, day)
  end)
  Patch.wrap(Clock, "isSet", TAG, function(original, save)
    return GameClock.has(save) or original(save)
  end)

  -- A stamp (a test pinning os.time) or no game keeps the computer's.
  Patch.wrap(Contest, "now", TAG, function(original, stamp)
    local save = current()
    if stamp ~= nil or not save then return original(stamp) end
    return GameClock.now(save)
  end)
  Patch.wrap(Contest, "start", TAG, function(original, save, now)
    return original(save, now or rawNow())
  end)
  Patch.wrap(Contest, "tickTimer", TAG, function(original, save, now)
    return original(save, now or rawNow())
  end)

  Patch.wrap(Palettes, "clockDaytime", TAG, function(original, hour)
    if hour == nil then
      local game = ctx.game()
      local world = game and game.world
      if world and world.hour then
        local ok, h = pcall(world.hour, world)
        if ok and type(h) == "number" then hour = h end
      end
      if hour == nil and current() then hour = GameClock.hour(current()) end
    end
    return original(hour)
  end)

  Patch.wrap(Game2, "update", TAG, function(original, self, dt, ...)
    if Engine.running(self) then GameClock.tick(self.save, dt) end
    return original(self, dt, ...)
  end)
  return true
end

-- Whether a frame of `game` runs the clock: a save and a world standing,
-- not the title or the intro.
function Engine.running(game)
  return type(game) == "table" and game.phase ~= "boot" and type(game.save) == "table"
    and game.world ~= nil and game.world.map ~= nil
end

return Engine
