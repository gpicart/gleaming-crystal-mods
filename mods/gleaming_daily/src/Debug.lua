-- Gleaming Daily's tab in the debug menu (gleaming_debug, a development
-- tool; docs/dev/events-plan.md, gleaming_daily PR 9).  Only used when that
-- mod is installed: main.lua asks `mod.find("gleaming_debug")` when the
-- game is ready.  Nothing here runs in a game without it.
--
-- On the Mods page, in the Daily tab (under the eight ON/OFF rows the page
-- draws itself from the mod's options):
--
--   Day              today's number
--   Weather here     today's weather on this map; A tries the next kind
--                    (rain, sun, snow, sandstorm, mist, none), today only
--   Outbreak         the species and the route; A goes there
--   Alpha            the species, level and route; A goes next to it
--   Alpha again      brings back today's alpha after a fight
--   Wanderer         the class and the route; A goes next to it
--   Wanderer again   brings back today's wanderer after a fight
--   Red beaten       yes / no; A switches it (the challenger waits on it)
--   Challenger       the streak and the best; A goes next to it
--   Streak +5        five more defenses (the next tier at 5, 10, 20)
--   Challenger again brings back today's challenger after a fight
--   Missions         done of three; A finishes them all (paid at the next step)
--   Market           what is left today; A restocks it
--   Gift again       today's gift waits again
local Debug = {}

Debug.ID = "gleaming_daily"
Debug.TITLE = "Daily"

-- `d` = main.lua's readers and setters (see main.lua's DEBUG part).
function Debug.register(api, d)
  local function go(ctx, map, x, y)
    local game = ctx.game
    local world = game and game.world
    if not (world and map) then return ctx.say("Nothing today") end
    ctx.touch()
    if game.stack and game.stack.clear then game.stack:clear() end
    local okF, FieldMoves = pcall(require, "src.world.gen2.FieldMoves")
    if okF and world.applyPlayerState and FieldMoves.PLAYER_NORMAL then
      world:applyPlayerState(FieldMoves.PLAYER_NORMAL)
    end
    world:warpToMapId(map, x, y, "up")
  end
  local function act(fn, what)
    return function(ctx)
      ctx.touch()
      fn()
      ctx.say(what)
    end
  end
  local function none(v) return v == nil and "none" or v end

  return api.addPage({
    id = Debug.ID,
    title = Debug.TITLE,
    rows = function()
      return {
        { label = "Day", dim = true, value = function() return tostring(d.today()) end },
        { label = "Weather here", value = function() return none(d.weatherHere()) end,
          action = function(ctx)
            ctx.touch()
            ctx.say("Weather here: " .. none(d.cycleWeather()))
          end },
        { label = "Outbreak", value = function()
          local o = d.outbreak()
          return none(o and (o.species .. " " .. o.map))
        end, action = function(ctx)
          local o = d.outbreak()
          local cell = o and d.groundCell(o.map)
          go(ctx, o and o.map, cell and cell.x, cell and cell.y)
        end },
        { label = "Alpha", value = function()
          local a = d.alpha()
          return none(a and ("%s %d %s"):format(a.species, a.level, a.map))
        end, action = function(ctx)
          local a = d.alpha()
          go(ctx, a and a.map, a and a.x, a and a.y + 2)
        end },
        { label = "Alpha again", action = act(d.alphaAgain, "The alpha is back") },
        { label = "Wanderer", value = function()
          local w = d.wanderer()
          return none(w and (w.classRow.class .. " " .. w.map .. (d.wandererDone() and " (done)" or "")))
        end, action = function(ctx)
          local w = d.wanderer()
          go(ctx, w and w.map, w and w.x, w and w.y + 1)
        end },
        { label = "Wanderer again", action = act(d.wandererAgain, "The wanderer is back") },
        { label = "Red beaten", value = function() return d.redBeaten() and "yes" or "no" end,
          action = function(ctx)
            ctx.touch()
            d.setRedBeaten(not d.redBeaten())
            ctx.say(d.redBeaten() and "Red beaten" or "Red not beaten")
          end },
        { label = "Challenger", value = function()
          local r = d.challengerRecord()
          return ("streak %d  best %d"):format(r.streak or 0, r.best or 0)
        end, action = function(ctx)
          local c = d.challenger()
          go(ctx, c and c.map, c and c.x, c and c.y + 1)
        end },
        { label = "Streak +5", action = act(function() d.addStreak(5) end, "Five more defenses") },
        { label = "Challenger again", action = act(d.challengerAgain, "The challenger is back") },
        { label = "Missions", value = function()
          local m = d.missions()
          if not m then return "none" end
          local done = 0
          for _, row in ipairs(m.rows) do
            if row.done or d.missionProgress(row) >= row.n then done = done + 1 end
          end
          return ("%d of %d done"):format(done, #m.rows)
        end, action = act(d.finishMissions, "Paid at the next step") },
        { label = "Market", value = function()
          local m = d.market()
          if not m then return "none" end
          local left = 0
          for _, r in ipairs(m.rows) do if not m.sold[r.item] then left = left + 1 end end
          return ("%d of %d left"):format(left, #m.rows)
        end, action = act(d.restock, "Restocked") },
        { label = "Gift again", value = function() return d.giftWaiting() and "waiting" or "taken" end,
          action = act(d.giftAgain, "The gift waits") },
      }
    end,
  })
end

return Debug
