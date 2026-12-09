-- Gleaming Daily: the things that change every day in Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_daily).
--
-- This file puts the pieces in place:
--   * the day's rule (src/Today.lua): "today" is gleaming_clock's day
--     counter when that mod is installed, otherwise the computer's date;
--     everything daily follows from the day and the trainer ID, so a reload
--     changes nothing and two players see different things;
--   * the OPTIONS rows (src/Rows.lua), one ON/OFF row per event, all ON,
--     read each time an event asks, so a change counts at once;
--   * the new day: the mod keeps the last day it saw in its save data and,
--     the first time it sees a later one (a map entered, Crystal's clock
--     turning a day, the game loaded), tells the events that asked
--     (exports.onNewDay), once per day;
--   * the exports the events and the other Gleaming mods read.
--
-- The events themselves (the outbreak, the weather, the alpha, the
-- wandering trainer, the Champion's challenger, the missions, the market and
-- the daily gift) come in the plan's later pull requests.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Today = require(src .. "Today")
  local Rows = require(src .. "Rows")

  mod.options:define(Rows.schema())

  local game

  -- gleaming_clock's exports, looked up each time: mod.find answers only
  -- once the other mod has run, and a player may add or remove it.
  local function clock()
    local found = mod.find and mod.find("gleaming_clock")
    return found and found.exports or nil
  end

  local function today()
    return Today.day(clock())
  end

  local function trainerId()
    local save = game and game.save
    local player = type(save) == "table" and save.player
    return type(player) == "table" and tonumber(player.id) or 0
  end

  local function on(key)
    return Rows.KEYS[key] == true and Rows.on(mod.options:get(key))
  end

  -- The new day.  A listener is called as fn(day, previous) once per day,
  -- the first time the mod sees it (previous is nil on a save the mod has
  -- not seen before).  A listener's error never stops the others.
  local listeners = {}
  local function check(reason)
    if not (game and game.save and mod.save) then return false end
    local day = today()
    local seen = tonumber(mod.save:get("day"))
    if seen ~= nil and day <= seen then return false end
    mod.save:set("day", day)
    for _, fn in ipairs(listeners) do
      local ok, err = pcall(fn, day, seen, reason)
      if not ok and mod.log then mod.log:warn("new day listener: %s", tostring(err)) end
    end
    return true
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    check("load")
  end)
  mod.events:on("map.entered", function() check("map") end)
  mod.events:on("clock.day_changed", function() check("clock") end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Today = Today
  exports.ROWS = Rows.LIST
  -- The day now (a whole number that only grows).
  exports.today = today
  -- The trainer ID of the save being played (0 with none).
  exports.trainerId = trainerId
  -- Whether an event's row is ON: "outbreak", "weather", "alpha",
  -- "wanderer", "challenger", "missions", "market", "gift".
  exports.on = on
  -- A number 0 .. n-1 / an entry of a list for today and this player;
  -- `salt` is the asker's own name, extra values are mixed in too.
  exports.roll = function(n, salt, ...) return Today.roll(n, today(), trainerId(), salt, ...) end
  exports.pick = function(list, salt, ...) return Today.pick(list, today(), trainerId(), salt, ...) end
  -- Ask to hear of a new day: fn(day, previous, reason).
  exports.onNewDay = function(fn)
    if type(fn) == "function" then listeners[#listeners + 1] = fn end
  end
  -- Look for a new day now (the events call it before they read the day).
  exports.check = check
end
