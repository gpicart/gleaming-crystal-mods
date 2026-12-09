-- The Pokedex drawn as Gleaming Crystal's (docs/dev/dex-dexnav-box-plan.md,
-- gleaming_dex PR 1): the engine's PokedexMenu keeps all of its input and
-- its model (the three orders, the cursor, the search, the option screen,
-- the Unown dex); its draw step (PokedexMenu:drawPanel) on the list builds
-- the view (src/Dex.lua) and draws it with gleaming_ui's kit
-- (src/ListView.lua).  The other screens (the entry, the area, the option
-- and search screens, the Unown dex) stay Crystal's until their own pull
-- requests.
--
-- POKEDEX CRYSTAL (`on()` false) gives the engine's screen back at once.
--
-- The icons are Crystal's own (the party menu's drawIcon, its frame; the
-- picked row's icon moves as in the party); the card's picture is the
-- dex's own (PokedexMenu:drawPic: Unown's first letter seen, the
-- species' colours).
local here = (...):gsub("Screen$", "")
local Dex = require(here .. "Dex")
local ListView = require(here .. "ListView")

local Screen = {}

Screen.TAG = "gleaming_dex.screen"
-- How many times the screen was drawn (the driver's count: a mod's
-- love.graphics is its own copy).
Screen.drawn = 0
-- The last view drawn, for the driver.
Screen.last = nil

-- A stand-in party menu that only draws icons: the engine's PartyMenu
-- methods over the dex's data (icons, palettes), one per dex menu.
function Screen.iconHost(menu)
  local host = menu.gleamingIconHost
  if host then return host end
  local PartyMenu = require("src.ui.gen2.PartyMenu")
  local data = menu.game and menu.game.data or {}
  host = setmetatable({
    game = menu.game, icons = data.gen2Icons, palettes = data.gen2Palettes, pokemon = data.pokemon,
    clock = 0, iconCache = {},
  }, { __index = PartyMenu })
  menu.gleamingIconHost = host
  return host
end

function Screen.drawIcon(menu, d)
  local host = Screen.iconHost(menu)
  local clock = host.clock
  if not d.picked then host.clock = 0 end
  host:drawIcon({ species = d.species, hp = 1, maxHp = 1 }, d.x, d.y)
  host.clock = clock
end

-- The question mark of a species not seen, in grey on the card's white
-- (Crystal's is green on green).  The picture is drawn in shade 3 on
-- shade 4, so shade 4 is the paper.
Screen.QUESTION = { { 255, 255, 255 }, { 200, 208, 220 }, { 168, 172, 184 }, { 255, 255, 255 } }

-- The card's picture: the dex's own drawPic at the box's corner.
function Screen.drawPic(menu, d)
  local G = love.graphics
  G.push()
  G.translate(d.x, d.y)
  if d.seen then
    menu:drawPic({ species = d.species, seen = true }, 0, 0, true)
  else
    local image = menu:questionMark()
    if image then
      local GbcPalette = require("src.render.GbcPalette")
      local iw, ih = image:getDimensions()
      local function body() G.draw(image, math.floor((56 - iw) / 2), math.floor((56 - ih) / 2)) end
      G.setColor(1, 1, 1, 1)
      if GbcPalette.available() then GbcPalette.with(Screen.QUESTION, body) else body() end
    end
  end
  G.pop()
  G.setColor(1, 1, 1, 1)
end

-- The whole list screen, in place of the engine's.
function Screen.drawList(kit, menu)
  local view = Dex.listView(menu)
  local list = ListView.layout(kit, view)
  local host = Screen.iconHost(menu)
  host.clock = host.clock + 1
  kit.Draw.list(list, {
    icon = function(d) Screen.drawIcon(menu, d) end,
    pic = function(d) Screen.drawPic(menu, d) end,
  })
  love.graphics.setColor(1, 1, 1, 1)
  Screen.drawn = Screen.drawn + 1
  Screen.last = { view = view, list = list }
end

-- The patch.  `kit` is gleaming_ui's exports, `on()` whether POKEDEX is
-- GLEAMING now.  An error while drawing logs once and falls back to the
-- engine's screen for the rest of the session.
function Screen.install(Patch, PokedexMenu, kit, on, log)
  local failed = false
  Patch.wrap(PokedexMenu, "drawPanel", Screen.TAG, function(original, self, ...)
    if failed or not on() or (self.view or "list") ~= "list" then return original(self, ...) end
    local ok, err = pcall(Screen.drawList, kit, self)
    if ok then return end
    failed = true
    if log then log("pokedex: the list failed, Crystal's drawn: %s", tostring(err)) end
    love.graphics.setColor(1, 1, 1, 1)
    return original(self, ...)
  end)
end

return Screen
