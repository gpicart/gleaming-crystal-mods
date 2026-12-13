-- The BP shop's buy list: Crystal's mart (the engine's MartMenu, its list,
-- its quantity box, its YES/NO) paid in Battle Points.
--
-- A shop is a MartMenu opened with `gleamingBP = { store, rows, name }`:
--
--   MartMenu.new        the shelf's rows at their points, straight into the
--                       buy list (the clerk already spoke), the shop's lines
--   MartMenu.money      the points (src/Points.lua), not the yen
--   MartMenu.setMoney
--   MartMenu.leaveBuy   B or CANCEL closes the list: the clerk's menu is back
--   MartMenu.draw       points where the mart writes money: Crystal's look
--                       draws its money box, list prices and quantity box
--                       again with "BP"; Gleaming Menus' look reads the
--                       engine's MartMenu.moneyText, so it is swapped for the
--                       draw's length
--
-- Every other mart of the game is untouched: each patch asks for
-- `gleamingBP` first.
local MODULE = ...
local Points = require((MODULE:gsub("ShopMenu$", "Points")))

local ShopMenu = {}

local function page(a, b) return { a, b } end

-- 18 glyphs a line, Crystal's capitals.
ShopMenu.TEXT = {
  howMany = { "How many?" },
  thanks = { page("Here you go!", "") },
  noMoney = { page("You don't have", "enough BP.") },
  packFull = { page("You can't carry", "any more items.") },
}

-- "3 RARE CANDY / for 48 BP. OK?"
function ShopMenu.finalPrice(qty, name, total)
  local first = qty > 1 and ("%d %s"):format(qty, name) or name
  return { page(first, ("for %s. OK?"):format(Points.text(total))) }
end

-- The money box's seven tiles: "9999 BP", right-aligned.
function ShopMenu.moneyText(n)
  return ("%7s"):format(Points.text(n))
end

-- The entries a shelf's rows make (the engine's entry shape).
function ShopMenu.entries(rows, items)
  local out = {}
  for _, row in ipairs(rows or {}) do
    local def = items and items[row.id]
    out[#out + 1] = { id = row.id, name = (def and def.name) or row.id, price = row.bp }
  end
  return out
end

function ShopMenu.install(Patch, MartMenu, Chrome, menusOn)
  local TAG = "gleaming_frontier.shop"
  local function bp(self) return type(self) == "table" and self.gleamingBP end

  Patch.wrap(MartMenu, "new", TAG, function(original, game, opts, ...)
    local self = original(game, opts, ...)
    local shop = type(opts) == "table" and opts.gleamingBP
    if shop and self then
      self.gleamingBP = shop
      self.martName = shop.name
      self.entries = ShopMenu.entries(shop.rows, self.items)
      self.text = setmetatable({
        howMany = ShopMenu.TEXT.howMany, thanks = ShopMenu.TEXT.thanks,
        noMoney = ShopMenu.TEXT.noMoney, packFull = ShopMenu.TEXT.packFull,
        finalPrice = ShopMenu.finalPrice,
      }, { __index = self.text })
      self.message = nil
      self:enterBuy()
    end
    return self
  end)
  Patch.wrap(MartMenu, "money", TAG, function(original, self, ...)
    local shop = bp(self)
    if shop then return Points.count(shop.store) end
    return original(self, ...)
  end)
  Patch.wrap(MartMenu, "setMoney", TAG, function(original, self, amount, ...)
    local shop = bp(self)
    if shop then return Points.set(shop.store, amount) end
    return original(self, amount, ...)
  end)
  Patch.wrap(MartMenu, "leaveBuy", TAG, function(original, self, ...)
    if not bp(self) then return original(self, ...) end
    self.isOpaque = nil
    self.phase = "outro"
    if self.onClose then self.onClose() end
  end)

  -- Crystal's look, with points.
  local function crystal(self) return bp(self) and not (menusOn and menusOn()) end
  Patch.wrap(MartMenu, "drawMoneyBox", TAG, function(original, self, ...)
    if not crystal(self) then return original(self, ...) end
    Chrome.box(11, 0, 9, 3)
    Chrome.print(ShopMenu.moneyText(self:money()), 12, 1)
  end)
  Patch.wrap(MartMenu, "drawMoneyBoxLow", TAG, function(original, self, ...)
    if not crystal(self) then return original(self, ...) end
    Chrome.box(0, 11, 9, 3)
    Chrome.print(ShopMenu.moneyText(self:money()), 1, 12)
  end)
  Patch.wrap(MartMenu, "drawQuantityBox", TAG, function(original, self, total, ...)
    if not crystal(self) then return original(self, total, ...) end
    Chrome.box(7, 15, 13, 3)
    Chrome.print("\xc3\x97", 8, 16)
    Chrome.print(Chrome.number(self.qty, 2, true), 9, 16)
    Chrome.print(ShopMenu.moneyText(total), 12, 16)
  end)
  Patch.wrap(MartMenu, "drawBuyList", TAG, function(original, self, ...)
    if not crystal(self) then return original(self, ...) end
    -- The engine's list, then each visible price written over in points
    -- (the same seven tiles at column 10, one row under the name).
    original(self, ...)
    local G = love.graphics
    for row = 1, 4 do
      local i = row + (self.scroll or 0)
      local entry = self.entries[i]
      if entry then
        local ty = 4 + (row - 1) * 2 + 1
        G.setColor(1, 1, 1, 1)
        G.rectangle("fill", 10 * 8, ty * 8, 8 * 8, 8)
        G.setColor(0, 0, 0, 1)
        Chrome.print(ShopMenu.moneyText(entry.price), 10, ty)
      end
    end
  end)
  -- Gleaming Menus' look writes every price through MartMenu.moneyText.
  Patch.wrap(MartMenu, "draw", TAG, function(original, self, ...)
    if not bp(self) or crystal(self) then return original(self, ...) end
    local yen = MartMenu.moneyText
    MartMenu.moneyText = ShopMenu.moneyText
    local ok, err = pcall(original, self, ...)
    MartMenu.moneyText = yen
    if not ok then error(err, 0) end
  end)
  return true
end

return ShopMenu
