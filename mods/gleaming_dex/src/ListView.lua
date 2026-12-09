-- The Pokedex list as a draw list (docs/dev/dex-dexnav-box-plan.md,
-- gleaming_dex PR 1), in gleaming_ui's format (its src/Draw.lua):
--
--   the bar    20 px, dark: a red Pokédex chip with a ball, the mode on a
--              pill after it (Johto, National, A-Z, or "Search n" in red on
--              a search's results), "Seen n" and "Own n" right-aligned on
--              two lines
--   the list   seven rows of 17 px from y 22, 94 px wide: Crystal's icon of
--              the species, its number in grey, its name, a ball at the
--              right once caught; a species not seen yet is its number and
--              a grey "-----", no icon.  The picked row is the highlight
--              outlined in orange; a scroll mark on x 94
--   the card   x 96 to 159: a navy name line (the name, the number at its
--              right), the picture in a white box (the question mark when
--              not seen), then once caught the types and the ball, the kind,
--              the height and the weight ("?????" while only seen), and
--              "A Entry"
--
-- The icons and the picture are { call = "icon" } and { call = "pic" }
-- entries the screen draws.
--
-- Ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/pokedex/ListView.lua), with rows in place of its grid of
-- minis: Crystal has one icon per body shape, not a mini per species.
-- Pure: `kit` is gleaming_ui's exports.
local ListView = {}

ListView.W, ListView.H = 160, 144
ListView.BAR_H = 20
ListView.CHIP = "Pokédex"
ListView.CHIP_COLOUR = { 224, 72, 56 }
ListView.PILL_Y = 4
ListView.PILL_COLOUR = { 72, 78, 104 }
ListView.COUNT_RIGHT = 155

ListView.ROW_Y, ListView.ROW_H, ListView.ROWS = 22, 17, 7
ListView.ROW_X, ListView.ROW_W = 0, 93
ListView.ICON_X = 2
ListView.NUMBER_X, ListView.NAME_X = 19, 35
ListView.BALL_RIGHT = 91
ListView.TRACK_X, ListView.MARK_H = 94, 12

ListView.CARD_X, ListView.CARD_RIGHT = 96, 159
ListView.NAME_Y, ListView.NAME_H = 20, 11
ListView.TEXT_X = 100
ListView.PIC_X, ListView.PIC_Y, ListView.PIC = 100, 34, 56
ListView.TYPES_Y = 93
ListView.LINE_H = 9
ListView.UNKNOWN = "?????"
ListView.UNSEEN = "-----"
ListView.ENTRY_HINT = "A Entry"

-- The chip's ball (white), 7x7.
ListView.CHIP_BALL = { "..###..", ".#####.", "#######", "#..#..#", "#.....#", ".#...#.", "..###.." }
-- The caught ball, 7x7: '#' ink, 'r' red, 'w' white.
ListView.BALL = { "..###..", ".#rrr#.", "#rrrrr#", "###w###", "#ww#ww#", ".#www#.", "..###.." }

local function ballInks(C)
  return { r = C.red, w = C.white }
end

function ListView.rowY(n)
  return ListView.ROW_Y + (n - 1) * ListView.ROW_H
end

-- "001" .. "251".
function ListView.number(n)
  return ("%03d"):format((tonumber(n) or 0) % 1000)
end

-- The mode's label: the results' count on a search's list.
function ListView.modeLabel(view)
  if view.results then return ("Search %d"):format(view.results) end
  return ({ NEW = "Johto", OLD = "National", ["A-Z"] = "A-Z" })[view.mode] or "Johto"
end

-- The scroll mark's y, or nil when the list fits.
function ListView.markY(view)
  local span = (view.total or 0) - ListView.ROWS
  if span <= 0 then return nil end
  local track = ListView.ROWS * ListView.ROW_H - 2 - ListView.MARK_H
  return ListView.ROW_Y + math.floor(math.min(span, view.offset or 0) * track / span)
end

function ListView.bar(kit, out, view)
  local Draw, SmallFont, C = kit.Draw, kit.SmallFont, kit.Palette.COL
  Draw.bar(out, ListView.CHIP, ListView.CHIP_COLOUR, ListView.CHIP_BALL)
  -- The chip's width as Draw.bar makes it.
  local chipRight = 3 + SmallFont.width(ListView.CHIP) + #ListView.CHIP_BALL[1] + 3 + 8
  Draw.pill(out, ListView.modeLabel(view), chipRight + 4, ListView.PILL_Y,
    view.results and ListView.CHIP_COLOUR or ListView.PILL_COLOUR)
  local seen, own = ("Seen %d"):format(view.seen or 0), ("Own %d"):format(view.owned or 0)
  out[#out + 1] = { small = seen, x = ListView.COUNT_RIGHT - SmallFont.width(seen), y = 3, colour = C.white }
  out[#out + 1] = { small = own, x = ListView.COUNT_RIGHT - SmallFont.width(own), y = 11, colour = C.barNote }
end

-- One row (n from 1).
function ListView.row(kit, out, row, n, picked)
  local C, Draw = kit.Palette.COL, kit.Draw
  local y = ListView.rowY(n)
  if picked then
    out[#out + 1] = { rect = C.pickedOutline, x = ListView.ROW_X, y = y, w = ListView.ROW_W, h = ListView.ROW_H, r = 3 }
    out[#out + 1] = { rect = C.picked, x = ListView.ROW_X + 1, y = y + 1, w = ListView.ROW_W - 2,
      h = ListView.ROW_H - 2, r = 2 }
  elseif n > 1 then
    out[#out + 1] = { rect = C.rule, x = 4, y = y, w = ListView.ROW_W - 6, h = 1 }
  end
  local ty = y + 5
  out[#out + 1] = { small = ListView.number(row.number), x = ListView.NUMBER_X, y = ty, colour = C.grey }
  if not row.seen then
    out[#out + 1] = { small = ListView.UNSEEN, x = ListView.NAME_X, y = ty, colour = C.faint or C.grey }
    return
  end
  out[#out + 1] = { call = "icon", species = row.species, picked = picked, x = ListView.ICON_X, y = y }
  local right = ListView.BALL_RIGHT
  if row.caught then
    right = ListView.BALL_RIGHT - #ListView.BALL[1]
    out[#out + 1] = { glyph = ListView.BALL, x = right, y = ty, colour = C.ink, inks = ballInks(C) }
  end
  out[#out + 1] = { small = Draw.fit(row.name or "", right - ListView.NAME_X), x = ListView.NAME_X, y = ty,
    colour = C.ink }
end

function ListView.list(kit, out, view)
  local C = kit.Palette.COL
  out[#out + 1] = { rect = C.paper, x = 0, y = ListView.BAR_H, w = ListView.CARD_X, h = ListView.H - ListView.BAR_H }
  for n, row in ipairs(view.rows or {}) do
    if n > ListView.ROWS then break end
    ListView.row(kit, out, row, n, n == view.cursor)
  end
  local markY = ListView.markY(view)
  if markY then
    out[#out + 1] = { rect = C.rule, x = ListView.TRACK_X, y = ListView.ROW_Y, w = 1,
      h = ListView.ROWS * ListView.ROW_H - 2 }
    out[#out + 1] = { rect = C.grey, x = ListView.TRACK_X, y = markY, w = 1, h = ListView.MARK_H }
  end
end

-- The types' pills from (x, y), wrapping before `right`.  Returns the y
-- under the last line.
function ListView.typePills(kit, out, types, x, y, right)
  local Draw = kit.Draw
  local cx, cy = x, y
  for i, t in ipairs(types or {}) do
    local w = Draw.pillWidth(Draw.typeName(t))
    if i > 1 and cx + w > right then cx, cy = x, cy + Draw.PILL_H + 2 end
    Draw.typePill(out, t, cx, cy)
    cx = cx + w + 2
  end
  return cy + Draw.PILL_H
end

-- The card: view.current (Dex.cardView's), nil past the list.
function ListView.card(kit, out, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local x0, x1 = ListView.CARD_X, ListView.CARD_RIGHT
  out[#out + 1] = { rect = C.panel, x = x0, y = ListView.BAR_H, w = x1 - x0 + 1, h = ListView.H - ListView.BAR_H }
  out[#out + 1] = { rect = C.rule, x = x0, y = ListView.BAR_H, w = 1, h = ListView.H - ListView.BAR_H }
  out[#out + 1] = { rect = C.bar, x = x0 + 1, y = ListView.NAME_Y, w = x1 - x0, h = ListView.NAME_H }
  local cur = view.current
  if not cur then return end
  local number = ListView.number(cur.number)
  local numberX = x1 - 2 - SmallFont.width(number)
  out[#out + 1] = { small = number, x = numberX, y = ListView.NAME_Y + 2, colour = C.barNote }
  local name = cur.seen and cur.name or ListView.UNKNOWN
  out[#out + 1] = { small = Draw.fit(name, numberX - ListView.TEXT_X - 3), x = ListView.TEXT_X,
    y = ListView.NAME_Y + 2, colour = C.white }
  local px, py, size = ListView.PIC_X, ListView.PIC_Y, ListView.PIC
  out[#out + 1] = { rect = C.rule, x = px - 1, y = py - 1, w = size + 2, h = size + 2, r = 4 }
  out[#out + 1] = { rect = C.paper, x = px, y = py, w = size, h = size, r = 3 }
  out[#out + 1] = { call = "pic", species = cur.species, seen = cur.seen, x = px, y = py }
  if not cur.seen then return end
  local y = ListView.TYPES_Y
  local room = x1 - ListView.TEXT_X - 2
  if cur.caught then
    local ballX = x1 - 2 - #ListView.BALL[1]
    out[#out + 1] = { glyph = ListView.BALL, x = ballX, y = y + 2, colour = C.ink, inks = ballInks(C) }
    y = ListView.typePills(kit, out, cur.types, ListView.TEXT_X, y, ballX - 2) + 3
  end
  -- Two lines of types leave no room for the hint.
  local hint = y + 3 * ListView.LINE_H + SmallFont.HEIGHT <= ListView.H - 1
  out[#out + 1] = { small = Draw.fit(cur.kind or ListView.UNKNOWN, room), x = ListView.TEXT_X, y = y, colour = C.grey }
  out[#out + 1] = { small = "Ht " .. (cur.height or ListView.UNKNOWN), x = ListView.TEXT_X, y = y + ListView.LINE_H,
    colour = C.ink }
  out[#out + 1] = { small = "Wt " .. (cur.weight or ListView.UNKNOWN), x = ListView.TEXT_X,
    y = y + 2 * ListView.LINE_H, colour = C.ink }
  if hint then
    out[#out + 1] = { small = ListView.ENTRY_HINT, x = ListView.TEXT_X, y = y + 3 * ListView.LINE_H,
      colour = C.pickedOutline }
  end
end

-- The whole screen.  `view` = Dex.listView's.
function ListView.layout(kit, view)
  local out = {}
  ListView.bar(kit, out, view)
  ListView.list(kit, out, view)
  ListView.card(kit, out, view)
  return out
end

return ListView
