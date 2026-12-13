-- The trainer card, drawn in pixels (docs/dev/card-plan.md, gleaming_card).
-- src/Card.lua builds a view from the save and this module turns it into
-- a draw list in Gleaming UI's format (kit.Draw.list), plus
-- { call = "portrait" } and { call = "text" } for what the screen draws
-- itself (the player's picture, the name in the game's font).
--
--   the licence   a card whose band takes the rank's colour (blue, bronze,
--                 silver, gold, a rainbow with all four), the four rank
--                 stars on it, the player's picture, the name in the
--                 game's font, the ID, Money, Pokedex and Play time; a row
--                 of three buttons under it, Badges, Records and Stats,
--                 each in its colour with its number.  A button with
--                 nothing to open is not drawn and the others keep their
--                 place.
--
-- Ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/CardView.lua).  Every label is in CardView.LABELS, for a
-- later translation.  Pure: tested without LOVE.
local CardView = {}

CardView.W, CardView.H = 160, 144

CardView.COL = {
  night = { 44, 50, 78 }, shadow = { 24, 28, 46 }, paper = { 248, 248, 248 }, ink = { 24, 24, 32 },
  grey = { 120, 128, 144 }, rule = { 200, 208, 220 }, panel = { 236, 240, 246 }, white = { 248, 248, 248 },
  picked = { 255, 232, 160 }, pickedEdge = { 224, 176, 64 }, gold = { 255, 200, 64 },
  hint = { 176, 184, 208 }, unmet = { 168, 174, 188 }, met = { 40, 160, 96 }, track = { 212, 218, 228 },
  blue = { 56, 120, 216 }, amber = { 216, 152, 32 }, green = { 40, 160, 96 }, purple = { 136, 96, 208 },
}
local COL = CardView.COL

CardView.LABELS = {
  title = "TRAINER CARD",
  badgesButton = "Badges", recordsButton = "Records", statsButton = "Stats",
  idNo = "ID No. %05d", money = "Money", dex = "Pokédex", playTime = "Play time",
  open = "Open", close = "Close", back = "Back",
}
local TEXT = CardView.LABELS

-- The band glyphs, 10x10 ('#' white).
CardView.GLYPHS = {
  card = { "..........", "#########.", "#.......#.", "#.##.##.#.", "#.##....#.", "#....##.#.", "#.......#.",
    "#########.", "..........", ".........." },
  badges = { "....#.....", "...###....", "..#####...", ".#######..", "#########.", ".#######..", "..#####...",
    "...###....", "....#.....", ".........." },
  records = { "#########.", "#.#####.#.", "#.#####.#.", ".#.###.#..", "..#####...", "...###....", "....#.....",
    "....#.....", "..#####...", ".........." },
  stats = { "..........", "......##..", "......##..", "...##.##..", "...##.##..", "##.##.##..", "##.##.##..",
    "##.##.##..", "########..", ".........." },
}
-- A rank star, 7x7.
CardView.STAR = { "...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", "##...##" }

-- The three buttons, left to right: each keeps its place whether or not
-- the others are drawn.
CardView.BUTTONS = {
  { key = "badges", label = "badgesButton", colour = "amber", glyph = "badges" },
  { key = "records", label = "recordsButton", colour = "green", glyph = "records" },
  { key = "stats", label = "statsButton", colour = "purple", glyph = "stats" },
}

-- The licence's lines: from y 50, 10 apart, the value right-aligned at 151.
CardView.LINE_Y, CardView.LINE_STEP, CardView.VALUE_RIGHT = 50, 10, 151
CardView.LICENCE_END = 88
CardView.HINT_Y = 136
CardView.BUTTON_Y = 96

-- "48350" -> "¥48,350".
function CardView.money(n)
  local s = tostring(math.max(0, math.floor(tonumber(n) or 0)))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return "¥" .. out:gsub("^,", "")
end

-- The play time, "31:07" (the colon left out every other half second, as
-- the engine's card blinks it).
function CardView.playTime(hours, minutes, colon)
  return ("%d%s%02d"):format(math.floor(tonumber(hours) or 0), colon == false and " " or ":",
    math.floor(tonumber(minutes) or 0))
end

-- ------------------------------------------------------------ pieces

-- A button's lower edge: its colour two thirds as bright.
function CardView.darker(c)
  return { math.floor(c[1] * 2 / 3), math.floor(c[2] * 2 / 3), math.floor(c[3] * 2 / 3) }
end

-- A pale tint of a colour, for the stars not earned yet.
function CardView.paler(c)
  local function up(v) return math.floor(v + (255 - v) * 0.35) end
  return { up(c[1]), up(c[2]), up(c[3]) }
end

local function right(kit, out, text, x, y, colour)
  out[#out + 1] = { small = text, x = x - kit.SmallFont.width(text), y = y, colour = colour }
end

local function glyph(out, rows, x, y, colour)
  out[#out + 1] = { glyph = rows, x = x, y = y, colour = colour }
end

-- The dark ground, a card from y 3 to `bottom` with a band in `band`, its
-- glyph and title, and a number at the band's right.  `paint(out)` paints
-- the band itself (the rainbow).
function CardView.card(kit, out, bottom, band, title, glyphRows, number, paint)
  out[#out + 1] = { rect = COL.night, x = 0, y = 0, w = CardView.W, h = CardView.H }
  out[#out + 1] = { rect = COL.shadow, x = 2, y = 5, w = 158, h = bottom - 2, r = 6 }
  out[#out + 1] = { rect = band, x = 1, y = 3, w = 158, h = bottom - 2, r = 6 }
  if paint then paint(out) end
  out[#out + 1] = { rect = COL.paper, x = 2, y = 19, w = 156, h = bottom - 19, r = 5 }
  out[#out + 1] = { rect = COL.paper, x = 2, y = 19, w = 156, h = 6 }
  local x = 8
  -- On a painted band the title gets a dark drop shadow to stay readable.
  local shade = paint and CardView.darker(CardView.darker(band)) or nil
  if glyphRows then
    if shade then glyph(out, glyphRows, x + 1, 7, shade) end
    glyph(out, glyphRows, x, 6, COL.white)
    x = x + 13
  end
  if shade then out[#out + 1] = { small = title, x = x + 1, y = 8, colour = shade } end
  out[#out + 1] = { small = title, x = x, y = 7, colour = COL.white }
  if number then right(kit, out, number, 152, 7, COL.white) end
end

-- The hints on the dark ground: { key, text } pairs, the key in gold.
function CardView.hints(kit, out, list)
  local x = 6
  for _, p in ipairs(list) do
    out[#out + 1] = { small = p[1], x = x, y = CardView.HINT_Y, colour = COL.gold }
    x = x + kit.SmallFont.width(p[1]) + 3
    out[#out + 1] = { small = p[2], x = x, y = CardView.HINT_Y, colour = COL.hint }
    x = x + kit.SmallFont.width(p[2]) + 8
  end
end

-- ------------------------------------------------------------ numbers

function CardView.badgesNumber(view)
  local b = view.badges or {}
  return ("%d/%d"):format(b.won or 0, b.all or 0)
end

function CardView.recordsNumber(view)
  local r = view.records or {}
  return ("%d/%d"):format(r.met or 0, r.all or 0)
end

function CardView.statsNumber(view)
  local total = (view.stats or {}).total
  return total and ("%d%%"):format(total) or ""
end

-- ------------------------------------------------------------ the licence

-- The licence's lines: { label, value }.
function CardView.lines(view)
  return {
    { TEXT.money, CardView.money(view.money) },
    { TEXT.dex, tostring(view.dex or 0) },
    { TEXT.playTime, CardView.playTime(view.hours, view.minutes, view.colon) },
  }
end

-- The rank stars, in Gleaming Crystal's trainer card star colours: bronze
-- for the Hall of Fame, silver for the sixteen badges, gold for the
-- Pokedex, crystal for COMPLETION at 100%.  A star not earned is a pale
-- one in the band's colour, and the band takes one colour per rank: blue
-- with none, then bronze, silver and gold as the stars add up, and a
-- rainbow with all four.
CardView.RANKS = {
  { key = "hof", colour = { 222, 140, 58 } }, { key = "badges", colour = { 173, 189, 206 } },
  { key = "dex", colour = { 255, 206, 74 } }, { key = "completion", colour = { 148, 214, 222 } },
}
CardView.BANDS = {
  [0] = COL.blue, { 176, 96, 40 }, { 112, 128, 152 }, { 208, 152, 32 }, { 64, 56, 112 },
}

-- The top rank's band is a rainbow: one column per pixel, the hue running
-- left to right, the top corners kept round.  Soft enough for white text.
function CardView.rainbow(out)
  local r, left, w, top, h = 6, 1, 158, 3, 16
  for i = 0, w - 1 do
    local hue = i / w * 5 / 6
    local k = hue * 6
    local f = k - math.floor(k)
    local seg = math.floor(k) % 6
    local v, lo = 224, 72
    local up, down = lo + (v - lo) * f, v - (v - lo) * f
    local rgb = ({ { v, up, lo }, { down, v, lo }, { lo, v, up }, { lo, down, v }, { up, lo, v },
      { v, lo, down } })[seg + 1]
    local d = math.min(i, w - 1 - i)
    local inset = 0
    if d < r then inset = math.ceil(r - math.sqrt(r * r - (r - d - 0.5) ^ 2)) end
    out[#out + 1] = { rect = { math.floor(rgb[1]), math.floor(rgb[2]), math.floor(rgb[3]) },
      x = left + i, y = top + inset, w = 1, h = h - inset }
  end
end

-- How many of the four the view has.
function CardView.rankCount(view)
  local n = 0
  for _, r in ipairs(CardView.RANKS) do if (view.rank or {})[r.key] then n = n + 1 end end
  return n
end

-- The button's index in BUTTONS for `key`, or nil.
function CardView.buttonIndex(key)
  for i, b in ipairs(CardView.BUTTONS) do if b.key == key then return i end end
  return nil
end

-- The buttons the view has, in BUTTONS' order: a set { badges = true }.
function CardView.shown(view)
  local set = {}
  for _, key in ipairs(view.buttons or {}) do set[key] = true end
  return set
end

-- The picked button moved by `step` (-1 or 1) over the buttons shown,
-- wrapping.  Returns the new key (the same one with a single button).
function CardView.step(view, picked, step)
  local keys = {}
  local shown = CardView.shown(view)
  for _, b in ipairs(CardView.BUTTONS) do if shown[b.key] then keys[#keys + 1] = b.key end end
  if #keys == 0 then return nil end
  local at = 1
  for i, k in ipairs(keys) do if k == picked then at = i end end
  return keys[(at - 1 + step) % #keys + 1]
end

function CardView.licence(kit, out, view)
  local ranks = CardView.rankCount(view)
  local band = CardView.BANDS[ranks]
  local full = ranks == #CardView.RANKS
  CardView.card(kit, out, CardView.LICENCE_END, band, TEXT.title, CardView.GLYPHS.card, nil,
    full and CardView.rainbow or nil)
  local shadow = CardView.darker(band)
  for i, r in ipairs(CardView.RANKS) do
    local x = 117 + (i - 1) * 9
    if (view.rank or {})[r.key] then
      -- A dark outline, so a star still reads on a band of its own colour.
      for _, o in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { 1, 1 } }) do
        glyph(out, CardView.STAR, x + o[1], 6 + o[2], shadow)
      end
      glyph(out, CardView.STAR, x, 6, r.colour)
    else
      glyph(out, CardView.STAR, x, 6, CardView.paler(band))
    end
  end
  out[#out + 1] = { call = "portrait", x = 8, y = 27 }
  out[#out + 1] = { call = "text", text = view.name or "", x = 70, y = 26, paper = COL.paper, ink = COL.ink }
  out[#out + 1] = { small = TEXT.idNo:format(view.id or 0), x = 70, y = 37, colour = COL.grey }
  for i, line in ipairs(CardView.lines(view)) do
    local y = CardView.LINE_Y + (i - 1) * CardView.LINE_STEP
    out[#out + 1] = { small = line[1], x = 70, y = y, colour = COL.grey }
    right(kit, out, line[2], CardView.VALUE_RIGHT, y, COL.ink)
  end
  local numbers = { badges = CardView.badgesNumber(view), records = CardView.recordsNumber(view),
    stats = CardView.statsNumber(view) }
  local shown = CardView.shown(view)
  for i, b in ipairs(CardView.BUTTONS) do
    if shown[b.key] then
      local x = 2 + (i - 1) * 53
      local y = CardView.BUTTON_Y
      local colour = COL[b.colour]
      if b.key == (view.pick or "badges") then
        out[#out + 1] = { rect = COL.picked, x = x - 1, y = y - 2, w = 52, h = 36, r = 6 }
      end
      out[#out + 1] = { rect = colour, x = x + 1, y = y, w = 48, h = 32, r = 5 }
      out[#out + 1] = { rect = CardView.darker(colour), x = x + 5, y = y + 31, w = 40, h = 1 }
      glyph(out, CardView.GLYPHS[b.glyph], x + 6, y + 4, COL.white)
      out[#out + 1] = { small = TEXT[b.label], x = x + 6, y = y + 17, colour = COL.white }
      right(kit, out, numbers[b.key], x + 44, y + 5, COL.white)
    end
  end
  CardView.hints(kit, out, { { "A", TEXT.open }, { "B", TEXT.close } })
end

-- ------------------------------------------------------------ the screen

function CardView.layout(kit, view)
  local out = {}
  CardView.licence(kit, out, view)
  return out
end

return CardView
