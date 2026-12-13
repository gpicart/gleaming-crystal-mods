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
--     `upgrades`, src/Upgrades.lua).
--   * the visitors and the guest book (src/Guests.lua, src/Visitors.lua):
--     one visitor a day in the room, gifts or a battle; the table opens the
--     guest book (save keys `visitor`, `lastVisitor`, `guests`).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")
  local Town = require(src .. "Town")
  local Room = require(src .. "Room")
  local Yard = require(src .. "Yard")
  local Garden = require(src .. "Garden")
  local Tiles = require(src .. "GardenTiles")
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
    return id == Room.ID or id == Yard.ID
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
  local function place()
    local data = game and game.data
    if not data then return false end
    local ok, res = pcall(Town.apply, data, state())
    if not ok then warn("the house is not on the town: " .. tostring(res)) return false end
    if res == false then warn("Cherrygrove is not the map the house was planned on: left alone") end
    local town = data.gen2Maps and data.gen2Maps[Town.MAP]
    local okRoom, err = pcall(Room.apply, data, { townWarp = Town.warpIndex(town), special = special,
      yard = exports.yard })
    if not okRoom then warn("the room is not furnished: " .. tostring(err)) end
    if exports.yard then
      local room = exports.room
      local back = Room.backWarp(data.gen2Maps and data.gen2Maps[Room.ID]) or Room.BACK_WARP
      local okYard, errYard = pcall(Yard.apply, data, { room = room.id, roomGroup = room.group, roomMap = room.map,
        roomWarp = back, looks = Garden.looks(mod.save, today()),
        gardener = Garden.gardenerDay(mod.save) ~= nil })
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
    Patch.wrap(WorldAtlas, "atlasFor", "gleaming_house.tiles", function(original, self, mapDef, ...)
      local atlas, tileset = original(self, mapDef, ...)
      if not (atlas and mapDef and mapDef.tileset == Yard.TILESET) or painted[atlas] then return atlas, tileset end
      local ok, new = pcall(Tiles.repaint, atlas, tileset and tileset.tilesPerRow)
      if not ok then
        painted[atlas] = true
        warn("the garden's tiles are not drawn: " .. tostring(new))
        return atlas, tileset
      end
      painted[new] = true
      for k, v in pairs(self.atlasCache or {}) do
        if v == atlas then self.atlasCache[k] = new end
      end
      return new, tileset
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
        if mapId == Yard.ID then Garden.gardenerDay(mod.save, today()) end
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

  -- Nora, the advisor and the upgrades (pull request 3).
  local Upgrades = require(src .. "Upgrades")
  exports.Upgrades = Upgrades
  exports.Agent = require(src .. "Agent")
  exports.Desk = require(src .. "Desk")
  exports.nora = require(src .. "Nora").install(mod, {
    Patch = Patch, on = on, owned = owned, setOwned = exports.setOwned,
    game = function() return game end,
  })
  -- The garden's talks (pull request 5).
  exports.yardTalk = require(src .. "YardTalk").install(mod, { game = function() return game end,
    today = today })

  -- The visitors and the guest book (pull request 10).
  exports.Visitors = require(src .. "Visitors")
  exports.guests = require(src .. "Guests").install(mod, {
    Patch = Patch, Room = Room, on = on, owned = owned,
    game = function() return game end,
  })
  -- Whether an upgrade is bought, for the services' own pull requests.
  function exports.has(key) return Upgrades.has(mod.save, key) end
  -- Marks one bought (or not, `yes` false): the debug tab's (pull request 12).
  function exports.markUpgrade(key, yes) return Upgrades.mark(mod.save, key, yes) end
end
