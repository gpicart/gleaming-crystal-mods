-- The battle arena on level ground, at the player's height.
--
-- In a 3D battle the voxel mod stages the fight on the map: it looks for
-- the nearest patch of open cells (BattleArena.search) and stands both
-- Pokemon at one height.  Open is the walk test, which a slope of the
-- voxel mod's raised ground passes too (the mountains of Route 33, Route 4,
-- Mahogany Town, Mt. Silver's outside), so the patch could climb a step,
-- with one Pokemon in the air and the other inside the hill, or sit on a
-- terrace above or below the player.  With Crystal and the mods, 1,800 of
-- 9,900 starting cells on the routes and towns got a patch that is not
-- level (measured 2026-12-15).
--
-- This keeps the mod's patch when it is level and at the player's height;
-- otherwise it searches the same way, first for a level patch at the
-- player's height, then for any level patch, and when there is none the
-- mod's choice stands.  From Gleaming Crystal's compat/VoxelBattle.lua
-- (installArena).
local Arena = {}

-- The height of a cell when its four tiles stand at one height (the mod's
-- groundAt, which reads the top-left tile, and the tile shapes of the
-- rest), else nil.
function Arena.cellHeight(V, map, cx, cy)
  local VS, T = V.require("VoxelScene"), V.require("TileShape")
  local ok, h = pcall(VS.groundAt, map, cx, cy)
  if not ok then return nil end
  h = h or 0
  local shapes = T.forMap(map)
  for dy = 0, 1 do
    for dx = 0, 1 do
      local tx, ty = cx * 2 + dx, cy * 2 + dy
      local s = T.at(map, shapes, map:tileAt(tx, ty), tx, ty)
      local th = (s and s.h and s.h > 0 and s.art ~= "stair") and s.h or 0
      -- the top-left tile may be lifted by an authored platform
      if not (dx == 0 and dy == 0) and th ~= h then return nil end
    end
  end
  return h
end

-- The height of an arena whose footprint is all at one height, else nil.
function Arena.level(map, arena, heightAt)
  local first
  for cy = arena.y, arena.y + arena.h - 1 do
    for cx = arena.x, arena.x + arena.w - 1 do
      local h = heightAt(map, cx, cy)
      if h == nil then return nil end
      if first == nil then first = h elseif h ~= first then return nil end
    end
  end
  return first
end

-- BattleArena.search with the level condition (and the height `want` when
-- given), the nearest to (fromX, fromY); with `clearOnly` only an arena the
-- camera can see is taken.  Gleaming Crystal also tries each shape a
-- quarter turn round; on Crystal's maps that staged the camera inside a
-- house by Mahogany Town's west edge (the mod's clearance reads the ground,
-- not the roofs), so only the mod's own way round is tried here (TURNS).
Arena.TURNS = { 0 }

function Arena.search(BA, heightAt, map, fromX, fromY, surfing, clearOnly, want)
  local w, h = map.widthCells, map.heightCells
  local open = {}
  for cy = 0, h - 1 do
    for cx = 0, w - 1 do open[cy * w + cx] = BA.openCell(map, cx, cy, surfing) end
  end
  local function fits(x, y, sw, sh)
    for cy = y, y + sh - 1 do
      for cx = x, x + sw - 1 do
        if not open[cy * w + cx] then return false end
      end
    end
    return true
  end
  local env = map.def and map.def.environment
  local turns = type(BA.extent) == "function" and Arena.TURNS or { 0 }
  for _, shape in ipairs(BA.SHAPES) do
    local best, bestD
    for _, turn in ipairs(turns) do
      local sw, sh = shape.w, shape.h
      if turn ~= 0 then sw, sh = BA.extent(shape, turn) end
      for y = 0, h - sh do
        for x = 0, w - sw do
          local mx, my = x + (sw - 1) / 2 - fromX, y + (sh - 1) / 2 - fromY
          local d = mx * mx + my * my
          if (not bestD or d < bestD) and fits(x, y, sw, sh) then
            local cand = BA.at(x, y, shape.id, turn ~= 0 and turn or nil)
            if env and env ~= "ROUTE" and env ~= "TOWN" then cand.cam = "wide" end
            local lv = Arena.level(map, cand, heightAt)
            if lv ~= nil and (want == nil or lv == want)
              and (not clearOnly or BA.clearance(map, cand)) then
              best, bestD = cand, d
            end
          end
        end
      end
    end
    if best then return best end
  end
  return nil
end

-- `V` is the voxel mod's library; `heightAt(map, cx, cy)` is
-- Arena.cellHeight unless a test gives one.  The order: the mod's arena
-- when it is level at the player's height; a clear one at the player's
-- height; one at the player's height the camera may see through something;
-- the mod's when it is level; any level one.  Returns true when installed.
function Arena.install(V, Patch, heightAt)
  local okA, BA = pcall(V.require, "BattleArena")
  if not (okA and type(BA) == "table" and type(BA.search) == "function"
    and type(BA.openCell) == "function" and type(BA.at) == "function"
    and type(BA.clearance) == "function" and type(BA.SHAPES) == "table") then
    return false
  end
  heightAt = heightAt or function(map, cx, cy) return Arena.cellHeight(V, map, cx, cy) end
  return Patch.wrap(BA, "search", "gleaming_voxel.arena", function(search, map, fromX, fromY, surfing, wantClear, ...)
    local found = search(map, fromX, fromY, surfing, wantClear, ...)
    local ok, better = pcall(function()
      local want = heightAt(map, math.floor(fromX + 0.5), math.floor(fromY + 0.5))
      local lv = found and Arena.level(map, found, heightAt)
      if found and lv ~= nil and (want == nil or lv == want) then return found end
      local function find(clearOnly, height)
        return Arena.search(BA, heightAt, map, fromX, fromY, surfing, clearOnly, height)
      end
      if want ~= nil then
        local pick = find(true, want) or (not wantClear and find(false, want))
        if pick then return pick end
      end
      if found and lv ~= nil then return found end
      return find(true) or (not wantClear and find(false)) or nil
    end)
    return (ok and better) or found
  end)
end

return Arena
