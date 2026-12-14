-- The menu's frame: the small font, the list page (keys, scroll, tabs,
-- layout), the number page.
package.path = "./?.lua;" .. package.path
local SmallFont = require("mods.gleaming_debug.src.SmallFont")
local Look = require("mods.gleaming_debug.src.Look")
local List = require("mods.gleaming_debug.src.List")
local Number = require("mods.gleaming_debug.src.Number")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

-- The font: every glyph is HEIGHT rows of one width; widths add up.
for c, g in pairs(SmallFont.GLYPHS) do
  check(#g == SmallFont.HEIGHT, "glyph %q has %d rows", c, #g)
  for i = 2, #g do check(#g[i] == #g[1], "glyph %q row %d width", c, i) end
end
check(SmallFont.width("A") == 4, "A is 4 wide")
check(SmallFont.width("AA") == 9, "AA is 4 + 1 + 4")
check(SmallFont.width("") == 0, "empty is 0 wide")
for _, text in ipairs({ "DEBUG", "DEV MOD", "Warp to map", "Heal party", "Mods", "Pok\xc3\xa9mon",
    "A Open   B Back", "A Go   SEL Region   B Back", "Up/Dn 1  L/R 10  A OK  B Back" }) do
  local missing = false
  for c in SmallFont.chars(text) do
    if c ~= " " and not SmallFont.GLYPHS[c] then missing = true end
  end
  check(not missing, "the font has every letter of %q", text)
end
local fitted = Look.fit("Goldenrod Dept Store Rooftop", 50)
check(SmallFont.width(fitted) <= 50 and fitted:sub(-2) == "..", "fit cuts with '..' (%s)", fitted)
check(Look.fit("Mods", 50) == "Mods", "fit keeps a short text")

-- Keys on a list of 30 rows, 9 in view.
local _, view = List.area(false)
check(view == 9, "nine rows in view without tabs (%d)", view)
local _, viewTabs = List.area(true)
check(viewTabs == 8, "eight rows in view with tabs (%d)", viewTabs)
local i, s = List.move(1, 0, 30, 9, "up")
check(i == 1 and s == 0, "up at the top stays")
i, s = List.move(9, 0, 30, 9, "down")
check(i == 10 and s == 1, "down past the view scrolls one (%d, %d)", i, s)
i, s = List.move(1, 0, 30, 9, "right")
check(i == 10 and s == 9, "right turns a page (%d, %d)", i, s)
i, s = List.move(28, 21, 30, 9, "right")
check(i == 30 and s == 21, "right on the last page lands on the last row (%d, %d)", i, s)
i, s = List.move(5, 0, 30, 9, "left")
check(i == 1 and s == 0, "left on the first page lands on the first row (%d, %d)", i, s)
i, s = List.move(1, 0, 0, 9, "down")
check(i == 1 and s == 0, "an empty list does not move")

-- A page: A runs the row, B closes, SELECT steps the tab, the footer note.
local stack = { items = {} }
function stack.push(_, x) stack.items[#stack.items + 1] = x end
function stack.pop(_) stack.items[#stack.items] = nil end
function stack.top(_) return stack.items[#stack.items] end
local game = { stack = stack }
local ran, tabs = {}, {}
local closed = false
local page = List.new(game, {
  title = "Test",
  tabs = { "One", "Two", "Three" },
  onTab = function(t) tabs[#tabs + 1] = t end,
  onClose = function() closed = true end,
  rows = function(l)
    local rows = {}
    for k = 1, 12 do
      rows[k] = { label = "Row " .. k .. " of tab " .. l.tab, value = k,
        action = function(me) ran[#ran + 1] = l.tab * 100 + k me:say("done") end }
    end
    return rows
  end,
})
stack:push(page)
local function press(key) page:step(function(k) return k == key end) end
press("down") press("down")
press("a")
check(ran[1] == 103, "A runs the picked row (%s)", tostring(ran[1]))
check(page.note == "done", "the row's note shows on the footer")
press("select")
check(page.tab == 2 and tabs[1] == 2 and page.index == 1, "SELECT steps to the next tab, cursor on top")
press("select") press("select")
check(page.tab == 1, "SELECT wraps to the first tab")
for _ = 1, 120 do page:update(0) end
check(page.note == nil, "the note goes after a moment")
press("b")
check(closed and stack:top() == nil, "B closes the page")

-- The layout: bar, badge, rows in view, scroll arrows.
local layout = List.layout({ title = "Warp", tabs = { "Johto", "Kanto" }, tab = 1, index = 1, scroll = 0,
  hint = "A Go", rows = (function() local r = {} for k = 1, 20 do r[k] = { label = "L" .. k, value = "v" } end
    return r end)() })
local texts, down = {}, false
for _, d in ipairs(layout) do
  if d.small then texts[d.small] = true end
  if d.glyph == Look.DOWN then down = true end
end
check(texts.DEBUG and texts["DEV MOD"] and texts.Warp, "the bar says DEBUG, the page and DEV MOD")
check(texts.L1 and texts.L8 and not texts.L9, "eight rows show under the tabs")
check(down, "a down arrow when rows are below")
check(texts["A Go"], "the footer shows the keys")

-- Many tabs (every mod installed): the strip scrolls with the picked tab.
local many = { "Abilities", "Celebi", "Clock", "EVs", "IVs", "Daily", "Records", "Rivals", "Rockets",
  "Shiny", "Split", "Unlocks" }
local function shown(lay)
  local seen, left, right = {}, false, false
  for _, d in ipairs(lay) do
    if d.small then seen[d.small] = d end
    if d.glyph == Look.LEFT then left = true end
    if d.glyph == Look.RIGHT then right = true end
  end
  return seen, left, right
end
check(List.tabsFirst(many, 1, 1) == 1, "the strip starts at the first tab")
local s1, l1, r1 = shown(List.layout({ tabs = many, tab = 1, rows = {} }))
check(s1.Abilities and not s1.Unlocks and not l1 and r1, "first tab: a right arrow, the far tabs hidden")
local first = 1
for t = 2, #many do
  first = List.tabsFirst(many, t, first)
  local seen = shown(List.layout({ tabs = many, tab = t, tabFirst = first, rows = {} }))
  check(seen[many[t]] ~= nil, "tab %d (%s) is in view", t, many[t])
  for _, d in ipairs(List.layout({ tabs = many, tab = t, tabFirst = first, rows = {} })) do
    if d.small and d.y < List.BAR_H + List.TABS_H then
      check(d.x >= 0 and d.x + SmallFont.width(d.small) <= 160, "tab %q fits the screen", d.small)
    end
  end
end
local sl, ll, rl = shown(List.layout({ tabs = many, tab = #many, tabFirst = first, rows = {} }))
check(sl.Unlocks and ll and not rl, "last tab: a left arrow only")
check(List.tabsFirst(many, 1, first) == 1, "wrapping to the first tab scrolls back to the start")
check(List.tabsFirst(many, 3, 2) == 2, "a tab already in view doesn't move the strip")
local mods = List.new(nil, { tabs = many, tab = 9, rows = function() return {} end })
check(shown(mods:layoutNow()).Rockets, "a page opened on a far tab shows it")
for _ = 1, #many - 9 + 1 do mods:step(function(k) return k == "select" end) end
check(mods.tab == 1 and mods.tabFirst == 1 and shown(mods:layoutNow()).Abilities,
  "SELECT past the last tab wraps the strip")

-- The cards (the Mods page): two columns, four rows in view.
local Cards = require("mods.gleaming_debug.src.Cards")
check(Cards.move(1, 32, "right") == 2 and Cards.move(2, 32, "right") == 2, "right: the next column, not past it")
check(Cards.move(2, 32, "left") == 1 and Cards.move(1, 32, "left") == 1, "left: the first column")
check(Cards.move(1, 32, "down") == 3 and Cards.move(3, 32, "up") == 1 and Cards.move(1, 32, "up") == 1,
  "down and up a row")
check(Cards.move(29, 31, "down") == 31 and Cards.move(30, 31, "down") == 31 and Cards.move(31, 31, "down") == 31,
  "down onto a shorter last row lands on its card")
check(Cards.scrollFor(1, 0, 32) == 0 and Cards.scrollFor(9, 0, 32) == 1 and Cards.scrollFor(32, 0, 32) == 12,
  "the rows scroll with the cursor")
check(Cards.scrollFor(3, 5, 32) == 1, "and back up")
local deck = {}
for k = 1, 32 do deck[k] = { label = many[(k - 1) % #many + 1] .. k, value = k % 2 == 0 and "On" or "Off",
  action = function(p) p:say("opened " .. k) end } end
local seen = {}
for _, d in ipairs(Cards.layout({ title = "Mods", cards = deck, index = 9, scroll = 1, hint = "A Open   B Back" })) do
  if d.small then
    seen[d.small] = true
    check(d.x >= 0 and d.x + SmallFont.width(d.small) <= 160, "%q fits the screen", d.small)
  end
end
check(seen.Celebi2 == nil and seen.Clock3 and seen.Shiny10 and seen.Split11 == nil,
  "rows 2 to 5 in view: cards 3 to 10")
check(seen["9/32"], "the footer counts the cards")
local cardsPage = Cards.new(nil, { title = "Mods", cards = function() return deck end })
local press1 = function(key) cardsPage:step(function(k) return k == key end) end
for _ = 1, 20 do press1("down") end
press1("right")
check(cardsPage.index == 32 and cardsPage.scroll == 12, "the pad reaches the last card (%d, %d)", cardsPage.index,
  cardsPage.scroll)
press1("a")
check(cardsPage.note == "opened 32", "A runs the card")

local empty = List.layout({ rows = {}, index = 1, empty = "No other mod has options" })
local said = false
for _, d in ipairs(empty) do if d.small == "No other mod has options" then said = true end end
check(said, "an empty page says so")
for _, d in ipairs(layout) do
  if d.small then check(d.x >= 0 and d.x + SmallFont.width(d.small) <= 160, "%q fits the screen", d.small) end
end

-- The number page.
check(Number.press(5, "up", { min = 1, max = 100 }) == 6, "up adds one")
check(Number.press(100, "up", { min = 1, max = 100 }) == 1, "up at max wraps to min")
check(Number.press(1, "down", { min = 1, max = 100 }) == 100, "down at min wraps to max")
check(Number.press(95, "right", { min = 1, max = 100 }) == 100, "right stops at max")
check(Number.press(5, "left", { min = 1, max = 100 }) == 1, "left stops at min")
local set
local num = Number.open(game, { title = "Level", min = 1, max = 100, value = 50, onSet = function(v) set = v end })
local function npress(key) num:step(function(k) return k == key end) end
npress("right") npress("up")
check(num.value() == 61, "the value moves (%d)", num.value())
npress("a")
check(set == 61 and stack:top() == nil, "A sets and closes")
set = nil
num = Number.open(game, { min = 1, max = 100, value = 7, onSet = function(v) set = v end })
npress("up") npress("b")
check(set == nil and stack:top() == nil, "B closes without setting")

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("frame: %d checks passed"):format(checks))
