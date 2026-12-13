-- The Pokegear's radio card (docs/dev/ui-plan.md, gleaming_pokegear PR 4)
-- as draw lists in gleaming_ui's format.  Gleaming Crystal's dial
-- (gpicart/gleaming-crystal, cart/runtime/ui/RadioDial.lua), drawn again
-- for Crystal's stations:
--
--   [btn] Radio  |          Up/Down Tune  the bar
--   +--------------------------------------+
--   |    5     10     15     20            |  the scale, 0.5 to 20.5
--   |  --|------|------|------|--          |
--   |   o  o O          o                  |  a dot for each station heard
--   |  ----------------------------------  |  here and now, the tuned one
--   |  Lucky Channel                       |  larger, under the needle
--   |  [icon] Reed                         |  who is on, the frequency,
--   |         FM 8.5           3 of 4 here |  the station's place
--   +--------------------------------------+
--   +--------------------------------------+
--   | REED: Yeehaw! How                    |  Crystal's box: the show's
--   | y'all doin' now?                     |  two lines
--   +--------------------------------------+
--
-- Up and down jump from station to station (RadioView.step): no dead air
-- between them.  Down from the lowest is OFF (the knob at 0, dead air in
-- Crystal too): no show, the map's music back on leaving.  The knob stays
-- the engine's (0 to 80, the save keeps it).
--
-- Pure: game-font text is { call = "text" }, drawn by the caller.
local RadioView = {}

RadioView.KNOB_MAX = 80
RadioView.OFF = 0

RadioView.COLOURS = {
  paper = { 255, 255, 255 }, ink = { 24, 24, 32 }, grey = { 120, 128, 144 }, rule = { 200, 208, 220 },
  faint = { 168, 172, 184 }, bar = { 0, 0, 0 }, note = { 176, 184, 208 }, white = { 248, 248, 248 },
  fm = { 136, 72, 0 }, needle = { 224, 48, 40 }, unknown = { 152, 160, 176 },
}

-- Pixels.
RadioView.CARD = { x = 4, y = 18, w = 152, h = 78 }
RadioView.LABEL_Y = 24
RadioView.LINE_Y = 37
RadioView.DOT_Y = 44
RadioView.RULE_Y = 51
RadioView.NAME_X, RadioView.NAME_Y = 10, 56
RadioView.ICON_X, RadioView.ICON_Y = 10, 69
RadioView.TEXT_X = 26
RadioView.WHO_Y, RadioView.FM_Y = 68, 78
RadioView.RIGHT = 150
RadioView.BOX = { x = 4, y = 98, w = 152, h = 44 }
RadioView.BOX_TEXT_X, RadioView.BOX_TEXT_Y, RadioView.BOX_LINE_H = 12, 106, 16
RadioView.HINT_RIGHT, RadioView.HINT_Y = 154, 5

RadioView.TEXTS = {
  hint = "Up/Down Tune", off = "Radio off", offHint = "Up: turn it on", none = "No signal",
  noneHint = "No station here", place = "%d of %d here", fm = "FM %s",
}

-- The icons: eleven rows of eleven, '#' the station's colour, 'o' ink,
-- 'w' white, other letters the icon's own inks.
RadioView.ICONS = {
  ball = { rows = {
    "...ooooo...",
    "..o#####o..",
    ".o#######o.",
    "o#########o",
    "o###ooo###o",
    "ooooowooooo",
    "owwwoooawwo",
    "owwwwwwwwwo",
    ".owwwwwwwo.",
    "..owwwwwo..",
    "...ooooo...",
  }, inks = { a = { 255, 255, 255 } } },
  dex = { rows = {
    "ooooooooo..",
    "o#######oo.",
    "o#wwwww#o#o",
    "o#wbbbw#o#o",
    "o#wwwww#o#o",
    "o#######o#o",
    "o#yy####o#o",
    "o#yy####o#o",
    "o#######o#o",
    "ooooooooo#o",
    ".oooooooooo",
  }, inks = { b = { 88, 168, 248 }, y = { 248, 208, 56 } } },
  note = { rows = {
    ".....oooooo",
    ".....o####o",
    ".....o#oooo",
    ".....o#o...",
    ".....o#o...",
    ".....o#o...",
    "..oooo#o...",
    ".o####o....",
    "o#####o....",
    "o####o.....",
    ".oooo......",
  } },
  clover = { rows = {
    "...ooo.....",
    "..o###o.o..",
    "..o###oo#o.",
    ".ooo#o####o",
    "o###oo###o.",
    "o####oooo..",
    ".o###oo###o",
    "..o#o.o###o",
    "...ooo#ooo.",
    "......o#o..",
    ".......o...",
  } },
  key = { rows = {
    "..ooo......",
    ".o###o.....",
    "o##o##o....",
    "o#o.o#o....",
    "o##o##o....",
    ".o####oooo.",
    "..oo#####o.",
    ".....oo#o#o",
    ".......o.o.",
    "...........",
    "...........",
  } },
  pin = { rows = {
    "...ooooo...",
    "..o#####o..",
    ".o##www##o.",
    ".o##www##o.",
    ".o#######o.",
    "..o#####o..",
    "...o###o...",
    "....o#o....",
    "....o#o....",
    ".....o.....",
    "...........",
  } },
  mic = { rows = {
    "....ooo....",
    "...o###o...",
    "...o#w#o...",
    "...o###o...",
    "..oo###oo..",
    "..o.o#o.o..",
    "..o..o..o..",
    "...oo.oo...",
    ".....o.....",
    "....ooo....",
    "...ooooo...",
  } },
  flute = { rows = {
    "........oo.",
    ".......o##o",
    "......o##o.",
    ".....o#wo..",
    "....o##o...",
    "...o#wo....",
    "..o##o.....",
    ".o#wo......",
    "o##o.......",
    "o#o........",
    ".o.........",
  } },
  eye = { rows = {
    "...........",
    "...ooooo...",
    "..o#####o..",
    ".o##ooo##o.",
    "o##owwwo##o",
    "o##owowo##o",
    "o##owwwo##o",
    ".o##ooo##o.",
    "..o#####o..",
    "...ooooo...",
    "...........",
  } },
  wave = { rows = {
    "...........",
    "...........",
    "..oo...oo..",
    ".o##o.o##o.",
    "o#oo#o#oo#o",
    "oo..o#o..oo",
    "o....o....o",
    "...........",
    "..oo...oo..",
    ".o##o.o##o.",
    "o#oo#o#oo#o",
  } },
  swords = { rows = {
    "oo.......oo",
    "o#o.....o#o",
    ".o#o...o#o.",
    "..o#o.o#o..",
    "...o#o#o...",
    "....o#o....",
    "...o#o#o...",
    "..bbo.obb..",
    "..obb.bbo..",
    ".bbo...obb.",
    "bbo.....obb",
  }, inks = { b = { 112, 64, 24 } } },
  rocket = { rows = {
    "ooooooooo..",
    "o#######oo.",
    "o##ooo###o.",
    "o##o.oo##o.",
    "o##ooo###o.",
    "o######oo..",
    "o##oo##o...",
    "o##o.o##o..",
    "o##o..o##o.",
    "o##o...o##o",
    "oooo....ooo",
  } },
}

-- By the engine's station id: the name in mixed case, the icon and its
-- colour (also the dot's), who is on.  The hosts are the ones Crystal's
-- radio text names.
RadioView.STATIONS = {
  OAKS_POKEMON_TALK = { name = "Oak's Pokémon Talk", icon = "ball", colour = { 216, 48, 40 },
    who = "Mary & Prof. Oak" },
  POKEDEX_SHOW = { name = "Pokédex Show", icon = "dex", colour = { 216, 48, 40 }, who = "Prof. Oak - mornings" },
  POKEMON_MUSIC = { name = "Pokémon Music", icon = "note", colour = { 48, 112, 208 }, who = "DJ Ben & DJ Fern" },
  LUCKY_CHANNEL = { name = "Lucky Channel", icon = "clover", colour = { 40, 152, 72 }, who = "Reed" },
  BUENAS_PASSWORD = { name = "Buena's Password", icon = "key", colour = { 232, 168, 24 }, who = "DJ Buena - nights" },
  PLACES_AND_PEOPLE = { name = "Places and People", icon = "pin", colour = { 216, 72, 136 }, who = "DJ Lily" },
  LETS_ALL_SING = { name = "Let's All Sing!", icon = "mic", colour = { 32, 152, 152 }, who = "Songs all day" },
  POKE_FLUTE_RADIO = { name = "Poké Flute", icon = "flute", colour = { 168, 104, 48 }, who = "The flute's song" },
  UNOWN_RADIO = { icon = "eye", colour = { 128, 80, 192 }, who = "???" },
  EVOLUTION_RADIO = { icon = "eye", colour = { 128, 80, 192 }, who = "???" },
  GLEAMING_CHILL = { name = "Chill Channel", icon = "wave", colour = { 40, 168, 200 }, who = "Calm themes" },
  GLEAMING_BATTLE = { name = "Battle Channel", icon = "swords", colour = { 232, 112, 24 }, who = "Battle themes" },
  GLEAMING_NEWS = { name = "Gleaming News", icon = "mic", colour = { 232, 128, 32 }, who = "Today's news" },
  ROCKET_RADIO = { name = "Team Rocket", icon = "rocket", colour = { 200, 40, 40 }, who = "They took the tower!" },
}
-- A station another mod adds: a grey dot, a note, the engine's name.
RadioView.DEFAULT = { icon = "note", colour = { 152, 160, 176 }, who = "" }

-- ------------------------------------------------------------ the model

-- The knob's x on the scale.
function RadioView.x(knob)
  return 16 + math.floor((knob or 0) * 1.6 + 0.5)
end

-- The rows of `stations` (Pokegear:stations()) with a station, by knob.
function RadioView.heard(stations)
  local out = {}
  for _, row in ipairs(stations or {}) do
    if row.station then out[#out + 1] = row end
  end
  table.sort(out, function(a, b) return a.knob < b.knob end)
  return out
end

-- The knob of the next station from `knob` toward `delta` (+1 up, -1
-- down), or `knob` when there is none.  Down from the lowest is OFF; up
-- from OFF the lowest.
function RadioView.step(stations, knob, delta)
  local heard = RadioView.heard(stations)
  knob = knob or RadioView.OFF
  if delta > 0 then
    for _, row in ipairs(heard) do
      if row.knob > knob then return row.knob end
    end
  elseif delta < 0 then
    for i = #heard, 1, -1 do
      if heard[i].knob < knob then return heard[i].knob end
    end
    if knob ~= RadioView.OFF then return RadioView.OFF end
  end
  return knob
end

-- The knob when the card opens on `knob`: the same on a station or OFF,
-- else the nearest station (the lower on a tie), else OFF.
function RadioView.snap(stations, knob)
  knob = knob or RadioView.OFF
  if knob == RadioView.OFF then return knob end
  local best, gap
  for _, row in ipairs(RadioView.heard(stations)) do
    if row.knob == knob then return knob end
    local d = math.abs(row.knob - knob)
    if not gap or d < gap then best, gap = row.knob, d end
  end
  return best or RadioView.OFF
end

-- "OAK's <PK><MN> Talk" -> "Oak's Pokémon Talk": the engine's name of a
-- station this table does not know.
function RadioView.title(text)
  text = tostring(text or ""):gsub("<PK><MN>", "Pokémon"):gsub("POKé", "Poké"):lower()
  return (text:gsub("()(%a)", function(at, c)
    local before = at > 1 and text:sub(at - 1, at - 1) or " "
    if before == " " or before == "-" then return c:upper() end
    return c
  end))
end

-- The station's entry.
function RadioView.entry(station)
  return RadioView.STATIONS[station] or RadioView.DEFAULT
end

-- "04.5" -> "4.5".
function RadioView.frequency(row)
  return (tostring(row and row.frequency or ""):gsub("^0(%d)", "%1"))
end

-- What the card shows.  `stations` = Pokegear:stations(), `knob` the
-- tuned one, `show` the station the show is playing (Team Rocket's over
-- any station while they hold the tower), `lines` the box's two lines.
-- { dots = { { x, colour, tuned, station } }, needle, off, block = { name,
-- icon, colour, who, fm, place } or nil, lines }.
function RadioView.view(stations, knob, show, lines)
  local heard = RadioView.heard(stations)
  local v = { dots = {}, off = knob == RadioView.OFF or nil, lines = lines or {}, count = #heard }
  if v.off then v.needle = RadioView.x(RadioView.OFF) end
  for i, row in ipairs(heard) do
    local tuned = row.knob == knob
    local e = RadioView.entry(row.station)
    v.dots[#v.dots + 1] = { x = RadioView.x(row.knob), colour = e.colour, tuned = tuned, station = row.station }
    if tuned then
      v.needle = RadioView.x(row.knob)
      local on = (show and show:match("^ROCKET_RADIO") and RadioView.STATIONS.ROCKET_RADIO) or e
      v.block = { name = on.name or RadioView.title(row.name), icon = on.icon, colour = on.colour, who = on.who,
        fm = RadioView.TEXTS.fm:format(RadioView.frequency(row)), place = RadioView.TEXTS.place:format(i, #heard),
        station = on == e and row.station or "ROCKET_RADIO" }
    end
  end
  return v
end

-- ------------------------------------------------------------ draw lists

local function rect(out, c, x, y, w, h, r)
  out[#out + 1] = { rect = c, x = x, y = y, w = w, h = h, r = r }
end

-- A station's icon at (x, y).
function RadioView.icon(out, name, colour, x, y)
  local ic = RadioView.ICONS[name] or RadioView.ICONS.note
  local inks = { o = RadioView.COLOURS.ink, w = RadioView.COLOURS.white }
  for k, c in pairs(ic.inks or {}) do inks[k] = c end
  out[#out + 1] = { glyph = ic.rows, x = x, y = y, colour = colour, inks = inks, icon = name }
end

-- The bar's right half: black, the hint.
function RadioView.bar(out, width)
  local C = RadioView.COLOURS
  rect(out, C.bar, 64, 0, 96, 16)
  local hint = RadioView.TEXTS.hint
  out[#out + 1] = { small = hint, x = RadioView.HINT_RIGHT - width(hint), y = RadioView.HINT_Y, colour = C.note }
end

-- The scale, the dots and the needle.
function RadioView.dial(out, v, width)
  local C = RadioView.COLOURS
  local x0, x1 = RadioView.x(0) - 4, RadioView.x(RadioView.KNOB_MAX) + 4
  rect(out, C.ink, x0, RadioView.LINE_Y, x1 - x0 + 1, 1)
  for k = 2, RadioView.KNOB_MAX, 4 do
    local tall = (k + 2) % 20 == 0
    local h = tall and 4 or 2
    rect(out, tall and C.ink or C.grey, RadioView.x(k), RadioView.LINE_Y - h, 1, h)
  end
  for _, f in ipairs({ 5, 10, 15, 20 }) do
    local s = tostring(f)
    out[#out + 1] = { small = s, x = RadioView.x(f * 4 - 2) - math.floor(width(s) / 2), y = RadioView.LABEL_Y + 2,
      colour = C.grey }
  end
  for _, d in ipairs(v.dots) do
    if d.tuned then
      rect(out, C.ink, d.x - 3, RadioView.DOT_Y - 3, 7, 7, 1)
      rect(out, d.colour, d.x - 2, RadioView.DOT_Y - 2, 5, 5)
    else
      rect(out, d.colour, d.x - 2, RadioView.DOT_Y - 2, 5, 5, 1)
    end
  end
  if v.needle then
    local x, c = v.needle, v.off and C.faint or C.needle
    rect(out, c, x, RadioView.LABEL_Y + 2, 1, RadioView.LINE_Y + 2 - RadioView.LABEL_Y - 1)
    rect(out, c, x - 2, RadioView.LABEL_Y, 5, 1)
    rect(out, c, x - 1, RadioView.LABEL_Y + 1, 3, 1)
    out[#out + 1] = { needle = x }
  end
end

-- The tuned station's block, or OFF, or no signal.
function RadioView.block(out, v, fit, width)
  local C = RadioView.COLOURS
  local b = v.block
  if b then
    out[#out + 1] = { call = "text", text = b.name, x = RadioView.NAME_X, y = RadioView.NAME_Y, ink = C.ink,
      paper = C.paper, station = b.station }
    RadioView.icon(out, b.icon, b.colour, RadioView.ICON_X, RadioView.ICON_Y)
    out[#out + 1] = { small = fit(b.who or "", RadioView.RIGHT - RadioView.TEXT_X), x = RadioView.TEXT_X,
      y = RadioView.WHO_Y, colour = C.grey }
    out[#out + 1] = { small = b.fm, x = RadioView.TEXT_X, y = RadioView.FM_Y, colour = C.fm }
    out[#out + 1] = { small = b.place, x = RadioView.RIGHT - width(b.place), y = RadioView.FM_Y, colour = C.faint }
  else
    local state, title, hint = "off", RadioView.TEXTS.off, RadioView.TEXTS.offHint
    if not v.off or v.count == 0 then state, title, hint = "none", RadioView.TEXTS.none, RadioView.TEXTS.noneHint end
    out[#out + 1] = { call = "text", text = title, x = RadioView.NAME_X, y = RadioView.NAME_Y, ink = C.grey,
      paper = C.paper, state = state }
    out[#out + 1] = { small = hint, x = RadioView.NAME_X, y = RadioView.WHO_Y, colour = C.faint }
  end
end

-- Crystal's box: the show's two lines.
function RadioView.box(out, lines, kit)
  local B, C = RadioView.BOX, RadioView.COLOURS
  kit.Draw.card(out, B.x, B.y, B.w, B.h)
  for i = 1, math.min(2, #lines) do
    if lines[i] ~= "" then
      out[#out + 1] = { call = "text", text = lines[i], x = RadioView.BOX_TEXT_X,
        y = RadioView.BOX_TEXT_Y + (i - 1) * RadioView.BOX_LINE_H, ink = C.ink, paper = C.paper, box = true }
    end
  end
end

-- The whole card (the left of the bar is src/Apps.lua's).
function RadioView.screen(v, kit)
  local out = {}
  local width = kit.SmallFont.width
  RadioView.bar(out, width)
  local K = RadioView.CARD
  kit.Draw.card(out, K.x, K.y, K.w, K.h)
  RadioView.dial(out, v, width)
  rect(out, RadioView.COLOURS.rule, 9, RadioView.RULE_Y, 142, 1)
  RadioView.block(out, v, kit.Draw.fit, width)
  RadioView.box(out, v.lines, kit)
  return out
end

return RadioView
