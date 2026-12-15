-- People on stools and cushions drawn on the seat, not in it.
--
-- The voxel mod lifts a person's card by the ground height of its cell
-- (Gen2.groundHeightAt).  A cell a model claims answers the model's
-- `support` height, and some furniture models carry none, so a seat
-- answered the floor and its model hid the sitter's legs: the stools at
-- the table in Elm's house, the cushions in Kurt's house.
--
-- Once a map's structures are built (Structures.forMap, wrapped), for
-- every cell a person of the map starts on that a model claims with no
-- height, the highest flat face of the model over the cell's middle is
-- the seat, when it is a seat's height (MAX_SEAT voxels at most: a table
-- or a counter is not one).  Gen2.groundHeightAt, wrapped, answers that
-- height for those cells.  Only cells a person starts on: the player never
-- walks onto a seat.  An object marked `gleamingOnTop` (Gleaming House's
-- book and dolls on a table) stands on any top, a table's too.  From the
-- Gleaming cartridge's compat/VoxelSeats.lua.
local Seats = {}

Seats.MIN_SEAT = 2
Seats.MAX_SEAT = 14

-- The voxel mod's key for a tile (Structures' shapeAt and skip).
local function keyOf(tx, ty) return (ty + 64) * 4096 + (tx + 64) end
Seats.keyOf = keyOf

-- The highest horizontal quad of the stamps that covers the point (px, pz)
-- (pixels on the map), or nil.  A stamp: { quads, mx, my, mz }, each quad
-- four corners {x, y, z} in the model's own space.
function Seats.topAt(stamps, px, pz)
  local best
  for _, st in ipairs(stamps or {}) do
    local lx, lz = px - (st.mx or 0), pz - (st.mz or 0)
    if lx >= -1 and lz >= -1 then
      for _, q in ipairs(st.quads or {}) do
        local a, b, c, d = q[1], q[2], q[3], q[4]
        if a and b and c and d and a[2] == b[2] and a[2] == c[2] and a[2] == d[2] then
          local x0, x1 = math.min(a[1], b[1], c[1], d[1]), math.max(a[1], b[1], c[1], d[1])
          local z0, z1 = math.min(a[3], b[3], c[3], d[3]), math.max(a[3], b[3], c[3], d[3])
          if lx >= x0 and lx <= x1 and lz >= z0 and lz <= z1 then
            local y = a[2] + (st.my or 0)
            if not best or y > best then best = y end
          end
        end
      end
    end
  end
  return best
end

-- map def + built structures -> { [cy * 4096 + cx] = seat height }, or nil.
function Seats.measure(def, S)
  if type(def) ~= "table" or type(S) ~= "table" or not S.skip or not S.shapeAt then return nil end
  local cells
  for _, obj in ipairs(def.objects or {}) do
    local x, y = obj.x, obj.y
    if type(x) == "number" and type(y) == "number" and x >= 0 and y >= 0 then
      local k = keyOf(x * 2, y * 2)
      local s = S.shapeAt[k]
      if S.skip[k] and type(s) == "table" and s.class == "building" and (s.h or 0) <= 0 then
        local top = Seats.topAt(S.assetStamps, x * 16 + 8, y * 16 + 8)
        local max = obj.gleamingOnTop and math.huge or Seats.MAX_SEAT
        if top and top >= Seats.MIN_SEAT and top <= max then
          cells = cells or {}
          cells[y * 4096 + x] = top
        end
      end
    end
  end
  return cells
end

-- map id -> { def = the map's def, cells = measure() or false }
Seats.byMap = {}

function Seats.heightAt(map, cx, cy)
  local entry = map and Seats.byMap[map.id]
  if not (entry and entry.def == map.def and entry.cells) then return nil end
  return entry.cells[cy * 4096 + cx]
end

-- V: the voxel mod's exported lib.
function Seats.install(V, Patch)
  local okS, Structures = pcall(V.require, "Structures")
  local okG, Gen2 = pcall(V.require, "Gen2")
  if not (okS and type(Structures) == "table" and type(Structures.forMap) == "function") then return false end
  if not (okG and type(Gen2) == "table" and type(Gen2.groundHeightAt) == "function") then return false end
  Patch.wrap(Structures, "forMap", "gleaming_voxel.seats", function(forMap, map, ...)
    local S = forMap(map, ...)
    if type(S) == "table" and map and map.id ~= nil then
      local entry = Seats.byMap[map.id]
      if not (entry and entry.def == map.def and entry.S == S) then
        local ok, cells = pcall(Seats.measure, map.def, S)
        Seats.byMap[map.id] = { def = map.def, S = S, cells = ok and cells or false }
      end
    end
    return S
  end)
  Patch.wrap(Gen2, "groundHeightAt", "gleaming_voxel.seats", function(ground, map, shapes, cx, cy)
    local h = Seats.heightAt(map, cx, cy)
    if h then return h end
    return ground(map, shapes, cx, cy)
  end)
  return true
end

return Seats
