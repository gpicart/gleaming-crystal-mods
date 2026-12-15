-- The weather chip (docs/dev/ui-plan.md, gleaming_battle PR 2): a small
-- square card under the foe's card with a drawing of the weather, while
-- the battle menu is up, in 3D and (gpicart 2026-12-15) on the flat
-- screen.  Crystal shows the weather only in its messages, and the
-- drawings are this mod's own (no picture file, nothing from a ROM).
--
-- Rain, sun and sandstorm are Crystal's; hail is Gleaming Moveset's
-- (battle.weather "hail"); MIST is Gleaming Daily's (battle.weather
-- "mist", docs/dev/weather-plan.md).  Any other weather draws no chip.
--
-- Pure: Weather.chip answers a draw list in gleaming_ui's format.
local Weather = {}

Weather.CHIP = 20
Weather.ICON = 14

Weather.INKS = {
  y = { 255, 208, 48 }, o = { 240, 136, 32 },            -- sun
  b = { 64, 136, 232 }, l = { 160, 200, 248 },           -- rain
  s = { 208, 168, 96 }, d = { 152, 112, 56 },            -- sandstorm
  w = { 248, 252, 255 }, c = { 176, 216, 244 }, i = { 80, 144, 208 },  -- hail
  g = { 184, 192, 204 }, m = { 120, 132, 152 },          -- MIST
}

Weather.ICONS = {
  sun = {
    "......y.......",
    "..y...y...y...",
    "...y..y..y....",
    "......oo......",
    "....oyyyyo....",
    "...oyyyyyyo...",
    "yy.oyyyyyyo.yy",
    "...oyyyyyyo...",
    "...oyyyyyyo...",
    "....oyyyyo....",
    "......oo......",
    "...y..y..y....",
    "..y...y...y...",
    "......y.......",
  },
  rain = {
    "...b......b...",
    "...b......b...",
    "..bbb....bbb..",
    "..blb....blb..",
    "..bbb....bbb..",
    "..............",
    "......b.......",
    "......b.......",
    ".....bbb......",
    ".....blb......",
    ".....bbb......",
    "..............",
    "..b........b..",
    "..b........b..",
  },
  sandstorm = {
    "..............",
    "..ssssssss....",
    ".s........s...",
    "......dddd.s..",
    ".....d....d...",
    "..ssssssssss..",
    ".s............",
    "..............",
    "...dddddddd...",
    "..d........d..",
    "......ssss.d..",
    ".....s....s...",
    "..ssssssss....",
    "..............",
  },
  hail = {
    "..ii..........",
    ".iwci.....ii..",
    ".icci....iwci.",
    "..ii.....icci.",
    "..........ii..",
    ".....ii.......",
    "....iwci......",
    "....icci......",
    ".....ii.......",
    ".ii........ii.",
    "iwci......iwci",
    "icci......icci",
    ".ii........ii.",
    "..............",
  },
  mist = {
    "..............",
    "...gggggg.....",
    "..gmmmmmmg....",
    "..............",
    ".gggggggggggg.",
    "gmmmmmmmmmmmmg",
    "..............",
    "....gggggggg..",
    "...gmmmmmmmmg.",
    "..............",
    ".ggggggggggg..",
    "gmmmmmmmmmmmg.",
    "..............",
    "..............",
  },
}

-- The weathers with a drawing.
function Weather.known(weather)
  return Weather.ICONS[weather] ~= nil
end

-- The chip with its top left at (x, y), or nil for a weather with no
-- drawing.
function Weather.chip(kit, weather, x, y)
  local icon = Weather.ICONS[weather]
  if not icon then return nil end
  local C = kit.Palette.COL
  local n = Weather.CHIP
  local out = {}
  out[#out + 1] = { rect = C.shadow or C.grey, x = x + 1, y = y + 2, w = n, h = n, r = 4 }
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = n, h = n, r = 4 }
  out[#out + 1] = { rect = C.paper, x = x + 1, y = y + 1, w = n - 2, h = n - 2, r = 3 }
  local o = math.floor((n - Weather.ICON) / 2)
  out[#out + 1] = { glyph = icon, x = x + o, y = y + o, inks = Weather.INKS, weather = weather }
  return out
end

return Weather
