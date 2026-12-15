-- Gleaming Voxel's overworld fixes in the real game, with Gmarc's Gen 2
-- Voxel Mod (never committed here: unpack its Release and pass the folder)
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_voxel" DRIVER_SPEED=1 \
--     tools/driver.sh mods/gleaming_voxel/tests/drivers/world3d.lua <gmarcs_gen2_voxel_mod folder>
--
-- In 3D (the voxel mod's first angle):
--   1. Fly from Route 29 to Cherrygrove: the game's own flight is drawn
--      into the 3D frame (World:drawFlyAnim runs while the player is up in
--      the air), then the landing.
--   2. DIG out of Union Cave: while step_dig has the player hidden, the 3D
--      scene is handed the people without the player.
--   3. Elm's house: the person at the table starts on a stool and stands
--      at the stool's top, the floor beside answers the floor.
--   4. Route 43 Gate's north door, both ways: on the door cell the player
--      stands at floor level, not on the wall.
--   5. CUT, in 2D and in 3D: a tree in Ilex Forest splits in two, the
--      grass on Route 29 blows away in four leaves (Crystal's
--      OWCutAnimation); the block is swapped and the world waits for the
--      32 frames, then goes on.
-- Shots in SHOT_DIR (world3d-<n>-<what>.png).  Stand-ins, all logged: a
-- Pidgeotto with FLY and DIG, the badges, the gate's toll scene passed.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local FieldMoves = require("src.world.gen2.FieldMoves")
local Permissions = require("src.world.gen2.Permissions")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[world3d] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function say(fmt, ...) print("[world3d] " .. fmt:format(...)) end
  local function finish()
    print("[world3d] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.still(game, ("%s/world3d-%d-%s.png"):format(out, n, what))
  end

  U.wait(60)
  local Pipelines = require("src.render.Pipelines")
  if not ok(Pipelines.get("voxel") ~= nil, "Gmarc's voxel mod is on") then return finish() end
  local voxel = game.mods.exports.gmarcs_gen2_voxel_mod
  local V = voxel and voxel.lib
  local Scene = V.require("VoxelScene")
  local world, data, save = game.world, game.data, game.save
  local function clear()
    for _ = 1, 80 do
      if not (world.textbox or world.choicebox or (world.vm and world.vm:running())) then break end
      U.tap(game, "b")
      U.wait(6)
    end
  end
  local function warp(id, x, y, facing)
    world:warpToMapId(id, x, y, facing or "down")
    U.wait(150)
    clear()
  end
  Pipelines.setLevel("voxel", 1)

  local mon = Mon.new(data, "PIDGEOTTO", 30)
  Mon.stampOT(save, mon)
  mon.moves = { { id = "FLY", pp = 15, maxPp = 15 }, { id = "DIG", pp = 10, maxPp = 10 },
    { id = "CUT", pp = 30, maxPp = 30 } }
  save.party = { mon }
  for _, badge in ipairs(FieldMoves.JOHTO_BADGES) do save.player.badges[badge] = true end
  say("stand-in: a Pidgeotto with FLY, DIG and CUT, and the Johto badges")

  -- 1. Fly.
  local flights = 0
  local drawFly = world.drawFlyAnim
  world.drawFlyAnim = function(self, ...)
    flights = flights + 1
    return drawFly(self, ...)
  end
  warp("CHERRYGROVE_CITY", 5, 5)
  warp("ROUTE_29", 50, 8)
  U.wait(30)
  world:flyTo("SPAWN_CHERRYGROVE", mon)
  for _ = 1, 400 do
    if world.flyAnim and (world.flyAnim.t or 0) > 30 then break end
    U.wait(1)
  end
  ok(world.flyAnim ~= nil, "the flight is up (t %s)", tostring(world.flyAnim and world.flyAnim.t))
  ok(flights > 0, "the game's flight is drawn into the 3D frame (%d frames)", flights)
  shot("fly-off")
  for _ = 1, 900 do
    if world.map.id == "CHERRYGROVE_CITY" and world.flyAnim and (world.flyAnim.t or 0) > 20 then break end
    U.wait(1)
  end
  if world.flyAnim then shot("fly-landing") end
  for _ = 1, 600 do
    if world.map.id == "CHERRYGROVE_CITY" and not world.flyAnim and not world.mapSetup then break end
    U.wait(1)
  end
  ok(world.map.id == "CHERRYGROVE_CITY", "landed in Cherrygrove (%s)", tostring(world.map.id))
  world.drawFlyAnim = drawFly

  -- 2. DIG.
  local Hidden = require("mods.gleaming_voxel.src.Hidden")
  -- The scene poses each person through Gen2.poseFor (the player with its
  -- third argument true): count the player's poses while it is hidden.
  local Gen2 = V.require("Gen2")
  local renderedWithPlayer
  local poseFor = Gen2.poseFor
  Gen2.poseFor = function(e, map, isPlayer, ...)
    if world.playerHidden then renderedWithPlayer = renderedWithPlayer or (isPlayer and true or false) end
    return poseFor(e, map, isPlayer, ...)
  end
  warp("UNION_CAVE_1F", 5, 19)
  world:runEscapeWarp("CHERRYGROVE_CITY", { x = 17, y = 7 })
  local hidden = false
  for _ = 1, 300 do
    U.wait(1)
    if world.playerHidden and renderedWithPlayer ~= nil then
      hidden = true
      break
    end
  end
  ok(hidden, "DIG hides the player (step_dig, hide_object)")
  ok(renderedWithPlayer == false, "the 3D scene is drawn without the hidden player")
  local v = Hidden.visible(world)
  ok(v ~= nil and #v == #world.entities - 1, "world.entities keeps everyone (%d)", #world.entities)
  shot("dig")
  Gen2.poseFor = poseFor
  for _ = 1, 400 do
    if world.map.id == "CHERRYGROVE_CITY" and not world.mapSetup and not world.playerHidden then break end
    U.wait(1)
  end
  clear()

  -- 3. Elm's house: the stool at the table.
  warp("ELMS_HOUSE", 5, 6, "up")
  local sitter
  for _, e in ipairs(world.entities) do
    if e ~= world.player and e.cellX == 5 and e.cellY == 4 then sitter = e end
  end
  ok(sitter ~= nil, "someone at the table's stool (5,4)")
  local seat = Scene.groundAt(world.map, 5, 4)
  ok(seat and seat >= 2 and seat <= 14, "the stool's cell answers the stool's top (%s)", tostring(seat))
  local floorH = Scene.groundAt(world.map, 5, 6)
  ok(floorH == 0, "the floor answers the floor (%s)", tostring(floorH))
  shot("stool")

  -- 4. Route 43 Gate's north door, both ways.
  world.mapScenes.ROUTE_43_GATE = 1
  say("stand-in: the gate's toll scene passed")
  local function walk(way, id, x, y, dir)
    warp(id, x, y, dir)
    local onDoor = {}
    local left = nil
    for i = 1, 30 do
      U.hold(game, dir, 4)
      local w = game.world
      local p = w.player
      local h = Scene.groundAt(w.map, p.cellX, p.cellY)
      say("%s %d: %s (%d,%d) ground %s", way, i, tostring(w.map.id), p.cellX, p.cellY, tostring(h))
      if w.map.id == "ROUTE_43_GATE" and p.cellY == 0 then
        onDoor[#onDoor + 1] = h
        if #onDoor == 1 then shot("door-" .. way) end
      end
      -- a few steps past the door's map change, then done
      if w.map.id ~= id then left = (left or 0) + 1 end
      if left and left > 6 then break end
    end
    return onDoor
  end
  for _, case in ipairs({ { "out", "ROUTE_43_GATE", 4, 2, "up" }, { "in", "ROUTE_43", 17, 29, "down" } }) do
    local onDoor = walk(case[1], case[2], case[3], case[4], case[5])
    ok(#onDoor > 0, "%s: the player stood on the door", case[1])
    local floor = true
    for _, h in ipairs(onDoor) do floor = floor and h == 0 end
    ok(floor, "%s: on the door at floor level (%s)", case[1], table.concat(onDoor, ","))
  end
  if world.map.id == "ROUTE_43_GATE" then
    local wall = Scene.groundAt(world.map, 1, 0)
    ok(type(wall) == "number" and wall > 0, "the wall beside the doors stays up (%s)", tostring(wall))
  end

  -- 5. CUT.
  local Cut = require("mods.gleaming_voxel.src.Cut")
  local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
  local function find(mapId, want)
    warp(mapId, 4, 4)
    local map = world.map
    for y = 1, map.heightCells - 2 do
      for x = 1, map.widthCells - 2 do
        local here = map:cellCollision(x, y)
        if map:isWalkable(x, y) and not Permissions.isWater(here) and not Permissions.isGrass(here) then
          for dir, d in pairs(DIRS) do
            if want(map:cellCollision(x + d[1], y + d[2])) and not FieldMoves.directionBlocked(here, dir) then
              return x, y, dir, x + d[1], y + d[2]
            end
          end
        end
      end
    end
  end
  local function cut(what, mapId, want, fromMenu)
    local x, y, dir, tx, ty = find(mapId, want)
    if not ok(x ~= nil, "%s: found in %s (%s,%s facing %s)", what, mapId, tostring(x), tostring(y), tostring(dir)) then
      return
    end
    for _, level in ipairs({ 0, 1 }) do
      warp(mapId, x, y, dir)
      if world.player.facing ~= dir then U.tap(game, dir) U.wait(20) end
      Pipelines.setLevel("voxel", level)
      U.wait(30)
      local before = Cut.played or 0
      if fromMenu then
        world:useFieldMove("CUT", mon)
      else
        U.tap(game, "a")
      end
      local seen
      for _ = 1, 400 do
        if world.gleamingCut then seen = world.gleamingCut.kind break end
        if world.choicebox then U.tap(game, "a") U.wait(8)
        elseif world.textbox then U.tap(game, "a") U.wait(8)
        else U.wait(1) end
      end
      local mode = level == 0 and "2d" or "3d"
      ok(seen ~= nil and (Cut.played or 0) == before + 1, "%s in %s: the animation plays (%s)", what, mode,
        tostring(seen))
      ok(world:busy(), "%s in %s: the world waits for it", what, mode)
      for _ = 1, 9 do U.wait(1) end
      shot(what:gsub(" ", "-") .. "-" .. mode)
      for _ = 1, 60 do
        if not world.gleamingCut then break end
        U.wait(1)
      end
      ok(world.gleamingCut == nil, "%s in %s: over after its frames", what, mode)
      ok(not want(world.map:cellCollision(tx, ty)), "%s in %s: cut", what, mode)
      clear()
    end
    Pipelines.setLevel("voxel", 1)
  end
  cut("cut tree", "ILEX_FOREST", Permissions.isCutTree, false)
  cut("cut grass", "ROUTE_29", Permissions.isGrass, true)

  Pipelines.setLevel("voxel", 0)
  finish()
end
