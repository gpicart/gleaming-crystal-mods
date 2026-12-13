-- Gleaming Daily PR 3 in the real game: the day's weather.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_daily \
--     tools/driver.sh mods/gleaming_daily/tests/drivers/weather.lua
--
-- Checks: three Johto routes have a weather today; on a rainy one the
-- overworld draws the rain (the frame differs from the same spot with
-- DAILY WEATHER OFF) and a real wild battle there starts in the rain with
-- Crystal's line; on a route without weather a battle is clear.  Shots in
-- SHOT_DIR (weather-map-<kind>.png, weather-off.png, weather-battle-<route>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[weather] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[weather] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data = game.world, game.data
  local today = exports.weather()
  local maps = {}
  for m, k in pairs(today) do maps[#maps + 1] = m .. "=" .. k end
  table.sort(maps)
  ok(#maps == 3, "three routes today: %s", table.concat(maps, ", "))

  -- A cell the player can stand on: the map's first warp, else its middle.
  local function goTo(map)
    world:warpToMapId(map, 6, 6, "down")
    U.wait(90)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    U.wait(120)
  end
  local function grab()
    local shot = U.shot(game, out .. "/weather-tmp.png")
    local f = io.open(out .. "/weather-tmp.png", "rb")
    local bytes = f and f:read("*a") or ""
    if f then f:close() end
    return shot, bytes
  end

  local lead = Mon.new(data, "TYPHLOSION", 50, {})
  Mon.stampOT(game.save, lead)
  lead.hp = lead.maxHp
  game.save.party = { lead }

  local function battleOn(tag)
    local wild = Mon.new(data, "RATTATA", 5, { wild = true })
    ok(world:startBattle({ wild = wild }), "%s: a wild battle starts", tag)
    local screen
    for _ = 1, 400 do
      local top = game.stack:top()
      if top and top.battle then screen = top break end
      U.wait(1)
    end
    local seen, lines = "", {}
    for _ = 1, 900 do
      if not screen or screen.phase == "menu" then break end
      local m = screen.message and tostring(screen.message) or ""
      if m ~= "" and m ~= seen then
        seen = m
        lines[#lines + 1] = (m:gsub("[\n\v]", " "))
        if m:lower():find("downpour") or m:lower():find("sunlight") then
          U.wait(90)
          U.still(game, ("%s/weather-battle-%s.png"):format(out, tag))
        end
      end
      U.tap(game, "a")
      U.wait(2)
    end
    local b = screen and screen.battle
    local w = b and b.weather
    while game.stack:top() do
      game.stack:pop()
      U.wait(2)
    end
    U.wait(30)
    return w, table.concat(lines, " / "), b and b.weatherTurns
  end

  local shownKinds = {}
  for _, entry in ipairs(maps) do
    local map, kind = entry:match("^(.-)=(.*)$")
    if not shownKinds[kind] then
      shownKinds[kind] = true
      goTo(map)
      ok(exports.weatherHere() == kind, "on %s: %s", map, kind)
      U.still(game, ("%s/weather-map-%s.png"):format(out, kind))
      local _, on = grab()
      loader.modOptions.gleaming_daily = { weather = false }
      U.wait(5)
      local _, off = grab()
      if kind == "rain" then U.still(game, out .. "/weather-off.png") end
      loader.modOptions.gleaming_daily = nil
      ok(on ~= off, "%s is drawn over the map (the frame differs from DAILY WEATHER OFF)", kind)
      local w, lines, turns = battleOn(map)
      ok(w == kind and turns and turns > 200, "%s: the battle is in %s (%s, %s turns): %s", map, kind, tostring(w),
        tostring(turns), lines)
    end
  end
  -- A route without weather.
  for _, m in ipairs({ "ROUTE_29", "ROUTE_30", "ROUTE_31", "ROUTE_32", "ROUTE_33", "ROUTE_34", "ROUTE_35" }) do
    if not today[m] then
      goTo(m)
      local w = battleOn(m)
      ok(w == nil, "%s has no weather: a clear battle (%s)", m, tostring(w))
      break
    end
  end
  finish()
end
