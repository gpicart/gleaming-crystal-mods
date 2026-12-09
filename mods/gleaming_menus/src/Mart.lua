-- The marts (docs/dev/ui-plan.md, gleaming_menus PR 4).
--
-- The engine's MartMenu keeps the model and the flow; with MART GLEAMING:
--
--   MartMenu.total, isCancel, ensureVisible
--                    five cards in view, no CANCEL row (B leaves the list)
--   MartMenu.updateBuy
--                    the engine's, then the scroll kept on five rows (after
--                    another mod's page jump too)
--   MartMenu.drawUnder
--                    the buy list as src/MartView.lua's cards; selling, the
--                    bag's cursor hollow while the panel, a question or a
--                    line is up
--                    and fills the screen while selling
--   MartMenu.drawTextBox, drawMoneyBoxLow, drawQuantityBox
--                    the quantity panel in place of the "How many?" line,
--                    its box and the low money box
--   MartMenu.offerToBuy
--                    the quantity's ceiling is what the money pays for
--   MartMenu.enterSell
--                    the price the clerk pays for one as a tag on the bag's
--                    cards (the bag's tags, src/BagView.lua)
--
--   MartMenu.drawTopMenu
--                    Buy, Sell and Quit in mixed case
--   MartMenu.say, MartMenu.ask
--                    the clerks' lines name the item Gleaming's way: "3
--                    Potions will be ¥900." for Crystal's "3 POTION(S)"
--
-- A draw error is logged once and the mart is Crystal's for the session.
local MODULE = ...
local MartView = require((MODULE:gsub("Mart$", "MartView")))
local Text = require((MODULE:gsub("Mart$", "Text")))

local Mart = {}

-- How many buy lists have been drawn (the driver's count).
Mart.drawn = 0

-- on(): MART GLEAMING and not broken.  `tags`: the bag's tag list, where
-- the sell price goes.
function Mart.install(Patch, MartMenu, Chrome, on, log, broken, tags)
  local TAG = "gleaming_menus.mart"
  Patch.wrap(MartMenu, "total", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return MartView.total(self)
  end)
  Patch.wrap(MartMenu, "isCancel", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return false
  end)
  Patch.wrap(MartMenu, "ensureVisible", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    return MartView.ensureVisible(self)
  end)
  Patch.wrap(MartMenu, "updateBuy", TAG, function(original, self, ...)
    local r = original(self, ...)
    if on() and self.phase == "buy" then MartView.ensureVisible(self) end
    return r
  end)
  local ctx = { log = log }
  Patch.wrap(MartMenu, "drawUnder", TAG, function(original, self, ...)
    if on() and (self.phase == "buy" or self.phase == "buyQuantity") then
      Chrome.clear()
      local ok, why = pcall(MartView.draw, self, ctx)
      if ok then
        Mart.drawn = Mart.drawn + 1
        return
      end
      love.graphics.setColor(1, 1, 1, 1)
      broken(why)
      return original(self, ...)
    end
    -- Selling, the bag fills the screen as it does from START (the engine
    -- leaves the map showing around it).
    local selling = self.phase == "sell" or self.phase == "sellQuantity"
    if on() and selling then self.isOpaque = true
    elseif self.gleamingOpaque and not selling then self.isOpaque = nil end
    self.gleamingOpaque = on() and selling or nil
    if self.pack then
      self.pack.gleamingHollow = on() and (self.phase ~= "sell" or self.message ~= nil or self.confirm ~= nil)
    end
    return original(self, ...)
  end)
  local function picking(self)
    return (self.phase == "buyQuantity" or self.phase == "sellQuantity") and not (self.message or self.confirm)
  end
  Patch.wrap(MartMenu, "drawTextBox", TAG, function(original, self, ...)
    if on() and picking(self) then return end
    return original(self, ...)
  end)
  Patch.wrap(MartMenu, "drawMoneyBoxLow", TAG, function(original, self, ...)
    if on() then return end
    return original(self, ...)
  end)
  Patch.wrap(MartMenu, "drawQuantityBox", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    local ok, why = pcall(MartView.drawQuantity, self)
    if ok then return end
    love.graphics.setColor(1, 1, 1, 1)
    broken(why)
    return original(self, ...)
  end)
  Patch.wrap(MartMenu, "offerToBuy", TAG, function(original, self, ...)
    local r = original(self, ...)
    if on() and self.phase == "buyQuantity" and self.qtyItem then
      self.qtyMax = MartView.maxQuantity(self:money(), self.qtyItem.price)
    end
    return r
  end)
  Patch.wrap(MartMenu, "enterSell", TAG, function(original, self, ...)
    local r = original(self, ...)
    if self.pack then
      local mart = self
      self.pack.gleamingSellPrice = function(id) return MartView.sellTag(mart, id) end
    end
    return r
  end)
  Mart.TOP = { "Buy", "Sell", "Quit" }
  Patch.wrap(MartMenu, "drawTopMenu", TAG, function(original, self, ...)
    if not on() then return original(self, ...) end
    -- Eight tiles wide (the engine's is twelve, for its capitals); the rows
    -- at 2, 4 and 6.
    Chrome.box(0, 0, 8, 9)
    for i, label in ipairs(Mart.TOP) do
      local ty = 2 + (i - 1) * 2
      if i == self.topIndex then Chrome.cursor(1, ty) end
      Chrome.print(label, 2, ty)
    end
  end)
  local function named(self, list)
    if not (on() and type(list) == "table") then return list end
    local item = self.qtyItem
    local name = item and (item.name or (self.items and self.items[item.id] and self.items[item.id].name))
    if not name then return list end
    local out = {}
    for i, page in ipairs(list) do
      if type(page) == "table" then
        local lines = {}
        for j, line in ipairs(page) do lines[j] = Text.namedLine(line, name, self.qty or 1) end
        out[i] = lines
      else
        out[i] = Text.namedLine(page, name, self.qty or 1)
      end
    end
    return out
  end
  Patch.wrap(MartMenu, "say", TAG, function(original, self, list, ...)
    return original(self, named(self, list), ...)
  end)
  Patch.wrap(MartMenu, "ask", TAG, function(original, self, list, ...)
    return original(self, named(self, list), ...)
  end)
  if tags then
    tags[#tags + 1] = function(id, pack)
      if not (on() and pack and pack.gleamingSellPrice) then return nil end
      return pack.gleamingSellPrice(id)
    end
  end
end

return Mart
