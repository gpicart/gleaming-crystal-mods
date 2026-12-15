-- Fly's bird and leaves in 3D (FlyFromAnim / FlyToAnim).
--
-- The game draws them through World:drawFlyAnim, but the voxel mod's 3D
-- frame never calls it: its Gen2.worldCtx hands the pipeline a drawFx that
-- only draws the emote bubble, while its scene leaves the player out for as
-- long as world.flyAnim is up.  So in 3D the player vanished and nothing
-- flew.  The wrap of Gen2.worldCtx makes drawFx also draw the flight: the
-- game's own drawing, in the Game Boy screen's coordinates, moved so the
-- bird's start (over the player) lands on the player's cell projected, and
-- scaled by the perspective there like the emote bubble.  Drawn over the
-- scene, as the voxel mod's own field effects are.  From the Gleaming
-- cartridge's compat/VoxelFly.lua.
local Fly = {}

-- Where FlyFromAnim's bird starts on the Game Boy screen: its 16x16 icon at
-- (64, 60) (World.birdScreenPos before it moves), its feet at (72, 76),
-- which is where the player stands.
Fly.ANCHOR_X, Fly.ANCHOR_Y = 72, 76

-- The world point under `who` (px, py in map pixels): x, z on the map's
-- plane and the ground's height there.
function Fly.foot(who, groundAt, map)
  local px, py = who.px or 0, who.py or 0
  local height = 0
  if groundAt and map then
    local ok, h = pcall(groundAt, map, math.floor((px + 8) / 16), math.floor((py + 8) / 16))
    if ok and type(h) == "number" then height = h end
  end
  return px + 8, py + 8, height
end

-- The translation and scale that put the Game Boy screen point (ax, ay)
-- (the anchor plus the screen's origin in the view) on (sx, sy) at `size`.
function Fly.transform(sx, sy, size, ox, oy)
  local ax, ay = (ox or 0) + Fly.ANCHOR_X, (oy or 0) + Fly.ANCHOR_Y
  return sx - ax * size, sy - ay * size, size
end

-- The size of one Game Boy pixel at a point the projector answered for.
function Fly.size(scale, perspective)
  return (scale or 1) * math.max(0.1, math.min(4, perspective or 1))
end

-- Draws the flight through `project(wx, wz, height)` (drawFx's projector).
function Fly.draw(world, project, scale, groundAt)
  if not (world and world.flyAnim and world.player and project and world.drawFlyAnim) then return false end
  local wx, wz, height = Fly.foot(world.player, groundAt, world.map)
  local sx, sy, perspective = project(wx, wz, height)
  if not sx then return false end
  local ox, oy = 0, 0
  if world.gbScreenOrigin then ox, oy = world:gbScreenOrigin() end
  local tx, ty, s = Fly.transform(sx, sy, Fly.size(scale, perspective), ox, oy)
  local G = love.graphics
  G.push()
  G.translate(tx, ty)
  G.scale(s, s)
  local ok = pcall(world.drawFlyAnim, world, 1, nil)
  G.pop()
  G.setColor(1, 1, 1, 1)
  return ok
end

-- Adds `draw(world, project, scale)` to every drawFx the voxel mod's
-- Gen2.worldCtx builds.  Shared by the field effects that draw over the
-- scene (Fly, Cut).  False when the voxel mod has no such function.
function Fly.addFx(Gen2, Patch, tag, draw)
  if not (type(Gen2) == "table" and type(Gen2.worldCtx) == "function") then return false end
  Patch.wrap(Gen2, "worldCtx", tag, function(original, world, ...)
    local ctx = original(world, ...)
    if type(ctx) == "table" and type(ctx.drawFx) == "function" then
      local drawFx = ctx.drawFx
      ctx.drawFx = function(project, scale, ...)
        drawFx(project, scale, ...)
        pcall(draw, world, project, scale)
      end
    end
    return ctx
  end)
  return true
end

-- V: the voxel mod's exported lib.
function Fly.install(V, Patch)
  local ok, Gen2 = pcall(V.require, "Gen2")
  if not ok then return false end
  local okScene, Scene = pcall(V.require, "VoxelScene")
  local groundAt = okScene and type(Scene) == "table" and Scene.groundAt or nil
  return Fly.addFx(Gen2, Patch, "gleaming_voxel.fly", function(world, project, scale)
    if world and world.flyAnim then Fly.draw(world, project, scale, groundAt) end
  end)
end

return Fly
