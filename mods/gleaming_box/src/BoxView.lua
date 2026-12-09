-- The box screen as a draw list (docs/dev/dex-dexnav-box-plan.md,
-- gleaming_box PR 1), in gleaming_ui's format (its src/Draw.lua):
--
--   the bar     20 px, dark: the box's tile (72 px from x 3: the box
--               glyph, ◀ and ▶, the name centred between them) in the box's
--               colour; at the right, how full the box is ("12/20"), "SEL"
--               and SELECT's mode on a pill (Menu red, Swap blue, Item
--               orange)
--   the grid    the box's 20 cells, five columns of 19 px by four rows 20
--               px apart from y 22; an empty cell is a grey dot
--   the party   a band from y 103: "Party" and "n/6", six cells of 16x19
--               from y 119
--   the cursor  the picked cell lit with the highlight and outlined in the
--               mode's colour; the Pokemon being moved is drawn 4 px above
--               the cursor's cell and its own cell shows the dot; an item
--               being moved is a pouch on the cursor's corner.  In Item
--               mode the Pokemon holding nothing are dimmed
--   the card    x 96 to 159: a navy name line (the name, the gender at
--               the right), the picture in a white box with the
--               shiny star, the types as small pills with the level at
--               their right (two lines when they do not fit one), the
--               held item, the four moves.  On the
--               box's name: the box's name and how many it holds
--
-- The icons and the picture are { call = "icon" } and { call = "pic" }
-- entries the screen draws (Crystal's own icons, the summary's picture).
--
-- Ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/BoxView.lua).  Pure: `kit` is gleaming_ui's exports.
local BoxView = {}

BoxView.W, BoxView.H = 160, 144
BoxView.BAR_H = 20
BoxView.TILE_Y, BoxView.TILE_H = 3, 14
BoxView.BOX_X, BoxView.BOX_W = 3, 72
BoxView.LEFT_ARROW, BoxView.RIGHT_ARROW = 17, 68
BoxView.NAME_X, BoxView.NAME_W = 22, 45

BoxView.COLS, BoxView.ROWS = 5, 4
BoxView.GRID_X, BoxView.GRID_Y, BoxView.CELL, BoxView.ROW_H = 0, 22, 19, 20
BoxView.PARTY_Y, BoxView.PARTY_LABEL_Y = 103, 107
BoxView.PARTY_CELL_Y, BoxView.PARTY_W, BoxView.PARTY_H = 119, 16, 19
BoxView.LEFT_W = 96
BoxView.HELD_LIFT = 4

BoxView.CARD_X, BoxView.CARD_RIGHT = 96, 159
BoxView.NAME_LINE_Y, BoxView.NAME_LINE_H = 20, 9
BoxView.PIC_X, BoxView.PIC_Y, BoxView.PIC = 100, 30, 56
BoxView.TYPES_Y, BoxView.TYPE_H, BoxView.TYPE_GAP = 88, 9, 1
BoxView.MOVE_H = 7

BoxView.COLOURS = {
  band = { 226, 232, 242 }, nameLine = { 44, 52, 84 }, dot = { 200, 208, 220 }, dimGlyph = { 190, 196, 214 },
}
-- The box tile's colour until the box's menu gives each box its own (PR 3).
BoxView.DEFAULT_TILE = { 58, 150, 84 }

-- The box's glyph, 10x10; the arrows, 4x7.
BoxView.BOX_GLYPH = {
  "..........", ".########.", ".#......#.", ".########.", ".#..##..#.",
  ".#......#.", ".#......#.", ".########.", "..........", "..........",
}
BoxView.LEFT = { "...#", "..##", ".###", "####", ".###", "..##", "...#" }
BoxView.RIGHT = { "#...", "##..", "###.", "####", "###.", "##..", "#..." }
-- The shiny star and the held item's pouch (gleaming_party's).
BoxView.STAR = { "...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "#.....#" }
BoxView.POUCH = { ".###.", ".#.#.", "#####", "#...#", "#...#", "#####", "....." }

-- ------------------------------------------------------------ places

-- A box cell's top left (slot 1-20, row by row) and a party cell's (1-6).
function BoxView.cellXY(slot)
  local i = slot - 1
  return BoxView.GRID_X + (i % BoxView.COLS) * BoxView.CELL,
    BoxView.GRID_Y + math.floor(i / BoxView.COLS) * BoxView.ROW_H
end
function BoxView.partyXY(slot)
  return (slot - 1) * BoxView.PARTY_W, BoxView.PARTY_CELL_Y
end

-- The rectangle of a place: { x, y, w, h }.
function BoxView.rect(place)
  if not place then return nil end
  if place.area == "name" then
    return { x = BoxView.BOX_X, y = BoxView.TILE_Y, w = BoxView.BOX_W, h = BoxView.TILE_H }
  end
  if place.area == "party" then
    local x, y = BoxView.partyXY(place.slot)
    return { x = x, y = y, w = BoxView.PARTY_W, h = BoxView.PARTY_H }
  end
  local x, y = BoxView.cellXY(place.slot)
  return { x = x, y = y, w = BoxView.CELL, h = BoxView.CELL }
end

-- Where a 16x16 icon goes in a cell.
function BoxView.iconAt(rect)
  return rect.x + math.floor((rect.w - 16) / 2), rect.y + 1
end

-- ------------------------------------------------------------ the bar

function BoxView.bar(kit, out, view)
  local C, SmallFont, Draw = kit.Palette.COL, kit.SmallFont, kit.Draw
  out[#out + 1] = { rect = C.bar, x = 0, y = 0, w = BoxView.W, h = BoxView.BAR_H }
  out[#out + 1] = { rect = C.barRule, x = 0, y = BoxView.BAR_H - 1, w = BoxView.W, h = 1 }
  local c = view.tileColour or BoxView.DEFAULT_TILE
  local dark = { math.floor(c[1] * 0.6), math.floor(c[2] * 0.6), math.floor(c[3] * 0.6) }
  out[#out + 1] = { rect = dark, x = BoxView.BOX_X, y = BoxView.TILE_Y, w = BoxView.BOX_W, h = BoxView.TILE_H, r = 3 }
  out[#out + 1] = { rect = c, x = BoxView.BOX_X, y = BoxView.TILE_Y, w = BoxView.BOX_W, h = BoxView.TILE_H - 1, r = 3 }
  out[#out + 1] = { glyph = BoxView.BOX_GLYPH, x = BoxView.BOX_X + 2, y = BoxView.TILE_Y + 1, colour = C.white }
  local arrows = view.onName and C.white or BoxView.COLOURS.dimGlyph
  out[#out + 1] = { glyph = BoxView.LEFT, x = BoxView.LEFT_ARROW, y = 6, colour = arrows }
  out[#out + 1] = { glyph = BoxView.RIGHT, x = BoxView.RIGHT_ARROW, y = 6, colour = arrows }
  local name = Draw.fit(view.boxName or "", BoxView.NAME_W)
  out[#out + 1] = { small = name, x = BoxView.NAME_X + math.floor((BoxView.NAME_W - SmallFont.width(name)) / 2),
    y = 6, colour = C.white }
  -- The mode's pill at the right, "SEL" before it, the count before that.
  local pill = BoxView.pill(kit, view.mode)
  out[#out + 1] = { rect = pill.colour, x = pill.x, y = 5, w = pill.w, h = 10, r = 4 }
  out[#out + 1] = { small = pill.label, x = pill.x + 4, y = 6, colour = C.white }
  out[#out + 1] = { small = BoxView.SEL, x = pill.selX, y = 6, colour = BoxView.COLOURS.dimGlyph }
  if view.boxCount then
    local note = ("%d/%d"):format(view.boxCount, BoxView.COLS * BoxView.ROWS)
    out[#out + 1] = { small = note, x = pill.selX - 6 - SmallFont.width(note), y = 6, colour = C.barNote }
  end
end

-- SELECT's modes: the pill's word and colour, also the cursor's outline.
BoxView.MODES = {
  [0] = { name = "Menu", colour = { 216, 56, 48 } },
  [1] = { name = "Swap", colour = { 48, 144, 216 } },
  [2] = { name = "Item", colour = { 232, 152, 32 } },
}
BoxView.SEL = "SEL"
BoxView.PILL_RIGHT = 156

-- The mode's pill: { x, w, label, colour, selX }.
function BoxView.pill(kit, mode)
  local m = BoxView.MODES[mode or 0] or BoxView.MODES[0]
  local w = kit.SmallFont.width(m.name) + 8
  local x = BoxView.PILL_RIGHT - w + 1
  return { x = x, w = w, label = m.name, colour = m.colour, selX = x - 4 - kit.SmallFont.width(BoxView.SEL) }
end

-- The cursor's outline: the mode's colour.
function BoxView.cursorColour(mode)
  return (BoxView.MODES[mode or 0] or BoxView.MODES[0]).colour
end

-- ------------------------------------------------------------ the left

-- One cell: the cursor under it, then the icon (or the dot).
local function cell(kit, out, rect, c, area, slot, view)
  local C = kit.Palette.COL
  local picked = view.cursor and view.cursor.area == area and view.cursor.slot == slot
  if picked then
    out[#out + 1] = { rect = C.picked, x = rect.x, y = rect.y, w = rect.w, h = rect.h, r = 3 }
    out[#out + 1] = { outline = BoxView.cursorColour(view.mode), x = rect.x, y = rect.y, w = rect.w, h = rect.h }
  end
  if c and c.mon and not c.held then
    local ix, iy = BoxView.iconAt(rect)
    out[#out + 1] = { call = "icon", area = area, slot = slot, x = ix, y = iy, picked = picked, dim = c.dim }
  else
    out[#out + 1] = { rect = BoxView.COLOURS.dot, x = rect.x + math.floor(rect.w / 2) - 1,
      y = rect.y + math.floor(rect.h / 2) - 1, w = 2, h = 2 }
  end
end

function BoxView.left(kit, out, view)
  local C, SmallFont = kit.Palette.COL, kit.SmallFont
  out[#out + 1] = { rect = C.paper, x = 0, y = BoxView.BAR_H, w = BoxView.LEFT_W, h = BoxView.PARTY_Y - BoxView.BAR_H }
  out[#out + 1] = { rect = BoxView.COLOURS.band, x = 0, y = BoxView.PARTY_Y, w = BoxView.LEFT_W,
    h = BoxView.H - BoxView.PARTY_Y }
  out[#out + 1] = { rect = C.rule, x = 0, y = BoxView.PARTY_Y, w = BoxView.LEFT_W, h = 1 }
  out[#out + 1] = { small = "Party", x = 4, y = BoxView.PARTY_LABEL_Y, colour = C.grey }
  local count = ("%d/6"):format(view.partyCount or 0)
  out[#out + 1] = { small = count, x = 92 - SmallFont.width(count), y = BoxView.PARTY_LABEL_Y, colour = C.grey }
  for slot = 1, BoxView.COLS * BoxView.ROWS do
    cell(kit, out, BoxView.rect({ area = "box", slot = slot }), view.cells and view.cells[slot], "box", slot, view)
  end
  for slot = 1, 6 do
    cell(kit, out, BoxView.rect({ area = "party", slot = slot }), view.party and view.party[slot], "party", slot, view)
  end
end

-- ------------------------------------------------------------ the card

-- A small type pill (9 px high, so two lines of them leave room for the
-- item and four moves).  Returns its width.
function BoxView.typePill(kit, out, t, x, y)
  local Draw, Palette = kit.Draw, kit.Palette
  local label = Draw.typeName(t)
  local colour = Palette.type(t)
  local w = kit.SmallFont.width(label) + 6
  out[#out + 1] = { rect = colour, x = x, y = y, w = w, h = BoxView.TYPE_H, r = 3 }
  out[#out + 1] = { small = label, x = x + 3, y = y + 1, colour = Palette.inkOn(colour) }
  return w
end

-- The types from (x, y); a second one on the next line when the two do not
-- fit before `right`.  Returns the y under the last line.
function BoxView.types(kit, out, types, x, y, right)
  local cx, cy = x, y
  for i, t in ipairs(types or {}) do
    local w = kit.SmallFont.width(kit.Draw.typeName(t)) + 6
    if i > 1 and cx + w > right then cx, cy = x, cy + BoxView.TYPE_H + BoxView.TYPE_GAP end
    BoxView.typePill(kit, out, t, cx, cy)
    cx = cx + w + 2
  end
  return cy + BoxView.TYPE_H
end

-- The card: `card` = { name, gender, level, shiny, egg, eggText, types,
-- itemName, moves } for a Pokemon, { box, count } for the box's name, or
-- { empty = true }.
function BoxView.card(kit, out, card)
  local C, SmallFont, Draw = kit.Palette.COL, kit.SmallFont, kit.Draw
  local x0, x1 = BoxView.CARD_X, BoxView.CARD_RIGHT
  out[#out + 1] = { rect = C.panel, x = x0, y = BoxView.BAR_H, w = x1 - x0 + 1, h = BoxView.H - BoxView.BAR_H }
  out[#out + 1] = { rect = C.rule, x = x0, y = BoxView.BAR_H, w = 1, h = BoxView.H - BoxView.BAR_H }
  out[#out + 1] = { rect = BoxView.COLOURS.nameLine, x = x0 + 1, y = BoxView.NAME_LINE_Y, w = x1 - x0,
    h = BoxView.NAME_LINE_H }
  if not card then return end
  local left, right = x0 + 4, x1 - 3
  local line = BoxView.NAME_LINE_Y + 1
  if card.box then
    out[#out + 1] = { small = Draw.fit(card.box, right - left), x = left, y = line, colour = C.white }
    if card.count then out[#out + 1] = { small = card.count, x = left, y = BoxView.PIC_Y + 2, colour = C.grey } end
    return
  end
  if card.empty then
    out[#out + 1] = { small = "Empty", x = left, y = BoxView.PIC_Y + 2, colour = C.grey }
    return
  end
  -- The name line: the name, the gender at the right edge.
  local mark, markColour = Draw.gender(card.gender)
  local markW = mark and SmallFont.width(mark) + 2 or 0
  out[#out + 1] = { small = Draw.fit(card.name or "", right - left - markW), x = left, y = line, colour = C.white }
  if mark then
    out[#out + 1] = { small = mark, x = right - SmallFont.width(mark) + 1, y = line, colour = markColour }
  end
  -- The picture.
  local px, py, size = BoxView.PIC_X, BoxView.PIC_Y, BoxView.PIC
  out[#out + 1] = { rect = C.rule, x = px - 1, y = py - 1, w = size + 2, h = size + 2, r = 4 }
  out[#out + 1] = { rect = C.paper, x = px, y = py, w = size, h = size, r = 3 }
  out[#out + 1] = { call = "pic", x = px, y = py, egg = card.egg }
  local y = py + size + 2
  if card.egg then
    for j, text in ipairs(card.eggText or {}) do
      if y + (j - 1) * 9 > BoxView.H - 8 then break end
      out[#out + 1] = { small = text, x = left, y = y + (j - 1) * 9, colour = C.ink }
    end
    return
  end
  if card.shiny then out[#out + 1] = { glyph = BoxView.STAR, x = px + size - 8, y = py + 1, colour = C.gold } end
  -- The level at the right of the first line of types; a second type that
  -- does not fit beside the first and the level goes under it.
  local level = card.level and ("Lv%d"):format(card.level) or nil
  local levelW = level and SmallFont.width(level) or 0
  if level then out[#out + 1] = { small = level, x = right - levelW + 1, y = y + 1, colour = C.ink } end
  y = BoxView.types(kit, out, card.types, left, y, right - levelW - 1) + 2
  if card.itemName then
    out[#out + 1] = { glyph = BoxView.POUCH, x = left, y = y, colour = C.grey }
    out[#out + 1] = { small = Draw.fit(card.itemName, right - left - 7), x = left + 7, y = y, colour = C.grey }
    y = y + BoxView.MOVE_H
  end
  -- The moves start under the item, or where they would be under it.
  y = math.max(y, BoxView.H - 4 * BoxView.MOVE_H - 1)
  for j, move in ipairs(card.moves or {}) do
    if j > 4 then break end
    out[#out + 1] = { small = Draw.fit(move, right - left + 1), x = left, y = y + (j - 1) * BoxView.MOVE_H,
      colour = C.ink }
  end
end

-- ------------------------------------------------------------ the screen

-- The whole screen but the engine's boxes (a message).  `view` = Box.view's:
-- { boxName, boxCount, tileColour, onName, cells, party, partyCount,
-- cursor, held, card }.
function BoxView.layout(kit, view)
  local out = {}
  BoxView.bar(kit, out, view)
  BoxView.left(kit, out, view)
  BoxView.card(kit, out, view.card)
  if view.cursor and view.cursor.area == "name" then
    local r = BoxView.rect(view.cursor)
    out[#out + 1] = { outline = BoxView.cursorColour(view.mode), x = r.x - 1, y = r.y - 1, w = r.w + 2, h = r.h + 2 }
  end
  -- The Pokemon being moved, over its new place.
  if view.held then
    local r = BoxView.rect(view.cursor)
    local ix, iy = BoxView.iconAt(r)
    if view.cursor.area == "name" then iy = r.y + r.h - 6 end
    out[#out + 1] = { call = "icon", held = true, x = ix, y = iy - BoxView.HELD_LIFT, picked = true }
  end
  -- The item being moved: the pouch on the cursor's corner, on a white chip.
  if view.heldItem and view.cursor.area ~= "name" then
    local r = BoxView.rect(view.cursor)
    out[#out + 1] = { rect = kit.Palette.COL.paper, x = r.x + r.w - 8, y = r.y - 2, w = 8, h = 9, r = 2 }
    out[#out + 1] = { outline = BoxView.cursorColour(view.mode), x = r.x + r.w - 8, y = r.y - 2, w = 8, h = 9 }
    out[#out + 1] = { glyph = BoxView.POUCH, x = r.x + r.w - 7, y = r.y, colour = BoxView.MODES[2].colour }
  end
  return out
end

return BoxView
