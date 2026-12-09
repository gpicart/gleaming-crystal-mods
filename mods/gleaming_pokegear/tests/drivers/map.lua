-- Gleaming Pokegear PR 3 in the real game: the map card's free cursor.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_pokegear/tests/drivers/map.lua
--
-- In Goldenrod: the dock opens the map with the cursor on the player's
-- square (Goldenrod, "1/2" with the Radio Tower, START picks it); up walks
-- Route 35's squares with the same name; left over the sea empties the
-- bar; a held direction repeats and stops at the edge; a fresh press
-- against the right edge pages to the phone; B goes home; POKEGEAR CRYSTAL
-- draws Crystal's card; MAP GLEAMING the map's own drawing, MAP CRYSTAL
-- Crystal's tiles.  Shots in SHOT_DIR (map-<n>-<what>.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[map] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[map] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local exports = loader.exports.gleaming_pokegear
    if not ok(exports and exports.installed, "the mod is in") then return finish() end
    local world = game.world
    world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
    for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(n), true)
    end
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    game:openStartMenuItem("pokegear")
    local gear
    for _ = 1, 180 do
      local top = game.stack:top()
      if top and top.screenId == "Gen2Pokegear" then gear = top break end
      U.wait(1)
    end
    if not ok(gear ~= nil, "the Pokegear opened") then return finish() end
    U.wait(20)
    local n = 0
    local function drawnOnce()
      local want = exports.mapDrawn() + 1
      for _ = 1, 300 do
        if exports.mapDrawn() > want then return end
        U.wait(1)
      end
    end
    local function shot(what)
      n = n + 1
      drawnOnce()
      U.still(game, ("%s/map-%d-%s.png"):format(out, n, what))
    end
    local function press(btn, wait)
      U.tap(game, btn)
      U.wait(wait or 6)
    end
    local function cardId() return gear:card() and gear:card().id end
    local function name()
      drawnOnce()
      return gear.gleamingMapView and gear.gleamingMapView.name or "?"
    end
    local function stack()
      return gear.gleamingMapView and gear.gleamingMapView.stack
    end

    press("a", 12)
    ok(cardId() == "map", "the dock opens the map")
    -- The coverage tables, printed for review, and every place reachable.
    local Map = exports.Map()
    local MapCells = require("mods.gleaming_pokegear.src.MapCells")
    for _, region in ipairs({ "johto", "kanto" }) do
      local t = Map.cellTable(gear, region)
      local order, missing = {}, {}
      for key, e in pairs(gear.landmarks.landmarks) do
        local k = key:gsub("^LANDMARK_", "")
        local inside = (region == "johto" and e.index >= 1 and e.index <= gear:landmarkIndex("SILVER_CAVE"))
          or (region == "kanto" and e.index >= gear:landmarkIndex("PALLET_TOWN")
            and e.index <= gear:landmarkIndex("ROUTE_28"))
        if inside then
          order[#order + 1] = k
          if not t.home[k] then missing[#missing + 1] = k end
        end
      end
      table.sort(order, function(a, b)
        return gear.landmarks.landmarks["LANDMARK_" .. a].index < gear.landmarks.landmarks["LANDMARK_" .. b].index
      end)
      local grid, legend = MapCells.dump(gear.gfx.maps[region], t, order)
      print("[map] " .. region .. "\n" .. grid .. "\n" .. legend)
      ok(#missing == 0, "%s: every place has a square (%s)", region, table.concat(missing, ", "))
    end
    ok(name() == "Goldenrod City", "the cursor starts on Goldenrod (%s)", name())
    ok(stack() == "1/2", "Goldenrod's square has two places (%s)", tostring(stack()))
    ok(gear.gleamingMapView.region == "Johto", "Johto in the title bar")
    shot("goldenrod")
    ok(Map.artDrawn == true, "MAP GLEAMING: the map's own drawing")
    loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
    loader.modOptions.gleaming_pokegear.map = "crystal"
    drawnOnce()
    ok(Map.artDrawn == false, "MAP CRYSTAL: Crystal's drawing under the same cursor")
    shot("crystal-art")
    loader.modOptions.gleaming_pokegear.map = "gleaming"
    press("start")
    ok(name() == "Radio Tower", "START: the Radio Tower (%s)", name())
    shot("radio-tower")
    press("start")
    ok(name() == "Goldenrod City", "START again: back to the city")
    press("up")
    ok(name() == "Route 35", "up: Route 35 (%s)", name())
    press("up")
    ok(name() == "Route 35", "up again: still Route 35 (%s)", name())
    shot("route-35")
    press("down") press("down") press("left") press("left")
    ok(name() == "", "over the sea the bar is empty (%s)", name())
    shot("sea")
    -- Ecruteak's three.
    gear.mapCursor = gear:landmarkIndex("ECRUTEAK_CITY")
    ok(name() == "Ecruteak City" and stack() == "1/3", "Ecruteak, 1/3 (%s %s)", name(), tostring(stack()))
    shot("ecruteak")
    -- Held right: repeats, then stops at the edge.
    local x0 = gear.gleamingCell.x
    -- A real hold: one press, then the button down (U.hold presses every
    -- frame, as a key's auto-repeat would).
    table.insert(game.input.pressQueue, "right")
    for _ = 1, 120 do
      game.input.state.right = true
      coroutine.yield()
    end
    game.input.state.right = false
    U.wait(4)
    ok(gear.gleamingCell.x - x0 > 3, "held right repeats (%d squares)", gear.gleamingCell.x - x0)
    ok(gear.gleamingCell.x == 17 and cardId() == "map", "it stops at the edge, still the map")
    shot("edge")
    press("right", 10)
    ok(cardId() == "phone", "a fresh press at the edge pages to the phone (%s)", tostring(cardId()))
    press("b", 10)
    ok(cardId() == "clock", "B: home")
    loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
    loader.modOptions.gleaming_pokegear.gear = "crystal"
    gear:switchCard("map")
    U.wait(20)
    local before = exports.mapDrawn()
    U.wait(20)
    ok(exports.mapDrawn() == before, "CRYSTAL: Crystal's map card")
    U.still(game, ("%s/map-%d-%s.png"):format(out, n + 1, "crystal"))
    loader.modOptions.gleaming_pokegear.gear = "gleaming"
    ok(exports.failed() == nil, "no drawing error (%s)", tostring(exports.failed()))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[map] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
