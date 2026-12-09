-- The party menu drawn as Gleaming Crystal's (docs/dev/ui-plan.md,
-- gleaming_party PR 1): the engine's PartyMenu keeps all of its input and
-- actions; its draw step (PartyMenu:drawPanel) builds the view
-- (src/Party.lua), draws it with gleaming_ui's kit (src/PartyView.lua),
-- then the engine's own boxes over it: the message while an item's result
-- is up, and the submenu, right-aligned over the card.
--
--   PartyMenu.count     the party alone: no CANCEL row (B leaves, as in
--   PartyMenu.isCancel  the bag); an empty party's A leaves too
--
-- Every party list goes through the class (the field's, the battle's, the
-- bag's, the Day-Care's, the Move Tutor's), so one patch reaches them all.
-- PARTY MENU CRYSTAL (`on()` false) gives the engine's screen back at once.
--
-- The icons are Crystal's own (the engine's drawIcon, its frame, bob and
-- held-item mark); the card's picture is the summary's front picture, still.
--
-- Another mod draws its mark on a row through `Screen.addRowMark(fn)`:
-- fn(place) with place = { slot, mon, menu, x, y, room } in pixels, drawn
-- after the list (src/PartyView.lua's free place after the name).
local here = (...):gsub("Screen$", "")
local Party = require(here .. "Party")
local PartyView = require(here .. "PartyView")

local Screen = {}

Screen.TAG = "gleaming_party.screen"
Screen.marks = {}
-- How many times the screen was drawn (the driver's count: a mod's
-- love.graphics is its own copy).
Screen.drawn = 0
-- The last view and row places drawn, for the driver.
Screen.last = nil

function Screen.addRowMark(fn)
  Screen.marks[#Screen.marks + 1] = fn
end

-- The picked Pokemon's picture at (x, y): the summary's front picture (the
-- engine's SummaryMenu loader: Unown's letter, shininess), in its colours
-- on the card's white; an egg's is the hatch scene's egg.
function Screen.drawPic(menu, x, y)
  local mon = menu.party and menu.party[menu.index]
  if not mon then return end
  local G = love.graphics
  local GbcPalette = require("src.render.GbcPalette")
  local Palettes = require("src.world.gen2.Palettes")
  local SummaryMenu = require("src.ui.gen2.SummaryMenu")
  local Assets = require("src.render.Assets")
  local data = menu.game and menu.game.data or {}
  local host = menu.gleamingPicHost
  if not host then
    host = { game = menu.game, pokemon = menu.pokemon, picCache = {} }
    menu.gleamingPicHost = host
  end
  local paper = { 255, 255, 255 }
  G.push()
  G.translate(x, y)
  if Party.isEgg(mon) then
    local gfx = data.gen2MenuGfx and data.gen2MenuGfx.eggHatch
    local ok, image = pcall(Assets.image, gfx and gfx.egg)
    if ok and image then
      local c = Palettes.monColors(menu.palettes, "EGG", mon.shiny) or {}
      local colours = { paper, c[2] or paper, c[3] or { 0, 0, 0 }, c[4] or { 0, 0, 0 } }
      local iw, ih = image:getDimensions()
      local function body() G.draw(image, math.floor((56 - iw) / 2), math.floor((56 - ih) / 2) + 4) end
      G.setColor(1, 1, 1, 1)
      if GbcPalette.available() then GbcPalette.with(colours, body) else body() end
    end
  else
    local ok, path, trueColor = pcall(SummaryMenu.picPath, host, mon)
    local image = ok and SummaryMenu.picImage(host, path) or nil
    if image then
      local c = Palettes.monColors(menu.palettes, mon.species, mon.shiny)
      if c then c = { paper, c[2], c[3], c[4] } end
      SummaryMenu.drawPicBlock(host, image, c, nil, nil, trueColor)
    end
  end
  G.pop()
  G.setColor(1, 1, 1, 1)
end

-- The engine's submenu box, placed by PartyView.submenuBox.
function Screen.drawSubmenu(Chrome, menu)
  local b = PartyView.submenuBox(menu)
  Chrome.box(b.left, b.top, b.w, b.h)
  for r, item in ipairs(menu.items or {}) do
    local ty = b.firstY + (r - 1) * 2
    if r == menu.index then Chrome.cursor(b.labelX - 1, ty) end
    Chrome.print(item.label or "", b.labelX, ty)
  end
end

-- The whole screen, in place of the engine's drawPanel.
function Screen.draw(kit, menu, log)
  local Chrome = require("src.ui.gen2.Chrome")
  local view = Party.view(menu, kit, function(text)
    return PartyView.wrap(kit, text, PartyView.CARD_W - 2 * PartyView.CARD.inset)
  end)
  local list, places = PartyView.layout(kit, view)
  kit.Draw.list(list, {
    icon = function(d)
      local mon = menu.party[d.slot]
      if mon then menu:drawIcon(mon, d.x, d.y + menu:iconBob(d.slot, mon)) end
    end,
    pic = function(d) Screen.drawPic(menu, d.x, d.y) end,
  })
  for n, place in pairs(places) do
    place.slot, place.mon, place.menu = n, menu.party[n], menu
    for _, fn in ipairs(Screen.marks) do
      local ok, err = pcall(fn, place)
      if not ok and log then log("party: a row mark failed: %s", tostring(err)) end
    end
  end
  if view.result then
    -- PrintPartyMenuActionText's box, as the engine places it, only while
    -- the message is up.
    Chrome.textbox(0, 12, 18, 4)
    for i, line in ipairs(view.result) do
      if i <= 2 then Chrome.print(line, 1, 12 + i * 2) end
    end
  end
  if view.submenu then Screen.drawSubmenu(Chrome, view.submenu) end
  love.graphics.setColor(1, 1, 1, 1)
  Screen.drawn = Screen.drawn + 1
  Screen.last = { view = view, places = places }
end

-- The patches.  `kit` is gleaming_ui's exports, `on()` whether PARTY MENU
-- is GLEAMING now.  An error while drawing logs once and falls back to the
-- engine's screen for that frame.
function Screen.install(Patch, PartyMenu, kit, on, log)
  local failed = false
  Patch.wrap(PartyMenu, "drawPanel", Screen.TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    -- Turned on with the cursor on Crystal's CANCEL row: the last Pokemon.
    local n = #(self.party or {})
    if n > 0 and (self.index or 1) > n then self.index = n end
    local ok, err = pcall(Screen.draw, kit, self, log)
    if ok then return end
    if not failed and log then log("party: the screen failed, Crystal's drawn: %s", tostring(err)) end
    failed = true
    love.graphics.setColor(1, 1, 1, 1)
    return original(self, ...)
  end)
  Patch.wrap(PartyMenu, "count", Screen.TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return math.max(1, #(self.party or {}))
  end)
  Patch.wrap(PartyMenu, "isCancel", Screen.TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return #(self.party or {}) == 0
  end)
  -- The menu on a Pokemon in mixed case: "Stats", "Switch", "Cut".
  Patch.wrap(PartyMenu, "submenuItems", Screen.TAG, function(original, self, ...)
    local items = original(self, ...)
    if not on() or type(items) ~= "table" then return items end
    return Screen.mixedItems(items)
  end)
end

-- A copy of the submenu's rows with their labels in mixed case.
function Screen.mixedItems(items)
  local out = {}
  for i, row in ipairs(items) do
    if type(row) == "table" and type(row.label) == "string" then
      local copy = {}
      for k, v in pairs(row) do copy[k] = v end
      copy.label = Party.mixedCase(row.label)
      out[i] = copy
    else
      out[i] = row
    end
  end
  return out
end

return Screen
