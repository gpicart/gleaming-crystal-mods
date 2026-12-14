-- The summary drawn as Gleaming Crystal's (docs/dev/ui-plan.md,
-- gleaming_party PR 2): the engine's SummaryMenu keeps all of its input and
-- actions; its draw step (SummaryMenu:drawPanel) builds the view
-- (src/Summary.lua) and draws it with gleaming_ui's kit
-- (src/SummaryView.lua).
--
--   the pages   Info, Stats, Moves on the bar: left and right go round in
--               that order (Crystal's pink, blue, green pages), so
--               SummaryMenu.turnPage is wrapped too
--   Moves       the four moves (gleaming_party PR 3); A or SELECT there
--               opens the engine's move screen (SummaryMenu.moveDetail:
--               its cursor, its swap, its B), drawn on the same page.  The
--               party menu's MOVE row opens that screen straight away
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

-- Whether the mod draws this screen now: every page, the move screen too.
-- A screen that brings its own move screen (an instance `drawMoveDetail`,
-- as Gleaming Comforts' RELEARN, which asks exports.drawMoveList itself)
-- keeps it.
function SummaryScreen.drawsPage(menu)
  if type(menu) ~= "table" or type(menu.mon) ~= "table" then return false end
  if menu.moveDetail and rawget(menu, "drawMoveDetail") ~= nil then return false end
  return true
end

-- gleaming_split's category of a move and its drawing, or nil
-- (`split` = that mod's exports, or nil when it is not installed).
function SummaryScreen.category(split, data, entry, def)
  if not (split and split.categoryOf and split.mark) then return nil end
  if split.enabled and not split.enabled() then return nil end
  local types = data and data.type_chart and data.type_chart.types
  local ok, category = pcall(split.categoryOf, entry.id, def and def.type, types)
  if not (ok and category) then return nil end
  local rows, inks = split.mark(category)
  if not rows then return nil end
  return category, { rows = rows, inks = inks }
end

-- Whether A or SELECT on the Moves page should open the move screen.
function SummaryScreen.opensMoves(menu, input)
  if menu.moveDetail or menu.page ~= 2 then return false end
  if type(menu.mon) ~= "table" or menu.mon.isEgg == true then return false end
  return input:wasPressed("a") or input:wasPressed("select")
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

-- The `text` entries: the game's own font, as Crystal's move names.
function SummaryScreen.drawText(d)
  local Chrome = require("src.ui.gen2.Chrome")
  local G = love.graphics
  G.push()
  G.translate(d.x, d.y)
  Chrome.printThrough(d.text, 0, 0, { d.paper, d.paper, d.paper, d.ink }, false, true)
  G.pop()
end

-- Gleaming IVs' exports, or nil (main.lua sets the getter).
SummaryScreen.ivs = function() return nil end

-- Gleaming Dex's exports, or nil (main.lua sets the getter).
SummaryScreen.dex = function() return nil end
-- Gleaming Unlocks' `has(id)`, or nil without it (main.lua sets the getter).
SummaryScreen.unlocks = function() return nil end

-- Gleaming Abilities' exports, or nil (main.lua sets the getter).
SummaryScreen.abilities = function() return nil end

-- Gleaming Natures' exports, or nil (main.lua sets the getter).
SummaryScreen.natures = function() return nil end

-- A Pokemon's nature for Info and Stats: { name, up, down } (STATS keys,
-- nil for a neutral nature), or nil without Gleaming Natures or for a
-- Pokemon that has none (an enemy's).
function SummaryScreen.natureOf(mon, data)
  local n = SummaryScreen.natures()
  if not (n and n.get and n.effect) then return nil end
  local ok, name = pcall(n.get, mon, data)
  if not ok or not name then return nil end
  local up, down = n.effect(name)
  return { name = name, up = up, down = down }
end

-- A Pokemon's ability for the Stats page: { name, text, hidden, works },
-- or nil without Gleaming Abilities, with ABILITIES OFF or for a species
-- it does not know.
function SummaryScreen.abilityOf(mon)
  local ab = SummaryScreen.abilities()
  if not (ab and ab.on and ab.of and ab.on()) then return nil end
  local ok, id, slot = pcall(ab.of, mon)
  if not ok or not id then return nil end
  return { id = id, name = ab.name(id) or id, text = ab.text(id) or "", hidden = slot == 3,
    works = ab.works(id) and true or false }
end

-- Hidden Power's type as the battle works it out (Battle:hiddenPower), so
-- a mod that changes the rule (Gleaming IVs' modern type) is what the
-- Stats page shows; nil to fall back on Crystal's DVs.
function SummaryScreen.hiddenPower(mon)
  local ok, Battle = pcall(require, "src.battle.gen2.Battle")
  if not (ok and Battle and Battle.hiddenPower) then return nil end
  local fine, _, type_ = pcall(Battle.hiddenPower, nil, mon)
  return fine and type_ or nil
end

-- `evs()` answers Gleaming EVs' `get` when it is installed, else nil;
-- `split()` gleaming_split's exports, else nil.
function SummaryScreen.draw(kit, menu, evs, split)
  local ivs = SummaryScreen.ivs()
  local HpBar = require("src.battle.gen2.HpBar")
  local Mon = require("src.battle.gen2.Mon")
  local world = menu.game and menu.game.world
  local get = evs and evs() or nil
  local data = menu.game and menu.game.data
  local s = split and split() or nil
  local view = Summary.view(menu, {
    maxPp = function(entry) return Mon.maxPpOf(entry, data) end,
    split = s and function(entry, def) return SummaryScreen.category(s, data, entry, def) end or nil,
    evs = get and function(mon) return get(mon, data) end or nil,
    ivs = ivs and ivs.get and function(mon) return ivs.get(mon, data) end or nil,
    placeName = world and world.landmarkName and function(byte) return world:landmarkName(byte) end or nil,
    expFraction = menu.mon and HpBar.expFraction(menu.mon, menu:growth(), Mon.experienceForLevel) or 0,
    ability = SummaryScreen.abilityOf,
    nature = function(mon) return SummaryScreen.natureOf(mon, data) end,
    hiddenPower = SummaryScreen.hiddenPower,
    dexHint = function(m)
      local dex = SummaryScreen.dex()
      return dex and dex.summaryDex and dex.summaryDex(m) or false
    end,
    has = SummaryScreen.unlocks(),
  })
  local list = SummaryView.layout(kit, view)
  local Font = require("src.render.Font")
  local wasBattle = Font.useBattleExtra(true)
  local ok, err = pcall(kit.Draw.list, list, {
    pic = function(d) SummaryScreen.drawPic(menu, d.x, d.y) end,
    text = SummaryScreen.drawText,
  })
  Font.useBattleExtra(wasBattle)
  if not ok then error(err, 0) end
  love.graphics.setColor(1, 1, 1, 1)
  SummaryScreen.drawn = SummaryScreen.drawn + 1
  SummaryScreen.last = view
end

function SummaryScreen.install(Patch, SummaryMenu, kit, on, evs, split, log)
  local failed = false
  Patch.wrap(SummaryMenu, "drawPanel", SummaryScreen.TAG, function(original, self, ...)
    if not (on() and SummaryScreen.drawsPage(self)) then return original(self, ...) end
    local ok, err = pcall(SummaryScreen.draw, kit, self, evs, split)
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
  -- A on Crystal's green page turns the page; on this Moves page (the last
  -- tab) A, like SELECT, opens the move screen.
  Patch.wrap(SummaryMenu, "update", SummaryScreen.TAG, function(original, self, dt, ...)
    local input = self.game and self.game.input
    if on() and input and SummaryScreen.opensMoves(self, input) then
      if self.stepPicAnim then self:stepPicAnim() end
      self.moveDetail = true
      self.moveIndex = 1
      return
    end
    return original(self, dt, ...)
  end)
end

return SummaryScreen
