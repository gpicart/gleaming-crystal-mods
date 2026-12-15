-- The garden pen's two screens as draw lists in gleaming_ui's format,
-- ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/PenList.lua and ui/HoneyMenu.lua):
--
--   the sign's list     [fence] Garden pen          4/12 seen
--                       one card of 24 px per row: the group's name, "Rare"
--                       (orange) or "Hidden ability" (purple, Red's with
--                       Gleaming Abilities), "Honey" when the honey on the
--                       tree draws that group; then its Pokemon's icons, in
--                       their colours once seen, grey shapes before; a
--                       group not open yet shows "???".  The footer: the
--                       picked one's name, and the pen's chances
--   the tree's menu     [fence] Honey tree            ¥3,000
--                       a row of 12 px per honey: a drop in its colour, its
--                       name, its price at the right (the one on the tree:
--                       "On: 2 left"); a group not open yet is a grey drop
--                       and "???".  The footer: who the picked honey draws
--                       (or why it can't be had), the keys, the rare chance
--
-- Pure: an icon is { call = "icon", species, seen }, drawn by the screens
-- (src/PenScreens.lua).
local PenView = {}

PenView.W, PenView.H, PenView.FOOT_Y, PenView.RIGHT = 160, 144, 120, 156
PenView.BAR = { 88, 152, 48 }
-- Gleaming's tile for the pen: a fence.
PenView.ICON = {
  ".#...#...#", "##########", ".#...#...#", ".#...#...#",
  "##########", ".#...#...#", ".#...#...#", ".#...#...#",
}
PenView.CURSOR = { "#...", "##..", "###.", "####", "###.", "##..", "#..." }
PenView.UP = { "...#...", "..###..", ".#####.", "#######" }
PenView.DOWN = { "#######", ".#####.", "..###..", "...#..." }
PenView.DROP = { ".###.", "#####", "#####", "#####", ".###." }
PenView.COLOURS = {
  rare = { 232, 120, 24 }, hidden = { 136, 80, 192 }, honey = { 200, 136, 16 },
}

-- ------------------------------------------------------------ shared

local function right(out, kit, text, x, y, colour)
  out[#out + 1] = { small = text, x = x - kit.SmallFont.width(text), y = y, colour = colour }
end

local function paper(out, C)
  out[#out + 1] = { rect = C.paper, x = 0, y = 20, w = PenView.W, h = PenView.FOOT_Y - 20 }
end

-- The footer: `lines[1]` dark, `lines[2]` grey.
local function footer(out, kit, lines)
  local C = kit.Palette.COL
  local y0 = PenView.FOOT_Y
  out[#out + 1] = { rect = C.panel, x = 0, y = y0, w = PenView.W, h = PenView.H - y0 }
  out[#out + 1] = { rect = C.rule, x = 0, y = y0, w = PenView.W, h = 1 }
  for i = 1, 2 do
    local line = lines[i]
    if line and line ~= "" then
      out[#out + 1] = { small = kit.Draw.fit(line, PenView.W - 8), x = 5, y = y0 + 4 + (i - 1) * 9,
        colour = i == 1 and C.ink or C.grey }
    end
  end
end

-- "BABY HONEY" -> "Baby Honey".
function PenView.title(s)
  s = tostring(s or ""):lower()
  return (s:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end

function PenView.yen(n)
  local s = tostring(math.floor(tonumber(n) or 0))
  return "¥" .. (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- ------------------------------------------------------------ the list

PenView.ROWS = 4
PenView.CARD_Y, PenView.CARD_H = 21, 24
PenView.ICON_X, PenView.ICON_W = 8, 16
PenView.LIST_TITLE = "Garden pen"
PenView.LOCKED, PenView.UNSEEN = "???", "???"
PenView.RARE, PenView.HIDDEN, PenView.HONEY = "Rare", "Hidden ability", "Honey"

-- Seen over the open rows: seen, total.
function PenView.count(rows)
  local seen, total = 0, 0
  for _, r in ipairs(rows or {}) do
    for _, m in ipairs(r.mons or {}) do
      total = total + 1
      if m.seen then seen = seen + 1 end
    end
  end
  return seen, total
end

-- The cursor { row, col } and the first row shown after `key`.
function PenView.step(row, col, offset, rows, key)
  local n = #rows
  if key == "up" then row = row - 1
  elseif key == "down" then row = row + 1
  elseif key == "left" then col = col - 1
  elseif key == "right" then col = col + 1 end
  row = math.max(1, math.min(n, row))
  local m = #((rows[row] or {}).mons or {})
  col = math.max(1, math.min(math.max(1, m), col))
  if row <= offset then offset = row - 1 end
  if row > offset + PenView.ROWS then offset = row - PenView.ROWS end
  return row, col, math.max(0, offset)
end

-- One group's card at `y` (the `k`th shown, row `i` of the list).
function PenView.card(out, kit, r, i, y, k, v)
  local C, P, Font = kit.Palette.COL, PenView.COLOURS, kit.SmallFont
  if k > 1 then out[#out + 1] = { rect = C.rule, x = 8, y = y, w = PenView.W - 16, h = 1 } end
  out[#out + 1] = { small = r.label, x = PenView.ICON_X, y = y + 2, colour = C.ink }
  local tag = r.hidden and PenView.HIDDEN or (r.rare and PenView.RARE) or nil
  if tag then right(out, kit, tag, PenView.RIGHT, y + 2, r.hidden and P.hidden or P.rare) end
  if r.honey then
    local x = PenView.RIGHT - (tag and (Font.width(tag) + 5) or 0)
    right(out, kit, PenView.HONEY, x, y + 2, P.honey)
  end
  if r.locked then
    out[#out + 1] = { small = PenView.LOCKED, x = PenView.ICON_X + 2, y = y + 13, colour = C.faint }
    if i == v.row then out[#out + 1] = { glyph = PenView.CURSOR, x = 2, y = y + 13, colour = C.ink } end
  end
  for j, m in ipairs(r.mons or {}) do
    local x = PenView.ICON_X + (j - 1) * PenView.ICON_W
    if i == v.row and j == v.col then
      out[#out + 1] = { rect = C.picked, x = x - 1, y = y + 8, w = PenView.ICON_W + 2, h = 16, r = 2 }
    end
    out[#out + 1] = { call = "icon", species = m.species, seen = m.seen, x = x, y = y + 8 }
  end
end

-- v = { rows, row, col, offset, names (species -> name), odds (the
-- chances' line) }.  A row: { label, locked, rare, hidden, honey, mons =
-- { { species, seen } } }.
function PenView.list(v, kit)
  local out = {}
  local C = kit.Palette.COL
  local rows = v.rows or {}
  local offset = v.offset or 0
  paper(out, C)
  for k = 1, PenView.ROWS do
    local i = offset + k
    local r = rows[i]
    if not r then break end
    PenView.card(out, kit, r, i, PenView.CARD_Y + (k - 1) * PenView.CARD_H, k, v)
  end
  if offset > 0 then out[#out + 1] = { glyph = PenView.UP, x = 76, y = 21, colour = C.ink } end
  if offset + PenView.ROWS < #rows then
    out[#out + 1] = { glyph = PenView.DOWN, x = 76, y = 115, colour = C.ink }
  end
  local r = rows[v.row or 1] or {}
  local m = (r.mons or {})[v.col or 1]
  local name
  if r.locked then name = PenView.LOCKED
  elseif m then name = m.seen and ((v.names and v.names(m.species)) or m.species) or PenView.UNSEEN end
  footer(out, kit, { name or "", v.odds })
  local seen, total = PenView.count(rows)
  kit.Draw.bar(out, PenView.LIST_TITLE, PenView.BAR, PenView.ICON, ("%d/%d seen"):format(seen, total))
  return out
end

-- ------------------------------------------------------------ the menu

PenView.MENU_ROWS = 8
PenView.ROW_Y, PenView.ROW_H = 21, 12
PenView.MENU_TITLE = "Honey tree"
PenView.FOOTER = {
  any = "Any rare visitor",
  locked = "Not yet...",
  poor = "You don't have enough money.",
  keys = "A: spread   B: back",
  rare = "Rare %d%%",
  left = "On: %d left",
}

-- v = { rows, index, money, rare (percent), line }.  A row: { key, label,
-- colour, locked, price, left (visits left when it is on the tree), draws
-- (the footer's text) }.
function PenView.menu(v, kit)
  local out = {}
  local C, P = kit.Palette.COL, PenView.COLOURS
  local rows = v.rows or {}
  paper(out, C)
  for i = 1, math.min(#rows, PenView.MENU_ROWS) do
    local r = rows[i]
    local y = PenView.ROW_Y + (i - 1) * PenView.ROW_H
    if i == v.index then
      out[#out + 1] = { rect = C.picked, x = 0, y = y, w = PenView.W, h = PenView.ROW_H }
      out[#out + 1] = { glyph = PenView.CURSOR, x = 1, y = y + 2, colour = C.ink }
    end
    out[#out + 1] = { glyph = PenView.DROP, x = 8, y = y + 3, colour = r.locked and C.faint or r.colour }
    out[#out + 1] = { small = r.locked and PenView.LOCKED or kit.Draw.fit(r.label, 80), x = 16, y = y + 2,
      colour = r.locked and C.faint or C.ink }
    if r.left then
      right(out, kit, PenView.FOOTER.left:format(r.left), PenView.RIGHT, y + 2, P.honey)
    elseif not r.locked then
      right(out, kit, PenView.yen(r.price), PenView.RIGHT, y + 2, C.ink)
    end
  end
  local r = rows[v.index or 1] or {}
  local first = v.line or (r.locked and PenView.FOOTER.locked) or r.draws or ""
  footer(out, kit, { first, PenView.FOOTER.keys })
  if not r.locked then
    right(out, kit, PenView.FOOTER.rare:format(v.rare or 0), PenView.RIGHT, PenView.FOOT_Y + 13, P.rare)
  end
  kit.Draw.bar(out, PenView.MENU_TITLE, PenView.BAR, PenView.ICON, PenView.yen(v.money or 0))
  return out
end

-- The menu's cursor after `key` (wrapping, as Gleaming's).
function PenView.menuStep(index, n, key)
  if n <= 0 then return 1 end
  if key == "up" then return index > 1 and index - 1 or n end
  if key == "down" then return index < n and index + 1 or 1 end
  return index
end

return PenView
