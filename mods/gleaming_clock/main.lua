-- Gleaming Clock: the game's own clock for Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_clock).
--
-- This file only puts the pieces in place:
--   * the option: DAY LENGTH, the real minutes one game day lasts (24 MIN,
--     72 MIN by default, 3 H) or PC CLOCK, read every frame, so a change
--     counts at once;
--   * the clock and its day counter, kept in the save (src/GameClock.lua);
--   * the engine reading it (src/Engine.lua, through src/Patch.lua);
--   * the exports other mods read: `day()` is "today" for every Gleaming
--     event mod.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local GameClock = require(src .. "GameClock")
  local Runtime = require("src.mods.Runtime")

  mod.options:define({
    { key = "dayLength", type = "choice", label = "DAY LENGTH", default = GameClock.DEFAULT_LENGTH,
      choices = GameClock.CHOICES },
  })
  GameClock.length = function() return mod.options:get("dayLength") end

  -- clock.day_changed, as the engine's own Clock raises it: the weekday now
  -- and before, "rollover" at a game midnight, "set" when Mom's question
  -- moves the weekday.
  GameClock.emit = function(day, previous, reason)
    if Runtime.wants and not Runtime.wants("clock.day_changed") then return end
    Runtime.emit("clock.day_changed", { day = day, previous = previous, reason = reason })
  end

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game or game end)

  require(src .. "Engine").install({
    GameClock = GameClock,
    Patch = require(src .. "Patch"),
    game = function() return game end,
  })

  local function save()
    local s = game and game.save
    return type(s) == "table" and s or nil
  end
  local function read(fn)
    return function()
      local s = save()
      return s and fn(s) or nil
    end
  end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.installed = true
  exports.GameClock = GameClock
  -- "Today": the game's day, an integer that only grows (nil with no game).
  exports.day = read(GameClock.day)
  -- The game's weekday, SUNDAY 0 .. SATURDAY 6, as Crystal counts it.
  exports.weekday = read(GameClock.weekday)
  -- The hour (0 .. 23), the minute (0 .. 59), the minutes since midnight.
  exports.hour = read(GameClock.hour)
  exports.minute = read(GameClock.minute)
  exports.minutes = read(GameClock.minutes)
  -- DAY LENGTH now: 24, 72, 180 (real minutes a game day lasts) or "pc".
  exports.length = GameClock.choice
  -- Time moved forward to the next `hour`:00 (later today or tomorrow);
  -- the midnights crossed.
  exports.advanceTo = function(hour)
    local s = save()
    return s and GameClock.advanceTo(s, hour) or 0
  end
end
