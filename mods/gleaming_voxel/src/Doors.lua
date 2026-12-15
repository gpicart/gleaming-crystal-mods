-- The gates' doors walked into at floor level.
--
-- A gate's doors are cut into its back wall: the door cells are warps the
-- player walks into, but the voxel mod's Crystal profile gives the door
-- tiles its gate wall's class (16 px), so Gen2.groundHeightAt lifted
-- whoever stood in a door onto the top of the wall, on the step in and on
-- the arrival before the step out (Route 43 Gate's north door).
--
-- For a warp cell drawn raised, the answer becomes the height of the floor
-- the player walks to it from: the highest of its walkable neighbours that
-- are not warps themselves, when every one of them is lower than the warp.
-- A warp on a raised floor (a ladder or a cave mouth on a mountain level)
-- has a neighbour at its height and keeps it.  From the Gleaming
-- cartridge's compat/VoxelDoors.lua.
local Doors = {}

local SIDES = { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }

-- The height a warp cell at (cx, cy) stands at, given `h` (the voxel mod's
-- answer for it) and `ground(x, y)` for the other cells.  `map` needs
-- warpAt, inBounds and isWalkable (the engine's src/world/gen2/Map.lua).
function Doors.height(map, cx, cy, h, ground)
  if type(h) ~= "number" or h <= 0 then return h end
  if not (map and map.warpAt and map:warpAt(cx, cy)) then return h end
  local high
  for _, d in ipairs(SIDES) do
    local x, y = cx + d[1], cy + d[2]
    if map:inBounds(x, y) and not map:warpAt(x, y) and map:isWalkable(x, y) then
      local g = ground(x, y)
      if type(g) == "number" and (high == nil or g > high) then high = g end
    end
  end
  if high == nil or high >= h then return h end
  return high
end

-- V: the voxel mod's exported lib.
function Doors.install(V, Patch)
  local ok, Gen2 = pcall(V.require, "Gen2")
  if not (ok and type(Gen2) == "table" and type(Gen2.groundHeightAt) == "function") then return false end
  Patch.wrap(Gen2, "groundHeightAt", "gleaming_voxel.doors", function(original, map, shapes, cx, cy)
    local h = original(map, shapes, cx, cy)
    if not (map and map.warpAt and map.isWalkable and map.inBounds) then return h end
    return Doors.height(map, cx, cy, h, function(x, y) return original(map, shapes, x, y) end)
  end)
  return true
end

return Doors
