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

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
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
      guide = function() return exports.guide() end,
      log = log,
    })
    exports.Card = Card
    -- The news station on the radio (src/News.lua).
    local News = require(src .. "News")
    News.install(require(src .. "Patch"), require("src.ui.gen2.Pokegear"), {
      on = function() return true end,
      lines = function() return exports.news() end,
      context = function() return exports.context() end,
      quiet = function()
        local st = gear and gear.exports and gear.exports.Stations
        if st and st.stop then st.stop(false) end
      end,
    })
    exports.News = News
    local dbg = mod.find and mod.find("gleaming_debug")
    if dbg and dbg.exports and dbg.exports.addPage then
      require(src .. "Debug").register(dbg.exports, {
        today = function()
          local now = exports.context()
          return ("%s %s  day %s"):format(Day.WEEKDAY_NAME[now.weekday] or "?",
            Card.time(now.hour or 0, now.minute or 0),
            tostring(exports.today()))
        end,
        rows = function(page) return exports.rows(page) end,
        guide = function() return exports.guide() end,
        news = function() return exports.news() end,
        caller = function()
          local r = mod.find and mod.find("gleaming_rivals")
          if not r then return "no Gleaming Rivals" end
          local ex = r.exports
          return ex and ex.hasNumber and ex.hasNumber(game and game.save) and "Kris, held" or "no number"
        end,
        calls = function() return reg:list("call") end,
        told = function() return mod.save and mod.save:get("told") or {} end,
        due = function()
          local set = {}
          for _, call in ipairs(exports.calls({})) do set[call.id] = true end
          return set
        end,
        ringNow = function(id) return exports.ringNow(id) end,
        again = function() return exports.callsAgain() end,
      })
    end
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
  mod.events:on("map.entered", function(payload)
    local id = type(payload) == "table" and payload.mapId
    if type(id) == "string" then visited()[id] = true end
  end)

  local function context()
    return Context.build({ game = game, clock = clock, visited = visited(), Clock = Clock })
  end

  -- The caller: Gleaming Rivals' Kris, once their number is held.
  local function caller()
    local r = mod.find and mod.find("gleaming_rivals")
    local ex = r and r.exports
    if not (ex and type(ex.hasNumber) == "function" and ex.Kris and ex.Kris.PHONE_INDEX) then return nil end
    return ex
  end

  -- The AGENDA's own GUIDE entry, first.
  local Guide = require(src .. "Guide")
  reg:add({ id = "gleaming_agenda.guide", kind = "guide", order = 0, title = Guide.OWN.title,
    pages = function()
      local pages = { Guide.OWN.pages[1], Guide.OWN.pages[2] }
      if caller() then pages[3] = Guide.OWN.pages[3] end
      return pages
    end })

  -- The calls: on a step outside, with phone service, nothing else going
  -- on, the first due call not told yet rings, once in a save; told ones
  -- are kept in the mod's save ("told").
  local Calls = require(src .. "Calls")
  local sinceCall = Calls.GAP
  -- Any call (another mod's, Crystal's) restarts the count (src/CallGap.lua).
  local CallGap = require(src .. "CallGap")
  CallGap.install()
  local callGap = CallGap.new()
  local function toldSet()
    local t = mod.save and mod.save:get("told")
    if type(t) ~= "table" then
      t = {}
      if mod.save then mod.save:set("told", t) end
    end
    return t
  end
  -- The call's script in the game's tables; answers its key.
  local function prepare(call)
    local rows, texts = Calls.script(call.id, call.lines)
    local data = game.data
    for k, v in pairs(texts) do data.gen2Text[k] = v end
    local key = Calls.KEY .. ":" .. call.id
    data.gen2Scripts[key] = rows
    return key
  end
  local function markTold(id, v)
    local t = toldSet()
    t[id] = v or nil
    if mod.save then mod.save:set("told", t) end
  end
  local function ring()
    local world = game and game.world
    local who = caller()
    if not (world and world.map and world.vm and who and who.hasNumber(game.save)) then return end
    if world:busy() or world:scriptRunning() or world.queuedScript then return end
    if game.stack and game.overworld and game.stack:top() ~= game.overworld then return end
    local def = world.map.def or {}
    local okM, Map = pcall(require, "src.world.gen2.Map")
    if not (okM and Map.isOutside(def)) then return end
    local call = Calls.pick(exports.calls(toldSet()), toldSet())
    if not call then return end
    local contact = who.Kris.PHONE_INDEX
    local by = type(who.callerFor) == "function" and who.callerFor(call.id)
    if by then call, contact = { id = call.id, lines = by.lines }, by.contact end
    local key = prepare(call)
    markTold(call.id, true)
    sinceCall = 0
    world:receivePhoneCall({ contact = contact, scriptKey = key })
  end
  -- The debug tab's: call `id` now, wherever the player is (the menus
  -- close; the ring runs once the map is free).
  local function ringNow(id)
    local world = game and game.world
    local who = caller()
    if not (world and who) then return nil, "No Gleaming Rivals" end
    if not who.hasNumber(game.save) then return nil, "No number from Kris" end
    local entry = reg:get(id)
    local ok, lines = pcall(function()
      local l = entry and entry.lines
      if type(l) == "function" then l = l(context()) end
      return l
    end)
    if not (ok and type(lines) == "table" and #lines > 0) then return nil, "No lines now" end
    if game.stack and game.stack.clear then game.stack:clear() end
    local contact = who.Kris.PHONE_INDEX
    local by = type(who.callerFor) == "function" and who.callerFor(id)
    if by then lines, contact = by.lines, by.contact end
    local key = prepare({ id = id, lines = lines })
    markTold(id, true)
    local Phone = require("src.core.gen2.Phone")
    local name, className = Phone.contactName(contact, game.data and game.data.trainers)
    world.queuedScript = require("src.core.gen2.PhoneRing").script({ contact = contact, scriptKey = key },
      name, className)
    return true
  end
  exports.ringNow = ringNow
  exports.callsAgain = function() if mod.save then mod.save:set("told", {}) end end

  mod.events:on("world.stepped", function()
    if callGap.rang(game and game.world) then sinceCall = 0 return end
    sinceCall = sinceCall + 1
    if sinceCall < Calls.GAP then return end
    local ok, err = pcall(ring)
    if not ok then warn("a call failed: " .. tostring(err)) end
  end)
  exports.ring = ring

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
