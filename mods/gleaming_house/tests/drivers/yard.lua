-- Gleaming House PR 5 (docs/dev/house-plan.md) in the real game: the yard
-- behind the room's back door and its garden.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     YARD_PHASE=1 tools/driver.sh mods/gleaming_house/tests/drivers/yard.lua
--   ... then YARD_PHASE=2 (a new boot: continues in the yard)
--
-- Phase 1: the back door leads from the room into the yard and back; the
-- garden's tiles are drawn; a Berry planted (the plot sprouts), watered
-- with the Squirtbottle, ripe the next day (a tree) and picked; the
-- gardener, once hired, picks what is ripe and plants it again; GARDEN
-- opens four more plots; the pen's sign reads; a save in the yard.
-- Phase 2: CONTINUE in the yard, back into the room.
--
-- Shots in SHOT_DIR (yard<phase>-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local phase = tonumber(os.getenv("YARD_PHASE") or "1") or 1
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[yard] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[yard] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/yard%d-%d-%s.png"):format(out, phase, shots, what))
  end
  local world
  local function idle()
    return not world:scriptRunning() and game.stack:top() == game.overworld
  end
  -- Press A through a script until it ends; a picture on the first box.
  local function through(onShot, button)
    for i = 1, 400 do
      if idle() then break end
      if i == 3 and onShot then shot(onShot) end
      U.tap(game, button or "a") U.wait(6)
    end
    U.wait(20)
  end
  local function at(map, x, y, facing)
    world:warpToMapId(map, x, y, facing)
    U.wait(90)
  end
  local function blockAt(x, y)
    local map = world.map
    return map.blocks[y * map.width + x + 1]
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.Yard, "the mod is loaded") then return finish() end
  local Room, Yard, Garden, Tiles = ex.Room, ex.Yard, ex.Garden, ex.GardenTiles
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
  local store = ex.store()
  ok(ex.yard ~= nil, "the yard is registered")
  ok(world:mapIdByGroupMap(Yard.GROUP, Yard.MAP) == Yard.ID, "the yard is found by its group and number")

  if phase == 1 then
    ex.setOwned(true)
    local ts = data.gen2Tilesets[Yard.TILESET]
    ok(Tiles.installed(ts), "the garden's tiles have their palettes")
    -- Through the back door.
    at(Room.ID, Room.BACK_DOOR.x, Room.BACK_DOOR.y + 1, "up")
    shot("room-back-door")
    U.hold(game, "up", 20)
    U.wait(150)
    ok(world.map.id == Yard.ID, "the back door leads into the yard (%s)", world.map.id)
    local p = world.player
    ok(p.cellX == Yard.DOOR.x and p.cellY >= Yard.DOOR.y, "at the house's back door (%d,%d)", p.cellX, p.cellY)
    U.wait(30)
    shot("in")
    -- The pen's sign.
    at(Yard.ID, Yard.PEN_SIGN.x, Yard.PEN_SIGN.y - 1, "down")
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "the pen's sign reads")
    through("pen-sign", "b")
    -- Plant a Berry in plot 1, from the walkway below it.
    local inv = game.save.inventory
    inv.BERRY, inv.MINT_BERRY = 2, 1
    local c1 = Yard.PLOTS[1]
    local bx, by = Yard.plotBlock(1)
    local soilBlock = blockAt(bx, by)
    at(Yard.ID, c1.x, c1.y + 1, "up")
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "plot 1 reads")
    U.wait(60)
    shot("plant-ask")
    U.tap(game, "a") U.wait(60)
    shot("plant-list")
    through("planted")
    local p1 = Garden.plot(store, 1)
    ok(p1 and p1.item == "BERRY", "a BERRY planted in plot 1 (%s)", tostring(p1 and p1.item))
    ok((inv.BERRY or 0) == 1, "one taken from the PACK (%s left)", tostring(inv.BERRY))
    ok(blockAt(bx, by) ~= soilBlock, "the plot sprouts on the map (%s -> %s)", tostring(soilBlock),
      tostring(blockAt(bx, by)))
    shot("sprout")
    -- Water it.
    inv.SQUIRTBOTTLE = 1
    U.tap(game, "a") U.wait(30)
    through("water")
    ok(Garden.plot(store, 1).watered, "watered with the SQUIRTBOTTLE")
    -- The next day: ripe, a tree.
    local plots = store:get(Garden.KEY)
    plots["1"].day = ex.today() - 1
    store:set(Garden.KEY, plots)
    at(Yard.ID, c1.x, c1.y + 1, "up")
    ok(blockAt(bx, by) == Yard.fieldBlock(ts, true, "tree"), "ripe the next day: a tree on the map")
    shot("ripe")
    local before = inv.BERRY or 0
    U.tap(game, "a") U.wait(30)
    through("picked")
    local got = (inv.BERRY or 0) - before
    ok(got >= Garden.MIN + 1 and got <= Garden.MAX + 1, "picked %d BERRIES (watered: one more)", got)
    ok(Garden.plot(store, 1) == nil, "the plot is empty again")
    ok(blockAt(bx, by) == Yard.fieldBlock(ts, true, "soil"), "and soil on the map")
    -- The gardener: plot 5 ripe, hired, talked to; YES plants it again.
    inv.MINT_BERRY = 1
    Garden.plant(store, 5, "MINT_BERRY", ex.today() - 1)
    ex.markUpgrade("gardener", true)
    at(Yard.ID, Yard.GARDENER.x + 1, Yard.GARDENER.y, "left")
    local found = false
    for _, npc in ipairs(world.npcs or {}) do
      if npc.def and npc.def.scriptKey == Yard.SCRIPT_GARDENER then found = true end
    end
    ok(found, "the gardener is in the yard once hired")
    shot("gardener")
    U.tap(game, "a") U.wait(30)
    through("gardener-talk")
    local p5 = Garden.plot(store, 5)
    ok((inv.MINT_BERRY or 0) >= Garden.MIN, "he picked the MINT BERRIES (%s held)", tostring(inv.MINT_BERRY))
    ok(p5 and p5.item == "MINT_BERRY" and p5.day == ex.today(), "and planted one again today")
    -- GARDEN: four more plots.
    local nine = Yard.PLOTS[9]
    local before9 = #(world.map.def and world.map.def.bgEvents or {})
    ex.markUpgrade("garden", true)
    at(Yard.ID, nine.x, nine.y + 1, "up")
    local x9, y9 = Yard.plotBlock(9)
    ok(blockAt(x9, y9) == Yard.fieldBlock(ts, true, "soil"), "GARDEN: plot 9 is soil")
    U.tap(game, "a") U.wait(30)
    ok(world:scriptRunning(), "and reads (bg events %d before)", before9)
    through("garden-9", "b")
    shot("garden")
    -- Back into the room.
    at(Yard.ID, Yard.DOOR.x, Yard.DOOR.y + 1, "up")
    U.hold(game, "up", 20)
    U.wait(150)
    ok(world.map.id == Room.ID, "the yard's door leads back into the room (%s)", world.map.id)
    ok(world.player.cellX == Room.BACK_DOOR.x, "at the back door (%d,%d)", world.player.cellX, world.player.cellY)
    -- A save in the yard.
    at(Yard.ID, 12, 9, "down")
    ok(game:writeSave() == true, "a save written in the yard")
  else
    ok(world.map and world.map.id == Yard.ID, "a new boot continues in the yard (%s)",
      tostring(world.map and world.map.id))
    U.wait(60)
    shot("continued")
    local p5 = Garden.plot(store, 5)
    ok(p5 and p5.item == "MINT_BERRY", "the garden is saved (plot 5: %s)", tostring(p5 and p5.item))
    at(Yard.ID, Yard.DOOR.x, Yard.DOOR.y + 1, "up")
    U.hold(game, "up", 20)
    U.wait(150)
    ok(world.map.id == Room.ID, "and back into the room (%s)", world.map.id)
  end
  finish()
end
