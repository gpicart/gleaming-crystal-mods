-- Gleaming Pokegear PR 4 (docs/dev/ui-plan.md): the radio's dial
-- (src/RadioView.lua) and the update patch (src/Radio.lua) on a stand-in
-- Pokegear.  The real game is the driver's (tests/drivers/radio.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local RadioView = require("mods.gleaming_pokegear.src.RadioView")
local Radio = require("mods.gleaming_pokegear.src.Radio")
local Patch = require("mods.gleaming_pokegear.src.Patch")

-- Johto by day: four stations, the rest dead air.
local function johto()
  return {
    { knob = 16, frequency = "04.5", station = "OAKS_POKEMON_TALK", name = "OAK's <PK><MN> Talk" },
    { knob = 28, frequency = "07.5", station = "POKEMON_MUSIC" },
    { knob = 32, frequency = "08.5", station = "LUCKY_CHANNEL" },
    { knob = 40, frequency = "10.5", station = "BUENAS_PASSWORD" },
    { knob = 52, frequency = "13.5" },
    { knob = 80, frequency = "20.5" },
  }
end

-- ------------------------------------------------------- the icons

for name, ic in pairs(RadioView.ICONS) do
  local good = #ic.rows == 11
  for _, row in ipairs(ic.rows) do good = good and #row == 11 end
  T.check(good, name .. ": eleven rows of eleven")
end
for id, e in pairs(RadioView.STATIONS) do
  T.check(RadioView.ICONS[e.icon] ~= nil and e.colour ~= nil, id .. ": an icon and a colour")
end

-- ------------------------------------------------------- step and snap

do
  local s = johto()
  T.eq(RadioView.step(s, 28, 1), 32, "up: the next station")
  T.eq(RadioView.step(s, 28, -1), 16, "down: the one before")
  T.eq(RadioView.step(s, 40, 1), 40, "past the last one the needle stays")
  T.eq(RadioView.step(s, 16, -1), 0, "down from the lowest: OFF")
  T.eq(RadioView.step(s, 0, -1), 0, "OFF stays OFF going down")
  T.eq(RadioView.step(s, 0, 1), 16, "up from OFF: the lowest")
  T.eq(RadioView.step(s, 30, 1), 32, "from dead air up: the next")
  T.eq(RadioView.step({}, 0, 1), 0, "no station: nothing to tune")
  T.eq(RadioView.snap(s, 30), 28, "dead air between two: the lower on a tie")
  T.eq(RadioView.snap(s, 38), 40, "dead air: the nearest")
  T.eq(RadioView.snap(s, 32), 32, "on a station: stays")
  T.eq(RadioView.snap(s, 0), 0, "OFF stays OFF")
  T.eq(RadioView.snap({}, 30), 0, "no station: OFF")
end

-- ------------------------------------------------------- the view

do
  local v = RadioView.view(johto(), 32, "LUCKY_CHANNEL", { "REED: Yeehaw!", "" })
  T.eq(#v.dots, 4, "a dot for each station heard")
  T.eq(v.needle, RadioView.x(32), "the needle on the tuned one")
  T.eq(v.block.name, "Lucky Channel", "the name in mixed case")
  T.eq(v.block.who, "Reed", "who is on")
  T.eq(v.block.fm, "FM 8.5", "the frequency without the leading zero")
  T.eq(v.block.place, "3 of 4 here", "its place")
  local tuned = 0
  for _, d in ipairs(v.dots) do if d.tuned then tuned = tuned + 1 end end
  T.eq(tuned, 1, "one dot tuned")
  local r = RadioView.view(johto(), 16, "ROCKET_RADIO_3", {})
  T.eq(r.block.name, "Team Rocket", "the takeover shows Team Rocket over any station")
  T.eq(r.block.fm, "FM 4.5", "on the station's own frequency")
  local off = RadioView.view(johto(), 0, nil, {})
  T.check(off.off and not off.block and off.needle == RadioView.x(0), "OFF: a grey needle at the start")
  local none = RadioView.view({ { knob = 16, frequency = "04.5" } }, 0, nil, {})
  T.eq(none.count, 0, "no station here")
  T.eq(RadioView.title("OAK's <PK><MN> Talk"), "Oak's Pokémon Talk", "the engine's name in mixed case")
  local w = function(text) return #text * 4 end
  local kit = { SmallFont = { width = w }, Draw = { card = function(out, x, y, ww, h)
    out[#out + 1] = { card = true, x = x, y = y, w = ww, h = h } end, fit = function(t) return t end } }
  local list = RadioView.screen(v, kit)
  local found = {}
  for _, d in ipairs(list) do
    if d.station then found.name = d.text end
    if d.box then found.line = d.text end
    if d.icon then found.icon = d.icon end
    if d.needle then found.needle = d.needle end
  end
  T.check(found.name == "Lucky Channel" and found.line == "REED: Yeehaw!" and found.icon == "clover"
    and found.needle == RadioView.x(32), "the card draws the name, the box's line, the icon and the needle")
  local offList = RadioView.screen(off, kit)
  local state
  for _, d in ipairs(offList) do if d.state then state = d.state end end
  T.eq(state, "off", "OFF says so")
  for _, d in ipairs(RadioView.screen(none, kit)) do if d.state then state = d.state end end
  T.eq(state, "none", "no station: no signal")
end

-- ------------------------------------------------------- the patch

do
  local Pokegear = {}
  Pokegear.__index = Pokegear
  local calls = { engine = 0, tuned = 0, ticks = 0, drawn = 0 }
  function Pokegear.update() calls.engine = calls.engine + 1 end
  function Pokegear.drawRadio() calls.drawn = calls.drawn + 1 end
  function Pokegear:card() return self.cards[self.cardIndex] end
  function Pokegear.stations() return johto() end
  function Pokegear.ensureTuned() end
  function Pokegear.tuneRadio() calls.tuned = calls.tuned + 1 end
  function Pokegear.tickRadio() calls.ticks = calls.ticks + 1 end
  local on = true
  Radio.install(Patch, { Pokegear = Pokegear }, { SmallFont = { width = function(t) return #t * 4 end } },
    function() return on end, function() end, {})
  local pressed = {}
  local input = { wasPressed = function(_, b) if pressed[b] then pressed[b] = nil return true end return false end }
  local g = setmetatable({ cards = { { id = "radio" } }, cardIndex = 1, tuningKnob = 30, game = { input = input } },
    Pokegear)
  g:update(0)
  T.eq(g.tuningKnob, 28, "opening on dead air: the nearest station")
  T.eq(calls.engine, 0, "the engine's knob does not move too")
  pressed.up = true g:update(0)
  T.eq(g.tuningKnob, 32, "up: the next station")
  pressed.up = true g:update(0)
  pressed.up = true g:update(0)
  T.eq(g.tuningKnob, 40, "up twice: the last; it stays")
  T.eq(calls.tuned, 3, "tuned the engine's way on each move")
  T.check(calls.ticks >= 4, "the show plays on")
  pressed.left = true g:update(0)
  T.eq(calls.engine, 1, "left: the engine's (the next card)")
  on = false
  pressed.up = true g:update(0)
  T.eq(calls.engine, 2, "CRYSTAL: the engine's buttons")
  g:drawRadio()
  T.eq(calls.drawn, 1, "CRYSTAL: the engine's card")
end

T.finish("gleaming_pokegear radio")
