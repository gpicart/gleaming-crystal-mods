-- The Pokegear's phone card (docs/dev/ui-plan.md, gleaming_pokegear PR 2)
-- as draw lists in gleaming_ui's format.
--
--   [btn] Phone        SELECT Info  (signal)   the bar
--   +--------------------------------------+
--   |[spr] Joey                       (x)  |   four rows of 18 px, as
--   |      Youngster - Route 30            |   Crystal's four: the
--   |[spr] Wade                            |   contact's overworld sprite,
--   |      Bug Catcher - Route 31          |   the name, the class and the
--   | ...                                  |   place in the small font, the
--   +--------------------------------------+   marks of what waits
--   +--------------------------------------+
--   | Whom do you want to call?            |   Crystal's box: the prompt,
--   |                                      |   a call's lines
--   +--------------------------------------+
--
-- SELECT on a number opens its card (PhoneView.info): the contact's
-- overworld sprite at twice its size in a frame, the name, class and place,
-- the day and time it calls, and what waits (a rematch, a gift, news) or,
-- for Mom, Elm, Bill, the Bike Shop and Buena, what calling them does.
--
-- The marks are Gleaming Crystal's (gpicart/gleaming-crystal,
-- cart/runtime/ui/PhoneList.lua).  Pure: game-font text is
-- { call = "text" }, a sprite { call = "sprite" }; the caller
-- (src/Phone.lua) draws them.
local PhoneView = {}

PhoneView.COLOURS = {
  paper = { 255, 255, 255 }, ink = { 24, 24, 32 }, grey = { 120, 128, 144 }, rule = { 200, 208, 220 },
  picked = { 255, 232, 160 }, panel = { 236, 240, 246 }, bar = { 0, 0, 0 }, note = { 176, 184, 208 },
  white = { 248, 248, 248 }, faint = { 168, 172, 184 }, outline = { 248, 128, 16 },
}
-- The marks' lines' colours on the contact's card.
PhoneView.TEXT_COLOURS = { rematch = { 216, 48, 40 }, item = { 40, 136, 80 }, news = { 48, 112, 208 } }

-- Pixels.
PhoneView.LIST = { x = 4, y = 18, w = 152, h = 78 }
PhoneView.ROW_Y, PhoneView.ROW_H = 21, 18
PhoneView.SPRITE_X, PhoneView.TEXT_X = 9, 28
PhoneView.MARK_RIGHT = 148
PhoneView.BOX = { x = 4, y = 98, w = 152, h = 44 }
PhoneView.BOX_TEXT_X, PhoneView.BOX_TEXT_Y, PhoneView.BOX_LINE_H = 12, 106, 16
PhoneView.HINT_RIGHT, PhoneView.HINT_Y = 140, 5
PhoneView.SIGNAL_X, PhoneView.SIGNAL_Y = 144, 3
PhoneView.MENU = { x = 92, w = 60, rowH = 14 }
PhoneView.CARD = { x = 4, y = 18, w = 152, h = 124 }
PhoneView.FRAME = { x = 9, y = 23, w = 58, h = 58 }
PhoneView.INFO_X = 72

PhoneView.TEXTS = { hint = "SELECT Info", back = "B Back", calls = "Calls: %s %s", empty = "-----" }
PhoneView.DAYS = { [0] = "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
PhoneView.PERIODS = { morn = "morning", day = "day", nite = "night" }

-- The signal: four bars, the last one empty with no service.
PhoneView.SIGNAL = {
  "........##",
  "........##",
  "......####",
  "......####",
  "....######",
  "....######",
  "..########",
  "..########",
  "##########",
  "##########",
}

PhoneView.MARKS = {
  rematch = { colour = { 64, 72, 104 },
    palette = { l = { 176, 188, 212 }, g = { 224, 152, 16 }, h = { 112, 56, 16 } }, rows = {
    "ll.......ll",
    "l#l.....l#l",
    ".l#l...l#l.",
    "..l#l.l#l..",
    "...l#l#l...",
    "....l#l....",
    "..ggl.lgg..",
    "...gg.gg...",
    "..hhg.ghh..",
    ".hh.....hh.",
    "oo.......oo",
  } },
  item = { colour = { 40, 152, 96 }, rows = {
    "..oo...oo..",
    ".owwo.owwo.",
    "..ooowooo..",
    "ooooooooooo",
    "o####w####o",
    "ooooooooooo",
    ".o###w###o.",
    ".o###w###o.",
    ".o###w###o.",
    ".o###w###o.",
    ".ooooooooo.",
  } },
  news = { colour = { 48, 112, 208 }, rows = {
    ".ooooooooo.",
    "o#########o",
    "o####w####o",
    "o###www###o",
    "o###www###o",
    "o####w####o",
    "o####w####o",
    "o#########o",
    "o####w####o",
    "o#########o",
    ".ooooooooo.",
  } },
}

-- A mark's width in pixels.
function PhoneView.markWidth(kind)
  local m = PhoneView.MARKS[kind]
  return m and #m.rows[1] or 0
end

local function rect(out, c, x, y, w, h, r)
  out[#out + 1] = { rect = c, x = x, y = y, w = w, h = h, r = r }
end

-- Adds a mark at (x, y).
function PhoneView.mark(out, kind, x, y)
  local m = PhoneView.MARKS[kind]
  if not m then return 0 end
  local inks = { o = PhoneView.COLOURS.ink, w = PhoneView.COLOURS.white }
  for k, v in pairs(m.palette or {}) do inks[k] = v end
  out[#out + 1] = { glyph = m.rows, x = x, y = y, colour = m.colour, inks = inks, mark = kind }
  return #m.rows[1]
end

-- The bar's right half on the phone: the hint and the signal.
function PhoneView.bar(out, hint, service, width)
  local C = PhoneView.COLOURS
  rect(out, C.bar, 64, 0, 96, 16)
  if hint and hint ~= "" then
    out[#out + 1] = { small = hint, x = PhoneView.HINT_RIGHT - width(hint), y = PhoneView.HINT_Y, colour = C.note }
  end
  local rows = PhoneView.SIGNAL
  if not service then
    rows = {}
    for i, line in ipairs(PhoneView.SIGNAL) do rows[i] = line:sub(1, 8) .. ".." end
  end
  out[#out + 1] = { glyph = rows, x = PhoneView.SIGNAL_X, y = PhoneView.SIGNAL_Y, colour = C.white, signal = service }
end

-- Crystal's box under the list: up to two lines in the game's font.
function PhoneView.box(out, lines, kit)
  local B = PhoneView.BOX
  kit.Draw.card(out, B.x, B.y, B.w, B.h)
  for i = 1, math.min(2, #lines) do
    out[#out + 1] = { call = "text", text = lines[i], x = PhoneView.BOX_TEXT_X,
      y = PhoneView.BOX_TEXT_Y + (i - 1) * PhoneView.BOX_LINE_H, ink = PhoneView.COLOURS.ink,
      paper = PhoneView.COLOURS.paper, box = true }
  end
end

-- The rows.  `v` = { rows = { { id, name, second, marks } or { empty } },
-- cursor (0-based), above, below }.
function PhoneView.list(out, v, kit)
  local C, L = PhoneView.COLOURS, PhoneView.LIST
  kit.Draw.card(out, L.x, L.y, L.w, L.h)
  for i = 1, 4 do
    local row = v.rows[i]
    if not row then break end
    local y = PhoneView.ROW_Y + (i - 1) * PhoneView.ROW_H
    local picked = (i - 1) == v.cursor
    if picked then rect(out, C.picked, 7, y, 146, PhoneView.ROW_H - 1, 3) end
    if i < 4 and v.rows[i + 1] then rect(out, C.rule, 9, y + PhoneView.ROW_H - 1, 142, 1) end
    if row.id then
      out[#out + 1] = { call = "sprite", id = row.id, x = PhoneView.SPRITE_X, y = y }
      out[#out + 1] = { call = "text", text = row.name or "", x = PhoneView.TEXT_X, y = y + 1, ink = C.ink,
        paper = picked and C.picked or C.paper, name = row.id }
      if row.second and row.second ~= "" then
        out[#out + 1] = { small = row.second, x = PhoneView.TEXT_X, y = y + 10, colour = C.grey }
      end
      local right = PhoneView.MARK_RIGHT
      for m = #(row.marks or {}), 1, -1 do
        local kind = row.marks[m].kind
        right = right - PhoneView.markWidth(kind)
        PhoneView.mark(out, kind, right, y + 3)
        right = right - 2
      end
    else
      out[#out + 1] = { small = PhoneView.TEXTS.empty, x = PhoneView.TEXT_X, y = y + 6, colour = C.faint }
    end
  end
  if v.above then
    out[#out + 1] = { glyph = { ".#.", "###" }, x = 151, y = 20, colour = C.grey, arrow = "up" }
  end
  if v.below then
    out[#out + 1] = { glyph = { "###", ".#." }, x = 151, y = L.y + L.h - 6, colour = C.grey, arrow = "down" }
  end
end

-- The Call / Delete / Cancel menu: `menu` = { entries, cursor, y }.
function PhoneView.menu(out, menu, kit)
  local C, M = PhoneView.COLOURS, PhoneView.MENU
  local n = #menu.entries
  local h = 8 + n * M.rowH
  local y = menu.y or 30
  kit.Draw.card(out, M.x, y, M.w, h)
  for i, label in ipairs(menu.entries) do
    local ry = y + 4 + (i - 1) * M.rowH
    local picked = (i - 1) == menu.cursor
    if picked then rect(out, C.picked, M.x + 3, ry, M.w - 7, M.rowH - 1, 3) end
    out[#out + 1] = { call = "text", text = label, x = M.x + 8, y = ry + 3, ink = C.ink,
      paper = picked and C.picked or C.paper, entry = i }
  end
end

-- The whole list screen (the left of the bar is src/Apps.lua's).
-- `v` as PhoneView.list plus { hint, service, lines, menu }.
function PhoneView.screen(v, kit)
  local out = {}
  PhoneView.bar(out, v.hint, v.service, kit.SmallFont.width)
  PhoneView.list(out, v, kit)
  PhoneView.box(out, v.lines or {}, kit)
  if v.menu then PhoneView.menu(out, v.menu, kit) end
  return out
end

-- When a trainer calls: "Calls: Mon day".
function PhoneView.callsText(day)
  if not day then return nil end
  return PhoneView.TEXTS.calls:format(PhoneView.DAYS[day.weekday] or "?", PhoneView.PERIODS[day.period] or "")
end

-- A contact's card.  `c` = { id, name, className, place, day, marks =
-- { { kind, text } }, about (a line for the ones who are not trainers),
-- service }.
function PhoneView.info(c, kit)
  local C, K, F = PhoneView.COLOURS, PhoneView.CARD, PhoneView.FRAME
  local out = {}
  PhoneView.bar(out, PhoneView.TEXTS.back, c.service ~= false, kit.SmallFont.width)
  kit.Draw.card(out, K.x, K.y, K.w, K.h)
  rect(out, C.rule, F.x, F.y, F.w, F.h, 2)
  rect(out, C.panel, F.x + 1, F.y + 1, F.w - 2, F.h - 2, 1)
  -- The trainer class's battle pic (56x56) in the frame, as Gleaming
  -- Crystal's card; the overworld sprite at twice its size for the ones who
  -- are not trainers (or a class without a pic).
  out[#out + 1] = { call = "pic", id = c.id, x = F.x + 1, y = F.y + 1,
    sprite = { call = "sprite", id = c.id, x = F.x + 13, y = F.y + 13, scale = 2 } }
  local x = PhoneView.INFO_X
  out[#out + 1] = { call = "text", text = c.name or "", x = x, y = F.y + 1, ink = C.ink, paper = C.paper }
  local y = F.y + 12
  local lines = {}
  if c.className and c.className ~= "" then lines[#lines + 1] = { c.className, C.grey } end
  if c.place and c.place ~= "" then lines[#lines + 1] = { c.place, C.ink } end
  local calls = PhoneView.callsText(c.day)
  if calls then lines[#lines + 1] = { calls, C.ink } end
  for _, l in ipairs(lines) do
    out[#out + 1] = { small = kit.Draw.fit(l[1], 152 - x - 2), x = x, y = y, colour = l[2] }
    y = y + 10
  end
  local ry = F.y + F.h + 5
  rect(out, C.rule, 9, ry, 142, 1)
  y = ry + 5
  if c.about then
    out[#out + 1] = { small = kit.Draw.fit(c.about, 138), x = 10, y = y, colour = C.ink }
  elseif #(c.marks or {}) == 0 then
    out[#out + 1] = { small = "Nothing waiting", x = 10, y = y, colour = C.faint }
  else
    for _, m in ipairs(c.marks) do
      local w = PhoneView.mark(out, m.kind, 10, y - 2)
      out[#out + 1] = { small = kit.Draw.fit(m.text or "", 136 - w), x = 10 + w + 4, y = y,
        colour = PhoneView.TEXT_COLOURS[m.kind] or C.ink }
      y = y + 13
    end
  end
  return out
end

return PhoneView
