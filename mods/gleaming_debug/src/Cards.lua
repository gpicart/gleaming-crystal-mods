-- The debug menu's card page: the Mods page, one card a mod, in two
-- columns, four rows in view.  A card shows the mod's name and the value of
-- its first row (green when that row is a toggle that is on); A opens the
-- mod's own page (a List), B goes back.  The pad moves the cursor card by
-- card, the rows scroll to keep it in view.
--
-- The bar and the footer are the List's (src/List.lua), so the page looks
-- like the rest of the menu.  Pure but for the drawing.
local MODULE = ...
local BASE = (MODULE or "src.Cards"):gsub("Cards$", "")
local SmallFont = require(BASE .. "SmallFont")
local Look = require(BASE .. "Look")
local List = require(BASE .. "List")

local Cards = {}
Cards.__index = Cards
Cards.isOpaque = true
Cards.isDebugScreen = true

Cards.COLS, Cards.VIEW = 2, 4
Cards.X, Cards.Y = 4, 24
Cards.W, Cards.H = 74, 24
Cards.STEP_X, Cards.STEP_Y = 78, 27
local COL = Look.COL

local function rowOf(i) return math.floor((i - 1) / Cards.COLS) + 1 end

-- The least scroll (in rows) that keeps card `index` in view.
function Cards.scrollFor(index, scroll, total)
  local rows = math.ceil(total / Cards.COLS)
  local r = rowOf(index)
  if r <= scroll then scroll = r - 1
  elseif r > scroll + Cards.VIEW then scroll = r - Cards.VIEW end
  return math.max(0, math.min(scroll, math.max(0, rows - Cards.VIEW)))
end

-- One key on `total` cards: the new index.  Up and down step a row (down
-- from a full row onto a shorter last one lands on its last card), left
-- and right a column within the row.
function Cards.move(index, total, key)
  if total < 1 then return 1 end
  local col = (index - 1) % Cards.COLS
  if key == "up" then
    if index - Cards.COLS >= 1 then index = index - Cards.COLS end
  elseif key == "down" then
    if index + Cards.COLS <= total then index = index + Cards.COLS
    elseif rowOf(index) < rowOf(total) then index = total end
  elseif key == "left" then
    if col > 0 then index = index - 1 end
  elseif key == "right" then
    if col < Cards.COLS - 1 and index < total then index = index + 1 end
  end
  return index
end

-- Where card `k` of the view (1 = top left) sits.
function Cards.place(k)
  local col, row = (k - 1) % Cards.COLS, math.floor((k - 1) / Cards.COLS)
  return Cards.X + col * Cards.STEP_X, Cards.Y + row * Cards.STEP_Y
end

-- The draw list.  view: { title, cards ({ label, value, colour }), index,
-- scroll (rows), hint, note, noteColour, empty }.
function Cards.layout(view)
  local cards = view.cards or {}
  local out = List.layout({ title = view.title, rows = {}, index = 0, empty = "", hint = view.hint,
    note = view.note, noteColour = view.noteColour })
  local scroll = view.scroll or 0
  local first = scroll * Cards.COLS
  for k = 1, Cards.COLS * Cards.VIEW do
    local i = first + k
    local card = cards[i]
    if not card then break end
    local x, y = Cards.place(k)
    local picked = i == view.index
    out[#out + 1] = { rect = picked and COL.outline or COL.rule, x = x, y = y, w = Cards.W, h = Cards.H }
    out[#out + 1] = { rect = picked and COL.picked or COL.white, x = x + 1, y = y + 1, w = Cards.W - 2,
      h = Cards.H - 2 }
    out[#out + 1] = { small = Look.fit(tostring(card.label or ""), Cards.W - 8), x = x + 4, y = y + 4,
      colour = COL.ink }
    if card.value ~= nil and card.value ~= "" then
      out[#out + 1] = { small = Look.fit(tostring(card.value), Cards.W - 8), x = x + 4, y = y + 13,
        colour = card.colour or COL.grey }
    end
  end
  if #cards == 0 then
    out[#out + 1] = { small = view.empty or "Nothing here", x = List.LEFT, y = Cards.Y, colour = COL.grey }
  else
    -- Where the cursor is, at the footer's right: "3/32".
    local count = ("%d/%d"):format(math.max(1, math.min(view.index or 1, #cards)), #cards)
    out[#out + 1] = { small = count, x = List.W - 5 - SmallFont.width(count), y = List.FOOT_Y + 3,
      colour = COL.grey }
  end
  if scroll > 0 then
    out[#out + 1] = { glyph = Look.UP, x = 77, y = Cards.Y - 3, colour = COL.ink }
  end
  if scroll + Cards.VIEW < math.ceil(#cards / Cards.COLS) then
    out[#out + 1] = { glyph = Look.DOWN, x = 77, y = List.FOOT_Y - 1, colour = COL.ink }
  end
  return out
end

-- ------------------------------------------------------------ the screen

-- opts: title, cards (a function answering the cards, called again when
-- the page shows again), hint, empty, index, onIndex(i), onClose().
-- A card: { label, value, colour, action(page, card) }.
function Cards.new(game, opts)
  opts = opts or {}
  local self = setmetatable({}, Cards)
  self.game = game
  self.title = opts.title
  self.cardsFn = opts.cards or function() return {} end
  self.hint = opts.hint or "A Open   B Back"
  self.empty = opts.empty
  self.onIndex = opts.onIndex
  self.onClose = opts.onClose
  self.index, self.scroll = opts.index or 1, 0
  self.screenId = "GleamingDebugCards"
  self:refresh()
  return self
end

function Cards.wantsFillScale(_) return true end
function Cards.drawsWidescreen(_) return true end

-- Reads the cards again (when a mod's page closes over it).
function Cards:refresh()
  self.cards = self.cardsFn(self) or {}
  local total = #self.cards
  self.index = math.max(1, math.min(self.index, math.max(1, total)))
  self.scroll = Cards.scrollFor(self.index, self.scroll, total)
end

Cards.say = List.say
Cards.playSfx = List.playSfx
Cards.close = List.close
Cards.update = List.update

function Cards:step(pressed)
  if pressed("b") then
    self:playSfx("Sfx_ReadText2")
    return self:close()
  end
  if pressed("a") then
    local card = self.cards[self.index]
    if card and card.action then
      self:playSfx("Sfx_ReadText2")
      card.action(self, card)
    end
    return
  end
  for _, key in ipairs({ "up", "down", "left", "right" }) do
    if pressed(key) then
      self.index = Cards.move(self.index, #self.cards, key)
      self.scroll = Cards.scrollFor(self.index, self.scroll, #self.cards)
      if self.onIndex then self.onIndex(self.index) end
      return
    end
  end
end

function Cards:layoutNow()
  return Cards.layout({
    title = self.title, cards = self.cards, index = self.index, scroll = self.scroll, hint = self.hint,
    note = self.note, noteColour = self.noteColour, empty = self.empty,
  })
end

Cards.draw = List.draw
Cards.drawWidescreen = List.drawWidescreen

return Cards
