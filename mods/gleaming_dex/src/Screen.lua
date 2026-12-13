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
local Entry = require(here .. "Entry")
local EntryView = require(here .. "EntryView")
local MenuView = require(here .. "MenuView")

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

-- The footprint's colours: Crystal's sheet has the print in shade 1 on
-- shade 4, so shade 1 is the ink and shade 4 the page's white.
Screen.FOOTPRINT = { { 24, 24, 32 }, { 120, 128, 144 }, { 200, 208, 220 }, { 255, 255, 255 } }

-- The footprint at (x, y): the dex's own (PokedexMenu:drawFootprint),
-- through a stand-in whose palette is the page's.
function Screen.drawFootprint(menu, d)
  local G = love.graphics
  local host = menu.gleamingFootHost
  if not host then
    host = setmetatable({ gfx = setmetatable({ palette = Screen.FOOTPRINT }, { __index = menu.gfx }) },
      { __index = menu })
    menu.gleamingFootHost = host
  end
  G.push()
  G.translate(d.x, d.y)
  host:drawFootprint(d.species, 0, 0)
  G.pop()
  G.setColor(1, 1, 1, 1)
end

-- What the entry's view needs from the engine and the kit.
function Screen.entryOpts(kit, menu)
  local Nests = require("src.core.gen2.Nests")
  local HallOfFame = require("src.core.gen2.HallOfFame")
  local save = menu.game and menu.game.save or menu.save
  local data = menu.data or (menu.game and menu.game.data) or {}
  local seen = save and save.pokedex and save.pokedex.seen or {}
  return {
    width = kit.SmallFont.width, textW = EntryView.TEXT_W,
    nests = function(species, region) return Nests.find(menu.data, species, region, save) end,
    canKanto = HallOfFame.hasEntered(save),
    seen = function(species) return seen[species] == true end,
    itemName = function(id)
      local def = data.items and data.items[id]
      return Dex.mixedCase(def and def.name or id)
    end,
    evYield = Screen.evYield,
    abilities = Screen.abilities,
    data = data,
    categoryOf = Screen.categoryOf,
    has = Screen.unlocks(),
    partyLevel = Screen.partyLevel(save),
    lineMoves = Screen.lineMoves,
  }
end

-- Gleaming Unlocks' `has(id)`, or nil without it (main.lua sets the getter).
Screen.unlocks = function() return nil end

-- The highest level in the party (eggs left out): the Moves tab's limit
-- without Gleaming Unlocks' MOVE CHIP.
function Screen.partyLevel(save)
  local best = 1
  for _, mon in ipairs(type(save) == "table" and save.party or {}) do
    if type(mon) == "table" and not mon.isEgg then best = math.max(best, tonumber(mon.level) or 1) end
  end
  return best
end

local function ctxOf(menu)
  return {
    icon = function(d) Screen.drawIcon(menu, d) end,
    pic = function(d) Screen.drawPic(menu, d) end,
    footprint = function(d) Screen.drawFootprint(menu, d) end,
  }
end

-- The entry's Info page, in place of the engine's entry (both pages of the
-- new entry after a catch are this one).
function Screen.drawEntry(kit, menu)
  local view = Entry.view(menu, Screen.entryOpts(kit, menu))
  if not view then return end
  local list = EntryView.info(kit, view)
  Screen.iconHost(menu).clock = Screen.iconHost(menu).clock + 1
  kit.Draw.list(list, ctxOf(menu))
  love.graphics.setColor(1, 1, 1, 1)
  Screen.entryDrawn = Screen.entryDrawn + 1
  Screen.last = { view = view, list = list }
end

-- Stats and Bio: this mod's own pages (EntryView.stats / EntryView.bio).
function Screen.drawPage(kit, menu, page)
  local view = Entry.view(menu, Screen.entryOpts(kit, menu))
  if not view then return end
  local list = EntryView.PAGES[page](kit, view)
  Screen.iconHost(menu).clock = Screen.iconHost(menu).clock + 1
  kit.Draw.list(list, ctxOf(menu))
  love.graphics.setColor(1, 1, 1, 1)
  Screen.entryDrawn = Screen.entryDrawn + 1
  Screen.last = { view = view, list = list }
end

function Screen.drawStats(kit, menu) return Screen.drawPage(kit, menu, "stats") end
function Screen.drawBio(kit, menu) return Screen.drawPage(kit, menu, "bio") end
function Screen.drawMoves(kit, menu) return Screen.drawPage(kit, menu, "moves") end

-- The option screen, the search and the Unown dex: the engine's model,
-- this mod's look (src/MenuView.lua).
local function drawMenu(kit, menu, list, view)
  kit.Draw.list(list, {
    unown = function(d)
      love.graphics.push()
      love.graphics.translate(d.x, d.y)
      menu:drawUnownPic(d.letter, 0, 0)
      love.graphics.pop()
      love.graphics.setColor(1, 1, 1, 1)
    end,
  })
  love.graphics.setColor(1, 1, 1, 1)
  Screen.menuDrawn = Screen.menuDrawn + 1
  Screen.last = { view = view, list = list }
end

function Screen.drawOption(kit, menu)
  local view = MenuView.optionView(menu)
  drawMenu(kit, menu, MenuView.option(kit, view), view)
end

function Screen.drawSearch(kit, menu)
  local view = MenuView.searchView(menu, menu.SEARCH_TYPES)
  drawMenu(kit, menu, MenuView.search(kit, view), view)
end

function Screen.drawUnown(kit, menu)
  local Unown = require("src.core.gen2.Unown")
  local view = MenuView.unownView(menu, menu:unownDex(), Unown.word)
  drawMenu(kit, menu, MenuView.unown(kit, view), view)
end

Screen.menuDrawn = 0

-- The Area page: Crystal's map and its blinking nests, the frame over it.
function Screen.drawArea(kit, menu)
  local Nests = require("src.core.gen2.Nests")
  local opts = Screen.entryOpts(kit, menu)
  local view = Entry.view(menu, opts)
  if not view then return end
  -- Gleaming Pokegear's own drawing of the map (MAP GLEAMING) in place of
  -- Crystal's inside, on the bar's navy; the nests keep Crystal's places.
  local art = Screen.mapArt and Screen.mapArt(view.region, menu.data)
  if art then
    local navy = kit.Palette.COL.bar
    love.graphics.setColor(navy[1] / 255, navy[2] / 255, navy[3] / 255, 1)
    love.graphics.rectangle("fill", 0, 0, EntryView.W, EntryView.H)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(art, Screen.ART_X, Screen.ART_Y)
  else
    local maps = menu.mapGfx and menu.mapGfx.maps
    local cells = maps and maps[view.region]
    if cells then menu:drawTilemap(cells) end
  end
  Screen.artDrawn = art ~= nil
  if ((menu.areaBlink or 0) % 32) < 16 then
    for _, index in ipairs(opts.nests(view.species, view.region) or {}) do
      local mark = Nests.landmark(menu.data, index)
      if mark and mark.x and mark.y then menu:drawNestIcon(mark.x - 4, mark.y - 4) end
    end
  end
  local list = EntryView.area(kit, view)
  kit.Draw.list(list, ctxOf(menu))
  love.graphics.setColor(1, 1, 1, 1)
  Screen.entryDrawn = Screen.entryDrawn + 1
  Screen.last = { view = view, list = list }
end

-- The entry's keys while it is GLEAMING: left and right go round the tabs
-- (Stats and Bio only once caught), up and down go to the seen species
-- before and after on the list, A cries on Info, shows the next ability on
-- Stats and the next evolutions on Bio, SELECT changes the region on Area
-- (once the Hall of Fame is entered), B goes back to the list.  Returns
-- true when it handled the frame.  The new entry after a catch keeps the
-- engine's keys.
local KEYS = { "right", "left", "up", "down", "b", "a", "select" }

-- The views the entry's keys are this mod's on.
Screen.ENTRY_VIEWS = {
  entry = true, area = true, gleaming_stats = true, gleaming_bio = true, gleaming_moves = true,
}

-- The first of the entry's keys pressed this frame, or nil.
local function keyOf(input)
  for _, key in ipairs(KEYS) do
    if input:wasPressed(key) then return key end
  end
  return nil
end

-- SELECT on Area: the other region, once the Hall of Fame is entered.
local function switchRegion(menu)
  local HallOfFame = require("src.core.gen2.HallOfFame")
  local save = menu.game and menu.game.save or menu.save
  if HallOfFame.hasEntered(save) then
    menu.areaRegion = (menu.areaRegion or "johto") == "johto" and "kanto" or "johto"
  end
end

-- Up and down: the next seen species on the list, the cursor and its
-- scroll moved with it.  A tab the new one cannot open goes back to Info.
function Screen.step(menu, delta)
  local rows = menu.rows or {}
  local at = menu.index or 1
  for _ = 1, #rows do
    at = at + delta
    if at < 1 or at > #rows then return end
    if rows[at] and rows[at].seen then break end
  end
  if not (rows[at] and rows[at].seen) then return end
  menu.index = at
  if menu.ensureVisible then pcall(menu.ensureVisible, menu) end
  menu.gleamingEvoPage, menu.gleamingAbility, menu.gleamingMovePage = 0, 0, 0
  if Entry.OWN[menu.view] and not rows[at].caught then menu.view = "entry" end
  if menu.view == "area" then menu.areaRegion = nil end
end

-- A on the page: the cry on Info, the next ability on Stats, the next
-- evolutions on Bio.
local function pressA(menu, view)
  if view == "entry" then
    local row = menu.rows and menu.rows[menu.index or 1]
    menu:playCry(row and row.species)
  elseif view == "gleaming_stats" then
    menu.gleamingAbility = (tonumber(menu.gleamingAbility) or 0) + 1
  elseif view == "gleaming_bio" then
    menu.gleamingEvoPage = (tonumber(menu.gleamingEvoPage) or 0) + 1
  elseif view == "gleaming_moves" then
    menu.gleamingMovePage = (tonumber(menu.gleamingMovePage) or 0) + 1
  end
end

-- SELECT: the region on Area, the other list on Moves.
local function pressSelect(menu, view)
  if view == "area" then
    switchRegion(menu)
  elseif view == "gleaming_moves" then
    menu.gleamingMoveList = menu.gleamingMoveList == "tm" and "level" or "tm"
    menu.gleamingMovePage = 0
  end
end

-- Left and right: the tab before or after (Stats and Bio only once caught).
function Screen.turn(menu, delta)
  local row = menu.rows and menu.rows[menu.index or 1]
  local tab = Entry.nextTab(Entry.pageOf(menu), delta, row and row.caught == true)
  if tab.view == "area" and menu.view ~= "area" then menu.areaRegion = nil end
  menu.gleamingEvoPage, menu.gleamingMovePage = 0, 0
  menu.view = tab.view
end

function Screen.update(menu)
  if menu.newEntry or menu.closeFade then return false end
  local view = menu.view
  if not Screen.ENTRY_VIEWS[view] then return false end
  local input = menu.game and menu.game.input
  if not input then return false end
  menu.entryBlink = (menu.entryBlink or 0) + 1
  if view == "area" then menu.areaBlink = (menu.areaBlink or 0) + 1 end
  local key = keyOf(input)
  if key == "right" or key == "left" then
    Screen.turn(menu, key == "right" and 1 or -1)
  elseif key == "up" or key == "down" then
    Screen.step(menu, key == "up" and -1 or 1)
  elseif key == "b" then
    menu.view = "list"
  elseif key == "a" then
    pressA(menu, view)
  elseif key == "select" then
    pressSelect(menu, view)
  end
  return true
end

Screen.entryDrawn = 0
-- Where Gleaming Pokegear's map picture goes: Crystal's tile column 1,
-- row 3.  Screen.mapArt(region, data) is set by main.lua.
Screen.ART_X, Screen.ART_Y = 8, 24
Screen.artDrawn = false

-- The patch.  `kit` is gleaming_ui's exports, `on()` whether POKEDEX is
-- GLEAMING now.  An error while drawing logs once and falls back to the
-- engine's screen for the rest of the session.
Screen.DRAWS = {
  list = "drawList", entry = "drawEntry", area = "drawArea", gleaming_stats = "drawStats", gleaming_bio = "drawBio",
  gleaming_moves = "drawMoves", option = "drawOption", search = "drawSearch", unown = "drawUnown",
}

function Screen.install(Patch, PokedexMenu, kit, on, log)
  local failed = false
  Patch.wrap(PokedexMenu, "drawPanel", Screen.TAG, function(original, self, ...)
    local draw = Screen.DRAWS[self.view or "list"]
    if failed or not on() or not draw then
      -- Stats and Bio are this mod's: Crystal's screen shows the entry.
      if Entry.OWN[self.view] then self.view = "entry" end
      return original(self, ...)
    end
    local ok, err = pcall(Screen[draw], kit, self)
    if ok then return end
    failed = true
    if log then log("pokedex: the screen failed, Crystal's drawn: %s", tostring(err)) end
    love.graphics.setColor(1, 1, 1, 1)
    if Entry.OWN[self.view] then self.view = "entry" end
    return original(self, ...)
  end)
  -- The entry's own keys, only while it is drawn as Gleaming's.
  Patch.wrap(PokedexMenu, "update", Screen.TAG, function(original, self, ...)
    if failed or not on() then
      if Entry.OWN[self.view] then self.view = "entry" end
      return original(self, ...)
    end
    local ok, handled = pcall(Screen.update, self)
    if ok and handled then return end
    return original(self, ...)
  end)
end

return Screen
