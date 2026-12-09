-- Gleaming Clock's rows in the debug menu (gleaming_debug, a development
-- tool; docs/dev/events-plan.md, gleaming_clock PR 4).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Clock tab (under the DAY LENGTH row the page
-- draws itself from the mod's option):
--
--   Now              "Mon 17:45  day 20801"
--   Dusk             the dusk's step now, or off
--   Set the hour     0 to 23, on the same day
--   Next hour        to the next o'clock (a midnight rolls the day)
--   Next part        to the next 4:00, 10:00 or 18:00
--   Next day         to the next midnight: a new day
--   Dusk preview     17:45, half way from day to night
local Debug = {}

Debug.ID = "gleaming_clock"
Debug.TITLE = "Clock"
Debug.DAYS = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
Debug.PARTS = { 4, 10, 18 }

-- "Mon 17:45  day 20801".
function Debug.nowText(GameClock, save)
  if type(save) ~= "table" then return "no game" end
  return ("%s %d:%02d  day %d"):format(Debug.DAYS[GameClock.weekday(save) + 1], GameClock.hour(save),
    GameClock.minute(save), GameClock.day(save))
end

-- The next 4:00, 10:00 or 18:00 after `hour`.
function Debug.nextPart(hour)
  for _, h in ipairs(Debug.PARTS) do
    if h > hour then return h end
  end
  return Debug.PARTS[1]
end

-- `deps` = { GameClock, Dusk }.
function Debug.register(api, deps)
  local GameClock = deps.GameClock
  local function save(ctx)
    local s = ctx and ctx.game and ctx.game.save
    return type(s) == "table" and s or nil
  end
  local function moved(ctx, what)
    local world = ctx.game and ctx.game.world
    if world then world.paletteClock = 1e9 end
    ctx.say(what .. ": " .. Debug.nowText(GameClock, save(ctx)))
  end
  local function act(fn, what)
    return function(ctx)
      local s = save(ctx)
      if not s then return ctx.say("No game") end
      ctx.touch()
      fn(s)
      moved(ctx, what)
    end
  end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Now", dim = true, value = function(ctx) return Debug.nowText(GameClock, save(ctx)) end },
        { label = "Dusk", dim = true, value = function()
          local blend = deps.Dusk and deps.Dusk.current
          return blend and ("step %d of 8"):format(blend.step) or "off"
        end },
        { label = "Set the hour", value = "0-23", action = function(ctx)
          local s = save(ctx)
          if not s then return ctx.say("No game") end
          return api.number({ title = "Set the hour", label = "Hour", min = 0, max = 23,
            value = GameClock.hour(s), onSet = function(h, nctx)
              ctx.touch()
              GameClock.setTime(s, h, 0)
              moved(nctx or ctx, "Set")
            end })
        end },
        { label = "Next hour", action = act(function(s)
          GameClock.advanceTo(s, (GameClock.hour(s) + 1) % 24)
        end, "Next hour") },
        { label = "Next part", value = "4 10 18", action = act(function(s)
          GameClock.advanceTo(s, Debug.nextPart(GameClock.hour(s)))
        end, "Next part") },
        { label = "Next day", action = act(function(s) GameClock.advanceTo(s, 0) end, "Next day") },
        { label = "Dusk preview", value = "17:45", action = act(function(s) GameClock.setTime(s, 17, 45) end,
          "Dusk") },
      }
    end,
  })
end

return Debug
