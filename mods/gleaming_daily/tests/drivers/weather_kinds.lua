-- docs/dev/weather-plan.md PR 2 in the real game: snow, sandstorm and MIST.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_daily gleaming_moveset gleaming_split" \
--     tools/driver.sh mods/gleaming_daily/tests/drivers/weather_kinds.lua
--
-- Checks: each kind forced on a route that allows it (Weather.pick
-- answering it); the map picture differs from DAILY WEATHER OFF; a real
-- wild battle there starts in sandstorm, hail (snow, with Gleaming
-- Moveset) or MIST, with its line; in MIST the foe cannot lower the
-- player's stats and the player's own drop still happens.  Shots in
-- SHOT_DIR (kinds-map-<kind>.png, weather-battle-<route>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[kinds] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[kinds] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data = game.world, game.data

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

  local mistCheck, mistSeen = false, nil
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
    if mistCheck and b and b.weather == "mist" then
      mistCheck = false
      local me, foe = b.player, b.enemy
      local blocked = not b:changeStageAgainstMist(foe, me, "attack", -1)
      local own = b:changeStageAgainstMist(me, me, "specialAttack", -2)
      mistSeen = blocked and own
      if b.takeEvents then b:takeEvents() end
    end
    while game.stack:top() do
      game.stack:pop()
      U.wait(2)
    end
    U.wait(30)
    return w, table.concat(lines, " / "), b and b.weatherTurns
  end

  local cases = { { "ROUTE_46", "sandstorm", "sandstorm" }, { "ROUTE_44", "snow", "hail" },
    { "ROUTE_31", "mist", "mist" } }
  local pick = exports.Weather.pick
  for _, c in ipairs(cases) do
    local map, kind, battleWeather = c[1], c[2], c[3]
    exports.Weather.pick = function() return { [map] = kind } end
    goTo(map)
    ok(exports.weatherHere() == kind, "on %s: %s", map, kind)
    U.still(game, ("%s/kinds-map-%s.png"):format(out, kind))
    local _, on = grab()
    loader.modOptions.gleaming_daily = { weather = false }
    U.wait(5)
    local _, off = grab()
    loader.modOptions.gleaming_daily = nil
    ok(on ~= off, "%s is drawn over the map (the frame differs from DAILY WEATHER OFF)", kind)
    if kind == "mist" then
      mistCheck = true
    end
    local w, lines, turns = battleOn(map)
    ok(w == battleWeather and turns and turns > 200, "%s: the battle is in %s (%s, %s turns): %s", map,
      battleWeather, tostring(w), tostring(turns), lines)
  end
  exports.Weather.pick = pick
  ok(mistSeen == true, "MIST: the foe could not lower the player's Attack, the player's own drop happened (%s)",
    tostring(mistSeen))
  finish()
end
