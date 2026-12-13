-- The AGENDA card (docs/dev/events-plan.md, gleaming_agenda PR 2) as a draw
-- list in gleaming_ui's format.
--
--   [btn] Agenda            Today  You     the bar: the pages, the one
--   +--------------------------------------+   shown in white
--   | Wednesday 2:05 PM     Lucky No.01234 |   the head: the day, the time
--   +--------------------------------------+   and one fact of the page
--   +--------------------------------------+
--   |[ic] Bug Contest                   v  |   five rows of 20 px: the
--   |     National Park                    |   row's icon, title, detail
--   |[ic] Rematch                        3 |   (the small font) and at
--   |     Joey, Wade, Liz +2               |   the right a tick, a count
--   | ...                                  |   or "2/5" over a bar
--   +--------------------------------------+
--
-- Pure: game-font text is { call = "text" }, drawn by the caller.
local base = tostring(...):gsub("View$", "")
local Icons = require(base .. "Icons")

local View = {}

View.COLOURS = {
  paper = { 255, 255, 255 }, ink = { 24, 24, 32 }, grey = { 120, 128, 144 }, rule = { 200, 208, 220 },
  picked = { 255, 232, 160 }, bar = { 0, 0, 0 }, white = { 248, 248, 248 }, dim = { 120, 128, 152 },
  faint = { 168, 172, 184 }, tick = { 40, 152, 72 }, track = { 216, 220, 228 }, fill = { 56, 112, 216 },
  today = { 56, 112, 216 },
}

-- Pixels.  View.GLEAMING under Gleaming Pokegear's bar; View.CRYSTAL
-- under Crystal's icon strip, whose arrow hangs down to y 27.
View.GLEAMING = { head = { x = 4, y = 18, w = 152, h = 16 }, list = { x = 4, y = 36, w = 152, h = 106 },
  rowY = 39, rowH = 20 }
View.CRYSTAL = { head = { x = 4, y = 27, w = 152, h = 14 }, list = { x = 4, y = 43, w = 152, h = 99 },
  rowY = 45, rowH = 19 }
View.ROWS = 5
View.ICON_X, View.TEXT_X, View.RIGHT = 9, 29, 150
View.TABS_RIGHT, View.TABS_Y, View.TAB_GAP = 156, 5, 4
View.PAGES = { "today", "you", "week", "guide" }
View.PAGE_NAME = { today = "Today", you = "You", week = "Week", guide = "Guide" }
View.EMPTY = { today = "Nothing on today", you = "Nothing to do", week = "Nothing fixed this day",
  guide = "Nothing to read yet" }
-- The GUIDE's reader: lines of the small font, 9 px apart.
View.READ_W, View.LINE_H = 140, 9
-- With the TO DO filter an empty page is all done.
View.EMPTY_TODO = "All done"
-- The Week page: the days Monday first, cells of 20 px in the head card,
-- up to three dots a day; the chosen day's name over its rows.
View.WEEK_ORDER = { 1, 2, 3, 4, 5, 6, 0 }
View.DAY_SHORT = { [0] = "Su", "Mo", "Tu", "We", "Th", "Fr", "Sa" }
View.CELL_W, View.MAX_DOTS = 20, 3
View.DAY_H = 12
View.TICK = { "......#", ".....##", "#...##.", "##.##..", ".###...", "..#...." }

local function rect(out, c, x, y, w, h, r)
  out[#out + 1] = { rect = c, x = x, y = y, w = w, h = h, r = r }
end

-- The detail that fits `max` pixels: a list of names drops names from the
-- end into "+N"; a text is cut with "..".
function View.fit(row, max, width, fit)
  local names = row.names
  if type(names) == "table" and #names > 0 then
    for shown = #names, 1, -1 do
      local text = table.concat(names, ", ", 1, shown)
      if shown < #names then text = text .. " +" .. (#names - shown) end
      if width(text) <= max then return text end
    end
    return "+" .. #names
  end
  local d = row.detail
  if type(d) ~= "string" or d == "" then return nil end
  if width(d) <= max then return d end
  return fit(d, max)
end

-- The bar's right part: the pages, the shown one white.  The GUIDE's tab
-- is a small book (the four names would run into the app's name).
View.BOOK = { "###.###", "#..#..#", "#.##.##", "#..#..#", "#.##.##", "#..#..#", "###.###" }
local function tabWidth(p, width)
  if p == "guide" then return #View.BOOK[1] end
  return width(View.PAGE_NAME[p])
end

function View.tabs(out, page, width)
  local C = View.COLOURS
  local all = -View.TAB_GAP
  for _, p in ipairs(View.PAGES) do all = all + tabWidth(p, width) + View.TAB_GAP end
  rect(out, C.bar, View.TABS_RIGHT - all - 2, 0, 160 - (View.TABS_RIGHT - all - 2), 16)
  local right = View.TABS_RIGHT
  for i = #View.PAGES, 1, -1 do
    local p = View.PAGES[i]
    local w = tabWidth(p, width)
    right = right - w
    local colour = p == page and C.white or C.dim
    if p == "guide" then
      out[#out + 1] = { glyph = View.BOOK, x = right, y = View.TABS_Y - 1, colour = colour, tab = p }
    else
      out[#out + 1] = { small = View.PAGE_NAME[p], x = right, y = View.TABS_Y, colour = colour, tab = p }
    end
    if p == page then rect(out, C.white, right, View.TABS_Y + 8, w, 1) end
    right = right - View.TAB_GAP
  end
end

-- The head: `head` = { left, right } texts in the small font.
function View.head(out, head, kit, lay)
  local C, H = View.COLOURS, (lay or View.GLEAMING).head
  local ty = H.y + math.floor((H.h - 6) / 2)
  kit.Draw.card(out, H.x, H.y, H.w, H.h)
  out[#out + 1] = { small = head.left or "", x = H.x + 5, y = ty, colour = C.ink }
  if head.right and head.right ~= "" then
    local w = kit.SmallFont.width(head.right)
    out[#out + 1] = { small = head.right, x = H.x + H.w - 5 - w, y = ty, colour = head.todo and C.tick or C.grey,
      todo = head.todo }
  end
end

-- The Week page's head: the seven days, Monday first, the chosen one on
-- the highlight, today's name in blue, a dot for each thing that day (up
-- to three).  `week` = { today, chosen, dots = { [weekday] = n } }.
function View.days(out, week, kit, lay)
  local C, H = View.COLOURS, (lay or View.GLEAMING).head
  kit.Draw.card(out, H.x, H.y, H.w, H.h)
  local x0 = H.x + math.floor((H.w - 7 * View.CELL_W) / 2)
  for i, wd in ipairs(View.WEEK_ORDER) do
    local x = x0 + (i - 1) * View.CELL_W
    if wd == week.chosen then rect(out, C.picked, x + 1, H.y + 1, View.CELL_W - 2, H.h - 2, 2) end
    local name = View.DAY_SHORT[wd]
    local tw = kit.SmallFont.width(name)
    local today = wd == week.today
    out[#out + 1] = { small = name, x = x + math.floor((View.CELL_W - tw) / 2), y = H.y + 2,
      colour = today and C.today or C.ink, day = wd, today = today or nil }
    local n = math.min(View.MAX_DOTS, (week.dots or {})[wd] or 0)
    local dx = x + math.floor((View.CELL_W - (n * 3 - 1)) / 2)
    for d = 1, n do
      rect(out, today and C.today or C.grey, dx + (d - 1) * 3, H.y + H.h - 4, 2, 2)
      out[#out].dot = wd
    end
  end
end

-- What a row shows at its right; answers its width.
function View.right(out, row, y, kit)
  local C = View.COLOURS
  if row.done then
    out[#out + 1] = { glyph = View.TICK, x = View.RIGHT - 7, y = y + 6, colour = C.tick, tick = true }
    return 9
  end
  if row.progress then
    local text = ("%d/%d"):format(row.progress[1], row.progress[2])
    local w = math.max(kit.SmallFont.width(text), 18)
    out[#out + 1] = { small = text, x = View.RIGHT - kit.SmallFont.width(text), y = y + 2, colour = C.ink }
    local frac = row.progress[2] > 0 and math.min(1, row.progress[1] / row.progress[2]) or 0
    rect(out, C.track, View.RIGHT - w, y + 12, w, 3)
    if frac > 0 then rect(out, C.fill, View.RIGHT - w, y + 12, math.max(1, math.floor(w * frac + 0.5)), 3) end
    return w + 3
  end
  if row.count then
    local text = tostring(row.count)
    out[#out + 1] = { small = text, x = View.RIGHT - kit.SmallFont.width(text), y = y + 6, colour = C.ink }
    return kit.SmallFont.width(text) + 3
  end
  return 0
end

-- The rows: `v` = { rows, cursor (0-based in view), top (first row shown,
-- 1-based), page }.
-- How many rows a page shows: one fewer on Week, under the day's name.
function View.shown(page)
  return page == "week" and View.ROWS - 1 or View.ROWS
end

function View.list(out, v, kit, lay)
  lay = lay or View.GLEAMING
  local C, L, RH = View.COLOURS, lay.list, lay.rowH
  kit.Draw.card(out, L.x, L.y, L.w, L.h)
  local rows = v.rows or {}
  local rowY, shown = lay.rowY, View.shown(v.page)
  if v.day then
    out[#out + 1] = { call = "text", text = v.day.name, x = View.ICON_X, y = L.y + 3, ink = C.ink, paper = C.paper,
      dayName = true }
    if v.day.when then
      local w = kit.SmallFont.width(v.day.when)
      out[#out + 1] = { small = v.day.when, x = View.RIGHT - w, y = L.y + 4, colour = C.grey, when = true }
    end
    rect(out, C.rule, 9, L.y + View.DAY_H + 1, 142, 1)
    rowY = rowY + View.DAY_H + 2
  end
  if #rows == 0 then
    local text = (v.todo and v.page ~= "week") and View.EMPTY_TODO or View.EMPTY[v.page] or ""
    out[#out + 1] = { small = text, x = L.x + math.floor((L.w - kit.SmallFont.width(text)) / 2),
      y = L.y + math.floor(L.h / 2) - 3, colour = C.faint, empty = true }
    return
  end
  local top = v.top or 1
  for i = 1, shown do
    local row = rows[top + i - 1]
    if not row then break end
    local y = rowY + (i - 1) * RH
    local picked = (top + i - 1) == v.cursor
    if picked then rect(out, C.picked, 7, y - 1, 146, RH - 1, 3) end
    if i < shown and rows[top + i] then rect(out, C.rule, 9, y + RH - 2, 142, 1) end
    Icons.add(out, row.icon, View.ICON_X, y + 1)
    local rw = View.right(out, row, y, kit)
    local room = View.RIGHT - rw - View.TEXT_X
    out[#out + 1] = { call = "text", text = row.title, x = View.TEXT_X, y = y, ink = C.ink,
      paper = picked and C.picked or C.paper, row = top + i - 1 }
    local detail = View.fit(row, room, kit.SmallFont.width, kit.Draw.fit)
    if detail then
      out[#out + 1] = { small = detail, x = View.TEXT_X, y = y + 10, colour = C.grey }
    end
  end
  if top > 1 then
    out[#out + 1] = { glyph = { ".#.", "###" }, x = 151, y = rowY - 2, colour = C.grey, arrow = "up" }
  end
  if rows[top + shown] then
    out[#out + 1] = { glyph = { "###", ".#." }, x = 151, y = L.y + L.h - 6, colour = C.grey, arrow = "down" }
  end
end

-- An entry of the GUIDE: `read` = { lines (the screen's), more (another
-- screen after it), before (one before it) }.
function View.reader(out, read, kit, lay)
  lay = lay or View.GLEAMING
  local C, L = View.COLOURS, lay.list
  kit.Draw.card(out, L.x, L.y, L.w, L.h)
  for i, line in ipairs(read.lines or {}) do
    out[#out + 1] = { small = line, x = L.x + 6, y = L.y + 5 + (i - 1) * View.LINE_H, colour = C.ink, line = i }
  end
  if read.before then
    out[#out + 1] = { glyph = { ".#", "##", ".#" }, x = L.x + 2, y = L.y + L.h - 8, colour = C.grey, arrow = "left" }
  end
  if read.more then
    out[#out + 1] = { glyph = { "#.", "##", "#." }, x = L.x + L.w - 5, y = L.y + L.h - 8, colour = C.grey,
      arrow = "right" }
  end
end

-- How many lines the reader shows.
function View.readLines(lay)
  return math.floor(((lay or View.GLEAMING).list.h - 8) / View.LINE_H)
end

-- The whole card but the bar's left part (Gleaming Pokegear's app bar,
-- or Crystal's icon strip).  `v` = { page, head, rows, cursor, top, todo };
-- on Week also `week` (View.days) and `day` = { name, when }.  `lay`
-- View.GLEAMING (the default) or View.CRYSTAL.
function View.screen(v, kit, lay)
  local out = {}
  View.tabs(out, v.page, kit.SmallFont.width)
  if v.page == "week" then View.days(out, v.week or {}, kit, lay) else View.head(out, v.head or {}, kit, lay) end
  if v.read then View.reader(out, v.read, kit, lay) else View.list(out, v, kit, lay) end
  return out
end

return View
