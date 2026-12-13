-- Gleaming Agenda: what is on in Crystal's world, for Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_agenda).
--
-- This file only puts the pieces in place:
--   * src/Registry.lua: the registry other mods add to (rows of the AGENDA's
--     Today and You pages, weekday lines, GUIDE entries, map marks, news,
--     calls of the plan's neighbour), exported below; README.md "For other mods" is its
--     documentation;
--   * src/Crystal.lua: Crystal's own weekly life, added to the registry
--     like any other mod's entries;
--   * src/Context.lua and src/Day.lua: what an entry is asked with (the
--     game's clock and save; today's number from Gleaming Clock, or the
--     computer's date).
-- The maps the player enters are kept in the mod's save data, so an entry
-- can wait until its place has been seen.
--
--   * src/Card.lua, drawn by src/View.lua and src/Icons.lua with
--     gleaming_ui's kit: the AGENDA card, its Today and You pages, after
--     the radio in Crystal's Pokegear, or an app of Gleaming Pokegear's
--     dock.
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

  local game, clock, installed
  local function log(msg) if mod.log and mod.log.info then mod.log:info(msg) end end
  local exports = mod.exports or {}
  mod.exports = exports

  local readyNeighbour  -- below, with the neighbour
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    readyNeighbour()
    local c = mod.find and mod.find("gleaming_clock")
    clock = c and c.exports or nil
    if installed then return end
    -- By now gleaming_ui (a dependency) has loaded and exported its kit.
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.SmallFont) then
      warn("gleaming_ui's kit is missing: no AGENDA card")
      return
    end
    local gear = mod.find and mod.find("gleaming_pokegear")
    local Card = require(src .. "Card")
    installed = Card.install(require(src .. "Patch"), {
      Pokegear = require("src.ui.gen2.Pokegear"),
      Chrome = require("src.ui.gen2.Chrome"),
    }, kit, {
      on = function() return true end,
      rows = function(page) return exports.rows(page) end,
      week = function(weekday) return exports.week(weekday) end,
      marks = function() return exports.marks() end,
      detail = function(map, where, period) return Crystal.detail(exports.context(), map, where, period) end,
      context = function() return exports.context() end,
      -- SELECT's ALL / TO DO, kept in the mod's save.
      filter = function() return mod.save and mod.save:get("filter") == "todo" and "todo" or "all" end,
      setFilter = function(f) if mod.save then mod.save:set("filter", f) end end,
      pokegear = gear and gear.exports or nil,
      log = log,
    })
    exports.Card = Card
    -- The logic steps, for the card's A (src/Card.lua).
    if mod.hooks and mod.hooks.wrap then
      Card.steps = 0
      mod.hooks:wrap("input.step", function(nextHook, ...)
        Card.steps = Card.steps + 1
        return nextHook(...)
      end)
    end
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
  -- The neighbour in New Bark Town (src/Neighbour.lua): the object, its
  -- scripts and texts follow the save's player, set again on every map
  -- entered (before the house).  The number is a phone contact of the
  -- engine's registry, kept out of Delete.
  local Neighbour = require(src .. "Neighbour")
  local Phone = require("src.core.gen2.Phone")
  local function gender()
    return game and game.save and game.save.player and game.save.player.gender
  end
  local function placeNeighbour()
    local data = game and game.data
    if not data then return end
    pcall(Neighbour.apply, data, gender())
    local c = Phone.CONTACTS[Neighbour.PHONE_INDEX]
    if c then c.name = Neighbour.who(gender()).name end
  end
  exports.Neighbour = Neighbour
  if mod.content and mod.content.phone_contacts then
    local ok, err = pcall(function()
      mod.content.phone_contacts:register(Neighbour.PHONE_ID, Neighbour.contact())
    end)
    if not ok then warn("the neighbour's number is not in the phone book: " .. tostring(err)) end
  end
  local JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }
  local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
  -- 0 before the number is given, else the line's number.
  local function neighbourState()
    local save = game and game.save
    if not (save and Phone.hasContact(save, Neighbour.PHONE_INDEX)) then return 0 end
    local ctx = exports.context()
    local function count(list)
      local n = 0
      for _, b in ipairs(list) do if ctx.flag("ENGINE_" .. b .. "BADGE") then n = n + 1 end end
      return n
    end
    local tier = Neighbour.tier(count(JOHTO), count(KANTO), ctx.event("EVENT_BEAT_ELITE_FOUR"))
    for i, name in ipairs(Neighbour.TIERS) do if name == tier then return i end end
    return 1
  end
  exports.neighbourState = neighbourState
  if mod.commands then
    mod.commands:register(Neighbour.STATE, function(ctx)
      local vm = ctx and ctx.vm
      local ok, v = pcall(neighbourState)
      if vm then vm.scriptVar = ok and v or 0 end
      return nil
    end)
  end
  readyNeighbour = function()
    placeNeighbour()
    -- No slot is kept for the number (that would cost a trainer slot before
    -- the meeting); a full phone gets the "full" line instead.
    if not exports.deleteGuarded then
      exports.deleteGuarded = true
      require(src .. "Patch").wrap(Phone, "canDelete", "gleaming_agenda", function(canDelete, id, ...)
        if id == Neighbour.PHONE_INDEX then return false end
        return canDelete(id, ...)
      end)
    end
  end

  mod.events:on("map.entered", function(payload)
    placeNeighbour()
    local id = type(payload) == "table" and payload.mapId
    if type(id) == "string" then visited()[id] = true end
  end)

  local function context()
    return Context.build({ game = game, clock = clock, visited = visited(), Clock = Clock })
  end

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
