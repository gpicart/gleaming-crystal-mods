-- Gleaming Clock: the game's own clock for Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_clock).
--
-- This file only puts the pieces in place:
--   * the option: DAY LENGTH, the real minutes one game day lasts (24 MIN,
--     72 MIN by default, 3 H) or PC CLOCK, read every frame, so a change
--     counts at once;
--   * the clock and its day counter, kept in the save (src/GameClock.lua);
--   * the engine reading it (src/Engine.lua, through src/Patch.lua);
--   * a new game starts on a Monday and Mom no longer asks the weekday or
--     about daylight saving (src/NewGame.lua);
--   * the bed in the player's room sleeps until morning, day or night
--     (src/Bed.lua);
--   * the slow dusk: the half hour before morning, day and night moves the
--     map's colours a step at a time (src/Dusk.lua);
--   * the Clock tab of the debug menu (src/Debug.lua) and the AGENDA's row
--     and GUIDE entry (src/Agenda.lua), when those mods are installed;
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

  -- A new game (and the boot skeleton a driver plays on): a Monday.
  local NewGame = require(src .. "NewGame")
  mod.events:on("save.created", function(payload)
    local s = payload and payload.save
    if type(s) == "table" then GameClock.start(s, NewGame.firstDay) end
  end)

  -- Mom's script and the bed, put in the game's data once it is loaded.
  local Bed = require(src .. "Bed")
  local Palettes = require("src.world.gen2.Palettes")
  local installed = false
  mod.events:on("game.ready", function(payload)
    local g = payload and payload.game
    local data = g and g.data
    if installed or not data then return end
    installed = true
    local order = data.gen2Constants and data.gen2Constants.specialOrder
      or (g.world and g.world.constants and g.world.constants.specialOrder)
    local function special(name)
      if type(order) ~= "table" then return nil end
      for i, n in ipairs(order) do if n == name then return i - 1 end end
      return nil
    end
    NewGame.install(data.gen2Scripts, data.gen2Text, { setDay = special("SetDayOfWeek"),
      dstOn = special("InitialSetDSTFlag"), dstOff = special("InitialClearDSTFlag") })
    Bed.install(data, special)
  end)

  -- The bed's verbs.
  local Specials = require("src.script.gen2.Specials")
  local Dialog = require("src.ui.gen2.union.Dialog")
  local ScriptMenu = require("src.ui.gen2.ScriptMenu")
  mod.commands:register(Bed.MENU, function(ctx)
    local vm = ctx and ctx.vm
    if not (vm and game and game.stack) then return nil end
    -- The question stays on screen under the menu (a box held open, as
    -- Crystal's `writetext` before a `yesorno`).
    vm:showRaw(Bed.TEXT.ask, true)
    local choice = Specials.block(vm, function(done)
      local menu
      menu = ScriptMenu.new(game, { header = Dialog.menuHeader(Bed.labels()), kind = "gleaming_clock_bed",
        onChoose = function(index)
          if game.stack:top() == menu then game.stack:pop() end
          done(index)
        end })
      game.stack:push(menu)
    end)
    choice = tonumber(choice) or 0
    if choice > #Bed.CHOICES then choice = 0 end
    vm.scriptVar = choice
    return nil
  end)
  mod.commands:register(Bed.ALREADY, function(ctx, index)
    local vm = ctx and ctx.vm
    local s = game and game.save
    if vm then
      vm.scriptVar = (s and Bed.already(tonumber(index), GameClock.hour(s), Palettes.clockDaytime)) and 1 or 0
    end
    return nil
  end)
  mod.commands:register(Bed.SLEEP, function(_, index)
    local s = game and game.save
    local row = Bed.CHOICES[tonumber(index) or 0]
    if not (s and row) then return nil end
    GameClock.advanceTo(s, row.hour)
    -- The world asks the clock again on its next step, so the map wakes
    -- in the new period's colours.
    local world = game.world
    if world then world.paletteClock = 1e9 end
    return nil
  end)

  local Patch = require(src .. "Patch")
  local Dusk = require(src .. "Dusk")
  require(src .. "Engine").install({
    GameClock = GameClock,
    Patch = Patch,
    game = function() return game end,
  })
  -- The slow dusk: the map's colours move toward the next part of the day
  -- in the half hour before it (src/Dusk.lua).
  Dusk.install(Patch)

  -- The debug menu's Clock tab (src/Debug.lua), only when gleaming_debug, a
  -- development tool, is installed; and the AGENDA's row and GUIDE entry
  -- (src/Agenda.lua) when gleaming_agenda is.  Neither is named in the
  -- manifest.
  mod.events:on("game.ready", function()
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, { GameClock = GameClock, Dusk = Dusk })
    end
    local agenda = mod.find and mod.find("gleaming_agenda")
    if agenda and agenda.exports then
      require(src .. "Agenda").register(agenda.exports, GameClock.choice)
    end
  end)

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
