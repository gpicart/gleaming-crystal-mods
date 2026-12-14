-- The item PC's Withdraw and Toss lists, as the bag's cards
-- (docs/dev/screens-rest-plan.md, PR 5; Gleaming Crystal's PcItemsView).
--
-- The engine's ItemPcMenu keeps the model: the rows (one per stack), the
-- cursor, its four-row window and scroll, the CANCEL row, SELECT's move, the
-- quantity box, the yes/no and the messages.  This module draws only the
-- list of those two phases (ItemPcMenu.drawList):
--
--   the bar    the bag's dark bar: an "Item PC" tile, a green "Withdraw" or
--              red "Toss" pill, and the stacks in use ("5/50") at the right
--   the cards  the engine's four rows as src/BagView.lua's cards from y 21:
--              the item's drawing, its name, the count, the description; the
--              CANCEL row a card with "Cancel" alone
--
-- The engine's drawPanel still draws its quantity box, its yes/no and its
-- lines over the bottom after the list, only while one is up, as the bag
-- does.  The PC's other menus are gleaming_ui's MENUS.  Pure but for the
-- drawing.
local MODULE = ...
local BagView = require((MODULE:gsub("PcItemsView$", "BagView")))

local PcItemsView = {}

PcItemsView.VISIBLE = 4
PcItemsView.CAPACITY = 50
PcItemsView.TITLE = "Item PC"
PcItemsView.TAGS = {
  withdraw = { label = "Withdraw", colour = { 48, 168, 72 } },
  toss = { label = "Toss", colour = { 216, 72, 56 } },
}
PcItemsView.CANCEL = "Cancel"

-- The cards in view: { index, row, y, picked, cancel, moving } for the
-- engine's four places (its scroll as it is), the CANCEL row after the last
-- stack.  A stack that cannot be tossed (a key item, an HM) shows no count,
-- as Crystal's list.
function PcItemsView.cards(menu)
  local out = {}
  local rows = menu.rows or {}
  local total = #rows + 1
  for k = 1, PcItemsView.VISIBLE do
    local i = (menu.scroll or 0) + k
    if i > total then break end
    local row = rows[i]
    local cancel = row == nil
    if not cancel and menu.cantToss and menu:cantToss(row.id) then
      row = { id = row.id, name = row.name, count = row.count, showCount = false }
    end
    out[#out + 1] = { index = i, row = row, cancel = cancel,
      y = BagView.CARD_Y + (k - 1) * BagView.CARD_H, picked = i == menu.listIndex }
  end
  return out
end

-- The bar: { tag = { label, colour }, count }.
function PcItemsView.bar(menu)
  local cap = menu.capacity or PcItemsView.CAPACITY
  return { tag = PcItemsView.TAGS[menu.phase] or PcItemsView.TAGS.withdraw,
    count = ("%d/%d"):format(#(menu.rows or {}), cap) }
end

-- The cursor is hollow while the quantity box, a question or a line is up,
-- not while SELECT moves a stack (the engine's own rule).
function PcItemsView.hollow(menu)
  return not menu.switching and (menu.message or menu.qtyState or menu.confirm) and true or false
end

-- ------------------------------------------------------------ drawing

function PcItemsView.draw(menu, ctx)
  local P = BagView.paint
  local C = BagView.COLOURS
  local SmallFont = BagView.SmallFont
  local bar = PcItemsView.bar(menu)
  P.fill(C.bar, 0, 0, BagView.W, BagView.BAR_H)
  P.fill(C.barRule, 0, BagView.BAR_H - 1, BagView.W, 1)
  local tw = BagView.NAME_DX + SmallFont.width(PcItemsView.TITLE) + 4
  BagView.drawTile("ITEM_PC", BagView.BAR_X, BagView.TILE_Y, tw, true, nil, PcItemsView.TITLE)
  local tagW = SmallFont.width(bar.tag.label) + 8
  local tx = BagView.BAR_X + tw + 4
  P.fill(bar.tag.colour, tx, BagView.TILE_Y + 1, tagW, BagView.TILE_H - 2, 4)
  SmallFont.print(bar.tag.label, tx + 4, BagView.TILE_Y + 3, C.white)
  SmallFont.print(bar.count, BagView.RIGHT - SmallFont.width(bar.count), BagView.TILE_Y + 3, C.dimGlyph)
  P.fill(C.paper, 0, BagView.BAR_H, BagView.W, BagView.H - BagView.BAR_H)
  -- BagView's cards read the bag's fields: the PC's cursor and hollow rule.
  local view = { items = menu.items, game = menu.game, switching = menu.switching,
    gleamingHollow = PcItemsView.hollow(menu) }
  local hollow = PcItemsView.hollow(menu)
  for k, entry in ipairs(PcItemsView.cards(menu)) do
    if entry.cancel then
      local y = entry.y
      if entry.picked then P.fill(C.picked, 0, y, BagView.W, BagView.CARD_H)
      elseif k > 1 then P.fill(C.rule, 8, y, BagView.W - 16, 1) end
      P.text(PcItemsView.CANCEL, BagView.TEXT_X, y + 8, entry.picked and C.picked or C.paper, C.grey)
      if entry.picked then P.cursor(0, y + 8, hollow) end
    else
      BagView.drawCard(view, entry, ctx, k == 1, "ITEM")
    end
  end
  if (menu.scroll or 0) > 0 then P.arrow(0, BagView.CARD_Y + 1, true) end
  if (menu.scroll or 0) + PcItemsView.VISIBLE < #(menu.rows or {}) + 1 then
    P.arrow(0, BagView.CARD_Y + PcItemsView.VISIBLE * BagView.CARD_H + 2, false)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return PcItemsView
