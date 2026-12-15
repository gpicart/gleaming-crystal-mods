-- Gleaming Voxel: a move's effects in front of the battle cards in 3D,
-- with Gmarc's Gen 2 Voxel Mod (never committed here: unpack its Release
-- and pass the folder)
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_voxel gleaming_moveset gleaming_split" DRIVER_SPEED=1 \
--     xvfb-run -a -s "-screen 0 1280x960x24" \
--     tools/driver.sh mods/gleaming_voxel/tests/drivers/fx3d.lua <gmarcs_gen2_voxel_mod folder>
--
-- A wild battle on Route 29 (Mew against Mew) in 3D: Calm Mind, Nasty Plot,
-- Gyro Ball and Flame Charge from the player's side.  The effects
-- billboard got this mod's pull on their frames, drawn without cast
-- shadows; a shot at the frame with the most sprites of each move in
-- SHOT_DIR (fx3d-<move>.png).  With DRIVER_MODS="gleaming_moveset gleaming_split" (no
-- Gleaming Voxel) it takes the same shots, the "before", and claims
-- nothing about the pull.
local U = require("tests.drivers.util")

local MOVES = { "CALM_MIND", "NASTY_PLOT", "GYRO_BALL", "FLAME_CHARGE" }

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[fx3d] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[fx3d] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    local Pipelines = require("src.render.Pipelines")
    local Mon = require("src.battle.gen2.Mon")
    if not ok(Pipelines.get("voxel") ~= nil, "Gmarc's voxel mod is on") then return finish() end
    local exports = game.mods.exports
    local FxCard = exports.gleaming_voxel and exports.gleaming_voxel.FxCard
    print("[fx3d] " .. (FxCard and "with Gleaming Voxel" or "without Gleaming Voxel (before)"))
    if not (game.save and game.world) then U.newGame(game) end
    local data, world = game.data, game.world
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(100)
    Pipelines.setLevel("voxel", 1)
    U.wait(60)

    local lead = Mon.new(data, "MEW", 60)
    lead.moves = { { id = "SPLASH", pp = 10, maxPp = 10 } }
    game.save.party = { lead }
    local foe = Mon.new(data, "MEW", 60, { wild = true })
    foe.moves = { { id = "SPLASH", pp = 40, maxPp = 40 } }
    world:startBattle({ wild = foe })
    local screen
    for _ = 1, 600 do
      local t = game.stack:top()
      if t and t.battle then screen = t break end
      U.wait(1)
    end
    if not ok(screen ~= nil, "a battle") then return finish() end
    for _ = 1, 900 do
      if screen.phase == "menu" then break end
      U.tap(game, "a") U.wait(2)
    end
    U.wait(30)
    ok(Pipelines.level("voxel") > 0, "the battle is in 3D (level %s)", tostring(Pipelines.level("voxel")))

    for _, id in ipairs(MOVES) do
      local pulls, ambient = FxCard and FxCard.pulls or 0, FxCard and FxCard.ambient or 0
      if ok(screen:animForMove(id, "player", 0), "%s has an animation", id) then
        local runner, n, best, bestN = screen.anim, 0, -1, 0
        while runner and screen.anim == runner and n < 1500 do
          local oam = runner.objects and runner.objects.oam or {}
          local count = 0
          for _ in pairs(oam) do count = count + 1 end
          if count > best then best, bestN = count, n end
          U.wait(1) n = n + 1
        end
        print(("[fx3d] %s %d frames, most sprites %d at frame %d"):format(id, n, best, bestN))
        screen.pendingAfterAnim = nil
        for _ = 1, 600 do if screen.anim == nil then break end U.wait(1) end
        U.wait(5)
        -- Again, stopped at the busiest frame, for the shot.
        screen:animForMove(id, "player", 0)
        local again = screen.anim
        for _ = 1, bestN do if screen.anim ~= again then break end U.wait(1) end
        U.still(game, ("%s/fx3d-%s.png"):format(out, id:lower()))
        for _ = 1, 1500 do if screen.anim ~= again then break end U.wait(1) end
        screen.pendingAfterAnim = nil
        for _ = 1, 600 do if screen.anim == nil then break end U.wait(1) end
        U.wait(5)
        if FxCard then
          ok(FxCard.pulls > pulls, "%s: the effects billboard pulled in front (%d draws)", id, FxCard.pulls - pulls)
          ok(FxCard.ambient > ambient, "%s: drawn without cast shadows (%d draws)", id, FxCard.ambient - ambient)
          ok((FxCard.extra or 0) > FxCard.MARGIN, "%s: the pull is past the margin (%.1f)", id, FxCard.extra or 0)
        end
      end
    end
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[fx3d] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
