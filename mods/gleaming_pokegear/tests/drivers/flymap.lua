-- Gleaming Pokegear in the real game: the Fly map and the town map on the
-- wall (docs/dev/screens-rest-plan.md, PR 7).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_pokegear/tests/drivers/flymap.lua
--
-- In Goldenrod with a Pidgeot and most of Johto's flypoints visited: Fly
-- opens on New Bark Town under the "Fly" bar with "1/n" and a ring on each
-- place; up and down walk the places in Crystal's order; FLY MAP CRYSTAL
-- gives Crystal's bubble back and MAP CRYSTAL Crystal's tiles under the
-- Gleaming bar; A flies.  In Kanto with Indigo visited, Kanto's map.  The
-- wall's town map: the "Town Map" bar, the arrow, up walks the places, B
-- leaves.  Shots in SHOT_DIR (fly-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[fly] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[fly] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local exports = loader.exports.gleaming_pokegear
    if not ok(exports and exports.installed, "the mod is in") then return finish() end
    if not game.save then U.newGame(game) U.wait(60) end
    local world = game.world
    local data = game.data
    local FieldMoves = require("src.world.gen2.FieldMoves")
    local Mon = require("src.battle.gen2.Mon")
    local pidgeot = Mon.new(data, "PIDGEOT", 40, {})
    Mon.stampOT(game.save, pidgeot)
    game.save.party = { pidgeot }
    game.save.visitedSpawns = {}
    local johto = {}
    for i = 1, FieldMoves.KANTO_FLYPOINT - 1 do
      local row = FieldMoves.FLYPOINTS[i]
      -- Two left out, so the walk skips them.
      if row.spawn ~= "SPAWN_MAHOGANY" and row.spawn ~= "SPAWN_BLACKTHORN" then
        game.save.visitedSpawns[row.spawn] = true
        johto[#johto + 1] = row.spawn
      end
    end
    loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
    local opts = loader.modOptions.gleaming_pokegear
    local FlyMap = exports.FlyMap()

    local n = 0
    local function top() return game.stack:top() end
    local function drawnOnce()
      local want = exports.flyDrawn() + 1
      for _ = 1, 300 do
        if exports.flyDrawn() > want then return end
        U.wait(1)
      end
    end
    local function shot(what)
      n = n + 1
      U.wait(4)
      U.still(game, ("%s/fly-%d-%s.png"):format(out, n, what))
    end
    local function press(btn, wait)
      U.tap(game, btn)
      U.wait(wait or 6)
    end
    local function settle()
      for _ = 1, 600 do
        if not top() and world:acceptsMenuInput() then return true end
        U.wait(1)
      end
      return false
    end
    local function gearOpen()
      for _ = 1, 180 do
        local t = top()
        if t and t.screenId == "Gen2Pokegear" then return t end
        U.wait(1)
      end
    end

    -- ---------------------------------------------------------- Johto
    world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
    settle()
    ok(world:openFlyMap(pidgeot) ~= false, "Fly opens")
    local gear = gearOpen()
    if not ok(gear and gear.fly, "the Fly map is up") then return finish() end
    U.wait(20)
    drawnOnce()
    local v = gear.gleamingFlyView
    ok(v and v.kind == "fly", "the Fly bar")
    ok(v and v.name == "New Bark Town", "it opens on New Bark Town (%s)", v and v.name or "?")
    ok(v and v.count == ("1/%d"):format(#johto), "1/%d (%s)", #johto, v and tostring(v.count) or "?")
    ok(v and v.region == "Johto", "Johto at the right")
    ok(FlyMap.rings == #gear.fly, "a ring on each of the %d places (%s)", #gear.fly, tostring(FlyMap.rings))
    ok(FlyMap.artDrawn == true, "MAP GLEAMING: the map's own drawing")
    shot("new-bark")
    local names = {}
    for _ = 1, #johto do
      press("up")
      drawnOnce()
      names[#names + 1] = gear.gleamingFlyView.name
    end
    print("[fly] up walks: " .. table.concat(names, ", "))
    ok(names[#names] == "New Bark Town", "up walks round to New Bark (%s)", tostring(names[#names]))
    local seen = {}
    for _, name in ipairs(names) do seen[name] = true end
    ok(not seen["Mahogany Town"] and not seen["Blackthorn City"], "the places not visited are skipped")
    press("up") press("up") press("up")
    drawnOnce()
    ok(gear.gleamingFlyView.count == ("4/%d"):format(#johto), "the count follows (%s)", gear.gleamingFlyView.count)
    shot("johto-" .. gear.gleamingFlyView.name:lower():gsub("[^%w]+", "-"))
    press("down")
    drawnOnce()
    ok(gear.gleamingFlyView.count == ("3/%d"):format(#johto), "down goes back (%s)", gear.gleamingFlyView.count)
    -- MAP CRYSTAL: Crystal's tiles under the Gleaming bar.
    opts.map = "crystal"
    drawnOnce()
    ok(FlyMap.artDrawn == false, "MAP CRYSTAL: Crystal's tiles")
    shot("map-crystal")
    opts.map = "gleaming"
    -- FLY MAP CRYSTAL: Crystal's own screen.
    opts.fly = "crystal"
    local before = exports.flyDrawn()
    U.wait(20)
    ok(exports.flyDrawn() == before, "FLY MAP CRYSTAL: Crystal's screen")
    shot("fly-crystal")
    opts.fly = "gleaming"
    -- A flies to the place under the cursor.
    local spawn = gear:flyRow().spawn
    press("a", 10)
    for _ = 1, 900 do
      if not top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    ok(top() == nil or top().screenId ~= "Gen2Pokegear", "A: the map closes and flies (%s)", spawn)

    -- ---------------------------------------------------------- Kanto
    for i = FieldMoves.KANTO_FLYPOINT, #FieldMoves.FLYPOINTS do
      local row = FieldMoves.FLYPOINTS[i]
      if row.spawn ~= "SPAWN_FUCHSIA" then game.save.visitedSpawns[row.spawn] = true end
    end
    game.save.flags = game.save.flags or {}
    game.save.flags.HALL_OF_FAME = true
    world:warpToMapId("SAFFRON_CITY", 18, 24, "down")
    settle()
    world:openFlyMap(pidgeot)
    gear = gearOpen()
    if ok(gear and gear.fly, "Kanto's Fly map") then
      U.wait(20)
      drawnOnce()
      v = gear.gleamingFlyView
      ok(v.region == "Kanto", "Kanto at the right (%s)", v.region)
      ok(FlyMap.rings == #gear.fly, "Kanto's rings (%d)", FlyMap.rings or -1)
      shot("kanto")
      press("b", 10)
      settle()
    end

    -- ---------------------------------------------------------- the wall
    world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
    settle()
    require("src.ui.Screens").push(game, "Gen2Pokegear", {
      townMap = true,
      currentLandmark = game:currentLandmark(),
      onClose = function() end,
    })
    gear = gearOpen()
    if ok(gear and gear.townMap, "the wall's town map") then
      U.wait(20)
      drawnOnce()
      v = gear.gleamingFlyView
      ok(v.kind == "town" and v.name == "Goldenrod City", "Town Map bar on Goldenrod (%s)", v.name)
      ok(v.count == nil, "no count on the wall map")
      ok((FlyMap.rings or 0) > 0, "rings on the visited flypoints (%d)", FlyMap.rings or -1)
      shot("town-goldenrod")
      press("up")
      drawnOnce()
      ok(gear.gleamingFlyView.name ~= "Goldenrod City", "up walks the places (%s)", gear.gleamingFlyView.name)
      shot("town-up")
      press("b", 10)
      ok(top() ~= gear, "B leaves")
    end
    ok(FlyMap.failed == nil, "no drawing error (%s)", tostring(FlyMap.failed))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[fly] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
