-- Gleaming Menus: the new game's clock, Mom's weekday and the boy-or-girl
-- question (docs/dev/screens-rest-plan.md, PR 6).  The views and draw lists,
-- the period's pill, the yes / no kept as buttons, and the engine's
-- InitClock and GenderSelect patched: left and right on the yes / no,
-- Crystal's screens with NEW GAME CRYSTAL or after a draw error.  A small
-- stand-in for gleaming_ui's kit; the real one is the driver's
-- (tests/drivers/newgame.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

_G.love = rawget(_G, "love") or {}
love.graphics = love.graphics or {}
local G = love.graphics
function G.setColor() end
function G.getShader() return nil end
function G.rectangle() end

local T = require("tests.modkit")
local NewGame = require("mods.gleaming_menus.src.NewGame")
local Patch = require("mods.gleaming_menus.src.Patch")

local COL = setmetatable({}, { __index = function() return { 1, 2, 3 } end })
local kit = {
  SmallFont = { width = function(t) return #tostring(t) * 4 end },
  Palette = { COL = COL },
  Draw = {
    W = 160,
    card = function(out, x, y, w, h, fill) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h, fill = fill } end,
    button = function(out, x, y, w, h, label, lit)
      out[#out + 1] = { button = label, x = x, y = y, w = w, h = h, lit = lit }
    end,
    bar = function(out, label, _, _, note) out[#out + 1] = { bar = label, note = note } end,
    fit = function(t) return t end,
    list = function() end,
  },
}
NewGame.use(kit)

local function find(list, key, value)
  for _, d in ipairs(list) do if d[key] == value then return d end end
  return nil
end
local function count(list, key)
  local n = 0
  for _, d in ipairs(list) do if d[key] ~= nil then n = n + 1 end end
  return n
end

-- ---------------------------------------------------------- the period

do
  T.eq(NewGame.period(3).label, "Night", "3 o'clock: Night")
  T.eq(NewGame.period(4).label, "Morning", "4: Morning (Crystal's MORN_HOUR)")
  T.eq(NewGame.period(10).label, "Day", "10: Day")
  T.eq(NewGame.period(17).label, "Day", "17: still Day")
  T.eq(NewGame.period(18).label, "Night", "18: Night")
  T.eq(NewGame.period(25).label, "Night", "the hour wraps")
  T.eq(NewGame.period(10, function() return "MORN" end).label, "Morning", "the world's own ladder wins")
  T.eq(NewGame.period(10, function() return nil end).label, "Day", "and without it, Crystal's hours")
end

-- ---------------------------------------------------------- the clock

do
  local v = NewGame.clockView({ phase = "intro", hour = 10, minute = 0 })
  T.eq(table.concat(v.cells), "1000", "the four digits")
  T.eq(v.hot, nil, "Elm's opening: nothing lit")
  v = NewGame.clockView({ phase = "hour", hour = 7, minute = 5 })
  T.eq(table.concat(v.cells), "0705", "two digits each")
  T.check(v.hot == "hour" and v.arrows and not v.asking, "the hour: lit, with arrows")
  v = NewGame.clockView({ phase = "confirm-hour", hour = 7, minute = 5, yesNo = 2 })
  T.check(v.hot == "hour" and not v.arrows and v.asking and v.choice == 2, "is that right?: lit, asked, No picked")
  v = NewGame.clockView({ phase = "confirm-minute", hour = 7, minute = 5, yesNo = 1 })
  T.check(v.hot == "minute" and v.asking and v.choice == 1, "the minutes asked about, Yes picked")
  v = NewGame.clockView({ phase = "response", hour = 23, minute = 59 })
  T.check(v.hot == nil and not v.asking, "Elm's answer: nothing lit")

  local list = NewGame.clockLayout(NewGame.clockView({ phase = "hour", hour = 12, minute = 0 }))
  T.eq(find(list, "bar", "New game").note, "Clock", "the bar: New game, Clock")
  T.check(find(list, "small", "What time is it?") ~= nil, "the card's question")
  T.check(find(list, "small", "Day") ~= nil, "the period's pill")
  T.eq(count(list, "glyph"), 2, "two arrows on the hour")
  T.eq(find(list, "button", "Yes"), nil, "no buttons while setting")
  local plain = find(list, "card", true).h
  list = NewGame.clockLayout(NewGame.clockView({ phase = "confirm-hour", hour = 12, minute = 0, yesNo = 2 }))
  T.check(find(list, "button", "Yes").lit == false and find(list, "button", "No").lit == true, "Yes and No, No lit")
  T.eq(count(list, "glyph"), 0, "no arrows while asked")
  T.check(find(list, "card", true).h > plain, "the card grows for the buttons")
  T.check(find(list, "card", true).y + find(list, "card", true).h <= 91, "and stays over the question box's tab")
end

-- ---------------------------------------------------------- the weekday

do
  local v = NewGame.dayView({ phase = "day", day = 2 }, "TUESDAY")
  T.eq(v.day, "Tuesday", "the weekday in mixed case")
  T.check(v.hot and v.arrows and not v.asking, "lit, with arrows")
  local list = NewGame.dayLayout(v)
  T.eq(find(list, "bar", "New game"), nil, "over Mom's room: no bar")
  T.eq(find(list, "call", "text").text, "Tuesday", "the weekday in its cell")
  v = NewGame.dayView({ phase = "confirm-day", day = 2, yesNo = 1 }, "TUESDAY")
  list = NewGame.dayLayout(v)
  T.check(find(list, "button", "Yes").lit == true, "is it Tuesday?: Yes lit")
end

-- ---------------------------------------------------------- boy or girl

do
  T.eq(NewGame.genderView({ cursor = 1 }, false).lit, nil, "nothing lit before the menu opens")
  T.eq(NewGame.genderView({ cursor = 2 }, true).lit, 2, "the girl lit")
  local list = NewGame.genderLayout(NewGame.genderView({ cursor = 1 }, true))
  local pics = {}
  for _, d in ipairs(list) do if d.name == "pic" then pics[#pics + 1] = d.gender end end
  T.eq(table.concat(pics, ","), "male,female", "Crystal's two pictures, the boy first")
  T.check(find(list, "small", "Boy") and find(list, "small", "Girl"), "Boy and Girl")
  T.eq(count(list, "outline"), 2, "the picked card outlined")
  local bottom = 0
  for _, d in ipairs(list) do if d.card then bottom = math.max(bottom, d.y + d.h) end end
  T.check(bottom <= 96, "the cards end above the question box (%d)", bottom)
end

-- ---------------------------------------------------------- the patches

do
  local crystal = { clock = 0, gender = 0 }
  local InitClock = {}
  InitClock.__index = InitClock
  function InitClock:confirming() return self.phase == "confirm-hour" end
  function InitClock.morePages() return false end
  function InitClock.romData() return {} end
  function InitClock.update(self) self.updated = true end
  function InitClock.drawPanel() crystal.clock = crystal.clock + 1 end
  function InitClock.drawBody(self) self:drawPanel() end
  function InitClock.drawWidescreen() end
  local GenderSelect = { PALETTE = {} }
  GenderSelect.__index = GenderSelect
  function GenderSelect.menuOpen() return true end
  function GenderSelect.drawPanel() crystal.gender = crystal.gender + 1 end
  function GenderSelect.drawBody(self) self:drawPanel() end
  function GenderSelect.drawWidescreen() end
  local on, broke = true, nil
  local engine = {
    InitClock = InitClock, GenderSelect = GenderSelect,
    Chrome = { SCREEN_W = 20, SCREEN_H = 18, DEFAULT_BOX_PALETTE = {}, paletteBox = function() end,
      printWrapped = function() end },
    Typer = { text = function() return {} end },
    Clock = { setDayName = function() return "SUNDAY" end },
    Palettes = { clockDaytime = function() return "DAY" end },
  }
  NewGame.install(Patch, engine, kit, function() return on end, function(why) broke = why end)

  local pressed = {}
  local input = { wasPressed = function(_, b) return pressed[b] end }
  local c = setmetatable({ phase = "confirm-hour", yesNo = 1, game = { input = input } }, InitClock)
  pressed.right = true
  c:update(0)
  T.check(c.yesNo == 2 and not c.updated, "right: No, the engine's update untouched")
  pressed.right = nil
  c:update(0)
  T.check(c.updated, "other keys: the engine's update")
  c = setmetatable({ phase = "hour", yesNo = 1, game = { input = input } }, InitClock)
  pressed.left = true
  c:update(0)
  T.check(c.yesNo == 1 and c.updated, "left on the hour: the engine's (no yes / no up)")
  pressed.left = nil

  -- Drawn by the mod (FileCard.draw needs LOVE's images: skipped here by
  -- counting the engine's draws).
  local before = NewGame.drawn.clock
  c = setmetatable({ phase = "hour", hour = 10, minute = 0, mode = "clock", game = {} }, InitClock)
  c:drawPanel()
  T.check(crystal.clock == 0 and NewGame.drawn.clock == before + 1 and broke == nil, "the clock drawn by the mod")
  c = setmetatable({ phase = "hour", hour = 10, minute = 0, mode = "clock" }, InitClock)
  c.romData = function() error("boom") end
  c:drawPanel()
  T.check(broke ~= nil and crystal.clock == 1, "a draw error: Crystal's clock and the mod told")
  on = false
  local n = crystal.clock
  c:drawPanel()
  T.eq(crystal.clock, n + 1, "NEW GAME CRYSTAL: Crystal's clock")
  local g = setmetatable({ cursor = 1, game = {} }, GenderSelect)
  g:drawPanel()
  T.eq(crystal.gender, 1, "and Crystal's boy-or-girl question")
  c = setmetatable({ phase = "confirm-hour", yesNo = 1, game = { input = input } }, InitClock)
  pressed.right = true
  c:update(0)
  T.check(c.yesNo == 1 and c.updated, "and Crystal's keys")
  pressed.right = nil
end

T.finish("gleaming_menus new game")
