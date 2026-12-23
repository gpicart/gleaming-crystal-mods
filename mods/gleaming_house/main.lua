-- Gleaming House: a house of your own for Pokemon Crystal
-- (docs/dev/house-plan.md).
--
-- This file only puts the pieces in place:
--   * the options HOUSE (ON/OFF; off, Cherrygrove is as Crystal made it and
--     a house bought stays bought) and CHEAP IMPROVEMENTS (Nora's).
--   * the save data (mod.save): `owned`, the house is the player's.
--   * the house on the town (src/Town.lua): the front, the fenced yard and
--     the sign in Cherrygrove's north-east clearing, set before each map is
--     built (a wrap of World.setMap) and again when the option changes.
--   * the room (src/Room.lua): a map of the mod's own behind the door, with
--     the bed (it heals; with Gleaming Clock, "Sleep until..." after), the
--     bedroom's PC and radio, the table's line and the shut stairs.
--   * Nora and the house advisor at their desk in Goldenrod's Dept. Store
--     1F (src/Nora.lua): buying the house and its upgrades (save key
--     `upgrades`, src/Upgrades.lua), and her furniture (src/Catalogue.lua).
--   * the decorations (src/DecorRoom.lua): the room's own tiles with the
--     furniture (src/Tiles.lua), the pieces and the way kept open
--     (src/Decor.lua), the mode (src/DecorMode.lua) from the table and the
--     PC's DECORATION row; save key `decor`.
--   * the visitors and the guest book (src/Guests.lua, src/Visitors.lua):
--     one visitor a day in the room, gifts or a battle; the table opens the
--     guest book (save keys `visitor`, `lastVisitor`, `guests`).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  -- Its scrolling menu (src/ListBox.lua) is Gleaming UI's kit.ListBox when
  -- that mod is installed: drawn as its box menus (MENUS).
  require(src .. "ListBox").kit = function()
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    return kit and (tonumber(kit.KIT) or 0) >= 2 and kit.ListBox or nil
  end
  local Patch = require(src .. "Patch")
  local Town = require(src .. "Town")
  local Room = require(src .. "Room")
  local BasementDolls = require(src .. "BasementDolls")
  local Yard = require(src .. "Yard")
  local Garden = require(src .. "Garden")
  local Tiles = require(src .. "GardenTiles")
  local DeskArt = require(src .. "DeskArt")
  local BasementDecor = require(src .. "BasementDecor")
  local Day = require(src .. "Day")
  local exports = mod.exports or {}
  mod.exports = exports
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local game

  exports.API = 1
  exports.Town = Town

  mod.options:define({
    { key = "house", type = "toggle", label = "HOUSE", default = true },
    { key = "cheap", type = "toggle", label = "CHEAP IMPROVEMENTS", default = false },
  })
  local function on() return mod.options:get("house") ~= false end
  exports.on = on

  -- The house is the player's (Nora sells it, pull request 3).
  local function owned() return mod.save ~= nil and mod.save:get("owned") == true end
  exports.owned = owned
  exports.Room = Room
  -- Where the door leads once the house is owned: the room, a map of the
  -- mod's own.  `nil` (the map could not be registered) keeps the door shut.
  exports.room = nil
  if mod.content and mod.content.maps then
    local ok, err = pcall(function() mod.content.maps:register(Room.ID, Room.record()) end)
    if ok then
      exports.room = { id = Room.ID, group = Room.GROUP, map = Room.MAP }
    else
      warn("the house has no room: " .. tostring(err))
    end
  end

  -- A map of the mod's own under `after` (nil: not registered): its
  -- { id, group, map }, or nil.
  local function register(after, M, what)
    if not (after and mod.content and mod.content.maps) then return nil end
    local ok, err = pcall(function() mod.content.maps:register(M.ID, M.record()) end)
    if ok then return { id = M.ID, group = M.GROUP, map = M.MAP } end
    warn("the house has no " .. what .. ": " .. tostring(err))
    return nil
  end

  -- The basement (pull request 8): down the room's stairs.
  local Basement = require(src .. "Basement")
  exports.Basement = Basement
  exports.basement = register(exports.room, Basement, "basement")

  -- The Day-Care's basement (pull request 9): under the first, its stairs
  -- open with DAY CARE.
  local DayCareMap = require(src .. "DayCareMap")
  exports.DayCareMap = DayCareMap
  exports.daycareMap = register(exports.basement, DayCareMap, "Day-Care")

  exports.Yard, exports.Garden, exports.GardenTiles = Yard, Garden, Tiles
  -- The yard, behind the room's back door (pull request 5).  `nil` (not
  -- registered) keeps the back door a wall.
  exports.yard = nil
  if exports.room and mod.content and mod.content.maps then
    local ok, err = pcall(function() mod.content.maps:register(Yard.ID, Yard.record()) end)
    if ok then
      exports.yard = { id = Yard.ID, group = Yard.GROUP, map = Yard.MAP }
    else
      warn("the house has no yard: " .. tostring(err))
    end
  end

  -- "Today": Gleaming Clock's day counter, else the computer's date.
  local function today()
    local clock = mod.find and mod.find("gleaming_clock")
    return Day.day(clock and clock.exports or nil)
  end
  exports.today = today
  -- The mod's save, for the drivers and the debug tab (pull request 12).
  function exports.store() return mod.save end

  -- Inside the house the lot stays, whatever HOUSE says, so the way out
  -- always has a door to come out of.
  local function inside()
    local world = game and game.world
    local id = world ~= nil and world.map ~= nil and world.map.id
    return id == Room.ID or id == Basement.ID or id == Yard.ID or id == DayCareMap.ID
  end
  local function state()
    local room = exports.room
    return { on = on() or inside(), owned = owned(), room = room and room.id,
      roomGroup = room and room.group, roomMap = room and room.map }
  end
  local function special(name)
    local data = game and game.data
    local order = data and data.gen2Constants and data.gen2Constants.specialOrder
    for i, n in ipairs(order or {}) do if n == name then return i - 1 end end
    return nil
  end
  -- The basement (pull request 8) and the Day-Care's (pull request 9).
  local function placeBasements(data)
    if exports.basement and exports.services then
      local okB, errB = pcall(exports.services.apply, data)
      if not okB then warn("the basement is not set: " .. tostring(errB)) end
    end
    if exports.daycareMap and exports.daycare then
      local okD, errD = pcall(exports.daycare.apply, data, { basement = Basement.ID,
        basementWarp = Basement.DOWN_WARP })
      if not okD then warn("the Day-Care is not set: " .. tostring(errD)) end
    end
    -- Gleaming's dolls in both basements, the species' icons.
    local world = game and game.world
    if world and world.breedmonSpriteDef then
      local okL, errL = pcall(BasementDolls.apply, data, function(species)
        return world:breedmonSpriteDef(species)
      end)
      if not okL then warn("the basements' dolls are not set: " .. tostring(errL)) end
    end
    -- Gleaming's posters, plants, crib and rug (src/BasementDecor.lua).
    local okP, errP = pcall(function()
      local tilesets = data.gen2Tilesets or {}
      local okT, TileAttrs = pcall(require, "src.world.gen2.TileAttrs")
      local ids = BasementDecor.register(tilesets[BasementDecor.TILESET], tilesets[BasementDecor.FROM],
        okT and TileAttrs or nil)
      for _, id in ipairs({ Basement.ID, DayCareMap.ID }) do
        BasementDecor.paint(data.gen2Maps and data.gen2Maps[id], ids)
      end
    end)
    if not okP then warn("the basements' posters are not set: " .. tostring(errP)) end
  end
  local function place()
    local data = game and game.data
    if not data then return false end
    local ok, res = pcall(Town.apply, data, state())
    if not ok then warn("the house is not on the town: " .. tostring(res)) return false end
    if res == false then warn("Cherrygrove is not the map the house was planned on: left alone") end
    local town = data.gen2Maps and data.gen2Maps[Town.MAP]
    local decor = exports.decor
    local okRoom, err = pcall(Room.apply, data, { townWarp = Town.warpIndex(town), special = special,
      basement = exports.basement and Basement.ID, record = exports.has ~= nil and exports.has("record"),
      tileset = decor and decor.tileset(), decor = decor and decor.layoutFor, yard = exports.yard })
    if not okRoom then warn("the room is not furnished: " .. tostring(err)) end
    placeBasements(data)
    if exports.yard then
      local room = exports.room
      local back = Room.backWarp(data.gen2Maps and data.gen2Maps[Room.ID]) or Room.BACK_WARP
      local okYard, errYard = pcall(Yard.apply, data, { room = room.id, roomGroup = room.group, roomMap = room.map,
        roomWarp = back, looks = Garden.looks(mod.save, today()),
        gardener = Garden.gardenerDay(mod.save) ~= nil, pen = exports.penTalk ~= nil,
        visitors = exports.penTalk and game and exports.penTalk.visitors(game.world) or nil,
        lot = exports.lotTalk and game and exports.lotTalk.objects(game.world) or nil })
      if not okYard then warn("the yard is not laid out: " .. tostring(errYard)) end
    end
    return res
  end
  -- Puts the lot as the state says now and redraws the town if the player
  -- is on it (or beside it).
  local function refresh()
    if not place() then return end
    local world = game and game.world
    if world and world.map and world.refreshMapImages then pcall(world.refreshMapImages, world) end
  end
  exports.refresh = refresh
  function exports.setOwned(v)
    if mod.save then mod.save:set("owned", v and true or nil) end
    refresh()
  end

  -- The garden's tiles (src/GardenTiles.lua): their palettes in the Johto
  -- tileset, and the sheet the game draws Johto's maps from repainted with
  -- them each time the game makes it (once per tileset and roof colours).
  local function tilesInstall()
    local data = game and game.data
    local ts = data and data.gen2Tilesets and data.gen2Tilesets[Yard.TILESET]
    if ts then Tiles.install(ts) end
  end
  local painted = setmetatable({}, { __mode = "k" })
  local okAtlas, WorldAtlas = pcall(require, "src.world.gen2.World")
  if okAtlas and type(WorldAtlas) == "table" and type(WorldAtlas.atlasFor) == "function" then
    -- The sheet `atlas` swapped for `paint()`'s (once; a failure keeps the
    -- game's and says `what` is not drawn).
    local function swap(self, atlas, tileset, what, paint)
      local ok, new = pcall(paint)
      if not ok then
        painted[atlas] = true
        warn(what .. " not drawn: " .. tostring(new))
        return atlas, tileset
      end
      painted[new] = true
      for k, v in pairs(self.atlasCache or {}) do
        if v == atlas then self.atlasCache[k] = new end
      end
      return new, tileset
    end
    local function roomData()
      local rooms = game and game.data and game.data.gen2Tilesets
      local room = rooms and rooms[BasementDecor.FROM]
      return require("src.render.Assets").imageData(room.image)
    end
    Patch.wrap(WorldAtlas, "atlasFor", "gleaming_house.tiles", function(original, self, mapDef, ...)
      local atlas, tileset = original(self, mapDef, ...)
      if not (atlas and mapDef) or painted[atlas] then return atlas, tileset end
      local per = tileset and tileset.tilesPerRow
      -- The basements' posters (src/BasementDecor.lua).
      if mapDef.tileset == BasementDecor.TILESET and tileset and tileset.gleamingHouseBasementCopies then
        return swap(self, atlas, tileset, "the basements' posters are", function()
          return BasementDecor.repaint(atlas, roomData(), tileset.gleamingHouseBasementCopies, per)
        end)
      end
      -- The desk's top arm (src/DeskArt.lua).
      if mapDef.tileset == DeskArt.TILESET then
        if tileset then DeskArt.install(tileset) end
        return swap(self, atlas, tileset, "the desk's arm is", function() return DeskArt.repaint(atlas, per) end)
      end
      if mapDef.tileset ~= Yard.TILESET then return atlas, tileset end
      return swap(self, atlas, tileset, "the garden's tiles are", function() return Tiles.repaint(atlas, per) end)
    end)
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    tilesInstall()
    place()
  end)
  -- Before a map is built: the save may have changed (CONTINUE, a new game).
  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    Patch.wrap(World, "setMap", "gleaming_house.town", function(original, self, mapId, ...)
      if game and self == game.world then
        -- The gardener's rounds start the first time the yard is entered
        -- with him hired.
        if mapId == Yard.ID then
          Garden.gardenerDay(mod.save, today())
          if exports.penTalk then pcall(exports.penTalk.update) end
        end
        place()
      end
      local a, b, c = original(self, mapId, ...)
      -- A map once built keeps its blocks: the field is put as the save
      -- says on the map itself.
      if game and self == game.world and mapId == Yard.ID and exports.yardTalk then
        pcall(exports.yardTalk.redraw)
      end
      return a, b, c
    end)
  end
  -- The bed: Gleaming Clock's "Sleep until..." follows the rest when that
  -- mod is there.
  if mod.commands then
    mod.commands:register(Room.HAS_CLOCK, function(ctx)
      local vm = ctx and ctx.vm
      local scripts = game and game.data and game.data.gen2Scripts
      if vm then vm.scriptVar = (scripts and scripts[Room.CLOCK_BED]) and 1 or 0 end
      return nil
    end)
  end
  mod.events:on("mod.options_changed", function(payload)
    if payload and payload.mod == "gleaming_house" and payload.key == "house" then refresh() end
  end)

  -- The decorations (pull request 4): the room's furniture, the mode from
  -- the table's DECORATE and from the PC's DECORATION row in the house.
  local DecorRoom = require(src .. "DecorRoom")
  exports.Decor = require(src .. "Decor")
  exports.Catalogue = require(src .. "Catalogue")
  exports.decor = DecorRoom.install(mod, { Room = Room, game = function() return game end, place = place })
  if mod.commands then
    mod.commands:register(Room.DECORATE, function(ctx)
      local vm = ctx and ctx.vm
      if not vm then return nil end
      local okS, Specials = pcall(require, "src.script.gen2.Specials")
      if not (okS and Specials.shared and Specials.shared.block) then return nil end
      Specials.shared.block(vm, function(done) exports.decor.open(function() done(true) end) end)
      return nil
    end)
    -- The table's menu: 1 DECORATE, 2 GUEST BOOK, 3 TROPHIES, 0 CANCEL (or B).
    mod.commands:register(Room.TABLE_MENU, function(ctx)
      local vm = ctx and ctx.vm
      if not vm then return nil end
      local okS, Specials = pcall(require, "src.script.gen2.Specials")
      if not (okS and Specials.shared and Specials.shared.block and game and game.stack) then
        vm.scriptVar = 0
        return nil
      end
      local ListBox = require(src .. "ListBox")
      local text = "Your own table."
      vm.scriptVar = Specials.shared.block(vm, function(done)
        local TextBox = require("src.render.TextBox")
        local box = TextBox.new(game, text, nil, { instant = true, stay = {} })
        game.stack:push(box)
        if game.world then game.world.lastText = text end
        game.stack:push(ListBox.new(game, { labels = { "DECORATE", "GUEST BOOK", "TROPHIES", "CANCEL" },
          onDone = function(index)
            if game.stack:top() == box then game.stack:pop() end
            done((index >= 1 and index <= 3) and index or 0)
          end }))
      end) or 0
      return nil
    end)
  end
  local okScreens, Screens = pcall(require, "src.ui.Screens")
  if okScreens and type(Screens) == "table" then
    Patch.wrap(Screens, "push", "gleaming_house.decor", function(original, g, id, opts, ...)
      if id == "Gen2DecorationMenu" and inside() and g == game then
        local below = {}
        for i = #g.stack.states, 1, -1 do
          local s = g.stack.states[i]
          if s == g.overworld then break end
          below[#below + 1] = s
        end
        local onDone = opts and opts.onDone
        exports.decor.open(function(changed) if onDone then onDone(changed) end end, below, true)
        return g.stack:top()
      end
      return original(g, id, opts, ...)
    end)
  end

  -- Nora, the advisor and the upgrades (pull request 3).
  local Upgrades = require(src .. "Upgrades")
  exports.Upgrades = Upgrades
  -- Nora and the advisor in Gleaming's Lady (src/LadySprite.lua): the
  -- sheet drawn when the engine first loads it, the records and palettes
  -- on the game's data when it is ready.
  local LadySprite = require(src .. "LadySprite")
  exports.LadySprite = LadySprite
  LadySprite.install(require("src.render.Assets"), function(...) return love.image.newImageData(...) end)
  mod.events:on("game.ready", function(payload)
    local g = payload and payload.game or game
    if g and g.data then pcall(LadySprite.apply, g.data) end
  end)
  exports.Agent = require(src .. "Agent")
  exports.Desk = require(src .. "Desk")
  exports.nora = require(src .. "Nora").install(mod, {
    Patch = Patch, on = on, owned = owned, setOwned = exports.setOwned,
    game = function() return game end,
  })
  -- Her number and her calls (pull request 11).
  exports.Phone = require(src .. "Phone")
  exports.phone = require(src .. "NoraPhone").install(mod, {
    Patch = Patch, on = on, progress = exports.nora.progress, today = today,
    game = function() return game end,
  })
  require(src .. "Nora").phone = function(vm, again) return exports.phone.number(vm, again) end
  -- The basement's services (pull request 8).
  exports.services = require(src .. "Services").install(mod, {
    Patch = Patch, Basement = Basement, Upgrades = Upgrades, Room = Room, roomWarp = Room.STAIRS_WARP,
    game = function() return game end,
    daycare = function() return exports.daycareMap and DayCareMap.ID or nil end,
    pay = function() return require(src .. "Nora").pay(mod) end,
    find = function(id)
      local m = mod.find and mod.find(id)
      return m and m.exports or nil
    end,
  })
  -- The TM man, the Tutor Master and the trainer (pull request 9).
  exports.TmCounter = require(src .. "TmCounter")
  exports.Trainer = require(src .. "Trainer")
  exports.counters = require(src .. "Counters").install(mod, {
    game = function() return game end, services = exports.services,
    pay = function() return require(src .. "Nora").pay(mod) end,
    find = function(id)
      local m = mod.find and mod.find(id)
      return m and m.exports or nil
    end,
    kit = function()
      local m = mod.find and mod.find("gleaming_ui")
      return m and m.exports or nil
    end,
  })
  -- The Day-Care two floors down (pull request 9).
  exports.DayCare = require(src .. "DayCare")
  exports.daycare = require(src .. "DayCare").install(mod, {
    Patch = Patch, owned = owned, refresh = refresh,
    has = function(k) return Upgrades.has(mod.save, k) end,
    game = function() return game end,
    find = function(id)
      local m = mod.find and mod.find(id)
      return m and m.exports or nil
    end,
  })
  exports.Dummy = require(src .. "Dummy")
  exports.Shop = require(src .. "Shop")
  exports.Songs = require(src .. "Songs")
  -- The garden's talks (pull request 5).
  exports.yardTalk = require(src .. "YardTalk").install(mod, { game = function() return game end,
    today = today })
  -- The lot (pull request 7).
  exports.Lot = require(src .. "Lot")
  exports.lotTalk = require(src .. "LotTalk").install(mod, { game = function() return game end, today = today })
  -- The pen and the honey tree (pull request 6).
  exports.Pen = require(src .. "Pen")
  exports.penTalk = require(src .. "PenTalk").install(mod, { game = function() return game end,
    today = today, has = function(k) return exports.has ~= nil and exports.has(k) end,
    ivs = function()
      local m = mod.find and mod.find("gleaming_ivs")
      return m and m.exports or nil
    end,
    kit = function()
      local m = mod.find and mod.find("gleaming_ui")
      return m and m.exports or nil
    end,
    abilities = function() return (mod.find and mod.find("gleaming_abilities")) ~= nil end })

  -- The visitors and the guest book (pull request 10).
  exports.Visitors = require(src .. "Visitors")
  exports.guests = require(src .. "Guests").install(mod, {
    Patch = Patch, Room = Room, on = on, owned = owned,
    game = function() return game end,
  })
  -- The trophy case (pull request 11): from the table's TROPHIES and from
  -- the case itself.
  exports.Trophies = require(src .. "Trophies")
  exports.trophies = require(src .. "TrophyRoom").install(mod, { Room = Room, game = function() return game end })

  -- Whether an upgrade is bought, for the services' own pull requests.
  function exports.has(key) return Upgrades.has(mod.save, key) end
  -- Marks one bought (or not, `yes` false): the debug tab's (pull request 12).
  function exports.markUpgrade(key, yes)
    local done = Upgrades.mark(mod.save, key, yes)
    pcall(refresh)
    return done
  end

  -- The debug tab (pull request 12), when gleaming_debug is installed.
  local links = {
    Upgrades = Upgrades, owned = owned, setOwned = exports.setOwned, has = exports.has, mark = exports.markUpgrade,
    warpRoom = function()
      local w = game and game.world
      if not (w and w.warpToMapId and exports.room) then return end
      if game.stack and game.stack.clear then game.stack:clear() end
      w:warpToMapId(Room.ID, Room.DOOR[1].x, Room.DOOR[1].y - 1, "up")
    end,
    penCount = function() return #exports.Pen.record(mod.save).visitors end,
    arrival = function() return exports.penTalk.arrival() end,
    monName = function(species)
      local def = game and game.data and game.data.pokemon and game.data.pokemon[species]
      return def and def.name or tostring(species)
    end,
    visitor = function() return exports.guests.visit() end,
    pool = function() return exports.guests.pool() end,
    setVisitor = function(key)
      exports.guests.setVisitor(key)
      pcall(refresh)
    end,
    nameOf = function(key) return exports.guests.nameOf(key) or tostring(key) end,
    dayCare = function() return exports.daycare.summary() end,
    steps = function(n) return exports.daycare.steps(n) end,
  }
  exports.links = links
  mod.events:on("game.ready", function()
    local m = mod.find and mod.find("gleaming_debug")
    local debug = m and m.exports
    if debug and debug.addPage then require(src .. "Debug").register(debug, links) end
  end)
end
