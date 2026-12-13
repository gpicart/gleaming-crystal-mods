-- Gleaming Agenda PR 2 (docs/dev/events-plan.md): the AGENDA card's draw
-- list (src/View.lua), its icons (src/Icons.lua) and its rules
-- (src/Card.lua: cursor, pages, head).  Pure Lua, no ROM; the real
-- Pokegear is the driver's (tests/drivers/card.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local View = require("mods.gleaming_agenda.src.View")
local Icons = require("mods.gleaming_agenda.src.Icons")
local Card = require("mods.gleaming_agenda.src.Card")

local kit = {
  SmallFont = { width = function(text) return #tostring(text) * 4 end },
  Draw = {
    card = function(out, x, y, w, h) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h } end,
    fit = function(text, max) return text:sub(1, math.floor(max / 4) - 2) .. ".." end,
  },
}
local function all(list, pred)
  local out = {}
  for _, d in ipairs(list) do if pred(d) then out[#out + 1] = d end end
  return out
end

-- ---------------------------------------------------------- icons

do
  for name, art in pairs(Icons.ART) do
    local rows = art[2]
    local ok = #rows == 12
    for _, r in ipairs(rows) do ok = ok and #r == 12 end
    T.check(ok, "the " .. name .. " drawing is twelve of twelve")
  end
  T.eq(#Icons.APP.rows, 16, "the AGENDA's button is sixteen rows")
  T.eq(#Icons.APP.rows[1], 16, "and sixteen wide")
  local out = {}
  Icons.add(out, "nothing", 0, 0)
  local plain = {}
  Icons.add(plain, "note", 0, 0)
  T.eq(#out, #plain, "an unknown icon draws the note")
  T.check(Icons.known("swarm") and not Icons.known("nothing"), "known() knows the drawings")
end

-- ---------------------------------------------------------- the detail's room

do
  local w = kit.SmallFont.width
  T.eq(View.fit({ names = { "Joey", "Wade", "Liz" } }, 100, w, kit.Draw.fit), "Joey, Wade, Liz", "names that fit")
  T.eq(View.fit({ names = { "Joey", "Wade", "Liz" } }, 52, w, kit.Draw.fit), "Joey, Wade +1", "names cut into +N")
  T.eq(View.fit({ names = { "Joey", "Wade" } }, 4, w, kit.Draw.fit), "+2", "no room: only the count")
  T.eq(View.fit({ detail = "Route 29" }, 100, w, kit.Draw.fit), "Route 29", "a detail that fits")
  T.eq(View.fit({ detail = "Goldenrod City" }, 24, w, kit.Draw.fit), "Gold..", "a long detail is cut")
  T.eq(View.fit({}, 100, w, kit.Draw.fit), nil, "no detail")
end

-- ---------------------------------------------------------- the screen

local function rows(n)
  local out = {}
  for i = 1, n do out[i] = { icon = "note", title = "Row " .. i, detail = "Place " .. i } end
  return out
end

do
  local r = rows(7)
  r[1].done, r[2].count, r[3].progress = true, 3, { 2, 5 }
  local out = View.screen({ page = "today", rows = r, cursor = 2, top = 1,
    head = { left = "Tuesday 2:05 PM", right = "Lucky No.41207" } }, kit)
  local titles = all(out, function(d) return d.call == "text" end)
  T.eq(#titles, 5, "five rows shown of seven")
  T.eq(titles[1].text, "Row 1", "the first row on top")
  T.eq(#all(out, function(d) return d.tick end), 1, "a tick for the done row")
  T.check(#all(out, function(d) return d.small == "3" end) == 1, "the count at the right")
  T.check(#all(out, function(d) return d.small == "2/5" end) == 1, "progress as n/of")
  T.eq(titles[2].paper, View.COLOURS.picked, "the picked row's title on the highlight")
  T.eq(#all(out, function(d) return d.arrow == "down" end), 1, "an arrow down: more below")
  T.eq(#all(out, function(d) return d.arrow == "up" end), 0, "no arrow up at the top")
  local tabs = all(out, function(d) return d.tab end)
  T.eq(#tabs, 4, "four tabs")
  T.eq(tabs[4].tab, "today", "Today last, drawn right to left")
  T.eq(tabs[4].colour, View.COLOURS.white, "the page shown in white")
  local bar = out[1]
  T.check(bar.rect and bar.x >= 72, "the tabs' bar leaves the app's name alone (x " .. tostring(bar.x) .. ")")
  T.check(#all(out, function(d) return d.small == "Lucky No.41207" end) == 1, "the head's right text")
  -- Crystal's layout sits under the strip's arrow and keeps the rows inside.
  local c = View.screen({ page = "you", rows = r, cursor = 1, top = 3, head = {} }, kit, View.CRYSTAL)
  local ct = all(c, function(d) return d.call == "text" end)
  T.eq(ct[1].text, "Row 3", "scrolled: the third row on top")
  T.check(ct[1].y >= 28, "below the strip's arrow")
  T.check(ct[5].y + View.CRYSTAL.rowH <= View.CRYSTAL.list.y + View.CRYSTAL.list.h, "the fifth row inside the card")
  T.eq(#all(c, function(d) return d.arrow == "up" end), 1, "an arrow up once scrolled")
  local empty = View.screen({ page = "you", rows = {}, head = {} }, kit)
  T.eq(#all(empty, function(d) return d.empty and d.small == "Nothing to do" end), 1, "an empty page says so")
end

-- ---------------------------------------------------------- rules

do
  local s = { page = "today", cursor = 1, top = 1 }
  Card.move(s, 7, 5)
  T.eq(s.cursor, 6, "down five")
  T.eq(s.top, 2, "the list scrolls to keep the cursor")
  Card.move(s, 7, 10)
  T.eq(s.cursor, 7, "never past the last")
  Card.move(s, 7, -10)
  T.eq(s.cursor .. "/" .. s.top, "1/1", "back to the first")
  Card.move(s, 3, 0)
  T.eq(s.top, 1, "few rows: no scroll")
  Card.move(s, 0, 1)
  T.eq(s.cursor, 1, "no rows: the cursor stays on one")

  local function press(button)
    return { wasPressed = function(_, b) return b == button end }
  end
  s = { page = "today", cursor = 3, top = 1 }
  T.eq(Card.input(s, press("right"), 5), nil, "right on Today")
  T.eq(s.page .. s.cursor, "you1", "turns to You, cursor on top")
  T.eq(Card.input(s, press("left"), 5), nil, "left on You")
  T.eq(s.page, "today", "turns back to Today")
  T.eq(Card.input(s, press("left"), 5), "left", "left on Today: the card before")
  T.eq(Card.input(s, press("b"), 5), "back", "B: back")
  Card.input(s, press("down"), 5)
  T.eq(s.cursor, 2, "down moves the cursor")
  T.eq(Card.input(s, press("select"), 5), "filter", "SELECT on Today: the filter")
  T.eq(Card.input(s, press("a"), 5), "open", "A: the row's place")

  -- The Week page.
  s = { page = "you", cursor = 1, top = 1 }
  Card.input(s, press("right"), 5, 4)
  T.eq(s.page .. s.day, "week4", "right on You: Week, on today (Thursday)")
  Card.input(s, press("right"), 5, 4)
  T.eq(s.day, 5, "right: the next day")
  Card.input(s, press("right"), 5, 4)
  Card.input(s, press("right"), 5, 4)
  T.eq(s.day, 0, "Sunday last")
  T.eq(Card.input(s, press("select"), 5, 4), nil, "SELECT does nothing on Week")
  Card.input(s, press("right"), 5, 4)
  T.eq(s.page, "guide", "right from Sunday: the GUIDE")
  T.eq(Card.input(s, press("select"), 5, 4), nil, "SELECT does nothing on the GUIDE")
  Card.input(s, press("right"), 5, 4)
  T.eq(s.page, "guide", "nothing after the GUIDE")
  Card.input(s, press("left"), 5, 4)
  T.eq(s.page .. s.day, "week0", "left from the GUIDE: Week on Sunday")
  -- An open entry of three screens.
  local r = { page = "guide", reading = 2, screen = 1 }
  Card.readInput(r, press("right"), 3)
  T.eq(r.screen, 2, "right: the next screen")
  Card.readInput(r, press("left"), 3)
  Card.readInput(r, press("left"), 3)
  T.eq(r.screen, 1, "left: back, not before the first")
  Card.readInput(r, press("a"), 3)
  Card.readInput(r, press("a"), 3)
  T.eq(r.screen, 3, "A: on to the last")
  T.eq(Card.readInput(r, press("a"), 3), "closed", "A on the last closes it")
  T.eq(r.reading, nil, "closed")
  r.reading = 1
  T.eq(Card.readInput(r, press("b"), 3), "closed", "B closes it")
  s.page, s.day = "week", 1
  Card.input(s, press("left"), 5, 4)
  T.eq(s.page, "you", "left from Monday: back to You")
  s = { page = "week", day = 3, cursor = 1, top = 1 }
  Card.move(s, 9, 8)
  T.eq(s.top, 6, "Week scrolls by four rows")
  T.eq(Card.when(2, 2), "Today", "when: today")
  T.eq(Card.when(2, 3), "Tomorrow", "when: tomorrow")
  T.eq(Card.when(6, 1), "In 2 days", "when: across the weekend")
  local wr = Card.weekRows({ { icon = "ship", title = "S.S. Aqua", map = "OLIVINE_PORT", period = "day" },
    { title = "Dojo", note = "Kiyo, Lao" } }, function(map, _, period) return map .. "/" .. tostring(period) end)
  T.eq(wr[1].detail, "OLIVINE_PORT/day", "a week line's place and period")
  T.eq(wr[2].detail, "Kiyo, Lao", "or its note")

  T.eq(Card.time(0, 5), "12:05 AM", "midnight")
  T.eq(Card.time(14, 5), "2:05 PM", "afternoon")
  T.eq(Card.time(12, 0), "12:00 PM", "noon")
  local ctx = { weekday = 2, hour = 14, minute = 5, save = { luckyNumber = 41207 } }
  local h = Card.head("today", ctx, {})
  T.eq(h.left, "Tuesday 2:05 PM", "the head: weekday and time")
  T.eq(h.right, "Lucky No.41207", "Today: the Lucky Number")
  T.eq(Card.head("today", { weekday = 0, hour = 0, minute = 0, save = { luckyNumber = 7 } }, {}).right,
    "Lucky No.00007", "five digits")
  T.eq(Card.head("you", ctx, { { done = true }, {}, {} }).right, "2 to do", "You: what is left")
  T.eq(Card.head("you", ctx, { { done = true } }).right, "All done", "You: all done")
  local t = Card.head("today", ctx, {}, true)
  T.check(t.right == "To do only" and t.todo, "TO DO on Today: said in green")

  -- The Week page's screen.
  local out = View.screen({ page = "week", rows = rows(6), cursor = 1, top = 1,
    week = { today = 2, chosen = 4, dots = { [1] = 2, [2] = 5, [4] = 1 } },
    day = { name = "Thursday", when = "In 2 days" } }, kit)
  T.eq(#all(out, function(d) return d.day ~= nil end), 7, "seven days")
  local firstDay = all(out, function(d) return d.day ~= nil end)[1]
  T.eq(firstDay.small, "Mo", "Monday first")
  T.eq(#all(out, function(d) return d.dot == 2 end), 3, "three dots at most")
  T.eq(#all(out, function(d) return d.today end), 1, "today marked")
  T.eq(#all(out, function(d) return d.dayName and d.text == "Thursday" end), 1, "the chosen day's name")
  T.eq(#all(out, function(d) return d.call == "text" and not d.dayName end), 4, "four rows under it")
  for _, lay in ipairs({ View.GLEAMING, View.CRYSTAL }) do
    local o = View.screen({ page = "week", rows = rows(4), cursor = 1, top = 1, week = { today = 1, chosen = 1 },
      day = { name = "Monday" } }, kit, lay)
    local ts = all(o, function(d) return d.call == "text" and not d.dayName end)
    T.check(ts[4].y + lay.rowH <= lay.list.y + lay.list.h, "the fourth Week row inside the card")
  end
  local e = View.screen({ page = "today", rows = {}, head = {}, todo = true }, kit)
  T.eq(#all(e, function(d) return d.empty and d.small == "All done" end), 1, "TO DO with nothing left: all done")
end

T.finish("gleaming_agenda card")
