-- Gleaming Agenda PR 6 (docs/dev/events-plan.md): the GUIDE's rows and
-- screens (src/Guide.lua) and the calls' texts and pick (src/Calls.lua).
-- Pure Lua, no ROM; the real ones are the driver's (tests/drivers/guide.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Guide = require("mods.gleaming_agenda.src.Guide")
local Calls = require("mods.gleaming_agenda.src.Calls")

local function width(s) return #s * 4 end

do
  local lines = Guide.wrap("one two three four five six", 40, width)
  T.eq(#lines, 3, "wrapped to 40 px (" .. table.concat(lines, "|") .. ")")
  for _, l in ipairs(lines) do T.check(width(l) <= 40, "fits: " .. l) end
  T.eq(Guide.wrap("a\nb", 40, width)[2], "b", "a line break kept")
  local screens = Guide.screens({ ("word "):rep(40), "short" }, 40, width, 5)
  T.eq(#screens, 5, "forty words, two a line: four screens, then the next page")
  T.eq(screens[#screens][1], "short", "each page starts a screen")
  T.eq(#Guide.screens({}, 40, width, 5), 1, "no pages: one empty screen")
  local rows = Guide.rows({ { id = "a", title = "Rematches", pages = { "Talk to  a\ntrainer" } } })
  T.eq(rows[1].icon, "book", "the book icon")
  T.eq(rows[1].detail, "Talk to a trainer", "the detail: the first page, spaces squeezed")
  T.eq(rows[1].entry.id, "a", "the entry kept")
end

do
  local text = Calls.wrap("Did you hear? Every gym leader is talking about how you beat Red!")
  local n = 0
  for line in (text .. "\n"):gmatch("(.-)[\n\v]") do
    n = n + 1
    T.check(#line <= 18, "18 columns: " .. line)
  end
  T.check(n >= 4 and text:find("\n") and text:find("\v"), "second line, then scrolls")
  T.eq(Calls.wrap("Kept\nas it\vis"), "Kept\nas it\vis", "a text already broken is kept")
  T.check(#Calls.wrap("Go, {PLAYER}! You can win it all"):match("^[^\n]*") <= 18, "{PLAYER} counted")
  local rows, texts = Calls.script("x.call", { "one", "two" })
  T.eq(#rows, 4, "two boxes, a button between, end")
  T.eq(rows[2].op, "promptbutton", "the button")
  T.eq(rows[#rows].op, "end", "ends: the ring hangs up")
  T.eq(texts[rows[1].text], "one", "the texts by key")
  local due = { { id = "a" }, { id = "b" } }
  T.eq(Calls.pick(due, { a = true }).id, "b", "the first not told")
  T.eq(Calls.pick(due, { a = true, b = true }), nil, "all told: nothing")
end

T.finish("gleaming_agenda guide")
