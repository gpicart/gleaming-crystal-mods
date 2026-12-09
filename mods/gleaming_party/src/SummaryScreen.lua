-- The summary drawn as Gleaming Crystal's (docs/dev/ui-plan.md,
-- gleaming_party PR 2): the engine's SummaryMenu keeps all of its input and
-- actions; its draw step (SummaryMenu:drawPanel) builds the view
-- (src/Summary.lua) and draws it with gleaming_ui's kit
-- (src/SummaryView.lua).
--
--   the pages   Info, Stats, Moves on the bar: left and right go round in
--               that order (Crystal's pink, blue, green pages), so
--               SummaryMenu.turnPage is wrapped too
--   Moves       Crystal's green page and its move screen, until gleaming_
--               party PR 3 draws them
--
-- SUMMARY CRYSTAL (`on()` false) gives the engine's screen and page order
-- back at once.  An error while drawing is logged once and Crystal's
-- screen is drawn for that frame.
local here = (...):gsub("SummaryScreen$", "")
local Summary = require(here .. "Summary")
local SummaryView = require(here .. "SummaryView")

local SummaryScreen = {}

SummaryScreen.TAG = "gleaming_party.summary"
SummaryScreen.drawn = 0
SummaryScreen.last = nil
-- Left and right, in the tabs' order (engine pages).
SummaryScreen.ORDER = { 1, 3, 2 }

-- The page `delta` tabs away from `page`, round the tabs' order.
function SummaryScreen.nextPage(page, delta)
  local at = 1
  for i, p in ipairs(SummaryScreen.ORDER) do if p == page then at = i end end
  local n = #SummaryScreen.ORDER
  return SummaryScreen.ORDER[((at - 1 + delta) % n) + 1]
end

-- Whether the mod draws this screen now: not the move screen, not Moves.
function SummaryScreen.drawsPage(menu)
  if menu.moveDetail then return false end
  local mon = menu.mon
  if type(mon) == "table" and mon.isEgg == true then return true end
  return menu.page ~= 2
end

-- The picture at (x, y): the engine's own (its animation on opening, the
-- egg's for an egg), on the card's white.
function SummaryScreen.drawPic(menu, x, y)
  local G = love.graphics
  local Palettes = require("src.world.gen2.Palettes")
  local mon = menu.mon
  G.push()
  G.translate(x, y)
  if type(mon) == "table" and mon.isEgg == true then
    menu:drawEggPic()
  elseif type(mon) == "table" then
    local image, trueColor = menu:picFor(mon)
    local c = menu.palettes and mon.species and Palettes.monColors(menu.palettes, mon.species, mon.shiny) or nil
    if c then c = { { 255, 255, 255 }, c[2], c[3], c[4] } end
    local sheet, quad, size = menu:picAnimFrame()
    if sheet then
      menu:drawPicBlock(sheet, c, quad, size, menu.picAnim and menu.picAnim.trueColor)
    elseif image then
      menu:drawPicBlock(image, c, nil, nil, trueColor)
    end
  end
  G.pop()
  G.setColor(1, 1, 1, 1)
end

-- `evs()` answers Gleaming EVs' `get` when it is installed, else nil.
function SummaryScreen.draw(kit, menu, evs)
  local HpBar = require("src.battle.gen2.HpBar")
  local Mon = require("src.battle.gen2.Mon")
  local world = menu.game and menu.game.world
  local get = evs and evs() or nil
  local data = menu.game and menu.game.data
  local view = Summary.view(menu, {
    evs = get and function(mon) return get(mon, data) end or nil,
    placeName = world and world.landmarkName and function(byte) return world:landmarkName(byte) end or nil,
    expFraction = menu.mon and HpBar.expFraction(menu.mon, menu:growth(), Mon.experienceForLevel) or 0,
  })
  local list = SummaryView.layout(kit, view)
  kit.Draw.list(list, { pic = function(d) SummaryScreen.drawPic(menu, d.x, d.y) end })
  love.graphics.setColor(1, 1, 1, 1)
  SummaryScreen.drawn = SummaryScreen.drawn + 1
  SummaryScreen.last = view
end

function SummaryScreen.install(Patch, SummaryMenu, kit, on, evs, log)
  local failed = false
  Patch.wrap(SummaryMenu, "drawPanel", SummaryScreen.TAG, function(original, self, ...)
    if not (on() and SummaryScreen.drawsPage(self)) then return original(self, ...) end
    local ok, err = pcall(SummaryScreen.draw, kit, self, evs)
    if ok then return end
    if not failed and log then log("summary: the screen failed, Crystal's drawn: %s", tostring(err)) end
    failed = true
    love.graphics.setColor(1, 1, 1, 1)
    return original(self, ...)
  end)
  Patch.wrap(SummaryMenu, "turnPage", SummaryScreen.TAG, function(original, self, delta, ...)
    if not on() then return original(self, delta, ...) end
    self.page = SummaryScreen.nextPage(self.page, delta)
  end)
end

return SummaryScreen
