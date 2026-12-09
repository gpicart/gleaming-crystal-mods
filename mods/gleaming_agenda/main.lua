-- Gleaming Agenda: what is on in Crystal's world, for Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_agenda).
--
-- This file only puts the pieces in place:
--   * src/Registry.lua: the registry other mods add to (rows of the AGENDA's
--     Today and You pages, weekday lines, GUIDE entries, map marks, news,
--     Mom's calls), exported below; README.md "For other mods" is its
--     documentation;
--   * src/Crystal.lua: Crystal's own weekly life, added to the registry
--     like any other mod's entries;
--   * src/Context.lua and src/Day.lua: what an entry is asked with (the
--     game's clock and save; today's number from Gleaming Clock, or the
--     computer's date).
-- The maps the player enters are kept in the mod's save data, so an entry
-- can wait until its place has been seen.
--
-- No screen yet (pull request 1): the AGENDA card comes in pull request 2.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Registry = require(src .. "Registry")
  local Crystal = require(src .. "Crystal")
  local Context = require(src .. "Context")
  local Day = require(src .. "Day")
  local Clock = require("src.core.gen2.Clock")
  local Roamers = require("src.core.gen2.Roamers")
  local Buena = require("src.core.gen2.Buena")

  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local reg = Registry.new(warn)
  Crystal.register(reg, { Swarm = Roamers.Swarm, Buena = Buena })

  local game, clock
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    local c = mod.find and mod.find("gleaming_clock")
    clock = c and c.exports or nil
  end)

  -- The maps entered, in the mod's save data: visited[mapId] = true.
  local function visited()
    local v = mod.save and mod.save:get("visited")
    if type(v) ~= "table" then
      v = {}
      if mod.save then mod.save:set("visited", v) end
    end
    return v
  end
  mod.events:on("map.entered", function(payload)
    local id = type(payload) == "table" and payload.mapId
    if type(id) == "string" then visited()[id] = true end
  end)

  local function context()
    return Context.build({ game = game, clock = clock, visited = visited(), Clock = Clock })
  end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.API = Registry.API
  exports.Registry, exports.Crystal, exports.Day, exports.Context = Registry, Crystal, Day, Context
  -- The registry (README.md, "For other mods").
  exports.add = function(spec) return reg:add(spec) end
  exports.remove = function(id) return reg:remove(id) end
  exports.get = function(id) return reg:get(id) end
  exports.context = context
  exports.rows = function(page) return reg:rows(page or "today", context()) end
  exports.week = function(weekday)
    local ctx = context()
    return reg:week(weekday or ctx.weekday, ctx)
  end
  exports.guide = function() return reg:guide(context()) end
  exports.marks = function() return reg:marks(context()) end
  exports.news = function() return reg:news(context()) end
  exports.calls = function(told) return reg:calls(context(), told) end
  exports.today = function() return Day.today(clock) end
  exports.registry = reg
end
