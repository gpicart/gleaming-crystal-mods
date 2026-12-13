-- The day's weather (docs/dev/events-plan.md, gleaming_daily PR 3).
--
-- Every day three routes have a weather of the day, rain or harsh sunlight
-- (Crystal has no hail outside battle, so neither does this):
--
--   * the routes: Johto's routes with grass (src/Outbreak.lua's pools), and
--     Kanto's once the player has entered the Hall of Fame;
--   * which three and which weather each: from the day and the trainer ID
--     (src/Today.lua), so it is the same all day and differs between
--     players;
--   * on the map: rain draws falling drops over a grey-blue shade, harsh
--     sunlight a warm shade, while the overworld is on screen (render.hud,
--     over the flat screen and over Gmarc's 3D alike);
--   * in battle: every battle on the route starts in that weather, for the
--     whole battle (255 turns, as the later games' weather of the map),
--     with Crystal's own opening line.  A move that sets another weather
--     replaces it as usual.
local Today = require((...):gsub("Weather$", "Today"))

local Weather = {}

Weather.COUNT = 3
Weather.SALT = "weather"
Weather.KINDS = { "rain", "sun" }
Weather.TURNS = 255
-- The opening lines when the game's text has none (Crystal's own words).
Weather.FALLBACK = { rain = "A downpour\nstarted!", sun = "The sunlight got\nbright!" }

-- The day's weather: { [map] = "rain" | "sun" }, `pools` as Outbreak.build
-- answers, `kanto` adding Kanto's routes.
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
      out[map] = Weather.KINDS[Today.roll(#Weather.KINDS, day, trainerId, Weather.SALT, "kind", map) + 1]
      taken = taken + 1
    end
  end
  return out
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
-- slanted streak; `t` the time in seconds.  Returns { {x, y}, ... } in game
-- pixels (160 x 144), the streak's head.
Weather.DROPS = 70
Weather.SPEED = 150
Weather.LENGTH = 6
function Weather.drops(t, n, speed)
  n, speed = n or Weather.DROPS, speed or Weather.SPEED
  local out = {}
  for i = 1, n do
    local x0 = Today.hash(i, "x") % 200
    local y0 = Today.hash(i, "y") % 160
    local fall = (t * speed * (0.85 + (Today.hash(i, "v") % 30) / 100) + y0) % 160
    local x = (x0 - fall / 2) % 200 - 20
    out[i] = { math.floor(x), math.floor(fall) - 8 }
  end
  return out
end

-- The shades over the map, { r, g, b, a } in 0..1.
Weather.SHADE = { rain = { 40 / 255, 60 / 255, 110 / 255, 0.28 }, sun = { 1, 200 / 255, 90 / 255, 0.22 } }
Weather.DROP = { 200 / 255, 220 / 255, 1, 1 }

-- Draws the weather over the game's picture: `G` love.graphics, `vp` the
-- engine's viewport (gameX, gameY, gameWidth, gameHeight, scale).
function Weather.draw(G, vp, kind, t, bottom)
  local shade = Weather.SHADE[kind]
  if not (G and vp and shade) then return false end
  local x0, y0, w, h = vp.gameX or 0, vp.gameY or 0, vp.gameWidth or 160, vp.gameHeight or 144
  local s = vp.scale or (w / 160)
  bottom = math.max(0, math.min(144, tonumber(bottom) or 144))
  G.setColor(shade)
  G.rectangle("fill", x0, y0, w, h * bottom / 144)
  if kind == "rain" then
    G.setColor(Weather.DROP)
    for _, d in ipairs(Weather.drops(t or 0)) do
      for k = 0, Weather.LENGTH - 1 do
        local px, py = d[1] - math.floor(k / 2), d[2] + k
        if px >= 0 and px < 160 and py >= 0 and py < bottom then
          G.rectangle("fill", x0 + px * s, y0 + py * s, s, s)
        end
      end
    end
  end
  G.setColor(1, 1, 1, 1)
  return true
end

return Weather
