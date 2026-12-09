-- Gleaming Pokegear PR 1 (docs/dev/ui-plan.md): the home's rules and
-- draw list (src/Home.lua), the bar and the buttons (src/Apps.lua), and the
-- engine's Pokegear patched (src/Gear.lua): the dock's buttons, B back
-- home, POKEGEAR CRYSTAL handing everything back, an error falling back.
--
-- gleaming_ui's kit is a small stand-in here; the real kit and the real
-- Pokegear are the driver's (tests/drivers/home.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Home = require("mods.gleaming_pokegear.src.Home")
local Apps = require("mods.gleaming_pokegear.src.Apps")
local Gear = require("mods.gleaming_pokegear.src.Gear")
local Patch = require("mods.gleaming_pokegear.src.Patch")

local drawn = {}
local kit = {
  SmallFont = { width = function(text) return #tostring(text) * 4 end },
  Draw = {
    card = function(out, x, y, w, h) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h } end,
    list = function(list) drawn[#drawn + 1] = list end,
  },
}
local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end

-- ---------------------------------------------------------- rules

do
  T.eq(Home.period(3), "NITE", "3 AM is night (Crystal's NITE runs to 4)")
  T.eq(Home.period(4), "MORN", "4 AM is morning")
  T.eq(Home.period(9), "MORN", "9 AM is still morning")
  T.eq(Home.period(10), "DAY", "10 AM is day")
  T.eq(Home.period(17), "DAY", "5 PM is still day")
  T.eq(Home.period(18), "NITE", "6 PM is night")
  local _, nxt, at = Home.period(22)
  T.eq(nxt .. at, "MORN4", "after the night comes the morning at 4")
  T.eq(Home.until_(22, 40, 4), 5 * 60 + 20, "22:40 to 4:00 is 5h 20m")
  T.eq(Home.until_(4, 0, 4), 1440, "a whole day to the same hour")
  local t, m = Home.clockText(0, 5)
  T.eq(t .. " " .. m, "12:05 AM", "midnight is 12 AM, as Crystal prints it")
  t, m = Home.clockText(12, 0)
  T.eq(t .. " " .. m, "12:00 PM", "noon is 12 PM")
  t, m = Home.clockText(22, 40)
  T.eq(t .. " " .. m, "10:40 PM", "22:40 is 10:40 PM")
  T.eq(Home.weekdayText("WEDNESDAY"), "Wednesday", "the ROM's weekday in lower case")
  local body, x = Home.body(14, 0)
  T.eq(body, "sun", "the sun by day")
  T.eq(x, Home.X0 + 14 * Home.PX_HOUR, "over its hour on the bar")
  T.eq((Home.body(22, 0)), "moon", "the moon by night")
  T.eq((Home.body(5, 0)), "sun", "the sun from the morning")
  local bar = Home.bar()
  T.eq(#bar, 4, "the bar: night, morning, day, night")
  T.eq(bar[#bar].to, 24, "to midnight")
end

-- ---------------------------------------------------------- the dock

do
  local all = { map = true, phone = true, radio = true, clock = true }
  T.eq(Home.move(all, nil, 0), "map", "the cursor starts on the map")
  T.eq(Home.move(all, "map", 1), "phone", "right: the phone")
  T.eq(Home.move(all, "radio", 1), "radio", "no wrap at the right end")
  T.eq(Home.move(all, "map", -1), "map", "no wrap at the left end")
  local radio = { radio = true, clock = true }
  T.eq(Home.move(radio, "map", 1), "radio", "a cursor on an app not owned goes to the first owned")
  local v = Home.view({ hour = 14, minute = 5, weekday = "WEDNESDAY" }, { map = true, radio = true }, "radio")
  T.eq(#v.dock, 2, "only the owned apps in the dock")
  T.eq(v.dock[2].x, Home.DOCK_X[3], "the radio keeps its own place, the phone's left empty")
  T.check(v.dock[2].on and not v.dock[1].on, "the cursor on the radio")
  T.eq(v.next.text, "Night in 3h 55m", "the next period")
  T.eq(v.newDay, "9h 55m", "the new day")
  T.eq(Home.line(v), "Wednesday 2:05 PM, Day, Night in 3h 55m, new day in 9h 55m, dock radio", "the line")
end

-- ---------------------------------------------------------- the list

do
  local v = Home.view({ hour = 22, minute = 40, weekday = "MONDAY" }, { map = true, phone = true, radio = true },
    "phone")
  local list = Home.list(v, kit, Apps.button)
  local card = find(list, function(d) return d.card end)
  T.eq(card and (card.x .. "," .. card.y .. "," .. card.w .. "," .. card.h), "4,20,152,122", "the home's card")
  T.eq(count(list, function(d) return d.app end), 3, "three buttons")
  local phone = find(list, function(d) return d.app == "phone" end)
  T.eq(phone and phone.x, Home.DOCK_X[2] + 2, "the phone's drawing in its place")
  local glow = find(list, function(d) return d.rect == Home.COLOURS.cursor end)
  T.eq(glow and glow.x, Home.DOCK_X[2] - 2, "the cursor round the phone")
  T.check(find(list, function(d) return d.rect == Home.COLOURS.white and d.w == 1 end) ~= nil, "stars at night")
  local clock = find(list, function(d) return d.call == "text" and d.text == "10:40" end)
  T.eq(clock and clock.scale, 2, "the clock at twice its size")
  T.check(find(list, function(d) return d.call == "text" and d.text == "PM" end) ~= nil, "PM after it")
  local nxt = find(list, function(d) return d.small == "Morning in 5h 20m" end)
  T.eq(nxt and (nxt.x + kit.SmallFont.width(nxt.small)), Home.RIGHT, "the next period right-aligned")
  -- No entry leaves the screen.
  local out = 0
  for _, d in ipairs(list) do
    if d.x and (d.x < 0 or d.y < 0 or d.x + (d.w or 0) > 160 or d.y + (d.h or 0) > 144) then out = out + 1 end
  end
  T.eq(out, 0, "everything on the screen")
end

-- ---------------------------------------------------------- the bar

do
  local home = Apps.bar({}, "clock", "Monday", kit.SmallFont.width)
  local back = find(home, function(d) return d.bar end)
  T.eq(back and back.w, 160, "the home's bar is the whole width")
  T.check(find(home, function(d) return d.app end) == nil, "no button on the home's bar")
  local day = find(home, function(d) return d.small == "Monday" end)
  T.eq(day and (day.x + 24), Apps.WEEKDAY_RIGHT, "the weekday at the right")
  local phone = Apps.bar({}, "phone", nil, kit.SmallFont.width)
  back = find(phone, function(d) return d.bar end)
  T.eq(back and back.w, 64, "an app's bar covers Crystal's eight icon tiles only")
  T.eq(count(phone, function(d) return d.app == "phone" end), 1, "the phone's button on its bar")
  local name = find(phone, function(d) return d.call == "text" end)
  T.eq(name and name.text, "Phone", "and its name")
  T.check(name.x + 8 * #name.text <= 64, "the name fits in the strip")
  for _, card in ipairs(Apps.ORDER) do
    local rows = Apps.APPS[card].rows
    T.eq(#rows, 16, card .. "'s drawing is 16 rows")
  end
end

-- ---------------------------------------------------------- the patches

local function engine()
  local calls = {}
  local Pokegear = {}
  Pokegear.__index = Pokegear
  function Pokegear.update() calls[#calls + 1] = "update" end
  function Pokegear.drawClock() calls[#calls + 1] = "drawClock" end
  function Pokegear.drawStrip() calls[#calls + 1] = "drawStrip" end
  function Pokegear.drawModeArrow() calls[#calls + 1] = "drawModeArrow" end
  function Pokegear:card() return self.cards[self.cardIndex] end
  function Pokegear:switchCard(id)
    for i, c in ipairs(self.cards) do
      if c.id == id then self.cardIndex = i return true end
    end
    return false
  end
  function Pokegear:stopRadio() self.stopped = (self.stopped or 0) + 1 end
  function Pokegear.clockParts() return 14, 5, 4 end
  function Pokegear.phoneSelection() return 0 end
  function Pokegear.updatePhone() end
  function Pokegear.updatePhoneSubmenu() end
  function Pokegear.drawPhone() end
  function Pokegear.mapCursorIndex() return nil end
  function Pokegear.moveMapCursor() end
  function Pokegear.drawMap() end
  function Pokegear.drawRadio() end
  local e = {
    Pokegear = Pokegear,
    Chrome = { printThrough = function() end },
    Clock = { weekdayName = function() return "WEDNESDAY" end },
  }
  return e, calls
end

local function gear(Pokegear, ids)
  local cards = {}
  for _, id in ipairs(ids) do cards[#cards + 1] = { id = id } end
  local pressed = {}
  local g = setmetatable({ cards = cards, cardIndex = 1, mode = "strip" }, Pokegear)
  g.game = { input = { wasPressed = function(_, b)
    if pressed[b] then pressed[b] = nil return true end
    return false
  end } }
  g.onClose = function() g.closed = true end
  return g, function(b) pressed[b] = true g:update(1) end
end

do
  local e, calls = engine()
  local onValue = true
  local logged = {}
  Gear.failed = nil
  T.check(Gear.install(Patch, e, kit, function() return onValue end, function(fmt, ...)
    logged[#logged + 1] = fmt:format(...)
  end), "installed")
  T.eq(Patch.wrap(e.Pokegear, "update", Gear.TAG, function() end), false, "the same patch is not put on twice")

  local g, press = gear(e.Pokegear, { "clock", "map", "phone", "radio" })
  g:update(1)
  T.eq(g.mode, "card", "no strip: the gear is on the home")
  T.eq(#calls, 0, "the home's buttons are the mod's")
  press("right")
  T.eq(g.gleamingDock, "phone", "right moves the dock's cursor")
  press("a")
  T.eq(g:card().id, "phone", "A opens the phone")
  press("up")
  T.eq(calls[#calls], "update", "the phone's own buttons are the engine's")
  g.call = {}
  press("b")
  T.eq(g:card().id, "phone", "B in a call is the call's")
  g.call = nil
  press("b")
  T.eq(g:card().id, "clock", "B on the phone's list goes home")
  T.eq(g.gleamingDock, "phone", "the cursor on the phone")
  T.check((g.stopped or 0) > 0, "the radio stopped on the way")
  press("right")
  press("a")
  T.eq(g:card().id, "radio", "A opens the radio")
  -- The engine's own paging back to the clock: the cursor follows.
  g:switchCard("clock")
  g:update(1)
  T.eq(g.gleamingDock, "radio", "back home by the engine's paging: cursor on the radio")
  press("b")
  T.check(g.closed, "B on the home closes")

  -- Drawing.
  drawn = {}
  g:drawClock()
  T.eq(#drawn, 1, "the home drawn as one list")
  T.check(g.gleamingView and g.gleamingView.weekday == "Wednesday", "with the weekday")
  local bar = find(drawn[1], function(d) return d.bar == "clock" end)
  T.check(bar ~= nil, "and the home's bar")
  g:switchCard("map")
  drawn = {}
  local before = #calls
  g:drawStrip()
  g:drawModeArrow()
  T.eq(#calls, before, "the strip and the arrow are not Crystal's")
  T.check(find(drawn[1], function(d) return d.bar == "map" end) ~= nil, "the map's bar")

  -- POKEGEAR CRYSTAL.
  onValue = false
  g:drawClock()
  g:drawStrip()
  g:drawModeArrow()
  g:update(1)
  T.eq(table.concat(calls, ",", before + 1), "drawClock,drawStrip,drawModeArrow,update", "CRYSTAL: the engine's")
  onValue = true

  -- The Fly map is never touched.
  local fly = gear(e.Pokegear, { "map" })
  fly.fly = { {} }
  before = #calls
  fly:update(1)
  T.eq(#calls, before + 1, "the Fly map is the engine's")

  -- An error while drawing: Crystal's for the rest of the session.
  e.Clock.weekdayName = function() error("boom") end
  g:switchCard("clock")
  before = #calls
  g:drawClock()
  T.eq(calls[before + 1], "drawClock", "an error draws Crystal's card")
  T.eq(#logged, 1, "logged once")
  g:drawStrip()
  T.eq(calls[#calls], "drawStrip", "and Crystal's strip from then on")
  Gear.failed = nil
end

-- ---------------------------------------------------------- another app

do
  local before = #Apps.ORDER
  T.check(not Gear.addApp({ id = "x" }), "an app without update and draw is refused")
  local def = { id = "agenda", name = "Agenda", colour = { 232, 128, 32 }, rows = {},
    update = function() end, draw = function() end }
  T.check(Gear.addApp(def), "another mod's app is added")
  T.check(not Gear.addApp(def), "but only once")
  T.check(not Gear.addApp({ id = "radio", update = def.update, draw = def.draw }), "a taken id is refused")
  T.eq(#Apps.ORDER, before + 1, "one more app in the order")
  T.eq(Home.DOCK[#Home.DOCK], "agenda", "its button last on the dock")
  T.eq(#Home.DOCK_X, #Home.DOCK, "a place for each button")
  local n = #Home.DOCK
  local first, last = Home.DOCK_X[1], Home.DOCK_X[n] + Home.DOCK_SIZE
  T.check(math.abs(first - (160 - last)) <= 1, "the dock centred (" .. first .. ", " .. (160 - last) .. ")")
  for i = 2, n do T.eq(Home.DOCK_X[i] - Home.DOCK_X[i - 1], 30, "the same gap") end
end

T.finish("gleaming_pokegear home")
