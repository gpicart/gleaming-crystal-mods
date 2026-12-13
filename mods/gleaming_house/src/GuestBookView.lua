-- The guest book (docs/dev/house-plan.md, pull request 10) as a draw list
-- in gleaming_ui's format.  Ported from Gleaming Crystal's own
-- (gpicart/gleaming-crystal, cart/runtime/ui/GuestBook.lua).
--
--   [book] Guest book            4/9 guests    the bar
--   +--------------------------------------+
--   |[spr] Mom                              |   five rows of 23 px: the
--   |      Visits 3                         |   visitor's overworld sprite,
--   |[spr] Whitney             (W 2) (L 1)  |   the name in the game's font,
--   |      Visits 3                         |   "Visits N" in the small font,
--   | ...                                   |   and for those who fight two
--   +--------------------------------------+   pills: wins (green) and
--                                               losses (red; grey at 0)
--
-- Nobody yet: "Nobody yet." in the middle.  No cursor: up and down scroll
-- a row, left and right a page.  Pure: game-font text is
-- { call = "text" }, a sprite { call = "sprite" }; the screen
-- (src/GuestBook.lua) draws them.
local GuestBookView = {}

GuestBookView.ROWS = 5
GuestBookView.LIST = { x = 4, y = 22, w = 152, h = 120 }
GuestBookView.ROW_Y, GuestBookView.ROW_H = 25, 23
GuestBookView.SPRITE_X, GuestBookView.TEXT_X = 9, 28
GuestBookView.PILL_RIGHT = 146

GuestBookView.TITLE = "Guest book"
GuestBookView.EMPTY = "Nobody yet."
GuestBookView.COUNT = "%d/%d guests"
GuestBookView.VISITS = "Visits %d"
GuestBookView.WIN, GuestBookView.LOSS = "W %d", "L %d"
GuestBookView.COLOURS = {
  bar = { 176, 112, 64 }, win = { 48, 168, 72 }, loss = { 216, 64, 48 }, zero = { 168, 172, 184 },
}
-- The bar's book.
GuestBookView.ICON = {
  "#######.",
  "#.....##",
  "#.###.##",
  "#.....##",
  "#.###.##",
  "#.....##",
  "#######.",
}

-- "PROF.ELM" -> "Prof.Elm", "LT.SURGE" -> "Lt.Surge"; a name in mixed case
-- stays as it is.
function GuestBookView.mixed(name)
  name = tostring(name or "")
  if name:upper() ~= name then return name end
  return (name:lower():gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end

-- The first row shown for `scroll` with `n` rows (never past the last page).
function GuestBookView.clamp(scroll, n)
  local most = math.max(0, n - GuestBookView.ROWS)
  return math.max(0, math.min(tonumber(scroll) or 0, most))
end

-- `v` = { rows = { { sprite, name, visits, fights, wins, losses } },
-- scroll, total (everybody who can come) }.  `kit`: gleaming_ui's exports.
function GuestBookView.view(v, kit)
  local out = {}
  local C, P, Draw = kit.Palette.COL, GuestBookView.COLOURS, kit.Draw
  local rows = v.rows or {}
  local count = GuestBookView.COUNT:format(#rows, math.max(#rows, tonumber(v.total) or #rows))
  Draw.bar(out, GuestBookView.TITLE, P.bar, GuestBookView.ICON, count)
  local L = GuestBookView.LIST
  Draw.card(out, L.x, L.y, L.w, L.h)
  if #rows == 0 then
    local text = GuestBookView.EMPTY
    out[#out + 1] = { small = text, x = math.floor(80 - kit.SmallFont.width(text) / 2), y = L.y + 54,
      colour = C.grey }
    return out
  end
  local scroll = GuestBookView.clamp(v.scroll, #rows)
  for i = 1, GuestBookView.ROWS do
    local row = rows[scroll + i]
    if not row then break end
    local y = GuestBookView.ROW_Y + (i - 1) * GuestBookView.ROW_H
    if i < GuestBookView.ROWS and rows[scroll + i + 1] then
      out[#out + 1] = { rect = C.rule, x = 9, y = y + GuestBookView.ROW_H - 2, w = 142, h = 1 }
    end
    out[#out + 1] = { call = "sprite", id = row.sprite, x = GuestBookView.SPRITE_X, y = y + 2 }
    out[#out + 1] = { call = "text", text = GuestBookView.mixed(row.name), x = GuestBookView.TEXT_X, y = y + 1,
      ink = C.ink, paper = C.paper }
    out[#out + 1] = { small = GuestBookView.VISITS:format(tonumber(row.visits) or 0), x = GuestBookView.TEXT_X,
      y = y + 11, colour = C.grey }
    if row.fights then
      local losses, wins = tonumber(row.losses) or 0, tonumber(row.wins) or 0
      local l = GuestBookView.LOSS:format(losses)
      local w = GuestBookView.WIN:format(wins)
      local right = GuestBookView.PILL_RIGHT - Draw.pillWidth(l)
      Draw.pill(out, l, right, y + 6, losses > 0 and P.loss or P.zero)
      right = right - 3 - Draw.pillWidth(w)
      Draw.pill(out, w, right, y + 6, wins > 0 and P.win or P.zero)
    end
  end
  if scroll > 0 then
    out[#out + 1] = { glyph = { ".#.", "###" }, x = 150, y = L.y + 3, colour = C.grey, arrow = "up" }
  end
  if scroll + GuestBookView.ROWS < #rows then
    out[#out + 1] = { glyph = { "###", ".#." }, x = 150, y = L.y + L.h - 9, colour = C.grey, arrow = "down" }
  end
  return out
end

-- The scroll after a key: up and down a row, left and right a page.
function GuestBookView.move(scroll, n, key)
  local step = ({ up = -1, down = 1, left = -GuestBookView.ROWS, right = GuestBookView.ROWS })[key]
  if not step then return GuestBookView.clamp(scroll, n) end
  return GuestBookView.clamp((tonumber(scroll) or 0) + step, n)
end

return GuestBookView
