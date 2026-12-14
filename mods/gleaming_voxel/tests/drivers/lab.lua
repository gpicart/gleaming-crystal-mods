-- Gleaming Voxel: Elm's lab bookcases and the 3 key, with Gmarc's Gen 2
-- Voxel Mod (never committed here: unpack its Release and pass the folder)
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_voxel" \
--     tools/driver.sh mods/gleaming_voxel/tests/drivers/lab.lua <gmarcs_gen2_voxel_mod folder>
--
-- In Elm's lab at the end of the aisle (5,7), with the 3D view at 35: the
-- lab's record carries this mod's name, the voxel mod has the deep
-- bookcase, the cells beside the player are bookcase (the game's own
-- collision, untouched); then 3 steps the view's angle and stays the same
-- key in a menu.  Shots in SHOT_DIR (voxel-lab-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[voxel] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[voxel] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.shot(game, ("%s/voxel-lab-%d-%s.png"):format(out, n, what))
  end

  local run = function()
    U.wait(60)
    local Pipelines = require("src.render.Pipelines")
    if not ok(Pipelines.get("voxel") ~= nil, "Gmarc's voxel mod is on") then return finish() end
    local world = game.world

    Pipelines.setLevel("voxel", 3)
    Pipelines.syncOptions(game.options or game.save.options)
    -- Past Elm's errand (scene 2, nothing runs), so no scene walks the player.
    world.mapScenes.ELMS_LAB = 2
    world:warpToMapId("ELMS_LAB", 5, 5, "down")
    U.wait(90)
    ok(world.map.id == "ELMS_LAB", "in Elm's lab (%s)", tostring(world.map.id))
    ok(world.map.def.tileset and game.data.gen2Tilesets[world.map.def.tileset].id == "GLEAMING_VOXEL_LAB",
      "the lab's tileset has this mod's name (%s)",
      tostring(world.map.def.tileset and game.data.gen2Tilesets[world.map.def.tileset].id))
    local voxel = game.mods.exports.gmarcs_gen2_voxel_mod
    local profile = voxel and voxel.profileExtensions and voxel.profileExtensions:current()
    local deep
    for _, a in ipairs(profile and profile.buildings and profile.buildings.GLEAMING_VOXEL_LAB or {}) do
      if a.id == "lab_bookcase" then
        for _, s in ipairs(a.surfaces) do if s.orientation == "vertical" then deep = s.depth end end
      end
    end
    ok(deep == 32, "the voxel mod has the bookcase two cells deep (%s)", tostring(deep))

    -- Down the aisle to its end: the bookcases on both sides, as in the game.
    for _ = 1, 2 do U.hold(game, "down", 6) U.wait(16) end
    ok(world.player.cellX == 5 and world.player.cellY == 7, "at the aisle's end (%s,%s)",
      world.player.cellX, world.player.cellY)
    U.wait(30)
    shot("aisle")
    U.hold(game, "right", 6) U.wait(16)
    U.hold(game, "right", 6) U.wait(16)
    ok(world.player.cellX == 5, "a bookcase to the right (%s,%s)", world.player.cellX, world.player.cellY)
    U.hold(game, "down", 6) U.wait(16)
    ok(world.player.cellY == 8, "and the floor starts a row down (%s,%s)", world.player.cellX, world.player.cellY)

    -- The 3 key: the next angle of the voxel mod's ladder.
    local before = Pipelines.level("voxel")
    game:keypressed("3")
    U.wait(30)
    local after = Pipelines.level("voxel")
    ok(after ~= before, "3 steps the 3D view (%s -> %s)", tostring(before), tostring(after))
    ok((game.options and game.options.tilt or 0) == 0, "TILT stays off")
    shot("after-3")
    game:keypressed("3")
    U.wait(30)
    ok(Pipelines.level("voxel") ~= after, "and again (%s -> %s)", tostring(after), tostring(Pipelines.level("voxel")))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[voxel] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
