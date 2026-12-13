-- Gleaming House PR 1 (docs/dev/house-plan.md) in the real game: the house
-- on Cherrygrove, the proof that a mod can change a Crystal map's blocks and
-- add a warp to it.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     TOWN_PHASE=1 tools/driver.sh mods/gleaming_house/tests/drivers/town.lua
--   ... then TOWN_PHASE=2 (a new boot: the house is still the player's)
--
-- Phase 1: the lot is drawn; the path is walked, the door is shut and
-- reads, the sign says FOR SALE; HOUSE off gives Crystal's pond back and on
-- puts the lot again; owned, the sign has the name and the door is a warp
-- (to a stand-in room: Cherrygrove's own speech house, until pull request
-- 2 brings the real one) and back out; a save is written.
-- Phase 2: CONTINUE, the house is owned, the door opens.
--
-- Shots in SHOT_DIR (town<phase>-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local phase = tonumber(os.getenv("TOWN_PHASE") or "1") or 1
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[town] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[town] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/town%d-%d-%s.png"):format(out, phase, shots, what))
  end
  local function idle(world)
    return not world:scriptRunning() and game.stack:top() == game.overworld
  end
  local function closeText(world)
    for _ = 1, 300 do
      if idle(world) then break end
      U.tap(game, "a") U.wait(6)
    end
    U.wait(20)
  end
  -- Read what the player faces; true when a script ran.  `seen` gets the
  -- text the box showed first.
  local function read(world)
    U.tap(game, "a")
    U.wait(30)
    local ran = world:scriptRunning()
    return ran
  end
  local function setOption(value)
    local ms = require("src.mods.ManagerState")
    local loader = game.mods
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_house = loader.modOptions.gleaming_house or {}
    loader.modOptions.gleaming_house.house = value
    loader.events:emit("mod.options_changed", { mod = "gleaming_house", key = "house", value = value })
    return ms
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.Town, "the mod is loaded") then return finish() end
  local Town = ex.Town
  local data = game.data
  local def = data.gen2Maps[Town.MAP]
  local function at(x, y) return def.blocks[y * def.width + x + 1] end
  -- The stand-in room for the door: a Crystal house of the same group, set
  -- before the save is loaded as the room's map will be.
  local spk = data.gen2Maps.CHERRYGROVE_GYM_SPEECH_HOUSE
  ex.room = { id = "CHERRYGROVE_GYM_SPEECH_HOUSE", group = spk.group, map = spk.map }
  if phase == 2 then
    game:showMainMenu()
    U.wait(60)
    U.tap(game, "a")
    U.wait(40)
    U.tap(game, "a")
    U.wait(240)
  elseif not game.save then
    U.newGame(game) U.wait(60)
  end
  local world = game.world

  if phase == 1 then
    ex.setOwned(false)
    world:warpToMapId(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y + 1, "up")
    U.wait(90)
    ok(at(18, 2) == Town.B.SIGN and at(17, 2) == Town.B.SAND, "the path and the sign are on the town")
    ok(at(18, 1) == Town.B.FRONT_R and at(17, 0) >= 128, "the house and its yard where the pond was")
    shot("for-sale")
    -- Up the path to the door.
    U.hold(game, "up", 20)
    U.wait(40)
    ok(world.map.id == Town.MAP and world.player.cellY == Town.OUTSIDE.y,
      "the path is walked up to the door (%d,%d)", world.player.cellX, world.player.cellY)
    U.hold(game, "up", 20)
    U.wait(60)
    ok(world.map.id == Town.MAP and world.player.cellY == Town.OUTSIDE.y,
      "the door is shut while for sale (%s %d,%d)", world.map.id, world.player.cellX, world.player.cellY)
    world.player.facing = "up"
    ok(read(world), "the door reads")
    shot("locked")
    closeText(world)
    -- The sign, from below.
    world:warpToMapId(Town.MAP, Town.SIGN_AT.x, Town.SIGN_AT.y + 1, "up")
    U.wait(60)
    ok(read(world), "the sign reads")
    U.wait(60)
    shot("sign-for-sale")
    closeText(world)

    -- HOUSE off: the pond.
    setOption(false)
    U.wait(30)
    ok(at(17, 0) == 0x58 and at(18, 0) == 0x59 and at(17, 1) == 0x64 and at(18, 2) == 0x05,
      "HOUSE off: Crystal's pond and trees")
    ok(#(def.bgEvents) == 4 and #(def.warps) == 5, "and Crystal's own signs and doors only")
    shot("off")
    setOption(true)
    U.wait(30)
    ok(at(18, 2) == Town.B.SIGN, "HOUSE on: the lot again")

    -- Owned.
    ex.setOwned(true)
    U.wait(30)
    ok(ex.owned(), "the house is the player's")
    ok(at(17, 1) == Town.B.FRONT_L, "the door is a door")
    world:warpToMapId(Town.MAP, Town.SIGN_AT.x, Town.SIGN_AT.y + 1, "up")
    U.wait(60)
    ok(read(world), "the sign reads")
    U.wait(60)
    shot("sign-owned")
    closeText(world)
    world:warpToMapId(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y, "up")
    U.wait(60)
    U.hold(game, "up", 20)
    U.wait(150)
    ok(world.map.id == "CHERRYGROVE_GYM_SPEECH_HOUSE", "the door leads in (%s)", tostring(world.map.id))
    world:warpToMapId(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y, "down")
    U.wait(60)
    ok(game:writeSave() == true, "a save written by the house")
  else
    ok(world.map and world.map.id == Town.MAP, "a new boot continues in Cherrygrove (%s)",
      tostring(world.map and world.map.id))
    ok(ex.owned(), "the house is still the player's")
    ok(at(17, 1) == Town.B.FRONT_L and Town.warpIndex(def) ~= nil, "its door is open")
    shot("continued")
    world:warpToMapId(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y, "up")
    U.wait(60)
    U.hold(game, "up", 20)
    U.wait(150)
    ok(world.map.id == "CHERRYGROVE_GYM_SPEECH_HOUSE", "the door leads in (%s)", tostring(world.map.id))
  end
  finish()
end
