-- The bag's screen (docs/dev/ui-plan.md, gleaming_menus PR 2).
--
-- The engine's PackMenu keeps the model (the rows, the cursor, the scroll,
-- the pockets, the submenus and every action); with BAG GLEAMING its panel
-- is drawn by src/BagView.lua instead: the bar of pocket tiles and the
-- cards.  Every patch asks `on()` each time, so BAG CRYSTAL gives Crystal's
-- pack back at once.
--
--   PackMenu.drawPanel  BagView.draw, then the engine's text box at (0,12)
--                       only while a message or a question is up (the engine
--                       prints them in its description box, which the cards
--                       do not have; not SELECT's "Where should this be
--                       moved to?"), then the engine's own submenu, quantity
--                       and yes/no boxes (cards with gleaming_ui)
--   PackMenu.total      the rows alone, at least 1: no CANCEL row (B closes
--   PackMenu.isCancel   the bag), and an empty pocket still has a cursor
--   PackMenu.rebuild    keeps the cursor on a row now that the row after the
--                       last is not CANCEL
--
-- A draw error is logged once and the bag is Crystal's for the session.
local MODULE = ...
local BagView = require((MODULE:gsub("Pack$", "BagView")))

local Pack = {}

-- The engine's text box for messages: TEXTBOX at (0,12), 20x6, its first
-- line at row 14.
Pack.MESSAGE_Y, Pack.MESSAGE_H = 12, 6

-- No CANCEL row: the rows alone, at least one place for the cursor.
function Pack.total(menu)
  return math.max(1, #(menu.rows or {}))
end

-- How many bags have been drawn (the driver's count, a mod's
-- love.graphics being its own copy).
Pack.drawn = 0

-- Patch: gleaming_ui-style Patch.wrap(owner, name, tag, fn).  on(): BAG
-- GLEAMING and not broken.  log(fmt, ...), broken(why).
function Pack.install(Patch, PackMenu, Chrome, kit, on, log, broken)
  BagView.use(kit)
  local TAG = "gleaming_menus.bag"
  Patch.wrap(PackMenu, "total", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return Pack.total(self)
  end)
  Patch.wrap(PackMenu, "isCancel", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return false
  end)
  Patch.wrap(PackMenu, "rebuild", TAG, function(original, self, ...)
    local a, b = original(self, ...)
    if on() then
      local total = Pack.total(self)
      if (self.index or 1) > total then self.index = total end
      if (self.index or 1) < 1 then self.index = 1 end
      if self.ensureVisible then self:ensureVisible() end
    end
    return a, b
  end)
  local ctx = { log = log }
  Patch.wrap(PackMenu, "drawPanel", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    local ok, why = pcall(BagView.draw, self, ctx)
    if not ok then
      love.graphics.setColor(1, 1, 1, 1)
      broken(why)
      -- Crystal's pack has a CANCEL row again: keep the cursor on it.
      self:rebuild()
      return original(self, ...)
    end
    Pack.drawn = Pack.drawn + 1
    -- Not while SELECT moves an item: its question would hide the rows the
    -- cursor walks over, and the hollow cursor says it.
    if not self.switching and (self.message or (self.confirm and self.confirm.prompt)) then
      Chrome.box(0, Pack.MESSAGE_Y, 20, Pack.MESSAGE_H)
      self:drawDescription(Pack.MESSAGE_Y + 2)
    end
    self:drawOverlays()
    love.graphics.setColor(1, 1, 1, 1)
  end)
end

return Pack
