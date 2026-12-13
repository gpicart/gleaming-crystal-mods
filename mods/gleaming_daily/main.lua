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
--   * the ALPHA (src/Alpha.lua), the WANDERER (src/Wanderer.lua) and the
--     Champion's CHALLENGER (src/Challenger.lua): daily objects put in
--     their map's object list as the map is set (src/Spots.lua finds
--     their free cells).
--
-- The missions, the market and the daily gift come in the plan's later
-- pull requests.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Today = require(src .. "Today")
  local Rows = require(src .. "Rows")
  local Outbreak = require(src .. "Outbreak")
  local Patch = require(src .. "Patch")
  local Weather = require(src .. "Weather")
  local Spots = require(src .. "Spots")
  local Alpha = require(src .. "Alpha")
  local Wanderer = require(src .. "Wanderer")
  local Challenger = require(src .. "Challenger")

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

  -- The daily objects: fn(data, mapId) -> an object for that map, or nil.
  local objectProviders = {
    function(data, mapId)
      local a = alpha()
      return a and a.map == mapId and alphaObject(data, a) or nil
    end,
  }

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
    local def = maps[mapId]
    if type(def) ~= "table" then return end
    for _, provider in ipairs(objectProviders) do
      local o = provider(data, mapId)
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
    if not (map and world.rebuildPeople and game.data) then return end
    for _, provider in ipairs(objectProviders) do
      local ok, o = pcall(provider, game.data, map.id)
      if ok and o then
        pcall(placeObjects, map.id)
        pcall(world.rebuildPeople, world)
        return
      end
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

  -- ------------------------------------------------------------ WANDERER

  local WANDERER_SCRIPT = "gleaming_daily:wanderer"
  local WANDERER_START = "gleaming_daily:wanderer_start"
  local WANDERER_TEXT = {
    greet = "gleaming_daily:wanderer_greet", win = "gleaming_daily:wanderer_win",
    loss = "gleaming_daily:wanderer_loss", after = "gleaming_daily:wanderer_after",
  }

  -- The badges: how many, and the beaten leaders' aces (Crystal's own
  -- teams: the class's first trainer's strongest Pokemon).
  local function aceOf(data, classId)
    local class = data and data.trainers and data.trainers.classes and data.trainers.classes[classId]
    local first = class and class.trainers and class.trainers[1]
    local top
    for _, row in ipairs(first and first.party or {}) do
      local level = tonumber(row.level)
      if level and (not top or level > top) then top = level end
    end
    return top
  end
  local function hasBadge(set, name, position)
    return type(set) == "table" and (set[name] == true or set[name .. "BADGE"] == true or set[position] == true)
  end
  local function badgesAndAces()
    local save, data = game and game.save, game and game.data
    local player = save and save.player or {}
    local n, aces = 0, {}
    for _, row in ipairs(Wanderer.JOHTO) do
      if hasBadge(player.badges, row[2], row[3]) then
        n = n + 1
        aces[#aces + 1] = aceOf(data, row[1])
      end
    end
    for _, row in ipairs(Wanderer.KANTO) do
      if hasBadge(player.kantoBadges, row[2], row[3]) then
        n = n + 1
        aces[#aces + 1] = aceOf(data, row[1])
      end
    end
    if hofEntered() then aces[#aces + 1] = aceOf(data, "CHAMPION") end
    return n, aces
  end

  -- The day's wanderer, or nil: row OFF, under two badges, no route
  -- walked.  Kept for the day once chosen (the routes walked later do not
  -- move it).
  local function wanderer()
    if not on("wanderer") or not (game and game.save and game.world and mod.save) then return nil end
    local badges = badgesAndAces()
    if Wanderer.tier(badges) == 0 then return nil end
    local day = today()
    local kept = mod.save:get("wanderer")
    if type(kept) == "table" and kept.day == day and kept.trainerId == trainerId() then
      local w = Wanderer.fromSave(kept)
      if w then return w end
    end
    local p = outbreakPools()
    if not p then return nil end
    local routes = {}
    for _, m in ipairs(p.johto) do routes[#routes + 1] = m end
    if hofEntered() then
      for _, m in ipairs(p.kanto) do routes[#routes + 1] = m end
    end
    local a = alphaToday()
    local world, data = game.world, game.data
    local w = Wanderer.pick({
      routes = routes, visited = visited, avoid = a and a.map,
      cells = function(map) return Spots.tilesOf(world, map, false) end,
      day = day, trainerId = trainerId(), items = data.items,
    })
    if w then mod.save:set("wanderer", Wanderer.toSave(w, trainerId())) end
    return w
  end
  local function wandererWaiting()
    local w = wanderer()
    if not w then return nil end
    local kept = mod.save:get("wanderer")
    if type(kept) == "table" and kept.done then return nil end
    return w
  end

  local function wandererObject(data, w)
    local row = w.classRow
    if not (data.gen2Sprites and data.gen2Sprites[row.sprite]) then return nil end
    data.gen2Text = data.gen2Text or {}
    data.gen2Text[WANDERER_TEXT.greet] = Wanderer.GREETINGS[w.greeting] or Wanderer.GREETINGS[1]
    data.gen2Text[WANDERER_TEXT.win] = Wanderer.WIN
    data.gen2Text[WANDERER_TEXT.loss] = Wanderer.LOSS
    data.gen2Text[WANDERER_TEXT.after] = Wanderer.AFTER
    local prize = w.prize and data.items and data.items[w.prize]
    local rows = {
      { op = "faceplayer" },
      { op = "opentext" },
      { op = "writetext", text = WANDERER_TEXT.greet },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "winlosstext", winText = WANDERER_TEXT.win, lossText = WANDERER_TEXT.loss },
      { op = "modcommand", verb = WANDERER_START, args = {} },
      { op = "startbattle" },
      { op = "reloadmapafterbattle" },
    }
    if prize then
      rows[#rows + 1] = { op = "opentext" }
      rows[#rows + 1] = { op = "writetext", text = WANDERER_TEXT.after }
      rows[#rows + 1] = { op = "promptbutton" }
      rows[#rows + 1] = { op = "verbosegiveitem", item = prize.index, quantity = 1 }
      rows[#rows + 1] = { op = "closetext" }
    end
    rows[#rows + 1] = { op = "disappear", object = 254 }
    rows[#rows + 1] = { op = "end" }
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[WANDERER_SCRIPT] = rows
    return {
      type = 0, sprite = row.sprite, movement = 6, x = w.x, y = w.y,
      radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
      eventFlag = 0xFFFF, scriptKey = WANDERER_SCRIPT, gleamingDaily = "wanderer",
    }
  end
  objectProviders[#objectProviders + 1] = function(data, mapId)
    local w = wandererWaiting()
    return w and w.map == mapId and wandererObject(data, w) or nil
  end

  -- Gleaming Difficulty's level, read each battle (NORMAL without it).
  local function difficultyNow()
    local found = mod.find and mod.find("gleaming_difficulty")
    local d = found and found.exports
    if not (d and d.difficulty and d.LEVELS) then return "NORMAL", nil end
    local value = d.difficulty()
    for name, v in pairs(d.LEVELS) do
      if v == value then return name, d end
    end
    return "NORMAL", d
  end

  -- The fight: the trainer record the battle reads, its roster built here.
  local pendingWanderer
  local pendingChallenger -- the challenger's own, set in its section below
  mod.commands:register(WANDERER_START, function(ctx)
    local vm = ctx and ctx.vm
    local w = wandererWaiting()
    local data = game and game.data
    if not (vm and w and data) then return nil end
    local class = data.trainers and data.trainers.classes and data.trainers.classes[w.classRow.class]
    if not class then return nil end
    local badges, aces = badgesAndAces()
    local level = Wanderer.level(aces)
    local mode = difficultyNow()
    local hard = mode == "HARD" or mode == "ULTRA"
    local team = Wanderer.Teams.team(w.classRow, Wanderer.tier(badges), mode == "ULTRA")
    local roster = {}
    for i, row in ipairs(team) do
      roster[i] = {
        species = Alpha.grow(data.pokemon, row.species, level), level = level,
        moves = hard and row.moves or nil, item = hard and row.item or nil,
      }
    end
    -- One fight a day, won or lost.
    local kept = mod.save:get("wanderer")
    if type(kept) == "table" then
      local done = {}
      for k, v in pairs(kept) do done[k] = v end
      done.done = true
      mod.save:set("wanderer", done)
    end
    pendingWanderer = { team = team, hard = hard }
    vm.trainer = {
      class = class.index, classId = w.classRow.class, className = class.name,
      member = Wanderer.MEMBER, id = Wanderer.MEMBER, name = w.name, roster = roster,
      attributes = class.attributes, items = {}, baseMoney = class.baseMoney,
    }
    return nil
  end)

  -- Innermost on `trainer.party`: abilities and HARD's EVs on the written
  -- team before Gleaming Scaling and the others see it.
  mod.hooks:wrap("trainer.party", function(nextFn, classId, memberId, party)
    party = nextFn(classId, memberId, party)
    local pend
    if memberId == Wanderer.MEMBER then
      pend, pendingWanderer = pendingWanderer, nil
    elseif memberId == Challenger.MEMBER then
      pend, pendingChallenger = pendingChallenger, nil
    end
    if not pend or type(party) ~= "table" then return party end
    local data = game and game.data
    local found = mod.find and mod.find("gleaming_abilities")
    local ab = found and found.exports
    for i, mon in ipairs(party) do
      local row = pend.team[i]
      if row and ab and ab.setSlot and type(mon) == "table" then
        local list = ab.list and ab.list(mon.species)
        local slot = row.slot
        if type(list) == "table" and not list[slot] then slot = 1 end
        ab.setSlot(mon, slot)
      end
    end
    if pend.hard then
      local _, d = difficultyNow()
      local evsMod = mod.find and mod.find("gleaming_evs")
      local evs = evsMod and evsMod.exports
      if d and d.Difficulty and evs and evs.set and data then
        Wanderer.train(party, d.Difficulty, d.difficulty(), badgesAndAces(), {
          base = function(species) local def = data.pokemon[species] return def and def.baseStats end,
          categoryOf = function(_, def)
            local types = data.type_chart and data.type_chart.types
            local record = types and def and types[def.type]
            return record and record.category or nil
          end,
          moves = data.moves,
          setEvs = function(mon, spread, first) evs.set(mon, spread, first, data) end,
        })
      end
    end
    return party
  end, -1000)

  -- ---------------------------------------------------------- CHALLENGER

  local CHALLENGER_SCRIPT = "gleaming_daily:challenger"
  local CHALLENGER_START = "gleaming_daily:challenger_start"
  local CHALLENGER_RESULT = "gleaming_daily:challenger_result"
  local CHALLENGER_TEXT = {
    greet = "gleaming_daily:challenger_greet", win = "gleaming_daily:challenger_win",
    loss = "gleaming_daily:challenger_loss", afterWin = "gleaming_daily:challenger_after_win",
    afterLoss = "gleaming_daily:challenger_after_loss",
  }
  local VAR_BATTLETYPE, BATTLETYPE_CANLOSE = 0x03, 1

  -- Red beaten: Crystal writes no flag for it, so the mod keeps one.
  local function redBeaten()
    return mod.save ~= nil and mod.save:get("redBeaten") == true
  end
  local function challengerRecord()
    local r = mod.save and mod.save:get("challengerRecord")
    return type(r) == "table" and r or { streak = 0, best = 0 }
  end

  -- The day's challenger, or nil: row OFF, Red not beaten.  Its team is
  -- chosen with the streak the day starts with (kept for the day).
  local function challenger()
    if not on("challenger") or not (game and game.save and game.world and mod.save) then return nil end
    if not redBeaten() then return nil end
    local day = today()
    local kept = mod.save:get("challenger")
    local streak = challengerRecord().streak
    if type(kept) == "table" and kept.day == day and kept.trainerId == trainerId() then
      streak = kept.streak or streak
    else
      kept = { day = day, trainerId = trainerId(), streak = streak }
      local cells = Spots.tilesOf(game.world, Challenger.MAP, false)
      local cell = cells and #cells > 0 and Today.pick(cells, day, trainerId(), Challenger.SALT, "cell") or nil
      if not cell then return nil end
      kept.x, kept.y = cell.x, cell.y
      mod.save:set("challenger", kept)
    end
    local c = Challenger.pick(streak, day, trainerId())
    if not c then return nil end
    c.map, c.x, c.y, c.streak, c.done = Challenger.MAP, kept.x, kept.y, streak, kept.done == true
    return c
  end
  local function challengerWaiting()
    local c = challenger()
    return c and not c.done and c or nil
  end

  local function challengerObject(data, c)
    local row = c.classRow
    if not (data.gen2Sprites and data.gen2Sprites[row.sprite]) then return nil end
    local world = game and game.world
    local heal = world and world.specialIdNamed and world:specialIdNamed("HealParty")
    data.gen2Text = data.gen2Text or {}
    data.gen2Text[CHALLENGER_TEXT.greet] = Challenger.GREETINGS[c.greeting] or Challenger.GREETINGS[1]
    data.gen2Text[CHALLENGER_TEXT.win] = Challenger.WIN
    data.gen2Text[CHALLENGER_TEXT.loss] = Challenger.LOSS
    data.gen2Text[CHALLENGER_TEXT.afterWin] = Challenger.AFTER_WIN
    data.gen2Text[CHALLENGER_TEXT.afterLoss] = Challenger.AFTER_LOSS
    local healRow = heal and { op = "special", id = heal } or { op = "end" }
    -- A win's items, known now: the streak this win would make.
    local prizes = {}
    for _, id in ipairs(Challenger.prizes(c.streak + 1)) do
      local item = data.items and data.items[id]
      if item then prizes[#prizes + 1] = { op = "verbosegiveitem", item = item.index, quantity = 1 } end
    end
    local lost = {
      healRow,
      { op = "opentext" },
      { op = "writetext", text = CHALLENGER_TEXT.afterLoss },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "disappear", object = 254 },
      { op = "end" },
    }
    local rows = {
      { op = "faceplayer" },
      { op = "opentext" },
      { op = "writetext", text = CHALLENGER_TEXT.greet },
      { op = "waitbutton" },
      { op = "closetext" },
      { op = "winlosstext", winText = CHALLENGER_TEXT.win, lossText = CHALLENGER_TEXT.loss },
      { op = "modcommand", verb = CHALLENGER_START, args = {} },
      { op = "loadvar", args = { VAR_BATTLETYPE, BATTLETYPE_CANLOSE } },
      { op = "startbattle" },
      { op = "modcommand", verb = CHALLENGER_RESULT, args = {} },
      -- `reloadmap`, not `reloadmapafterbattle`: that one ends the script
      -- on a loss.  startbattle left 0 for a win, 1 for a loss.
      { op = "reloadmap" },
      { op = "iftrue", script = lost },
      healRow,
      { op = "opentext" },
      { op = "writetext", text = CHALLENGER_TEXT.afterWin },
      { op = "promptbutton" },
    }
    for _, r in ipairs(prizes) do rows[#rows + 1] = r end
    rows[#rows + 1] = { op = "closetext" }
    rows[#rows + 1] = { op = "disappear", object = 254 }
    rows[#rows + 1] = { op = "end" }
    data.gen2Scripts = data.gen2Scripts or {}
    data.gen2Scripts[CHALLENGER_SCRIPT] = rows
    return {
      type = 0, sprite = row.sprite, movement = 6, x = c.x, y = c.y,
      radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
      eventFlag = 0xFFFF, scriptKey = CHALLENGER_SCRIPT, gleamingDaily = "challenger",
    }
  end
  objectProviders[#objectProviders + 1] = function(data, mapId)
    if mapId ~= Challenger.MAP then return nil end
    local c = challengerWaiting()
    return c and challengerObject(data, c) or nil
  end

  local function partyTop()
    local top = 0
    for _, mon in ipairs(game and game.save and game.save.party or {}) do
      if type(mon) == "table" and not mon.isEgg then top = math.max(top, tonumber(mon.level) or 0) end
    end
    return top
  end

  mod.commands:register(CHALLENGER_START, function(ctx)
    local vm = ctx and ctx.vm
    local c = challengerWaiting()
    local data = game and game.data
    if not (vm and c and data) then return nil end
    local class = data.trainers and data.trainers.classes and data.trainers.classes[c.classRow.class]
    if not class then return nil end
    local level = Challenger.level(partyTop(), c.streak)
    local rows = Challenger.Teams.rows(c.team)
    local roster = {}
    for i, row in ipairs(rows) do
      roster[i] = { species = row.species, level = level, moves = row.moves, item = row.item }
    end
    local kept = mod.save:get("challenger")
    if type(kept) == "table" then
      local done = {}
      for k, v in pairs(kept) do done[k] = v end
      done.done = true
      mod.save:set("challenger", done)
    end
    local mode = difficultyNow()
    pendingChallenger = { team = rows, hard = mode == "HARD" or mode == "ULTRA" }
    vm.trainer = {
      class = class.index, classId = c.classRow.class, className = class.name,
      member = Challenger.MEMBER, id = Challenger.MEMBER, name = c.name, roster = roster,
      attributes = class.attributes, items = {}, baseMoney = class.baseMoney,
    }
    return nil
  end)

  -- The streak, from the fight's result: startbattle left 0 for a win
  -- (a row of the script, so once a fight; battle.ended comes twice).
  mod.commands:register(CHALLENGER_RESULT, function(ctx)
    local vm = ctx and ctx.vm
    if vm and mod.save then
      mod.save:set("challengerRecord", Challenger.after(challengerRecord(), (vm.scriptVar or 0) == 0))
    end
    return nil
  end)

  -- Red beaten, from the battle's end.
  mod.events:on("battle.ended", function(payload)
    local b = type(payload) == "table" and payload.battle
    if type(b) == "table" and b.battle then b = b.battle end
    local trainer = type(b) == "table" and b.trainer
    if trainer and mod.save and payload.result == "win" and (trainer.classId or trainer.class) == Challenger.RED then
      mod.save:set("redBeaten", true)
    end
  end)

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
  -- The day's wandering trainer: { map, x, y, classRow, name, ... } or nil
  -- (WANDERER OFF, under two badges, no route walked), and whether it was
  -- fought today.
  exports.wanderer = wanderer
  exports.wandererDone = function()
    local kept = mod.save and mod.save:get("wanderer")
    return wanderer() ~= nil and type(kept) == "table" and kept.done == true
  end
  exports.Wanderer = Wanderer
  -- The day's challenger: { map, x, y, classRow, name, team, streak, done,
  -- ... } or nil (CHALLENGER OFF, Red not beaten), and the record
  -- { streak, best }.
  exports.challenger = challenger
  exports.challengerRecord = challengerRecord
  exports.redBeaten = redBeaten
  exports.Challenger = Challenger
  exports.Spots = Spots
  -- Look for a new day now (the events call it before they read the day).
  exports.check = check
end
