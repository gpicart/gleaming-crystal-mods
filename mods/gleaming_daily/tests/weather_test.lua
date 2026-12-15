-- Gleaming Daily PR 3 (docs/dev/events-plan.md): the day's weather.  The
-- rule, the drawing on a recording stand-in for love.graphics, and the mod
-- loaded by gen1recomp's loader with a real Gen 2 battle starting in it.
--
-- No ROM.  The real game is the driver's (tests/drivers/weather.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Weather = require("mods.gleaming_daily.src.Weather")

local MOD = "mods/gleaming_daily"
-- Routes with no kind of their own: rain or sun only.
local pools = { johto = { "ROUTE_33", "ROUTE_35", "ROUTE_36", "ROUTE_37", "ROUTE_42" }, kanto = { "ROUTE_1" } }

-- ---------------------------------------------------------- the rule

local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
do
  local rain, sun, kanto, days = 0, 0, 0, 0
  for day = 1, 365 do
    local w = Weather.pick(pools, day, 4242, false)
    if count(w) ~= 3 then T.check(false, "day " .. day .. ": three routes") end
    for map, kind in pairs(w) do
      if kind == "rain" then rain = rain + 1 elseif kind == "sun" then sun = sun + 1 end
      if map == "ROUTE_1" then T.check(false, "no Kanto before the Hall of Fame") end
    end
    local k = Weather.pick(pools, day, 4242, true)
    if k.ROUTE_1 then kanto = kanto + 1 end
    days = days + 1
  end
  T.eq(days, 365, "a year of days")
  T.check(rain > 400 and sun > 400, ("rain %d, sun %d of 1095 route-days"):format(rain, sun))
  T.check(kanto > 60, ("Kanto's route after the Hall of Fame (%d of 365 days)"):format(kanto))
end
do
  local a, b = Weather.pick(pools, 9, 1, false), Weather.pick(pools, 9, 1, false)
  local same = true
  for m, k in pairs(a) do if b[m] ~= k then same = false end end
  T.check(same, "the same day, the same weather")
end
T.eq(count(Weather.pick({ johto = { "ROUTE_29" } }, 1, 1)), 1, "one route: one weather")

-- Snow, sandstorm and MIST by place (docs/dev/weather-plan.md PR 1).
do
  local places = { johto = { "ROUTE_44", "ROUTE_45", "ROUTE_46", "ROUTE_31", "ROUTE_43", "ROUTE_33" } }
  local seen, wrong = {}, {}
  for day = 1, 365 do
    for map, kind in pairs(Weather.pick(places, day, 77, false)) do
      seen[kind] = (seen[kind] or 0) + 1
      local fits = false
      for _, k in ipairs(Weather.kindsAt(map)) do if k == kind then fits = true end end
      if not fits then wrong[#wrong + 1] = map .. "=" .. kind end
    end
  end
  T.eq(#wrong, 0, "every route gets only a kind its place allows ("
    .. table.concat(wrong, " ", 1, math.min(3, #wrong)) .. ")")
  for _, k in ipairs({ "rain", "sun", "snow", "sandstorm", "mist" }) do
    T.check((seen[k] or 0) > 20, ("%s comes up (%d route-days)"):format(k, seen[k] or 0))
  end
  T.eq(table.concat(Weather.kindsAt("ROUTE_33"), ","), "rain,sun", "Route 33: rain or sun")
  T.eq(table.concat(Weather.kindsAt("ROUTE_45"), ","), "rain,sun,snow,sandstorm", "Route 45: snow or sandstorm too")
  T.eq(table.concat(Weather.kindsAt("ROUTE_31"), ","), "rain,sun,mist", "Route 31: MIST too")
  T.eq(Weather.BATTLE.snow, "hail", "snow is hail in battle")
end
T.eq(count(Weather.pick(nil, 1, 1)), 0, "no routes: none")

-- The battle.
do
  local events = {}
  local b = { emit = function(_, e) events[#events + 1] = e end }
  T.check(Weather.startBattle(b, "rain", "A downpour started!"), "a battle starts in the rain")
  T.eq(b.weather, "rain", "  rain")
  T.eq(b.weatherTurns, 255, "  for the whole battle")
  T.eq(events[1] and events[1].text, "A downpour started!", "  with Crystal's line")
  b = { weather = "sandstorm", emit = function() end }
  T.check(not Weather.startBattle(b, "sun", "x") and b.weather == "sandstorm", "a weather already there stays")
end

-- The drops stay on the screen's columns and move with time.
do
  local a, b = Weather.drops(0), Weather.drops(0.1)
  T.eq(#a, Weather.DROPS, "seventy drops")
  local moved = 0
  for i = 1, #a do
    if a[i][2] ~= b[i][2] then moved = moved + 1 end
    if a[i][1] < -20 or a[i][1] >= 180 then T.check(false, "drop " .. i .. " far off the screen") end
  end
  T.check(moved > 60, ("the drops fall (%d of 70 moved in a tenth of a second)"):format(moved))
end

-- The drawing, on a recording stand-in.
local function recorder()
  local G = { calls = {} }
  function G.setColor(r, g, b, a)
    if type(r) == "table" then r, g, b, a = r[1], r[2], r[3], r[4] end
    G.calls[#G.calls + 1] = { "color", r, g, b, a }
  end
  function G.rectangle(mode, x, y, w, h) G.calls[#G.calls + 1] = { "rect", mode, x, y, w, h } end
  return G
end
do
  local G = recorder()
  local vp = { gameX = 100, gameY = 50, gameWidth = 640, gameHeight = 576, scale = 4 }
  Weather.draw(G, vp, "rain", 1.5)
  T.eq(G.calls[2][3] .. "," .. G.calls[2][4] .. "," .. G.calls[2][5], "100,50,640",
    "the shade covers the game picture")
  local inside = true
  local drops = 0
  for i = 4, #G.calls do
    local c = G.calls[i]
    if c[1] == "rect" then
      drops = drops + 1
      if c[3] < 100 or c[4] < 50 or c[3] + c[5] > 740 or c[4] + c[6] > 626 then inside = false end
    end
  end
  T.check(drops > 200, ("rain draws its drops (%d pixels)"):format(drops))
  T.check(inside, "every drop inside the game's picture")
  G = recorder()
  Weather.draw(G, vp, "sun", 1.5)
  local rects = 0
  for _, c in ipairs(G.calls) do if c[1] == "rect" then rects = rects + 1 end end
  T.eq(rects, 1, "harsh sunlight is a shade alone")
  T.check(not Weather.draw(G, vp, nil, 0), "no weather: nothing drawn")
  -- A text box from row 96 down: the weather stays above it.
  G = recorder()
  Weather.draw(G, vp, "rain", 1.5, 96)
  T.eq(G.calls[2][6], 384, "the shade stops at the text box (96 of 144 rows)")
  local below = false
  for i = 4, #G.calls do
    local c = G.calls[i]
    if c[1] == "rect" and c[4] >= 50 + 96 * 4 then below = true end
  end
  T.check(not below, "no drop over the text box")
  -- The window wider and taller than the game's picture (playtest
  -- 2026-12-15): the weather covers the whole window, not the 160 x 144
  -- picture in the middle.
  G = recorder()
  local wide = { width = 1600, height = 900, gameX = 352, gameY = 18, gameWidth = 896, gameHeight = 864, scale = 5.6 }
  Weather.draw(G, wide, "rain", 1.5)
  T.eq(table.concat({ G.calls[2][3], G.calls[2][4], G.calls[2][5], G.calls[2][6] }, ","), "0,0,1600,900",
    "a wide window: the shade covers it all")
  local minX, maxX, minY, maxY, n = math.huge, -math.huge, math.huge, -math.huge, 0
  local out = false
  for i = 4, #G.calls do
    local c = G.calls[i]
    if c[1] == "rect" then
      n = n + 1
      minX, maxX = math.min(minX, c[3]), math.max(maxX, c[3])
      minY, maxY = math.min(minY, c[4]), math.max(maxY, c[4])
      if c[3] < 0 or c[4] < 0 or c[3] + c[5] > 1600 or c[4] + c[6] > 900 then out = true end
    end
  end
  T.check(minX < 352 and maxX > 352 + 896, ("drops left and right of the picture (%d..%d)"):format(minX, maxX))
  T.check(not out, "every drop inside the window")
  T.check(n > 400, ("more drops for the bigger window (%d pixels)"):format(n))
  G = recorder()
  Weather.draw(G, wide, "sun", 1.5, 96)
  T.eq(table.concat({ G.calls[2][3], G.calls[2][4], G.calls[2][5], G.calls[2][6] }, ","),
    "0,0,1600," .. (18 + 96 * 5.6), "a text box: the shade stops at it, across the window")
  -- Snow, sandstorm and MIST: a shade over the window and their parts on it.
  for _, kind in ipairs({ "snow", "sandstorm", "mist" }) do
    G = recorder()
    T.check(Weather.draw(G, wide, kind, 2.25), kind .. " draws")
    T.eq(table.concat({ G.calls[2][3], G.calls[2][4], G.calls[2][5], G.calls[2][6] }, ","), "0,0,1600,900",
      kind .. ": the shade covers the window")
    local parts, outside, lo, hi = 0, false, math.huge, -math.huge
    for i = 3, #G.calls do
      local c = G.calls[i]
      if c[1] == "rect" then
        parts = parts + 1
        lo, hi = math.min(lo, c[3]), math.max(hi, c[3])
        if c[3] < 0 or c[4] < 0 or c[3] + c[5] > 1600.001 or c[4] + c[6] > 900.001 then outside = true end
      end
    end
    T.check(parts > 20, ("%s: %d parts"):format(kind, parts))
    T.check(not outside, kind .. ": every part inside the window")
    T.check(lo < 352 and hi > 352 + 896, ("%s: parts left and right of the picture (%d..%d)"):format(kind, lo, hi))
  end
end

-- ---------------------------------------------------------- the mod

local Battle = require("src.battle.gen2.Battle")
local Mon = require("src.battle.gen2.Mon")
local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local loader = run.loader
local exports = loader.exports.gleaming_daily
loader.mods.gleaming_clock = { enabled = true, manifest = { version = "1.0.0" } }
loader.exports.gleaming_clock = { day = function() return 77 end }

local function grassRow(map)
  local list = {}
  for i = 1, 7 do list[i] = { species = "RATTATA", level = 3 } end
  return { map = map, rates = { DAY = 25 }, slots = { MORN = list, DAY = list, NITE = list } }
end
local enc = { grass = {} }
for _, m in ipairs(pools.johto) do enc.grass[m] = grassRow(m) end
local data = T.fixtures.fresh()
data.gen2Encounters = enc
local world = { map = { id = "ROUTE_29" } }
local save = { player = { id = 4242 }, party = {} }
loader.events:emit("game.ready", { game = { save = save, data = data, world = world } })

local today = exports.weather()
T.eq(count(today), 3, "three routes today")
local expect = Weather.pick({ johto = pools.johto, kanto = {} }, 77, 4242, false)
for m, k in pairs(expect) do T.eq(today[m], k, m .. " is " .. k) end

local rainy, dry
for _, m in ipairs(pools.johto) do
  if today[m] then rainy = rainy or m else dry = dry or m end
end
world.map.id = rainy
T.eq(exports.weatherHere(), today[rainy], "where the player stands")

local species = next(data.pokemon)
local function battle()
  local player = Mon.new(data, species, 20, {})
  local foe = Mon.new(data, species, 5, { wild = true })
  save.party = { player }
  return Battle.new({ data = data, party = { player }, wild = foe, save = save })
end
local ok, b = pcall(battle)
if T.check(ok and b, "a real battle (" .. tostring(not ok and b or "") .. ")") then
  T.eq(b.weather, today[rainy], "the battle on " .. rainy .. " starts in its weather")
  T.eq(b.weatherTurns, 255, "for the whole battle")
end
world.map.id = dry
ok, b = pcall(battle)
if ok and b then T.eq(b.weather, nil, "on " .. dry .. " Crystal's clear sky") end
world.map.id = rainy
loader.modOptions.gleaming_daily = { weather = false }
T.eq(count(exports.weather()), 0, "DAILY WEATHER OFF: no weather")
ok, b = pcall(battle)
if ok and b then T.eq(b.weather, nil, "DAILY WEATHER OFF: a clear battle") end
loader.modOptions.gleaming_daily = nil

-- Snow, sandstorm and MIST in battle (docs/dev/weather-plan.md PR 2).
T.eq(Weather.battleKind("sandstorm", {}), "sandstorm", "sandstorm: Crystal's sandstorm")
T.eq(Weather.battleKind("snow", {}), nil, "snow without Gleaming Moveset's HAIL: the picture only")
T.eq(Weather.battleKind("snow", { HAIL = {} }), "hail", "snow with HAIL: hail")
T.eq(Weather.battleKind("mist", {}), "mist", "MIST: its own weather")
T.eq(Weather.battleKind(nil, {}), nil, "no weather: none")
do
  local pick = exports.Weather.pick
  local function on(kind)
    exports.Weather.pick = function() return { ROUTE_31 = kind } end
    world.map.id = "ROUTE_31"
    local okB, bb = pcall(battle)
    exports.Weather.pick = pick
    return okB and bb or nil, bb
  end
  local sand = on("sandstorm")
  T.eq(sand and sand.weather, "sandstorm", "a battle on a sandstorm route starts in the sandstorm")
  local snow = on("snow")
  T.eq(snow and snow.weather, data.moves.HAIL and "hail" or nil, "a battle on a snow route: hail only with HAIL")
  local mb, err = on("mist")
  if T.check(mb ~= nil, "a battle in MIST (" .. tostring(mb == nil and err or "") .. ")") then
    T.eq(mb.weather, "mist", "it starts in MIST")
    T.eq(mb.weatherTurns, 255, "for the whole battle")
    local me, foe = mb.player, mb.enemy
    -- The fixtures carry no ROM text: every line reads as its label.
    data.text = setmetatable(data.text or {}, { __index = function(_, label) return label end })
    mb:takeEvents()
    T.check(not mb:changeStageAgainstMist(foe, me, "attack", -1), "MIST: the foe cannot lower my Attack")
    T.check(not mb:changeStageAgainstMist(me, foe, "defense", -1), "MIST: I cannot lower the foe's Defense")
    local said = false
    for _, e in ipairs(mb:takeEvents()) do
      if e.kind == "message" and tostring(e.text):find("ProtectedByMist") then said = true end
    end
    T.check(said, "Crystal's \"protected by MIST\" line")
    T.check(mb:changeStageAgainstMist(me, me, "specialAttack", -2), "MIST: my own drop still happens (Overheat)")
    T.check(mb:changeStageAgainstMist(foe, me, "speed", 1), "MIST: a raise still happens")
    mb.weatherTurns = 2
    mb:tickWeather()
    T.eq(mb.weather, "mist", "a turn in MIST")
    local lines = 0
    for _, e in ipairs(mb:takeEvents()) do if e.kind == "message" then lines = lines + 1 end end
    T.eq(lines, 0, "no line each turn")
    mb:tickWeather()
    T.eq(mb.weather, nil, "MIST lifts when its turns run out")
    T.check(mb:changeStageAgainstMist(foe, me, "attack", -1), "after MIST, drops work again")
    mb.weather, mb.weatherTurns = "mist", 5
    T.check(not mb:changeStageAgainstMist(foe, me, "defense", -1), "MIST again")
    mb.weather, mb.weatherTurns = "rain", 5
    T.check(mb:changeStageAgainstMist(foe, me, "defense", -1), "a weather move replaces MIST: drops work")
    me.volatile.mist = true
    mb.weather = "mist"
    mb:volatile(me)
    mb.weather = nil
    T.eq(mb:volatile(me).mist, true, "the move Mist's own guard stays after the weather")
  end
  world.map.id = rainy
end

T.finish("gleaming_daily weather")
