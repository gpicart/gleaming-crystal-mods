-- Gleaming Pokegear: Gleaming Crystal's Pokegear for Pokemon Crystal
-- (docs/dev/ui-plan.md, gleaming_pokegear).
--
-- PR 1: the Pokegear as an app.  A dark title bar takes the place of
-- Crystal's icon strip and its arrow (src/Apps.lua), and the clock card is
-- the gear's home (src/Home.lua): the sky of the time of day, a bar of the
-- day's hours, the clock, and a dock with the apps the player owns (map,
-- phone, radio) that left, right and A open; B on an app comes back home
-- (src/Gear.lua).  POKEGEAR GLEAMING (the default) or CRYSTAL, on the mod's
-- own page under START > MODS, read every frame.
--
-- PR 2: the phone as a card (src/Phone.lua, src/PhoneView.lua,
-- src/PhoneBook.lua): the numbers held with their sprites, class, place and
-- marks, SELECT for a number's card.
--
-- PR 3: the map with a free cursor (src/Map.lua, src/MapView.lua,
-- src/MapCells.lua): a square at a time, every road, town and place named
-- in a bar under the map, START for the next place on a shared square;
-- MAP GLEAMING draws the map anew from Crystal's geography (src/MapArt.lua).
--
-- PR 4: the radio's dial (src/Radio.lua, src/RadioView.lua): a dot for each
-- station heard here, up and down from station to station, down from the
-- lowest turns it off.
--
-- EXTRA STATIONS ON (src/Stations.lua, src/Playlists.lua): Chill Channel
-- (11.5) and Battle Channel (14.5) play Crystal's calm and battle themes in
-- a shuffled list; works with either look and without gleaming_ui.
--
-- The Fly map and the town map on the wall (docs/dev/screens-rest-plan.md,
-- PR 7; src/FlyMap.lua, src/FlyView.lua): the map card's drawing under a
-- "Fly" or "Town Map" bar, a ring on each place Fly can reach; FLY MAP
-- GLEAMING or CRYSTAL.  Crystal's keys.
--
-- PR 5: the debug menu's Pokegear tab, with gleaming_debug installed
-- (src/Debug.lua).
--
-- The phone's rules (src/Book.lua): PHONE BOOK NO LIMIT (every contact
-- fits, Crystal keeps ten) and PHONE OFFERS KEEP (rematches and kept items
-- wait past midnight).  Both work with either look and without gleaming_ui.
--
-- Needs gleaming_ui: the home is drawn with its kit (the card, the small
-- font, the draw list).
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Gear = require(src .. "Gear")
  local Patch = require(src .. "Patch")
  local Book = require(src .. "Book")
  local Stations = require(src .. "Stations")

  mod.options:define({
    { key = "gear", type = "choice", label = "POKEGEAR", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "map", type = "choice", label = "MAP", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "fly", type = "choice", label = "FLY MAP", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "book", type = "choice", label = "PHONE BOOK", default = "nolimit",
      choices = { { "NO LIMIT", "nolimit" }, { ORIGINAL, "crystal" } } },
    { key = "offers", type = "choice", label = "PHONE OFFERS", default = "keep",
      choices = { { "KEEP", "keep" }, { "DAILY", "daily" } } },
    { key = "stations", type = "choice", label = "EXTRA STATIONS", default = "on",
      choices = { { "ON", "on" }, { "OFF", "off" } } },
  })
  local function on() return mod.options:get("gear") ~= "crystal" end
  local function artOn() return mod.options:get("map") ~= "crystal" end
  local function flyOn() return mod.options:get("fly") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  exports.artOn = artOn
  exports.flyOn = flyOn
  exports.installed = false
  -- What the driver reads (a mod's love.graphics is its own copy).
  exports.drawn = function() return Gear.drawn end
  exports.phoneDrawn = function() return Gear.Phone.drawn or 0 end
  -- The battle pic a number's card shows ({ image, colors, trueColor }), or nil.
  exports.phonePic = function(game, id)
    return Gear.Phone.trainerPic and Gear.Phone.trainerPic({ game = game }, id) or nil
  end
  exports.mapDrawn = function() return Gear.Map.drawn or 0 end
  exports.Map = function() return Gear.Map end
  exports.radioDrawn = function() return Gear.Radio.drawn or 0 end
  exports.flyDrawn = function() return Gear.FlyMap.drawn or 0 end
  exports.FlyMap = function() return Gear.FlyMap end
  exports.failed = function() return Gear.failed end
  -- Another mod's app on the dock (Gleaming Agenda's): `def` = { id, name,
  -- colour = { r, g, b }, rows (sixteen of sixteen, '#' white),
  -- update(gear, input), draw(gear, ctx) }.  The mod adds its card to the
  -- engine's gear (Pokegear.visibleCards) itself; here it gets a button on
  -- the dock and the bar, right from the radio, and B back home.  `draw`
  -- draws all but the bar's left 64 pixels; ctx.text(entry) prints game-font
  -- text for a draw list.  Answers true once added.
  exports.addApp = function(def) return Gear.addApp(def) end
  -- Whether the apps are drawn by this mod now (POKEGEAR GLEAMING, drawing
  -- not failed): when false, the other mod draws its card on Crystal's.
  exports.appsOn = function() return exports.installed and on() and not Gear.failed end
  -- The map's own drawing for another mod (Gleaming Dex's Area): the
  -- region's 144 x 112 picture, drawn at (8, 24) over Crystal's tilemap
  -- (columns 1-18, rows 3-16), or nil with MAP CRYSTAL or before install.
  -- `data` is the game's data (game.data).
  exports.mapArt = function(region, data)
    if not (exports.installed and artOn() and Gear.Map and Gear.Map.art and data) then return nil end
    local host = exports.mapArtHost
    if not host or host.data ~= data then
      local gfx = data.gen2MenuGfx and data.gen2MenuGfx.pokegear
      if not gfx then return nil end
      host = setmetatable({ data = data, gfx = gfx, landmarks = data.gen2Landmarks },
        { __index = require("src.ui.gen2.Pokegear") })
      exports.mapArtHost = host
    end
    local ok, image = pcall(Gear.Map.art, host, region)
    return ok and image or nil
  end

  local function unlimited() return mod.options:get("book") ~= "crystal" end
  local function keep() return mod.options:get("offers") ~= "daily" end
  exports.unlimited = unlimited
  exports.keepsOffers = keep
  exports.Book = Book
  local function extraStations() return mod.options:get("stations") ~= "off" end
  exports.extraStations = extraStations
  exports.Stations = Stations
  -- The stations' hook goes in at load, like every mod's hooks.
  exports.stationsInstalled = Stations.install(Patch, {
    Pokegear = require("src.ui.gen2.Pokegear"),
    Music = require("src.core.Music"),
  }, mod, extraStations, log)

  mod.events:on("game.ready", function()
    if not exports.bookInstalled then
      Book.install(Patch, {
        Phone = require("src.core.gen2.Phone"),
        Apricorns = require("src.core.gen2.Apricorns"),
        EngineFlags = require("src.core.gen2.EngineFlags"),
      }, unlimited, keep)
      exports.bookInstalled = true
    end
    Stations.state.game = mod.game
    -- The debug menu's Pokegear tab, only when gleaming_debug, a development
    -- tool, is installed.  Asked when the game is ready, when every mod has run.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage and not exports.debugRegistered then
      require(src .. "Debug").register(debug.exports, { Stations = Stations })
      exports.debugRegistered = true
    end
    -- By now gleaming_ui (a dependency) has loaded and exported its kit.
    if exports.installed then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.SmallFont) then
      log("gleaming_ui's kit is missing: Crystal's Pokegear stays")
      return
    end
    exports.installed = Gear.install(Patch, {
      Pokegear = require("src.ui.gen2.Pokegear"),
      Chrome = require("src.ui.gen2.Chrome"),
      Clock = require("src.core.gen2.Clock"),
      Phone = require("src.core.gen2.Phone"),
      SpriteRenderer = require("src.render.SpriteRenderer"),
      Palettes = require("src.world.gen2.Palettes"),
      EngineFlags = require("src.core.gen2.EngineFlags"),
      Assets = require("src.render.Assets"),
      GbcPalette = require("src.render.GbcPalette"),
      BattleState = require("src.ui.gen2.BattleState"),
      FieldMoves = require("src.world.gen2.FieldMoves"),
    }, kit, on, log, artOn, flyOn)
    log("the Pokegear as an app: the bar and the clock home with its dock")
  end)
end
