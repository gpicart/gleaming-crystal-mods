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
--   * the exports the events and the other Gleaming mods read;
--   * OUTBREAK (src/Outbreak.lua): the day's species on a route's third
--     grass slot, through `encounter.roll` (inside Gleaming Scaling's link,
--     so a raised outbreak evolves like any other slot), and Oak's Pokemon
--     Talk naming it once a day (the radio's printLine, through
--     src/Patch.lua: no hook hands over a radio line).
--   * DAILY WEATHER (src/Weather.lua): three routes a day in rain or harsh
--     sunlight, drawn over the overworld (`render.hud`) and every battle
--     there starting in it (`battle.started`).
--
-- The other events (the alpha, the wandering trainer, the
-- Champion's challenger, the missions, the market and the daily gift) come
-- in the plan's later pull requests.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Today = require(src .. "Today")
  local Rows = require(src .. "Rows")
  local Outbreak = require(src .. "Outbreak")
  local Patch = require(src .. "Patch")
  local Weather = require(src .. "Weather")
  local Spots = require(src .. "Spots")
  local Alpha = require(src .. "Alpha")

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

  -- ------------------------------------------------------------ OUTBREAK

  -- The pools, built once per game data (the player's own Crystal import).
  local pools, poolsOf
  local function outbreakPools()
    local data = game and game.data
    if not data then return nil end
    if poolsOf ~= data then
      pools = Outbreak.build(data.gen2Encounters, data.pokemon)
      poolsOf = data
    end
    return pools
  end

  local function hofEntered()
    local save = game and game.save
    local ok, HallOfFame = pcall(require, "src.core.gen2.HallOfFame")
    return ok and save and HallOfFame.hasEntered and HallOfFame.hasEntered(save) and true or false
  end

  -- The outbreak in play, or nil (row OFF, no game).
  local function outbreak()
    if not on("outbreak") or not (game and game.save) then return nil end
    return Outbreak.pick(outbreakPools(), today(), trainerId(), hofEntered())
  end

  -- Inside Gleaming Scaling's link (priority 0) and outside Gleaming
  -- Abilities' slot magnets (-10): the slot rolled is final, the level is
  -- still Crystal's.
  mod.hooks:wrap("encounter.roll", function(nextFn, tables, ctx)
    local enc = nextFn(tables, ctx)
    if type(enc) ~= "table" or type(ctx) ~= "table" or ctx.terrain ~= "grass" then return enc end
    local o = outbreak()
    if o and o.map == ctx.mapId then Outbreak.apply(enc, ctx, o) end
    return enc
  end, -5)

  -- Oak's Pokemon Talk: the first "OAK: <MON>" of a day not told yet.
  local okG, Pokegear = pcall(require, "src.ui.gen2.Pokegear")
  local Radio = okG and type(Pokegear) == "table" and Pokegear.Radio
  if Radio and Radio.printLine then
    Patch.wrap(Radio, "printLine", "gleaming_daily.oak", function(original, R, text, nextLine, ...)
      if nextLine == "OAKS_POKEMON_TALK_5" and mod.save then
        local o = outbreak()
        if o and mod.save:get("outbreakTold") ~= o.day then
          local def = game.data and game.data.pokemon and game.data.pokemon[o.species]
          local swapped = Outbreak.oakLine(R, text, o, def and def.name or o.species)
          if swapped then
            text = swapped
            mod.save:set("outbreakTold", o.day)
          end
        end
      end
      return original(R, text, nextLine, ...)
    end)
  end

  -- ------------------------------------------------------- DAILY WEATHER

  local function weatherToday()
    if not on("weather") or not (game and game.save) then return {} end
    return Weather.pick(outbreakPools(), today(), trainerId(), hofEntered())
  end
  -- Today's weather where the player stands, or nil.
  local function weatherHere()
    local map = game and game.world and game.world.map
    return map and map.id and weatherToday()[map.id] or nil
  end

  -- The engine raises battle.started from Battle.new, before the screen
  -- has queued the send-outs, and the screen raises its own after them: the
  -- weather's line, queued at the first, is moved behind the send-outs at
  -- the second ("Go! CYNDAQUIL!" then "A downpour started!"), as Gleaming
  -- Abilities does with its entry lines.
  mod.events:on("battle.started", function(payload)
    if type(payload) ~= "table" then return end
    local b = payload.battle
    if type(b) == "table" and type(b.pushAll) == "function" and type(b.battle) == "table"
        and b.battle.gleamingDailyWeatherLine and type(b.battle.takeEvents) == "function" then
      b.battle.gleamingDailyWeatherLine = nil
      local queued = b.battle:takeEvents()
      if #queued > 0 then b:pushAll(queued) end
      return
    end
    if payload.kind ~= "wild" and payload.kind ~= "trainer" then return end
    if type(b) ~= "table" or type(b.emit) ~= "function" or b.gleamingDailyWeather then return end
    b.gleamingDailyWeather = true
    if b.link or b.battleTower then return end
    local kind = weatherHere()
    if not kind then return end
    local okE, Effects = pcall(require, "src.battle.gen2.Effects")
    local okT, text = false, nil
    if okE and Effects.weatherText then okT, text = pcall(Effects.weatherText, game.data, "start", kind) end
    if not okT or type(text) ~= "string" then text = Weather.FALLBACK[kind] end
    if Weather.startBattle(b, kind, text) then b.gleamingDailyWeatherLine = true end
  end)

  mod.hooks:wrap("render.hud", function(nextFn, g, vp)
    local r = nextFn(g, vp)
    local world = g and g.world
    -- Over the overworld alone, and above a text box the overworld shows
    -- (a person talking, a sign), as Crystal's own box covers the map.
    local top = g and g.stack and g.stack:top()
    local bottom = top == nil and 144 or (type(top) == "table" and top.pages and tonumber(top.boxTy)
      and tonumber(top.boxTy) * 8) or nil
    if world and world.map and bottom then
      local kind = weatherHere()
      if kind and rawget(_G, "love") then
        Weather.draw(love.graphics, vp, kind, love.timer and love.timer.getTime() or 0, bottom)
      end
    end
    return r
  end)

  -- --------------------------------------------------------------- ALPHA

  local ALPHA_SCRIPT = "gleaming_daily:alpha"
  local ALPHA_TEXT = "gleaming_daily:alpha"
  local ALPHA_START = "gleaming_daily:alpha_start"
  local ALPHA_DONE = "gleaming_daily:alpha_done"

  -- The routes the player has entered, kept in the mod's save data.
  local function visited(map)
    local list = mod.save and mod.save:get("visited")
    return type(list) == "table" and list[map] == true
  end
  local function visit(map)
    local p = outbreakPools()
    if not (map and p and p.level[map] and mod.save) or visited(map) then return end
    local list = mod.save:get("visited")
    local copy = {}
    for k, v in pairs(type(list) == "table" and list or {}) do copy[k] = v end
    copy[map] = true
    mod.save:set("visited", copy)
  end

  local alphaTables, alphaOf
  local function alphaPools()
    local data = game and game.data
    local p = outbreakPools()
    if not (data and p) then return nil end
    if alphaOf ~= data then
      local routes = {}
      for _, m in ipairs(p.johto) do routes[#routes + 1] = m end
      for _, m in ipairs(p.kanto) do routes[#routes + 1] = m end
      alphaTables = Alpha.build(data.gen2Encounters, routes)
      alphaOf = data
    end
    return alphaTables
  end

  -- Gleaming Scaling's WILD SCALING, when installed and ON: the route's
  -- highest level raised as its wild Pokemon are.
  local function raiseWild()
    local found = mod.find and mod.find("gleaming_scaling")
    local s = found and found.exports
    if not (s and s.wild and s.wild() and s.Scaling and s.Scaling.wildLevel and s.reference) then return nil end
    local ref = s.reference()
    return function(top) return tonumber(s.Scaling.wildLevel(top, top, ref)) or top end
  end

  -- The day's alpha, or nil: row OFF, no route walked yet, fought today.
  -- The day's pick is kept until the day, the Hall of Fame or the routes
  -- walked change.
  local alphaCache
  local function alphaToday()
    if not on("alpha") or not (game and game.save and game.world and mod.save) then return nil end
    local day, tid = today(), trainerId()
    local kanto = hofEntered()
    local visits = mod.save:get("visited")
    local key = ("%d:%d:%s"):format(day, tid, tostring(kanto))
    if not (alphaCache and alphaCache.key == key and alphaCache.visits == visits) then
      local world, data = game.world, game.data
      local a = Alpha.pick({
        pools = outbreakPools(), alpha = alphaPools(), visited = visited, kanto = kanto,
        cells = function(map) return Spots.tilesOf(world, map, true, Spots.WALK) end,
        pokemon = data.pokemon, items = data.items, day = day, trainerId = tid,
        raise = raiseWild(),
      })
      alphaCache = { key = key, value = a, visits = visits }
    end
    return alphaCache.value
  end
  local function alpha()
    local a = alphaToday()
    if a and mod.save:get("alphaGone") == a.day then return nil end
    return a
  end

  -- The object, its sprite, script and text for alpha `a`.
  local function alphaObject(data, a)
    local def = data.pokemon[a.species]
    local icons = data.gen2Icons
    local iconId = icons and icons.species and icons.species[a.species]
    local entry = iconId and icons.icons and icons.icons[iconId]
    if not (def and entry and entry.image and data.gen2Sprites) then return nil end
    data.gen2Sprites[Alpha.SPRITE] = {
      id = Alpha.SPRITE, image = entry.image, frames = 2, walker = false,
      spriteType = "POKEMON_SPRITE", palette = "PAL_OW_RED", paletteId = 0,
      species = a.species, icon = iconId,
    }
    data.gen2Text = data.gen2Text or {}
    data.gen2Text[ALPHA_TEXT] = Alpha.line(def.name or a.species)
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[ALPHA_SCRIPT] = {
      { op = "opentext" },
      { op = "cry", id = def.index },
      { op = "writetext", text = ALPHA_TEXT },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "modcommand", verb = ALPHA_START, args = {} },
      { op = "loadwildmon", species = def.index, level = a.level },
      { op = "startbattle" },
      { op = "reloadmapafterbattle" },
      { op = "modcommand", verb = ALPHA_DONE, args = {} },
      { op = "disappear", object = 254 },
      { op = "end" },
    }
    return {
      -- Wandering one cell round its own (SPRITEMOVEDATA_WANDER), inside
      -- the free square Spots.WALK found.
      type = 0, sprite = Alpha.SPRITE, movement = 2, x = a.x, y = a.y,
      radius = { x = 1, y = 1 }, hours = { -1, -1 }, palette = 0, sight = 0,
      eventFlag = 0xFFFF, scriptKey = ALPHA_SCRIPT, gleamingDaily = "alpha",
    }
  end

  -- Takes every daily object out of its map, then puts today's in on `mapId`
  -- (last in the list, so no other object's index moves).
  local function placeObjects(mapId)
    local data = game and game.data
    local maps = data and data.gen2Maps
    if type(maps) ~= "table" then return end
    for _, def in pairs(maps) do
      local list = type(def) == "table" and def.objects
      if list then
        for i = #list, 1, -1 do
          if type(list[i]) == "table" and list[i].gleamingDaily then table.remove(list, i) end
        end
      end
    end
    local a = alpha()
    local def = maps[mapId]
    if a and a.map == mapId and type(def) == "table" then
      local o = alphaObject(data, a)
      if o then
        local n = 0
        def.objects = def.objects or {}
        for _, other in ipairs(def.objects) do n = math.max(n, other.index or 0) end
        o.index = n + 1
        table.insert(def.objects, o)
      end
    end
  end

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    Patch.wrap(World, "setMap", "gleaming_daily.objects", function(original, self, mapId, ...)
      if game and self == game.world then
        local ok, err = pcall(placeObjects, mapId)
        if not ok and mod.log then mod.log:warn("daily objects: %s", tostring(err)) end
      end
      return original(self, mapId, ...)
    end)
  end

  mod.events:on("map.entered", function()
    local map = game and game.world and game.world.map
    if map then visit(map.id) end
  end)
  -- A save loaded on the alpha's own map: the map was set before the mod
  -- had the game, so the alpha is put in now.
  mod.events:on("game.ready", function()
    local world = game and game.world
    local map = world and world.map
    local a = map and alpha()
    if a and a.map == map.id and world.rebuildPeople then
      pcall(placeObjects, map.id)
      pcall(world.rebuildPeople, world)
    end
  end)

  -- The one wild mon the alpha's battle builds: all DVs 15, its item, its
  -- hidden ability (Gleaming Abilities).
  local pendingAlpha
  mod.commands:register(ALPHA_START, function()
    pendingAlpha = alpha()
    return nil
  end)
  mod.commands:register(ALPHA_DONE, function()
    if pendingAlpha and mod.save then mod.save:set("alphaGone", pendingAlpha.day) end
    pendingAlpha = nil
    return nil
  end)
  local okM, Mon = pcall(require, "src.battle.gen2.Mon")
  if okM and type(Mon) == "table" then
    Patch.wrap(Mon, "new", "gleaming_daily.alpha", function(original, data, species, level, opts)
      local a = pendingAlpha
      if not (a and type(opts) == "table" and opts.wild and species == a.species and level == a.level) then
        return original(data, species, level, opts)
      end
      local mine = {}
      for k, v in pairs(opts) do mine[k] = v end
      mine.dvs = {}
      for k, v in pairs(Alpha.DVS) do mine.dvs[k] = v end
      local mon = original(data, species, level, mine)
      if type(mon) == "table" then
        mon.item = a.item
        mon.gleamingDailyAlpha = true
        -- With Gleaming Abilities: its hidden ability when it has one.
        local found = mod.find and mod.find("gleaming_abilities")
        local ab = found and found.exports
        local list = ab and ab.list and ab.list(species)
        if type(list) == "table" and list[3] and ab.setSlot then ab.setSlot(mon, 3) end
      end
      return mon
    end)
  end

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
  -- The day's outbreak: { map, species, day, level } or nil (OUTBREAK OFF),
  -- and whether Oak has told it today (the AGENDA and the map mark it only
  -- then).
  exports.outbreak = outbreak
  exports.outbreakTold = function()
    local o = outbreak()
    return o ~= nil and mod.save ~= nil and mod.save:get("outbreakTold") == o.day
  end
  exports.Outbreak = Outbreak
  -- Today's weather: { [map] = "rain" | "sun" } ({} with DAILY WEATHER
  -- OFF), and the one where the player stands.
  exports.weather = weatherToday
  exports.weatherHere = weatherHere
  exports.Weather = Weather
  -- The day's alpha: { map, x, y, species, level, item, day } or nil
  -- (ALPHA OFF, no route walked yet, or fought today), and whether it was.
  exports.alpha = alpha
  exports.alphaGone = function()
    local a = alphaToday()
    return a ~= nil and mod.save:get("alphaGone") == a.day
  end
  exports.Alpha = Alpha
  exports.Spots = Spots
  -- Look for a new day now (the events call it before they read the day).
  exports.check = check
end
