-- Gleaming House PR 2 (docs/dev/house-plan.md) in the real game: the room
-- behind the door in Cherrygrove.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     ROOM_PHASE=1 tools/driver.sh mods/gleaming_house/tests/drivers/room.lua
--   ... then ROOM_PHASE=2 (a new boot: continues in the room)
--   (DRIVER_MODS="gleaming_clock gleaming_house" for the bed's clock)
--
-- Phase 1: owned, the door leads into the room onto the rug; the bed heals
-- (and with Gleaming Clock asks "Sleep until..."); the table and the shut
-- stairs read; the PC opens; the rug leads out to the door; a save in the
-- room.  Phase 2: CONTINUE in the room, out again.
--
-- Shots in SHOT_DIR (room<phase>-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local phase = tonumber(os.getenv("ROOM_PHASE") or "1") or 1
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[room] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[room] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/room%d-%d-%s.png"):format(out, phase, shots, what))
  end
  local world
  local function idle()
    return not world:scriptRunning() and game.stack:top() == game.overworld
  end
  -- Press A through a script until it ends; `onShot` takes a picture on
  -- the first box.
  local function through(onShot)
    for i = 1, 400 do
      if idle() then break end
      if i == 1 and onShot then shot(onShot) end
      U.tap(game, "a") U.wait(6)
    end
    U.wait(20)
  end
  -- A menu's rows hold this label somewhere.
  local function has(t, label, depth)
    depth = depth or 0
    if type(t) == "string" then return t:find(label, 1, true) ~= nil end
    if type(t) ~= "table" or depth > 4 then return false end
    for _, v in pairs(t) do if has(v, label, depth + 1) then return true end end
    return false
  end
  local function at(map, x, y, facing)
    world:warpToMapId(map, x, y, facing)
    U.wait(90)
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.Room, "the mod is loaded") then return finish() end
  local Town, Room = ex.Town, ex.Room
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
  world = game.world
  local data = game.data
  ok(world:mapIdByGroupMap(Room.GROUP, Room.MAP) == Room.ID, "the room is found by its group and number")

  if phase == 1 then
    local Mon = require("src.battle.gen2.Mon")
    local lead = Mon.new(data, "CYNDAQUIL", 20, {})
    Mon.stampOT(game.save, lead)
    game.save.party = { lead }
    ex.setOwned(true)
    at(Town.MAP, Town.OUTSIDE.x, Town.OUTSIDE.y, "up")
    U.hold(game, "up", 20)
    U.wait(150)
    ok(world.map.id == Room.ID, "the door leads into the room (%s)", world.map.id)
    local p = world.player
    ok(p.cellY == Room.DOOR[1].y and (p.cellX == Room.DOOR[1].x or p.cellX == Room.DOOR[2].x),
      "onto the rug (%d,%d)", p.cellX, p.cellY)
    U.wait(60)
    shot("in")
    -- The bed, from the cell to its right.
    game.save.party[1].hp = 1
    at(Room.ID, Room.BED[1].x + 1, Room.BED[1].y, "left")
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "the bed reads")
    shot("bed")
    local clock = game.mods.exports.gleaming_clock ~= nil
    local asked = false
    for _ = 1, 400 do
      if idle() then break end
      local top = game.stack:top()
      if top and top ~= game.overworld and has(top.header, "MORNING") and not asked then
        asked = true
        shot("bed-clock")
        U.tap(game, "b") U.wait(10)
      else
        U.tap(game, "a") U.wait(6)
      end
    end
    U.wait(20)
    if clock then ok(asked, "with Gleaming Clock the bed then asks \"Sleep until...\"") end
    ok(game.save.party[1].hp == game.save.party[1].maxHp, "the bed heals (%s/%s)",
      tostring(game.save.party[1].hp), tostring(game.save.party[1].maxHp))
    -- The table, from below.
    at(Room.ID, Room.TABLE[3].x, Room.TABLE[3].y + 1, "up")
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "the table reads")
    -- The menu's first row, DECORATE, opens the mode (pull request 4), B leaves it.
    local decorating = false
    for _ = 1, 60 do
      local top = game.stack:top()
      if top and top.screenId == "GleamingHouseDecor" then
        decorating = true
        shot("table")
        top:press("b")
        U.wait(20)
      elseif idle() then
        break
      else
        U.tap(game, "a") U.wait(8)
      end
    end
    ok(decorating and idle(), "the table's DECORATE opens the decorating mode, B leaves it")
    -- The stairs are shut.
    at(Room.ID, Room.STAIRS.x, Room.STAIRS.y + 1, "up")
    U.hold(game, "up", 20)
    U.wait(60)
    ok(world.map.id == Room.ID and world.player.cellY == Room.STAIRS.y + 1, "the stairs are shut (%d,%d)",
      world.player.cellX, world.player.cellY)
    world.player.facing = "up"
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "the stairs read")
    through("stairs")
    -- The PC.
    at(Room.ID, Room.PC.x, Room.PC.y + 1, "up")
    U.tap(game, "a") U.wait(60)
    local opened = false
    for _ = 1, 60 do
      local top = game.stack:top()
      if top and top ~= game.overworld then opened = true break end
      U.tap(game, "a") U.wait(10)
    end
    ok(opened, "the PC opens (%s)", tostring(game.stack:top() and game.stack:top().screenId))
    shot("pc")
    for _ = 1, 60 do
      if idle() then break end
      U.tap(game, "b") U.wait(10)
    end
    U.wait(30)
    -- Out on the rug, with HOUSE turned off while inside: the house stays
    -- until the player is out.
    local function setHouse(v)
      local loader = game.mods
      loader.modOptions = loader.modOptions or {}
      loader.modOptions.gleaming_house = loader.modOptions.gleaming_house or {}
      loader.modOptions.gleaming_house.house = v
      loader.events:emit("mod.options_changed", { mod = "gleaming_house", key = "house", value = v })
    end
    at(Room.ID, Room.DOOR[1].x, Room.DOOR[1].y - 1, "down")
    setHouse(false)
    U.wait(10)
    U.hold(game, "down", 40)
    U.wait(150)
    ok(world.map.id == Town.MAP, "the rug leads out (%s)", world.map.id)
    ok(world.player.cellX == Town.DOOR.x and world.player.cellY >= Town.DOOR.y,
      "at the house's door (%d,%d), HOUSE off or not", world.player.cellX, world.player.cellY)
    shot("out")
    setHouse(true)
    -- In again and save.
    at(Room.ID, 7, 4, "down")
    ok(game:writeSave() == true, "a save written in the room")
  else
    ok(world.map and world.map.id == Room.ID, "a new boot continues in the room (%s)",
      tostring(world.map and world.map.id))
    U.wait(60)
    shot("continued")
    at(Room.ID, Room.DOOR[2].x, Room.DOOR[2].y - 1, "down")
    U.hold(game, "down", 40)
    U.wait(150)
    ok(world.map.id == Town.MAP, "and out to Cherrygrove (%s)", world.map.id)
  end
  finish()
end
