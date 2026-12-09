-- The Pokegear's clock card as the gear's home (docs/dev/ui-plan.md,
-- gleaming_pokegear PR 1), as a draw list in gleaming_ui's format.
--
--   +--------------------------------+
--   | Pokégear              Wednesday|   the bar (src/Apps.lua)
--   |+------------------------------+|
--   ||  sky of the period, sun/moon ||   the body's x is the hour on the
--   ||~~~~~~~~~~ hills ~~~~~~~~~~~~~||   bar under it (6 px an hour)
--   ||NITE| MORN |   DAY    | NITE  ||   24 h, Crystal's three periods
--   ||    4     10         18       ||
--   || Day            Night in 7h 00m|   the period, the next one,
--   || 10:00 AM          New day in ||   the clock at twice its size,
--   ||                      14h 00m ||   the new day (midnight)
--   ||------------------------------||
--   ||     [map]  [phone]  [radio]  ||   the dock: the apps the player
--   |+------------------------------+|   owns; left and right, A opens
--
-- Crystal's periods and hours (the engine's Palettes.clockDaytime: MORN
-- from 4, DAY from 10, NITE from 18) and Crystal's 12-hour clock.  Ported
-- from Gleaming Crystal's ui/GearHome.lua (gpicart/gleaming-crystal),
-- which has Polished's four periods and a fourth app.
--
-- Pure: Home.list answers entries; game-font text is { call = "text" },
-- drawn by the caller (src/Gear.lua) with the engine's font.
local Home = {}

Home.TEXTS = {
  MORN = "Morning", DAY = "Day", NITE = "Night",
  next = "%s in %dh %02dm", newDay = "New day in", left = "%dh %02dm",
  AM = "AM", PM = "PM",
}

-- Crystal's hours (src/world/gen2/Palettes.lua MORN_HOUR, DAY_HOUR,
-- NITE_HOUR), in the order of the day.
Home.HOURS = { MORN = 4, DAY = 10, NITE = 18 }
Home.ORDER = { "MORN", "DAY", "NITE" }
Home.NEXT = { MORN = "DAY", DAY = "NITE", NITE = "MORN" }

-- Pixels.  The card, and inside it the sky, the bar, the "now" block, the
-- rule and the dock.
Home.CARD = { x = 4, y = 20, w = 152, h = 122 }
Home.X0, Home.W, Home.PX_HOUR = 8, 144, 6
Home.SKY_TOP, Home.SKY_BOTTOM = 26, 57
Home.BAR_Y = 60
Home.NOW_Y = 80
Home.RIGHT = 151
Home.RULE_Y = 111
Home.DOCK_Y = 116
Home.DOCK_SIZE = 20
-- The three apps' places, fixed: an app the player does not own leaves
-- its place empty.
Home.DOCK = { "map", "phone", "radio" }
Home.DOCK_X = { 34, 70, 106 }

Home.COLOURS = {
  paper = { 255, 255, 255 }, ink = { 24, 24, 32 }, grey = { 120, 128, 144 }, rule = { 200, 208, 220 },
  white = { 248, 248, 248 }, cursor = { 248, 200, 48 },
  sun = { 255, 232, 88 }, sunEdge = { 240, 152, 24 }, moon = { 248, 248, 216 }, moonEdge = { 176, 176, 144 },
}
-- Per period: the sky's top and low halves, the bar's colour (also the
-- period's name), the two rows of hills.
Home.PERIOD_COLOURS = {
  NITE = { top = { 24, 32, 88 }, low = { 56, 64, 136 }, bar = { 56, 64, 136 },
    hill = { 24, 72, 64 }, hill2 = { 16, 48, 56 } },
  MORN = { top = { 248, 176, 160 }, low = { 255, 228, 176 }, bar = { 232, 136, 120 },
    hill = { 56, 136, 72 }, hill2 = { 88, 176, 88 } },
  DAY = { top = { 96, 168, 248 }, low = { 176, 220, 255 }, bar = { 72, 144, 232 },
    hill = { 56, 136, 72 }, hill2 = { 88, 176, 88 } },
}

-- The night's stars (x, y from the sky's top left), fixed.
Home.STARS = { { 14, 4 }, { 31, 9 }, { 52, 3 }, { 77, 7 }, { 96, 12 }, { 118, 5 }, { 137, 10 },
  { 64, 15 }, { 24, 17 }, { 108, 18 } }

local function round(v) return math.floor(v + 0.5) end

-- The hills' heights by column: two rows of waves, worked out once.
Home.HILLS, Home.HILLS2 = {}, {}
for px = 0, Home.W - 1 do
  Home.HILLS[px] = round(3 + 3 * math.sin(px / 17) + 2 * math.sin(px / 7 + 1))
  Home.HILLS2[px] = round(2 + 2 * math.sin(px / 11 + 2))
end

-- ------------------------------------------------------------ rules

-- The period at `hour` (Crystal's), the next one and the hour it starts.
function Home.period(hour)
  hour = math.floor(hour or 0) % 24
  local h = Home.HOURS
  local key = "NITE"
  if hour >= h.MORN and hour < h.DAY then key = "MORN"
  elseif hour >= h.DAY and hour < h.NITE then key = "DAY" end
  local nxt = Home.NEXT[key]
  return key, nxt, h[nxt]
end

-- Minutes from (hour, minute) until `to` o'clock, 1 to 1440.
function Home.until_(hour, minute, to)
  local mins = (to * 60 - (hour * 60 + minute)) % 1440
  if mins == 0 then mins = 1440 end
  return mins
end

function Home.duration(mins)
  return Home.TEXTS.left:format(math.floor(mins / 60), mins % 60)
end

-- Crystal's clock: "10:00" and "AM" (PrintHoursMins: 12 for noon and
-- midnight).
function Home.clockText(hour, minute)
  local h = hour % 12
  if h == 0 then h = 12 end
  return ("%d:%02d"):format(h, minute), hour < 12 and Home.TEXTS.AM or Home.TEXTS.PM
end

-- "WEDNESDAY" (the ROM's) -> "Wednesday".
function Home.weekdayText(name)
  name = tostring(name or "")
  return name:sub(1, 1):upper() .. name:sub(2):lower()
end

-- The body in the sky: the sun from MORN to NITE, the moon the rest; x on
-- the bar (the minute of the day), y the arc's height.
function Home.body(hour, minute)
  local t = hour + minute / 60
  local x = Home.X0 + round(t * Home.PX_HOUR)
  local amp = (Home.SKY_BOTTOM - Home.SKY_TOP) - 15
  local base = Home.SKY_BOTTOM - 7
  local h = Home.HOURS
  if t >= h.MORN and t < h.NITE then
    local span = h.NITE - h.MORN
    return "sun", x, base - round(math.sin(math.pi * (t - h.MORN) / span) * amp)
  end
  local span = 24 - h.NITE + h.MORN
  local u = (t - h.NITE) % 24
  return "moon", x, base - round(math.sin(math.pi * u / span) * amp)
end

-- The bar's spans over 0 to 24: { from, to, period }.
function Home.bar()
  local h = Home.HOURS
  return {
    { from = 0, to = h.MORN, period = "NITE" },
    { from = h.MORN, to = h.DAY, period = "MORN" },
    { from = h.DAY, to = h.NITE, period = "DAY" },
    { from = h.NITE, to = 24, period = "NITE" },
  }
end

-- Another app on the dock (exports.addApp): the buttons spread again, the
-- same gap each, centred on the card (36 pixels apart for three, 30 for
-- four or more).
function Home.addToDock(id)
  for _, c in ipairs(Home.DOCK) do if c == id then return false end end
  Home.DOCK[#Home.DOCK + 1] = id
  local n = #Home.DOCK
  local gap = n <= 3 and 36 or 30
  local x0 = math.floor((160 - (n - 1) * gap - Home.DOCK_SIZE) / 2)
  for i = 1, n do Home.DOCK_X[i] = x0 + (i - 1) * gap end
  return true
end

-- The owned apps in the dock's order.
function Home.owned(owned)
  local out = {}
  for _, card in ipairs(Home.DOCK) do
    if owned and owned[card] then out[#out + 1] = card end
  end
  return out
end

-- The cursor `delta` places on over the owned apps, no wrap; the first
-- owned when it is on none.
function Home.move(owned, cursor, delta)
  local list = Home.owned(owned)
  local at
  for i, c in ipairs(list) do
    if c == cursor then at = i end
  end
  if not at then return list[1] end
  return list[math.max(1, math.min(#list, at + (delta or 0)))]
end

-- What the home shows.  `clock` = { hour, minute, weekday (the ROM's
-- name) }; `owned` a set of card ids; `cursor` the dock's app.
function Home.view(clock, owned, cursor)
  local hour, minute = math.floor(clock.hour or 0) % 24, math.floor(clock.minute or 0) % 60
  local period, nextPeriod, nextHour = Home.period(hour)
  local time, meridiem = Home.clockText(hour, minute)
  local body, x, y = Home.body(hour, minute)
  local toNext = Home.until_(hour, minute, nextHour)
  local toDay = Home.until_(hour, minute, 24)
  local ticks = {}
  for _, p in ipairs(Home.ORDER) do
    local hh = Home.HOURS[p]
    ticks[#ticks + 1] = { hour = hh, x = Home.X0 + hh * Home.PX_HOUR, text = tostring(hh) }
  end
  local dock = {}
  for i, card in ipairs(Home.DOCK) do
    if owned and owned[card] then
      dock[#dock + 1] = { card = card, x = Home.DOCK_X[i], y = Home.DOCK_Y, on = card == cursor }
    end
  end
  return {
    weekday = Home.weekdayText(clock.weekday), period = period, periodName = Home.TEXTS[period],
    time = time, meridiem = meridiem,
    next = { period = nextPeriod, minutes = toNext,
      text = Home.TEXTS.next:format(Home.TEXTS[nextPeriod], math.floor(toNext / 60), toNext % 60) },
    newDay = Home.duration(toDay), newDayMinutes = toDay,
    body = body, x = x, y = y, bar = Home.bar(), ticks = ticks, dock = dock, cursor = cursor,
  }
end

-- The one line the driver reads.
function Home.line(v)
  return ("%s %s %s, %s, %s, new day in %s, dock %s"):format(v.weekday, v.time, v.meridiem, v.periodName,
    v.next.text, v.newDay, tostring(v.cursor))
end

-- ------------------------------------------------------------ the list

local function rect(out, c, x, y, w, h, r)
  out[#out + 1] = { rect = c, x = x, y = y, w = w, h = h, r = r }
end

-- A filled disc of radius r at (cx, cy), row by row, with an edge colour.
local function disc(out, cx, cy, r, fill, edge)
  for dy = -r, r do
    local w = math.floor(math.sqrt(r * r - dy * dy) + 0.5)
    rect(out, edge, cx - w, cy + dy, 2 * w + 1, 1)
    local inner = r - 1
    if math.abs(dy) <= inner then
      local wi = math.floor(math.sqrt(inner * inner - dy * dy) + 0.5)
      rect(out, fill, cx - wi, cy + dy, 2 * wi + 1, 1)
    end
  end
end

function Home.sky(out, v)
  local C, P = Home.COLOURS, Home.PERIOD_COLOURS[v.period]
  local X0, W = Home.X0, Home.W
  local y0, y1 = Home.SKY_TOP, Home.SKY_BOTTOM
  local mid = math.floor((y0 + y1) / 2)
  rect(out, P.top, X0, y0, W, mid - y0 + 1)
  rect(out, P.low, X0, mid + 1, W, y1 - mid)
  -- A dithered seam.
  for x = X0, X0 + W - 1, 2 do
    rect(out, P.low, x, mid, 1, 1)
    rect(out, P.top, x + 1, mid + 1, 1, 1)
  end
  if v.period == "NITE" then
    for _, s in ipairs(Home.STARS) do
      if y0 + s[2] < y1 - 9 then rect(out, C.white, X0 + s[1], y0 + s[2], 1, 1) end
    end
  end
  if v.body == "sun" then
    disc(out, v.x, v.y, 5, C.sun, C.sunEdge)
  else
    disc(out, v.x, v.y, 5, C.moon, C.moonEdge)
    -- The crescent: the sky's colour over the upper right.
    disc(out, v.x + 2, v.y - 2, 4, P.top, P.top)
  end
  for px = 0, W - 1 do
    local a, b = Home.HILLS[px], Home.HILLS2[px]
    rect(out, P.hill, X0 + px, y1 - 3 - a, 1, a + 4)
    rect(out, P.hill2, X0 + px, y1 - b, 1, b + 1)
  end
  out[#out + 1] = { outline = C.ink, x = X0 - 1, y = y0 - 1, w = W + 2, h = y1 - y0 + 3 }
end

-- `width(text)` is the small font's width (gleaming_ui's SmallFont.width).
function Home.timeBar(out, v, width)
  local C = Home.COLOURS
  local X0, PX, by = Home.X0, Home.PX_HOUR, Home.BAR_Y
  for _, span in ipairs(v.bar) do
    rect(out, Home.PERIOD_COLOURS[span.period].bar, X0 + span.from * PX, by, (span.to - span.from) * PX, 5)
  end
  out[#out + 1] = { outline = C.ink, x = X0 - 1, y = by - 1, w = Home.W + 2, h = 7 }
  for _, t in ipairs(v.ticks) do
    rect(out, C.ink, t.x, by, 1, 5)
    if math.abs(t.x - v.x) > 10 then
      out[#out + 1] = { small = t.text, x = t.x - math.floor(width(t.text) / 2), y = by + 8, colour = C.grey }
    end
  end
  -- The pointer under the bar, and its line through it.
  rect(out, C.ink, v.x, by, 1, 6)
  for i = 0, 3 do rect(out, C.ink, v.x - i, by + 6 + i, 2 * i + 1, 1) end
end

function Home.now(out, v, width)
  local C, P = Home.COLOURS, Home.PERIOD_COLOURS[v.period]
  local y, R = Home.NOW_Y, Home.RIGHT
  out[#out + 1] = { call = "text", text = v.periodName, x = Home.X0, y = y, ink = P.bar, paper = C.paper }
  out[#out + 1] = { small = v.next.text, x = R - width(v.next.text), y = y + 1, colour = C.grey }
  out[#out + 1] = { call = "text", text = v.time, x = Home.X0, y = y + 10, ink = C.ink, paper = C.paper, scale = 2 }
  out[#out + 1] = { call = "text", text = v.meridiem, x = Home.X0 + 16 * #v.time + 4, y = y + 18, ink = C.ink,
    paper = C.paper }
  out[#out + 1] = { small = Home.TEXTS.newDay, x = R - width(Home.TEXTS.newDay), y = y + 11, colour = C.grey }
  out[#out + 1] = { small = v.newDay, x = R - width(v.newDay), y = y + 19, colour = C.grey }
end

-- `button(out, card, x, y, size)` adds an app's button (src/Apps.lua).
function Home.dock(out, v, button)
  local C, S = Home.COLOURS, Home.DOCK_SIZE
  rect(out, C.rule, Home.X0, Home.RULE_Y, Home.W, 1)
  for _, d in ipairs(v.dock) do
    if d.on then rect(out, C.cursor, d.x - 2, d.y - 2, S + 4, S + 4, 4) end
    button(out, d.card, d.x, d.y, S)
  end
end

-- The home's whole list (the bar is the caller's, src/Apps.lua): the card,
-- the sky, the bar of hours, the clock and the dock.
function Home.list(v, kit, button)
  local out = {}
  local K = Home.CARD
  kit.Draw.card(out, K.x, K.y, K.w, K.h)
  Home.sky(out, v)
  Home.timeBar(out, v, kit.SmallFont.width)
  Home.now(out, v, kit.SmallFont.width)
  Home.dock(out, v, button)
  return out
end

return Home
