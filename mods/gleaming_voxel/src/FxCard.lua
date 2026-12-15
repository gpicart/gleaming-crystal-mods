-- Gleaming Voxel: a move's effects in front of the Pokemon's cards in a
-- 3D battle (Gmarc's Gen 2 Voxel Mod), and not darkened by their shadows.
--
-- The voxel mod stands every move object on one billboard at the arena's
-- midpoint (BattleScene.fxCard), depth-tested like the rest of the scene.
-- The player's card stands nearer the camera than that midpoint, so it
-- covers what a move draws over the player's Pokemon: Calm Mind's rings,
-- Nasty Plot's marks, Gyro Ball's ring, Flame Charge's flames.  This pulls
-- that billboard toward the eye (Voxel3D.draw's camera-ward pull moves each
-- vertex along its own ray, so nothing moves on the screen) by the gap to
-- the nearer card plus a margin: the effects sit in front of both cards and
-- still behind a tree or a ledge between the camera and the arena.  The
-- billboard is drawn through Voxel3D.drawAmbient, without the sun's cast
-- shadows (the hour's light still applies): the player's card casts its
-- shadow across the midpoint, and effects in it came out dark.
--
-- Ported from the Gleaming cartridge (cart/runtime/compat/VoxelBattle.lua,
-- installFx and fxPull).  Love-free: the pull is plain arithmetic, and the
-- wraps only touch the voxel mod's own tables.
local FxCard = {}

-- World units in front of the nearer card, past the exact gap.
FxCard.MARGIN = 8

-- What the battle frames did (read by tests and the driver).
FxCard.model = nil   -- the billboard's matrix this frame
FxCard.extra = nil   -- its pull, on top of the mod's own
FxCard.pulls = 0     -- billboard draws that got the pull
FxCard.ambient = 0   -- of those, drawn without cast shadows

local function distance(eye, x, y, z)
  local dx, dy, dz = x - eye[1], y - eye[2], z - eye[3]
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- The pull for the effects billboard: `base` (the mod's own) plus the gap
-- along the steepest ray onto the nearer card, the one to its feet, plus
-- MARGIN.  Both cards and the billboard stand upright, square to the eye's
-- bearing on the midpoint, so along that ray the card is `t` away and the
-- billboard t * dMid / dNear (dMid, dNear: how far the two planes stand
-- from the eye); pulling by t * (dMid / dNear - 1) puts the billboard in
-- front of every point of that card, for a low or a raised camera.
-- `eye` = {x, y, z}; `arena.player` / `arena.enemy` = {x, z}; `groundY`
-- the ground's height.
function FxCard.pull(eye, arena, groundY, base)
  base = base or 0
  if type(eye) ~= "table" or not (type(arena) == "table" and arena.player and arena.enemy) then
    return base
  end
  local P, E = arena.player, arena.enemy
  local mx, mz = (P[1] + E[1]) / 2, (P[2] + E[2]) / 2
  local nx, nz = eye[1] - mx, eye[3] - mz
  local dMid = math.sqrt(nx * nx + nz * nz)
  if dMid < 1e-6 then return base + FxCard.MARGIN end
  nx, nz = nx / dMid, nz / dMid
  local function plane(c) return (eye[1] - c[1]) * nx + (eye[3] - c[2]) * nz end
  local near = plane(P) <= plane(E) and P or E
  local dNear = plane(near)
  local extra = 0
  if dNear > 1e-6 and dMid > dNear then
    extra = distance(eye, near[1], groundY or 0, near[2]) * (dMid / dNear - 1)
  end
  return base + extra + FxCard.MARGIN
end

-- Wraps the mod's BattleScene.fxCard (notes the billboard's matrix and its
-- pull) and Voxel3D.draw (the draw of that matrix gets the pull, through
-- drawAmbient when the mod has it).  `V` is the voxel mod's lib (its
-- exports.lib, with V.require).  Returns true when installed, or false and
-- why; on false the battle is left as the voxel mod draws it.
function FxCard.install(V, Patch)
  if type(V) ~= "table" or type(V.require) ~= "function" then return false, "no voxel lib" end
  local okS, Scene = pcall(V.require, "BattleScene")
  local okV, Voxel3D = pcall(V.require, "Voxel3D")
  if not (okS and okV and type(Scene) == "table" and type(Voxel3D) == "table"
      and type(Scene.fxCard) == "function" and type(Voxel3D.draw) == "function") then
    return false, "the voxel mod has no BattleScene.fxCard / Voxel3D.draw"
  end

  local fresh = Patch.wrap(Scene, "fxCard", "gleaming_voxel.fxCard", function(original, arena, groundY, ...)
    local model = original(arena, groundY, ...)
    FxCard.model = model
    local ok, pull = pcall(FxCard.pull, Voxel3D.eye, arena, groundY, 0)
    FxCard.extra = ok and pull or nil
    return model
  end)
  if not fresh then return false, "already installed" end

  -- drawAmbient calls back into Voxel3D.draw (this wrap) without the pull
  -- it was given: `ambient` carries it across that call.
  local ambient = nil
  Patch.wrap(Voxel3D, "draw", "gleaming_voxel.fxDraw", function(original, mesh, texture, model, pull, ...)
    if model ~= nil and model == FxCard.model and FxCard.extra then
      if not ambient and type(Voxel3D.drawAmbient) == "function" then
        ambient = { pull = pull or 0 }
        local ok, err = pcall(Voxel3D.drawAmbient, mesh, texture, model)
        local done = ambient.done
        ambient = nil
        if not ok then error(err, 0) end
        if done then
          FxCard.ambient = FxCard.ambient + 1
          return
        end
      end
      pull = (ambient and ambient.pull or pull or 0) + FxCard.extra
      if ambient then ambient.done = true end
      FxCard.pulls = FxCard.pulls + 1
    end
    return original(mesh, texture, model, pull, ...)
  end)
  return true
end

return FxCard
