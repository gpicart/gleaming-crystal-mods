-- The day's weather (docs/dev/events-plan.md, gleaming_daily PR 3).
--
-- Every day three routes have a weather of the day: rain or harsh sunlight
-- anywhere, snow, sandstorm or MIST where the place fits
-- (docs/dev/weather-plan.md):
--
--   * the routes: Johto's routes with grass (src/Outbreak.lua's pools), and
--     Kanto's once the player has entered the Hall of Fame;
--   * which three and which weather each: from the day and the trainer ID
--     (src/Today.lua), so it is the same all day and differs between
--     players;
--   * on the map: rain draws falling drops over a grey-blue shade, harsh
--     sunlight a warm shade, snow drifting flakes, sandstorm blowing
--     grains, MIST slow fog banks, while the overworld is on screen
--     (render.hud, over the flat screen and over Gmarc's 3D alike), over
--     the whole window and not only the 160 x 144 picture;
--   * in battle: every battle on the route starts in that weather, for the
--     whole battle (255 turns, as the later games' weather of the map),
--     with Crystal's own opening line: rain, sun, sandstorm, hail for snow
--     (with Gleaming Moveset), MIST (src/Mist.lua: no stat drops from the
--     other side).  A move that sets another weather replaces it as usual.
local Today = require((...):gsub("Weather$", "Today"))

local Weather = {}

Weather.COUNT = 3
Weather.SALT = "weather"
Weather.KINDS = { "rain", "sun", "snow", "sandstorm", "mist" }
Weather.TURNS = 255
-- The opening lines when the game's text has none (Crystal's own words).
Weather.FALLBACK = { rain = "A downpour\nstarted!", sun = "The sunlight got\nbright!",
  sandstorm = "A sandstorm\nbrewed!", hail = "It started to\nhail!", mist = "A thick MIST\ncovers the field!" }

-- The kinds each place can have (docs/dev/weather-plan.md): rain and
-- sunlight anywhere, snow on the cold routes, sandstorm on the rocky ones,
-- MIST on the forest, lake and marsh ones.  A name that is not in the pool
-- costs nothing.
Weather.PLACES = {
  snow = { "ROUTE_44", "ROUTE_45", "ROUTE_28", "LAKE_OF_RAGE" },
  sandstorm = { "ROUTE_26", "ROUTE_27", "ROUTE_45", "ROUTE_46", "ROUTE_3", "ROUTE_4", "ROUTE_9", "ROUTE_10" },
  mist = { "ROUTE_29", "ROUTE_30", "ROUTE_31", "ROUTE_32", "ROUTE_34", "ROUTE_38", "ROUTE_39", "ROUTE_43",
    "LAKE_OF_RAGE", "ROUTE_2", "ROUTE_12", "ROUTE_13", "ROUTE_14", "ROUTE_15", "ROUTE_24", "ROUTE_25" },
}
local placed = {}
for _, kind in ipairs({ "snow", "sandstorm", "mist" }) do
  for _, map in ipairs(Weather.PLACES[kind]) do
    placed[map] = placed[map] or {}
    placed[map][#placed[map] + 1] = kind
  end
end

-- The kinds `map` can have: rain, sun, then its place's own.
function Weather.kindsAt(map)
  local out = { "rain", "sun" }
  for _, k in ipairs(placed[map] or {}) do out[#out + 1] = k end
  return out
end

-- The day's weather: { [map] = "rain" | "sun" | "snow" | "sandstorm" |
-- "mist" }, `pools` as Outbreak.build answers, `kanto` adding Kanto's
-- routes.
function Weather.pick(pools, day, trainerId, kanto)
  local list = {}
  for _, m in ipairs(type(pools) == "table" and pools.johto or {}) do list[#list + 1] = m end
  if kanto then
    for _, m in ipairs(pools.kanto or {}) do list[#list + 1] = m end
  end
  local out = {}
  local n = math.min(Weather.COUNT, #list)
  local taken = 0
  local i = 0
  while taken < n and i < 64 do
    i = i + 1
    local map = list[Today.roll(#list, day, trainerId, Weather.SALT, "route", i) + 1]
    if not out[map] then
      local kinds = Weather.kindsAt(map)
      out[map] = kinds[Today.roll(#kinds, day, trainerId, Weather.SALT, "kind", map) + 1]
      taken = taken + 1
    end
  end
  return out
end

-- The battle weather each kind starts (docs/dev/weather-plan.md PR 2):
-- Crystal's rain, sun and sandstorm, Gleaming Moveset's hail for snow
-- (none without it: the picture alone), this mod's MIST (src/Mist.lua).
Weather.BATTLE = { rain = "rain", sun = "sun", sandstorm = "sandstorm", snow = "hail", mist = "mist" }
-- The weathers that need another mod: hail is Gleaming Moveset's.
Weather.NEEDS_MOVE = { hail = "HAIL" }

-- The battle weather for today's `kind`, `moves` the game's move table.
function Weather.battleKind(kind, moves)
  local w = Weather.BATTLE[kind]
  local move = w and Weather.NEEDS_MOVE[w]
  if move and not (type(moves) == "table" and moves[move]) then return nil end
  return w
end

-- Starts a battle in the map's weather: `b` the engine's battle, `text`
-- the opening line (Crystal's).  Returns true when it set it.
function Weather.startBattle(b, kind, text)
  if type(b) ~= "table" or not kind or b.weather then return false end
  b.weather = kind
  b.weatherTurns = Weather.TURNS
  if type(b.emit) == "function" then b:emit({ kind = "weather", weather = kind, text = text }) end
  return true
end

-- The drops: n drops falling at `speed` game pixels a second, each a short
-- slanted streak; `t` the time in seconds; `w` x `h` the field in game
-- pixels (160 x 144 by default, wider when the window is).  Returns
-- { {x, y}, ... } in game pixels from the field's top-left, the streak's
-- head.
Weather.DROPS = 70
Weather.SPEED = 150
Weather.LENGTH = 6
function Weather.drops(t, n, speed, w, h)
  n, speed = n or Weather.DROPS, speed or Weather.SPEED
  w, h = w or 160, h or 144
  local spanX, spanY = w + 40, h + 16
  local out = {}
  for i = 1, n do
    local x0 = Today.hash(i, "x") % spanX
    local y0 = Today.hash(i, "y") % spanY
    local fall = (t * speed * (0.85 + (Today.hash(i, "v") % 30) / 100) + y0) % spanY
    local x = (x0 - fall / 2) % spanX - 20
    out[i] = { math.floor(x), math.floor(fall) - 8 }
  end
  return out
end

-- The shades over the map, { r, g, b, a } in 0..1.
Weather.SHADE = {
  rain = { 40 / 255, 60 / 255, 110 / 255, 0.28 },
  sun = { 1, 200 / 255, 90 / 255, 0.22 },
  snow = { 215 / 255, 225 / 255, 245 / 255, 0.22 },
  sandstorm = { 200 / 255, 160 / 255, 90 / 255, 0.32 },
  mist = { 225 / 255, 230 / 255, 235 / 255, 0.34 },
}
Weather.DROP = { 200 / 255, 220 / 255, 1, 1 }

-- The other kinds' moving parts, in game pixels from the field's top-left:
-- { x, y, w, h, colour } rectangles.
Weather.SNOW = { count = 70, speed = 22, colour = { 1, 1, 1, 1 } }
Weather.SAND = { count = 60, speed = 170, colour = { 232 / 255, 200 / 255, 140 / 255, 1 },
  dark = { 176 / 255, 136 / 255, 80 / 255, 1 } }
Weather.FOG = { count = 8, speed = 6, colour = { 1, 1, 1, 0.22 } }

local function scaled(base, w, h)
  return math.max(base, math.floor(base * w * h / (160 * 144) + 0.5))
end

function Weather.flakes(t, w, h)
  local C, out = Weather.SNOW, {}
  local spanX, spanY = w + 16, h + 8
  for i = 1, scaled(C.count, w, h) do
    local v = 0.7 + (Today.hash(i, "v") % 60) / 100
    local y = (t * C.speed * v + Today.hash(i, "y") % spanY) % spanY - 4
    local x = (Today.hash(i, "x") % spanX + math.sin(t * 1.6 + i) * 3) % spanX - 8
    local size = (i % 3 == 0) and 2 or 1
    out[#out + 1] = { math.floor(x), math.floor(y), size, size, C.colour }
  end
  return out
end

function Weather.grains(t, w, h)
  local C, out = Weather.SAND, {}
  local spanX, spanY = w + 24, h + 8
  for i = 1, scaled(C.count, w, h) do
    local v = 0.75 + (Today.hash(i, "v") % 50) / 100
    local run = t * C.speed * v + Today.hash(i, "x") % spanX
    local x = spanX - run % spanX - 12
    local y = (Today.hash(i, "y") % spanY + run / 6) % spanY - 4
    out[#out + 1] = { math.floor(x), math.floor(y), (i % 2 == 0) and 4 or 3, 1, (i % 4 == 0) and C.dark or C.colour }
  end
  return out
end

function Weather.banks(t, w, h)
  local C, out = Weather.FOG, {}
  local spanX = w + 64
  for i = 1, scaled(C.count, w, h) do
    local x = (t * C.speed * (0.6 + (Today.hash(i, "v") % 60) / 100) + Today.hash(i, "x") % spanX) % spanX - 48
    local y = Today.hash(i, "y") % (h + 8) - 8
    local bw = 32 + Today.hash(i, "w") % 24
    out[#out + 1] = { math.floor(x), math.floor(y) + 2, bw, 6, C.colour }
    out[#out + 1] = { math.floor(x) + 6, math.floor(y), bw - 12, 2, C.colour }
    out[#out + 1] = { math.floor(x) + 6, math.floor(y) + 8, bw - 12, 2, C.colour }
  end
  return out
end

Weather.PARTS = { snow = Weather.flakes, sandstorm = Weather.grains, mist = Weather.banks }

-- The part of the window the weather covers, in window units: the whole
-- window (`vp.width` x `vp.height`), since the overworld fills it, in 2D
-- as in Gmarc's 3D (playtest 2026-12-15: only the 160 x 144 game picture
-- in the middle had rain).  `bottom` below 144 cuts it at that game row
-- (main.lua draws it on the map's own picture, under text boxes and menus,
-- and passes 144).  Without the window's size, the game picture alone.
function Weather.area(vp, bottom)
  local x0, y0 = vp.gameX or 0, vp.gameY or 0
  local s = vp.scale or ((vp.gameWidth or 160) / 160)
  local left, top = x0, y0
  local right, low = x0 + (vp.gameWidth or 160 * s), y0 + (vp.gameHeight or 144 * s)
  if tonumber(vp.width) and tonumber(vp.height) then
    left, top, right, low = 0, 0, tonumber(vp.width), tonumber(vp.height)
  end
  if bottom < 144 then low = math.min(low, y0 + bottom * s) end
  return left, top, right, low, s, x0, y0
end

-- Draws the weather over the game's picture: `G` love.graphics, `vp` the
-- engine's viewport (width, height: the window; gameX, gameY, gameWidth,
-- gameHeight, scale: the 160 x 144 picture inside it).
function Weather.draw(G, vp, kind, t, bottom)
  local shade = Weather.SHADE[kind]
  if not (G and vp and shade) then return false end
  bottom = math.max(0, math.min(144, tonumber(bottom) or 144))
  local left, top, right, low, s, x0, y0 = Weather.area(vp, bottom)
  if right <= left or low <= top then return true end
  G.setColor(shade)
  G.rectangle("fill", left, top, right - left, low - top)
  if kind == "rain" then
    -- The field in game pixels, from the window's top-left pixel on the
    -- game picture's grid, so the drops line up with the map's pixels.
    local gx0 = math.floor((left - x0) / s)
    local gy0 = math.floor((top - y0) / s)
    local gw = math.ceil((right - x0) / s) - gx0
    local gh = math.ceil((low - y0) / s) - gy0
    local n = math.max(Weather.DROPS, math.floor(Weather.DROPS * gw * gh / (160 * 144) + 0.5))
    G.setColor(Weather.DROP)
    for _, d in ipairs(Weather.drops(t or 0, n, nil, gw, gh)) do
      for k = 0, Weather.LENGTH - 1 do
        local px, py = gx0 + d[1] - math.floor(k / 2), gy0 + d[2] + k
        local sx, sy = x0 + px * s, y0 + py * s
        if sx >= left and sx + s <= right and sy >= top and sy + s <= low then
          G.rectangle("fill", sx, sy, s, s)
        end
      end
    end
  elseif Weather.PARTS[kind] then
    local gx0 = math.floor((left - x0) / s)
    local gy0 = math.floor((top - y0) / s)
    local gw = math.ceil((right - x0) / s) - gx0
    local gh = math.ceil((low - y0) / s) - gy0
    for _, r in ipairs(Weather.PARTS[kind](t or 0, gw, gh)) do
      local ax, ay = x0 + (gx0 + r[1]) * s, y0 + (gy0 + r[2]) * s
      local bx, by = math.min(right, ax + r[3] * s), math.min(low, ay + r[4] * s)
      ax, ay = math.max(left, ax), math.max(top, ay)
      if bx > ax and by > ay then
        G.setColor(r[5])
        G.rectangle("fill", ax, ay, bx - ax, by - ay)
      end
    end
  end
  G.setColor(1, 1, 1, 1)
  return true
end

return Weather
