-- The day's weather stays over the whole window behind a text box and the
-- START menu (playtest 2026-12-15: talking to someone or opening the menu
-- cut the weather at the box's top, or took it away).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_daily \
--     tools/driver.sh mods/gleaming_daily/tests/drivers/weather_ui.lua [<Gmarc's voxel mod folder>]
--
-- With Gmarc's voxel mod given and WEATHER_UI_3D=1 the map is in 3D.
-- WEATHER_UI_KIND picks the kind (default mist).  Checks, on ROUTE_31 with
-- the kind forced: plain, with a text box and with the START menu open, a
-- spot at the window's bottom-left corner (outside the box) is drawn
-- differently with DAILY WEATHER on than off.  Shots in SHOT_DIR
-- (ui-<kind>-<2d|3d>-<plain|text|menu>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local kind = os.getenv("WEATHER_UI_KIND") or "mist"
  local three = os.getenv("WEATHER_UI_3D") == "1"
  local tag = kind .. "-" .. (three and "3d" or "2d")
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[weather_ui] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[weather_ui] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world = game.world
  exports.Weather.pick = function() return { ROUTE_31 = kind } end

  world:warpToMapId("ROUTE_31", 12, 8, "down")
  U.wait(90)
  for _ = 1, 600 do
    if not game.stack:top() and world:acceptsMenuInput() then break end
    U.wait(1)
  end
  if three then require("src.render.Pipelines").setLevel("voxel", 1) end
  U.wait(120)
  ok(exports.weatherHere() == kind, "ROUTE_31 has %s", kind)

  -- The colour at (fx, fy) of the window, as fractions, in a shot.
  local function pixel(path, fx, fy)
    local f = io.open(path, "rb")
    local bytes = f and f:read("*a")
    if f then f:close() end
    if not bytes then return nil end
    local img = love.image.newImageData(love.filesystem.newFileData(bytes, "shot.png"))
    local w, h = img:getDimensions()
    local r, g, b = img:getPixel(math.floor(w * fx), math.floor(h * fy))
    return ("%.3f,%.3f,%.3f"):format(r, g, b)
  end
  local function check(what)
    local on = ("%s/ui-%s-%s.png"):format(out, tag, what)
    U.still(game, on)
    loader.modOptions.gleaming_daily = { weather = false }
    U.wait(3)
    local off = out .. "/ui-off.png"
    U.still(game, off)
    loader.modOptions.gleaming_daily = nil
    U.wait(3)
    local a, b = pixel(on, 0.03, 0.97), pixel(off, 0.03, 0.97)
    ok(a ~= nil and a ~= b, "%s: the bottom-left corner has the weather (%s vs off %s)", what, tostring(a), tostring(b))
  end

  check("plain")
  for _ = 1, 20 do
    if game.stack:top() then break end
    U.tap(game, "start")
    U.wait(20)
  end
  U.wait(40)
  ok(game.stack:top() ~= nil, "the START menu is open")
  check("menu")
  for _ = 1, 10 do
    if not game.stack:top() then break end
    game.stack:pop()
    U.wait(2)
  end
  U.wait(30)
  world:showText("Next time a boy gives\nme something...", function() end, true)
  U.wait(90)
  check("text")
  finish()
end
