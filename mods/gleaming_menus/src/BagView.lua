-- The bag, drawn in pixels (docs/dev/ui-plan.md, gleaming_menus PR 2),
-- Gleaming Crystal's bag on the original Crystal.
--
-- The engine's PackMenu keeps the model: the rows, the cursor, the scroll,
-- the pockets, the submenus and every action.  This module draws it:
--
--   the bar    20 px, the START phone's dark bar, a tile per pocket
--              (src/BagIcons.lua): 14 px wide, the open one 58 px with its
--              name in the small font
--   the cards  five rows of 24 px from y 21 (the engine's VISIBLE_ROWS, so
--              its scroll is used as it is): the item's kind as a 20 px tile
--              (src/ItemIcons.lua), its name in the game's font, its
--              quantity at the right ("×3", a TM's number), its description
--              in two lines of the small font; the picked row on the
--              phone's yellow highlight with the cursor
--   messages   the engine prints them in its description box: the box is
--              drawn over the bottom of the list only while one is up
--
-- The small font is gleaming_ui's (BagView.use(kit)).  The pure parts (the
-- bar's layout, the descriptions, the rows in view) work without LOVE, for
-- the tests.
local MODULE = ...
local BagIcons = require((MODULE:gsub("BagView$", "BagIcons")))
local ItemIcons = require((MODULE:gsub("BagView$", "ItemIcons")))
local Text = require((MODULE:gsub("BagView$", "Text")))

local BagView = {}

-- gleaming_ui's small font (kit.SmallFont): print, width, fit.
local SmallFont
function BagView.use(kit)
  SmallFont = kit.SmallFont
  BagView.SmallFont = SmallFont
end

BagView.W, BagView.H = 160, 144
BagView.BAR_H = 20
BagView.TILE_Y, BagView.TILE_H = 3, 14
BagView.TILE_W, BagView.OPEN_W, BagView.TILE_GAP = 14, 58, 2
BagView.BAR_X = 3
BagView.NAME_DX = 15
BagView.CARD_Y, BagView.CARD_H, BagView.ROWS = 21, 24, 5
BagView.ICON_X, BagView.ICON = 9, 20
BagView.TEXT_X, BagView.RIGHT = 35, 156
BagView.DESC_W = 121
BagView.CARD_LINES = 2

BagView.COLOURS = {
  paper = { 248, 248, 248 }, ink = { 24, 24, 32 }, grey = { 120, 128, 144 },
  rule = { 200, 208, 220 }, picked = { 255, 232, 160 }, pickedGrey = { 96, 88, 56 },
  bar = { 32, 36, 56 }, barRule = { 72, 78, 104 }, white = { 248, 248, 248 },
  dimGlyph = { 190, 196, 214 },
}
local COL = BagView.COLOURS

BagView.EMPTY = "Empty"

-- ------------------------------------------------------------ pure parts

-- The bar: one entry per pocket, { id, x, w, open }.
function BagView.barLayout(pockets, openIndex)
  local out, x = {}, BagView.BAR_X
  for i, p in ipairs(pockets or {}) do
    local open = i == openIndex
    local w = open and BagView.OPEN_W or BagView.TILE_W
    out[#out + 1] = { id = p.id, x = x, w = w, open = open }
    x = x + w + BagView.TILE_GAP
  end
  return out
end

-- A tile's colour when it is not the open one: darker, toward the bar.
function BagView.dim(c)
  return { math.floor(c[1] * 0.55 + 20), math.floor(c[2] * 0.55 + 20), math.floor(c[3] * 0.55 + 20) }
end

-- `text` in lines of at most `width` pixels of the small font, word by word
-- (a word longer than a line is cut with SmallFont.fit).
function BagView.wrap(text, width)
  local lines, cur = {}, ""
  for word in tostring(text or ""):gmatch("%S+") do
    local t = cur == "" and word or (cur .. " " .. word)
    if SmallFont.width(t) > width and cur ~= "" then
      lines[#lines + 1] = cur
      cur = word
    else
      cur = t
    end
    if SmallFont.width(cur) > width then cur = SmallFont.fit(cur, width) end
  end
  if cur ~= "" then lines[#lines + 1] = cur end
  return lines
end

-- The second halves of Crystal's descriptions that follow a real hyphen
-- ("fire-<NEXT>type", "gold-<NEXT>colored"); any other hyphen at the break
-- cuts one word ("catch-<NEXT>ing").
BagView.COMPOUNDS = { type = true, colored = true }
function BagView.rejoin(rest)
  if BagView.COMPOUNDS[rest] then return "-" .. rest end
  return rest
end

-- A description's text as one line: the extractor's <NEXT> and a '\n'
-- joined with a space.
function BagView.plain(text)
  local s = tostring(text or "")
  s = s:gsub("%-<NEXT>(%l+)", BagView.rejoin):gsub("%-\n(%l+)", BagView.rejoin)
  s = s:gsub("<NEXT>", " "):gsub("[\n\f\v]", " ")
  return (s:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- Logged once each: a description longer than the lines it is given.
BagView.cut = {}

-- The lines of a description: at most `max` lines of `width` pixels.  A
-- longer text is cut (the last line ends in "..."), and logged once.
function BagView.describe(text, max, width, log)
  local lines = BagView.wrap(BagView.plain(text), width or BagView.DESC_W)
  max = max or BagView.CARD_LINES
  if #lines > max then
    local key = tostring(text)
    if not BagView.cut[key] then
      BagView.cut[key] = true
      if log then log("bag: a description longer than %d lines, cut: %q", max, BagView.plain(text)) end
    end
    local last = table.concat(lines, " ", max)
    for i = #lines, max, -1 do lines[i] = nil end
    lines[max] = SmallFont.fit(last .. " ...", width or BagView.DESC_W)
  end
  return lines
end

-- A row's description text: the move's for a TM or HM (as the engine's
-- PackMenu:description), else the item's.
function BagView.rowText(menu, row)
  if not row then return nil end
  local items = menu.items or {}
  local def = items[row.id]
  local moveId = def and def.teaches
  if moveId then
    local moves = menu.game and menu.game.data and menu.game.data.moves
    local move = moves and moves[moveId]
    if move and move.description then return move.description end
  end
  return def and def.description or nil
end

-- What a card shows: { name, right (the quantity or the TM's number, or
-- nil), lines }.
function BagView.card(menu, row, pocket, log, descW)
  local name = (row.tmhmLabel and row.teaches) or row.name or tostring(row.id)
  local right
  if pocket == "TM_HM" then
    -- The machine's own name ("TM01", "HM05"), Crystal's tmhm label else.
    local def = menu.items and menu.items[row.id]
    right = (def and def.name and tostring(def.name):match("^[TH]M%d+$")) or row.tmhmLabel
  elseif row.showCount ~= false and pocket ~= "KEY_ITEM" then
    right = "\xc3\x97" .. tostring(row.count or 1)
  end
  return { name = Text.mixedCase(name), right = right,
    lines = BagView.describe(BagView.rowText(menu, row), BagView.CARD_LINES, descW or BagView.DESC_W, log) }
end

-- The cards in view: { index, row, y, picked } for each of the five places.
function BagView.cards(menu)
  local out = {}
  local rows = menu.rows or {}
  for k = 1, BagView.ROWS do
    local i = (menu.scroll or 0) + k
    local row = rows[i]
    if not row then break end
    out[#out + 1] = { index = i, row = row, y = BagView.CARD_Y + (k - 1) * BagView.CARD_H,
      picked = i == menu.index }
  end
  return out
end

-- The picked row's cursor is hollow while a submenu, a message or a
-- question is over the list (ScrollingMenu's own rule), not while moving.
function BagView.hollow(menu)
  return not menu.switching and (menu.submenu or menu.qtyState or menu.confirm or menu.message) and true or false
end

-- ------------------------------------------------------------ drawing

local function setColour(c)
  love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
end

local function fill(c, x, y, w, h, r)
  setColour(c)
  if r then love.graphics.rectangle("fill", x, y, w, h, r, r)
  else love.graphics.rectangle("fill", x, y, w, h) end
end

-- The game's font at a pixel position, `ink` on `paper`.
local function text(str, px, py, paper, ink)
  local Chrome = require("src.ui.gen2.Chrome")
  love.graphics.push()
  love.graphics.translate(px, py)
  Chrome.printThrough(str, 0, 0, { paper, paper, paper, ink }, false, true)
  love.graphics.pop()
end

local function textWidth(str)
  return require("src.render.Font").width(str)
end

function BagView.drawTile(id, x, y, w, open)
  local icon = BagIcons.lookup(id)
  local c = open and icon.colour or BagView.dim(icon.colour)
  local dark = { math.floor(c[1] * 0.6), math.floor(c[2] * 0.6), math.floor(c[3] * 0.6) }
  fill(dark, x, y, w, BagView.TILE_H, 3)
  fill(c, x, y, w, BagView.TILE_H - 1, 3)
  local img = BagIcons.image(id)
  if img then
    setColour(open and COL.white or COL.dimGlyph)
    love.graphics.draw(img, x + 2, y + 1)
  end
  if open then SmallFont.print(icon.name, x + BagView.NAME_DX, y + 3, COL.white) end
end

function BagView.drawBar(menu)
  fill(COL.bar, 0, 0, BagView.W, BagView.BAR_H)
  fill(COL.barRule, 0, BagView.BAR_H - 1, BagView.W, 1)
  for _, t in ipairs(BagView.barLayout(menu.POCKETS, menu.pocketIndex)) do
    BagView.drawTile(t.id, t.x, BagView.TILE_Y, t.w, t.open)
  end
end

-- The item's tile at (x, y): the kind's colour with a darker foot and its
-- drawing, as the START phone's icons.
function BagView.drawItem(id, def, x, y)
  local icon = ItemIcons.lookup(id, def)
  local c, n = icon.colour, BagView.ICON
  local dark = { math.floor(c[1] * 0.6), math.floor(c[2] * 0.6), math.floor(c[3] * 0.6) }
  fill(dark, x, y, n, n, 3)
  fill(c, x, y, n, n - 2, 3)
  local img = ItemIcons.image(icon)
  if img then
    setColour(COL.white)
    love.graphics.draw(img, x + 2, y + 1)
  end
end

local function cursor(x, y, hollow)
  setColour(COL.ink)
  if hollow then
    love.graphics.setLineWidth(1)
    love.graphics.polygon("line", x + 1.5, y + 0.5, x + 1.5, y + 6.5, x + 5.5, y + 3.5)
  else
    love.graphics.polygon("fill", x + 1, y, x + 1, y + 7, x + 5, y + 3.5)
  end
end

-- One card.
function BagView.drawCard(menu, entry, ctx, first, pocket)
  local y = entry.y
  local picked = entry.picked
  local paper = picked and COL.picked or COL.paper
  if picked then fill(COL.picked, 0, y, BagView.W, BagView.CARD_H)
  elseif not first then fill(COL.rule, 8, y, BagView.W - 16, 1) end
  local def = menu.items and menu.items[entry.row.id]
  BagView.drawItem(entry.row.id, def, BagView.ICON_X, y + 2)
  local card = BagView.card(menu, entry.row, pocket, ctx.log)
  text(card.name, BagView.TEXT_X, y + 1, paper, COL.ink)
  if card.right then
    if pocket == "TM_HM" then
      SmallFont.print(card.right, BagView.RIGHT - SmallFont.width(card.right), y + 2, COL.ink)
    else
      text(card.right, BagView.RIGHT - textWidth(card.right), y + 1, paper, COL.ink)
    end
  end
  for j, line in ipairs(card.lines) do
    SmallFont.print(line, BagView.TEXT_X, y + 10 + (j - 1) * 7, picked and COL.pickedGrey or COL.grey)
  end
  if picked then cursor(0, y + 8, BagView.hollow(menu)) end
  if menu.switching == entry.index and not picked then cursor(0, y + 8, true) end
end

local function arrow(x, y, up)
  setColour(COL.ink)
  if up then love.graphics.polygon("fill", x, y + 3, x + 6, y + 3, x + 3, y)
  else love.graphics.polygon("fill", x, y, x + 6, y, x + 3, y + 3) end
end

function BagView.drawCards(menu, ctx)
  local pocket = menu:pocket().id
  fill(COL.paper, 0, BagView.BAR_H, BagView.W, BagView.H - BagView.BAR_H)
  local cards = BagView.cards(menu)
  if #cards == 0 then
    SmallFont.print(BagView.EMPTY, math.floor((BagView.W - SmallFont.width(BagView.EMPTY)) / 2), 70, COL.grey)
  end
  for k, entry in ipairs(cards) do BagView.drawCard(menu, entry, ctx, k == 1, pocket) end
  -- In the cursor's column, clear of the cursor (at a card's y + 8).
  if (menu.scroll or 0) > 0 then arrow(0, BagView.CARD_Y + 1, true) end
  if (menu.scroll or 0) + BagView.ROWS < #(menu.rows or {}) then arrow(0, 140, false) end
end

-- The whole screen, in place of the engine's panel.
function BagView.draw(menu, ctx)
  BagView.drawBar(menu)
  BagView.drawCards(menu, ctx)
  love.graphics.setColor(1, 1, 1, 1)
end

return BagView
