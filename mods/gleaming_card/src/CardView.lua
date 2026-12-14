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
--   Records       Gleaming Records' marks in two columns of nine, a check on
--                 the ones met; more than eighteen page with up and down
--   Stats         the counters on the left (with the next prize's tier,
--                 "214/250"), COMPLETION's parts on the right with a bar
--                 each, gold and a star once full; more than eight rows on
--                 a side scroll with up and down
--   Badges        a row per region shown (Johto always, Kanto once a Kanto
--                 badge is won), a cursor on one badge and that badge's
--                 leader in the footer: face, name, gym, badge and the
--                 gym's type.  A badge not won is an empty ring, and its
--                 footer says "???" and the town.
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
  title = "TRAINER CARD", badges = "BADGES", unknown = "???", records = "RECORDS", stats = "STATS",
  recordsTitle = "Records", counters = "Counters", completion = "Completion",
  badgesButton = "Badges", recordsButton = "Records", statsButton = "Stats",
  idNo = "ID No. %05d", money = "Money", bp = "Battle Points", dex = "Pokédex", playTime = "Play time", seed = "Seed",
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
CardView.CHECK = { "....#", "...#.", "#.#..", ".#...", "....." }
CardView.DOT = { ".....", ".....", "..#..", ".....", "....." }
CardView.UP = { "..#..", ".###.", "#####" }
CardView.DOWN = { "#####", ".###.", "..#.." }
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
-- Four lines (Battle Points with Gleaming Frontier): a little higher and
-- closer, so the last stays inside the licence.
CardView.LINE_Y4, CardView.LINE_STEP4 = 47, 9
-- Five (the points and Gleaming Runs' Seed): closer still.
CardView.LINE_Y5, CardView.LINE_STEP5 = 45, 8
CardView.LICENCE_END = 88
CardView.HINT_Y = 136
CardView.BUTTON_Y = 96
CardView.CARD_END = 133

-- The badges: rows 26 apart from y 24, badges 19 apart from x 6 and 8 under
-- the row's label; the footer from y 103.
CardView.BADGE_Y, CardView.BADGE_PITCH, CardView.BADGE_X, CardView.BADGE_STEP = 24, 26, 6, 19
CardView.FOOTER_Y = 103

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
  local lines = { { TEXT.money, CardView.money(view.money) } }
  if view.bp then lines[#lines + 1] = { TEXT.bp, CardView.bpText(view.bp) } end
  lines[#lines + 1] = { TEXT.dex, tostring(view.dex or 0) }
  lines[#lines + 1] = { TEXT.playTime, CardView.playTime(view.hours, view.minutes, view.colon) }
  if view.seed then lines[#lines + 1] = { TEXT.seed, ("%05d"):format(view.seed) } end
  return lines
end

-- Battle Points, "1,234".
function CardView.bpText(n)
  local s = tostring(math.max(0, math.floor(tonumber(n) or 0)))
  return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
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
  local lines = CardView.lines(view)
  local top, step = CardView.LINE_Y, CardView.LINE_STEP
  if #lines > 4 then top, step = CardView.LINE_Y5, CardView.LINE_STEP5
  elseif #lines > 3 then top, step = CardView.LINE_Y4, CardView.LINE_STEP4 end
  for i, line in ipairs(lines) do
    local y = top + (i - 1) * step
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

-- ------------------------------------------------------------ Badges

-- The cursor moved by `dir` ("left", "right", "up", "down") over rows of
-- `counts[r]` badges: left and right wrap in the row, up and down wrap over
-- the rows and keep the column, clamped to the row's last badge.  Returns a
-- new { row, col }.
function CardView.move(cursor, counts, dir)
  local row, col = cursor and cursor.row or 1, cursor and cursor.col or 1
  local rows = #counts
  if rows == 0 then return { row = 1, col = 1 } end
  row = math.max(1, math.min(rows, row))
  col = math.max(1, math.min(counts[row], col))
  if dir == "left" then
    col = col > 1 and col - 1 or counts[row]
  elseif dir == "right" then
    col = col < counts[row] and col + 1 or 1
  elseif dir == "up" or dir == "down" then
    row = dir == "up" and (row > 1 and row - 1 or rows) or (row < rows and row + 1 or 1)
    col = math.min(col, counts[row])
  end
  return { row = row, col = col }
end

-- The counts of the view's badge rows, for CardView.move.
function CardView.counts(view)
  local counts = {}
  for r, row in ipairs((view.badges or {}).rows or {}) do counts[r] = #row.slots end
  return counts
end

-- The badge under the cursor, or nil.
function CardView.picked(view)
  local rows = (view.badges or {}).rows or {}
  local c = view.cursor or { row = 1, col = 1 }
  local row = rows[c.row]
  return row and row.slots[c.col] or nil
end

-- A badge at (x, y), 16x16: Kanto's drawn rows here, Johto's by the screen
-- (Crystal's sheet).
function CardView.badge(out, slot, x, y)
  if slot.rows then
    out[#out + 1] = { glyph = slot.rows, x = x, y = y, colour = COL.ink, inks = slot.inks }
  else
    out[#out + 1] = { call = "badge", x = x, y = y, slot = slot }
  end
end

-- The footer: the leader of the badge under the cursor.
function CardView.footer(kit, out, slot)
  local Draw = kit.Draw
  local y = CardView.FOOTER_Y
  out[#out + 1] = { rect = COL.rule, x = 4, y = y, w = 152, h = 1 }
  out[#out + 1] = { rect = COL.rule, x = 4, y = y + 1, w = 28, h = 28, r = 3 }
  out[#out + 1] = { rect = COL.panel, x = 5, y = y + 2, w = 26, h = 26, r = 3 }
  if not slot then return end
  if slot.won then
    out[#out + 1] = { call = "face", x = 6, y = y + 3, slot = slot }
    out[#out + 1] = { call = "text", text = slot.leader or "", x = 36, y = y + 1, paper = COL.paper, ink = COL.ink }
    out[#out + 1] = { small = Draw.fit(slot.gym or "", 118), x = 36, y = y + 12, colour = COL.grey }
    local badge = slot.badge or ""
    if slot.type then
      local label = Draw.typeName(slot.type)
      local w = Draw.pillWidth(label)
      Draw.pill(out, label, 156 - w, y + 19, kit.Palette.type(slot.type))
      badge = Draw.fit(badge, 156 - w - 4 - 36)
    end
    out[#out + 1] = { small = badge, x = 36, y = y + 21, colour = COL.ink }
  else
    out[#out + 1] = { call = "text", text = TEXT.unknown, x = 36, y = y + 1, paper = COL.paper, ink = COL.grey }
    out[#out + 1] = { small = Draw.fit(slot.town or "", 118), x = 36, y = y + 12, colour = COL.grey }
  end
end

function CardView.badgesCard(kit, out, view)
  CardView.card(kit, out, CardView.CARD_END, COL.amber, TEXT.badges, CardView.GLYPHS.badges,
    CardView.badgesNumber(view))
  local cursor = view.cursor or { row = 1, col = 1 }
  for r, row in ipairs((view.badges or {}).rows or {}) do
    local y = CardView.BADGE_Y + (r - 1) * CardView.BADGE_PITCH
    out[#out + 1] = { small = row.label, x = 6, y = y, colour = COL.grey }
    local all = #row.slots
    right(kit, out, ("%d/%d"):format(row.won or 0, all), 156, y, (row.won or 0) >= all and COL.gold or COL.grey)
    for i, slot in ipairs(row.slots) do
      local x = CardView.BADGE_X + (i - 1) * CardView.BADGE_STEP
      local by = y + 8
      if r == cursor.row and i == cursor.col then
        out[#out + 1] = { rect = COL.pickedEdge, x = x - 2, y = by - 1, w = 20, h = 18, r = 3 }
        out[#out + 1] = { rect = COL.picked, x = x - 1, y = by, w = 18, h = 16, r = 3 }
      end
      if slot.won then
        CardView.badge(out, slot, x, by)
      else
        out[#out + 1] = { rect = COL.rule, x = x + 3, y = by + 3, w = 10, h = 10, r = 5 }
        out[#out + 1] = { rect = COL.panel, x = x + 4, y = by + 4, w = 8, h = 8, r = 4 }
      end
    end
  end
  CardView.footer(kit, out, CardView.picked(view))
  CardView.hints(kit, out, { { "B", TEXT.back } })
end

-- ------------------------------------------------------------ Records

-- Marks a page: two columns of nine.
CardView.MARK_ROWS, CardView.MARK_COLS = 9, 2
CardView.MARKS_PAGE = CardView.MARK_ROWS * CardView.MARK_COLS
-- Stats: eight rows on a side.
CardView.STAT_ROWS = 8

-- How far a card scrolls: Records by pages of eighteen, Stats by rows.
function CardView.maxScroll(view, screen)
  if screen == "records" then
    local n = #((view.records or {}).list or {})
    return math.max(0, math.ceil(n / CardView.MARKS_PAGE) - 1)
  elseif screen == "stats" then
    local s = view.stats or {}
    return math.max(0, #(s.counters or {}) - CardView.STAT_ROWS, #(s.parts or {}) - CardView.STAT_ROWS)
  end
  return 0
end

-- The arrows that say there is more above or below, at x.
local function arrows(out, x, top, bottom, up, down)
  if up then glyph(out, CardView.UP, x, top, COL.grey) end
  if down then glyph(out, CardView.DOWN, x, bottom, COL.grey) end
end

function CardView.recordsCard(kit, out, view)
  local r = view.records or {}
  CardView.card(kit, out, CardView.CARD_END, COL.green, TEXT.records, CardView.GLYPHS.records,
    CardView.recordsNumber(view))
  local list = r.list or {}
  local page = math.max(0, math.min(CardView.maxScroll(view, "records"), view.scroll or 0))
  local y0 = 25
  out[#out + 1] = { small = TEXT.recordsTitle, x = 6, y = y0, colour = COL.ink }
  right(kit, out, ("%d/%d"):format(r.met or 0, #list), 156, y0, COL.grey)
  for k = 1, CardView.MARKS_PAGE do
    local entry = list[page * CardView.MARKS_PAGE + k]
    if not entry then break end
    local x = 6 + math.floor((k - 1) / CardView.MARK_ROWS) * 78
    local y = y0 + 10 + ((k - 1) % CardView.MARK_ROWS) * 9
    local label = kit.Draw.fit(entry.label, 68)
    if entry.met then
      glyph(out, CardView.CHECK, x, y + 1, COL.met)
      out[#out + 1] = { small = label, x = x + 7, y = y, colour = COL.ink }
    else
      glyph(out, CardView.DOT, x, y + 1, COL.unmet)
      out[#out + 1] = { small = label, x = x + 7, y = y, colour = COL.unmet }
    end
  end
  arrows(out, 150, y0 + 10, y0 + 10 + (CardView.MARK_ROWS - 1) * 9 + 2, page > 0,
    page < CardView.maxScroll(view, "records"))
  CardView.hints(kit, out, { { "B", TEXT.back } })
end

-- ------------------------------------------------------------ Stats

-- A bar `w` wide: the track, the part done in `colour`, gold when full.
function CardView.bar(out, x, y, w, done, all, colour)
  out[#out + 1] = { rect = COL.track, x = x, y = y, w = w, h = 2 }
  local fill = (all or 0) > 0 and math.floor(w * math.min(done, all) / all + 0.5) or 0
  if (done or 0) > 0 and fill < 2 then fill = math.min(w, 2) end
  if fill > 0 then
    out[#out + 1] = { rect = (all > 0 and done >= all) and COL.gold or colour, x = x, y = y, w = fill, h = 2 }
  end
end

function CardView.statsCard(kit, out, view)
  local s = view.stats or {}
  CardView.card(kit, out, CardView.CARD_END, COL.purple, TEXT.stats, CardView.GLYPHS.stats,
    CardView.statsNumber(view))
  local scroll = math.max(0, math.min(CardView.maxScroll(view, "stats"), view.scroll or 0))
  local y0 = 24
  local counters, parts = s.counters or {}, s.parts or {}
  out[#out + 1] = { rect = COL.rule, x = 79, y = y0, w = 1, h = 11 + CardView.STAT_ROWS * 11 - 2 }
  out[#out + 1] = { small = TEXT.counters, x = 6, y = y0, colour = COL.ink }
  out[#out + 1] = { small = TEXT.completion, x = 84, y = y0, colour = COL.ink }
  local cs = math.min(scroll, math.max(0, #counters - CardView.STAT_ROWS))
  for k = 1, CardView.STAT_ROWS do
    local c = counters[cs + k]
    if not c then break end
    local y = y0 + 11 + (k - 1) * 11
    local value = tostring(c.value)
    right(kit, out, value, 75, y, COL.ink)
    out[#out + 1] = { small = kit.Draw.fit(c.label, 69 - kit.SmallFont.width(value) - 3), x = 6, y = y,
      colour = COL.grey }
  end
  arrows(out, 70, y0 + 1, 126, cs > 0, cs + CardView.STAT_ROWS < #counters)
  local ps = math.min(scroll, math.max(0, #parts - CardView.STAT_ROWS))
  for k = 1, CardView.STAT_ROWS do
    local p = parts[ps + k]
    if not p then break end
    local y = y0 + 11 + (k - 1) * 11
    local count = ("%d/%d"):format(p.done or 0, p.all or 0)
    right(kit, out, count, 156, y, COL.ink)
    local left = 156 - kit.SmallFont.width(count) - 3
    if p.full then
      local w = kit.SmallFont.width("★")
      out[#out + 1] = { small = "★", x = left - w, y = y, colour = COL.gold }
      left = left - w - 2
    end
    out[#out + 1] = { small = kit.Draw.fit(p.label, left - 84), x = 84, y = y, colour = COL.grey }
    CardView.bar(out, 84, y + 8, 72, p.done or 0, p.all or 0, COL.purple)
  end
  arrows(out, 150, y0 + 1, 126, ps > 0, ps + CardView.STAT_ROWS < #parts)
  CardView.hints(kit, out, { { "B", TEXT.back } })
end

-- ------------------------------------------------------------ the screen

function CardView.layout(kit, view)
  local out = {}
  if view.screen == "badges" then
    CardView.badgesCard(kit, out, view)
  elseif view.screen == "records" then
    CardView.recordsCard(kit, out, view)
  elseif view.screen == "stats" then
    CardView.statsCard(kit, out, view)
  else
    CardView.licence(kit, out, view)
  end
  return out
end

return CardView
