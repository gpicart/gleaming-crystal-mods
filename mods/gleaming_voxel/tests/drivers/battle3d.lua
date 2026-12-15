-- Gleaming Voxel: the 3D battle fixes, with Gmarc's Gen 2 Voxel Mod (never
-- committed here: unpack its Release and pass the folder)
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_SPEED=1 \
--     xvfb-run -a -s "-screen 0 1280x960x24" \
--     tools/driver.sh mods/gleaming_voxel/tests/drivers/battle3d.lua <gmarcs_gen2_voxel_mod folder>
--
-- With DRIVER_MODS leaving gleaming_voxel out, the same run takes the
-- "before" shots and checks nothing.
--
--   * Surf from the player's side on Route 29: the water is drawn under the
--     crest while the wave is up (shots surf-<n>).
--   * BLACK/WHITE sprites: a Lugia against a Vaporeon.  The Black/White
--     pack comes from the player's own Black/White ROM and is not in this
--     repository: BW_DIR names a folder with one frame per Pokemon,
--     249.png and 134.png (any Black/White frame of theirs, as big as the
--     pack's), served by a stand-in provider registered the way the voxel
--     mod takes one.  Without BW_DIR this part is skipped.  Lugia stands at
--     its true height, moved to the wide anchor, on a sharp canvas.
--   * The arena on slopes: Route 33, Route 4 and Mahogany Town, from a cell
--     where the voxel mod's own pick is not level; the pick is level (at the
--     player's height when the map has such a patch) the mod's own way
--     round, and every walkable cell of those maps gets a level arena
--     (shots arena-<map>).
-- Shots in SHOT_DIR (battle3d-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Pipelines = require("src.render.Pipelines")

local SPOTS = {
  { "ROUTE_33", 10, 2 },
  { "ROUTE_4", 3, 12 },
  { "MAHOGANY_TOWN", 11, 14 },
}

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local after = game.mods.exports.gleaming_voxel ~= nil
  local function ok(cond, fmt, ...)
    if not after then print("[battle3d] (before) " .. fmt:format(...)) return cond end
    if not cond then fails = fails + 1 end
    print("[battle3d] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[battle3d] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. (after and "" or " (before: no claims)") .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(what)
    U.still(game, ("%s/battle3d-%s-%s.png"):format(out, after and "after" or "before", what))
  end

  local run = function()
    U.wait(60)
    if not (game.save and game.world) then U.newGame(game) end
    local voxel = game.mods.exports.gmarcs_gen2_voxel_mod
    if not ok(voxel and voxel.lib, "Gmarc's voxel mod is on") then return finish() end
    local V = voxel.lib
    local mine = game.mods.exports.gleaming_voxel or {}
    local data, world = game.data, game.world

    local function battle(lead, foe, map, x, y)
      world:warpToMapId(map, x, y, "down")
      U.wait(100)
      Pipelines.setLevel("voxel", 1)
      U.wait(60)
      game.save.party = { lead }
      world:startBattle({ wild = foe })
      local screen
      for _ = 1, 600 do
        local t = game.stack:top()
        if t and t.battle then screen = t break end
        U.wait(1)
      end
      for _ = 1, 900 do
        if screen.phase == "menu" then break end
        U.tap(game, "a") U.wait(2)
      end
      U.wait(60)
      return screen
    end
    local function leave(screen)
      screen.battle:endBattle("run")
      for _ = 1, 300 do
        if not (game.stack:top() or {}).battle then break end
        U.tap(game, "a") U.wait(2)
      end
      U.wait(30)
    end
    local function mon(species, level, move, wild)
      local m = Mon.new(data, species, level, wild and { wild = true } or nil)
      m.moves = { { id = move, pp = 40, maxPp = 40 } }
      return m
    end

    -- Surf.
    local screen = battle(mon("LAPRAS", 50, "SURF"), mon("PIDGEY", 5, "SPLASH", true), "ROUTE_29", 50, 8)
    local before = mine.SurfWater and mine.SurfWater.state.frames or 0
    if ok(screen:animForMove("SURF", "player", 0), "Surf has an animation") then
      local runner, n, k = screen.anim, 0, 0
      while runner and screen.anim == runner and n < 600 do
        if n == 30 or n == 60 or n == 150 then k = k + 1 shot("surf-" .. k) end
        U.wait(1) n = n + 1
      end
      screen.pendingAfterAnim = nil
      for _ = 1, 600 do if screen.anim == nil then break end U.wait(1) end
    end
    ok(mine.SurfWater and mine.SurfWater.state.frames > before, "the water was drawn under the crest (%d frames)",
      mine.SurfWater and mine.SurfWater.state.frames - before or 0)
    leave(screen)

    -- BLACK/WHITE sprites.
    local dir = os.getenv("BW_DIR")
    if dir then
      local frames = {}
      for _, dex in ipairs({ 249, 134 }) do
        local f = io.open(dir .. "/" .. dex .. ".png", "rb")
        if f then
          local bytes = f:read("*a")
          f:close()
          local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(bytes, dex .. ".png")))
          frames[dex] = { image = img, width = img:getWidth(), height = img:getHeight() }
        end
      end
      ok(frames[249] and frames[134], "Lugia's and Vaporeon's frames in BW_DIR")
      voxel.registerBattleSpriteProvider("gen5_bw", "BLACK/WHITE", {
        apiVersion = 2, capabilities = { contract = "national-dex-battle-sprites" },
        frame = function(req) return frames[req.dex] end,
        status = function() return { ready = true } end,
      })
      local Sprites = V.require("BattleSprites")
      Sprites.setting:setValue("gen5_bw", game)
      screen = battle(mon("VAPOREON", 50, "SPLASH"), mon("LUGIA", 50, "SPLASH", true), "ROUTE_29", 50, 8)
      shot("bw-lugia")
      local F = mine.Frames
      local at = F and F.trueAnchor.enemy
      ok(at and at[1] == 80 and at[2] == 112, "Lugia's feet moved to the wide anchor (%s)",
        at and (at[1] .. "," .. at[2]) or "none")
      local lw, lh = frames[249] and frames[249].width, frames[249] and frames[249].height
      local cw = F and lw and F.sharpSize(lw, lh)
      ok(F and F.sharpLast.enemy and cw and F.sharpLast.enemy:match("^(%d+)x") == tostring(cw),
        "Lugia drawn one to one on a %s canvas", F and tostring(F.sharpLast.enemy) or "-")
      ok(F and math.abs(F.frameScale(lw, lh) - 56 / lh) < 1e-9, "fitted by its height: %.2f, not the mod's %.2f",
        F and F.frameScale(lw, lh) or 0, math.min(1, 56 / lw, 56 / lh))
      leave(screen)
      Sprites.setting:setValue("native", game)
    else
      print("[battle3d] no BW_DIR: the Black/White part is skipped")
    end

    -- The arena on slopes.
    local Arena, BA = mine.Arena, V.require("BattleArena")
    for _, spot in ipairs(SPOTS) do
      local id, x, y = spot[1], spot[2], spot[3]
      screen = battle(mon("VAPOREON", 50, "SPLASH"), mon("PIDGEY", 5, "SPLASH", true), id, x, y)
      shot("arena-" .. id:lower())
      leave(screen)
      if Arena then
        local map = world.map
        local px, py = world.player.cellX, world.player.cellY
        local function h(m, cx, cy) return Arena.cellHeight(V, m, cx, cy) end
        local a = BA.find(map, px, py, false)
        local lv = a and Arena.level(a.map or map, a, h)
        ok(lv ~= nil, "%s from %d,%d (height %s): the arena %s,%s is level, at %s", id, px, py,
          tostring(h(map, px, py)), a and a.x or "-", a and a.y or "-", tostring(lv))
        ok(a and (a.turn or 0) == 0, "the mod's own way round (turn %s)", a and tostring(a.turn) or "-")
        local starts, flat = 0, 0
        for cy = 0, map.heightCells - 1, 2 do
          for cx = 0, map.widthCells - 1, 2 do
            if map:isWalkableCell(cx, cy) then
              local b = BA.find(map, cx, cy, false)
              if b then
                starts = starts + 1
                if Arena.level(b.map or map, b, h) ~= nil then flat = flat + 1 end
              end
            end
          end
        end
        ok(starts > 0 and flat == starts, "%s: every start gets a level arena (%d of %d)", id, flat, starts)
      end
    end
    finish()
  end

  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[battle3d] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
