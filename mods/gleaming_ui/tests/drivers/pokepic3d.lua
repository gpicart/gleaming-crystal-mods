-- Gleaming UI in the real game: the starter's picture in Elm's lab over the
-- 3D frame of Gmarc's Gen 2 Voxel Mod (src/Voxel3d.lua).  Crystal from the
-- player's own ROM, the voxel mod beside the mods (another author's mod,
-- unpacked from its own Release, never committed here).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_ui \
--     tools/driver.sh mods/gleaming_ui/tests/drivers/pokepic3d.lua <voxel mod folder>
--
-- Elm's intro, then the player picks the Cyndaquil ball in 3D: the pokepic
-- window is up and drawn over the voxel frame.  Shot in SHOT_DIR
-- (pokepic3d-1-starter.png).
local U = require("tests.drivers.util")
local Pipelines = require("src.render.Pipelines")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[pokepic3d] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[pokepic3d] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local voxel = loader and loader.mods and loader.mods.gmarcs_gen2_voxel_mod
  if not ok(voxel ~= nil and voxel.state == "loaded", "the voxel mod is installed (%s)",
    tostring(voxel and voxel.state)) then
    return finish()
  end
  local entry = loader.mods.gleaming_ui
  ok(entry ~= nil and entry.state == "loaded", "gleaming_ui loaded")
  local Voxel3d = require("mods.gleaming_ui.src.Voxel3d")
  local world = game.world
  world:warpToMapId("ELMS_LAB", 4, 11, "up")
  U.wait(30)
  Pipelines.setLevel("voxel", 1)
  U.wait(60)
  ok(Voxel3d.state.frames > 0, "3D frames go through the overlay pass (%d)", Voxel3d.state.frames)

  -- Elm's intro, to the table.
  for _ = 1, 800 do
    U.tap(game, "a")
    U.wait(6)
    if (world.mapScenes.ELMS_LAB or 0) == 1 and not world:scriptRunning() then break end
  end
  U.wait(20)
  ok((world.mapScenes.ELMS_LAB or 0) == 1, "Elm's intro is over")
  for _ = 1, 6 - world.player.cellX do U.hold(game, "right", 10) U.wait(10) end
  for _ = 1, world.player.cellY - 4 do U.hold(game, "up", 10) U.wait(10) end
  U.tap(game, "up")
  U.wait(10)

  -- The ball: the window comes up with Cyndaquil.
  local seen = false
  for _ = 1, 200 do
    U.tap(game, "a")
    for _ = 1, 30 do
      U.wait(1)
      if world.pokePic then seen = true break end
    end
    if seen then break end
  end
  ok(seen and world.pokePicName == "CYNDAQUIL", "the ball's script opens the pokepic (%s)", tostring(world.pokePicName))
  local before = Voxel3d.state.pokepicFrames
  U.wait(15)
  ok(Voxel3d.state.pokepicFrames > before, "the window is drawn over the 3D frame (%d frames)",
    Voxel3d.state.pokepicFrames - before)
  ok(Voxel3d.state.error == nil, "with no error (%s)", tostring(Voxel3d.state.error))
  U.shot(game, out .. "/pokepic3d-1-starter.png")
  U.wait(5)
  finish()
end
