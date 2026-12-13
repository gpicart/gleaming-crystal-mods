-- The free cells of a map, where a daily object (the alpha, the wanderer,
-- the challenger) may stand for a day.
--
-- A cell is free when it and its eight neighbours (its 24 for an object
-- that walks) can be walked, none of
-- the nine holds a warp, a sign, a coordinate event or an object (or an
-- object's walking range), it is two cells away from the map's edge, and
-- the player gets to it (`Spots.reachable`).  The alpha's cell is grass,
-- the others' is not.  So a daily object never blocks a path and never
-- stands where nobody arrives.  Ported from Gleaming Crystal's own
-- DailyObjects.lua.
local Spots = {}

Spots.EDGE = 2

-- One cell's neighbourhood: the 3x3 square for an object that stands,
-- the 5x5 for one that walks a cell round its own (Spots.WALK), so wherever
-- it steps the eight cells round it are free too.
Spots.WALK = 2
local function square(ring)
  local out = {}
  for dy = -ring, ring do
    for dx = -ring, ring do out[#out + 1] = { dx, dy } end
  end
  return out
end

-- The cells taken by the map's own objects (with their walking range),
-- warps, signs and coordinate events: { [y * 1024 + x] = true }.
function Spots.blocked(def)
  local out = {}
  local function mark(x, y, rx, ry)
    if not (x and y) then return end
    rx, ry = rx or 0, ry or 0
    for dy = -ry, ry do
      for dx = -rx, rx do out[(y + dy) * 1024 + (x + dx)] = true end
    end
  end
  for _, obj in ipairs(type(def) == "table" and def.objects or {}) do
    if not obj.gleamingDaily then
      local r = type(obj.radius) == "table" and obj.radius or {}
      mark(obj.x, obj.y, tonumber(r.x) or 0, tonumber(r.y) or 0)
    end
  end
  for _, list in ipairs({ def and def.warps, def and def.bgEvents, def and def.coordEvents }) do
    for _, e in ipairs(list or {}) do mark(e.x, e.y) end
  end
  return out
end

-- The cells a player can get to: { [y * 1024 + x] = true }, or nil when
-- `map` cannot say (no collision bytes: the unit tests' synthetic maps).
--
-- Crystal's maps have cells whose collision walks but that no step leads
-- into (a cave's rock top, a strip of ground behind a ledge's wall, a patch
-- fenced in by trees), so the tile rule alone can stand a daily object
-- where nobody gets to it.  A flood from the map's warps and its connected
-- edges, step by step as the player moves (Map:stepPermitted, the one-way
-- walls), hopping ledges one way (Permissions.ledgeFacings: the jump from
-- a ledge cell lands two cells on), through Cut's trees (HM01 comes with
-- the second badge, as the wanderer does), and over water
-- with Surf when `surf` is true.  Not through whirlpools, waterfalls,
-- Rock Smash rocks or Strength boulders (the last two are objects).

local STEPS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
local STEP_ORDER = { "up", "down", "left", "right" }

function Spots.reachable(map, surf)
  if not (map and map.cellCollision and map.stepPermitted and map.widthCells and map.heightCells) then
    return nil
  end
  local okP, Permissions = pcall(require, "src.world.gen2.Permissions")
  if not okP then return nil end
  local w, h = map.widthCells, map.heightCells
  local function inside(x, y) return x >= 0 and y >= 0 and x < w and y < h end
  local function coll(x, y) return map:cellCollision(x, y) end
  local function land(x, y)
    return inside(x, y) and (map:isWalkableCell(x, y) or Permissions.isCutTree(coll(x, y)))
  end
  local function water(x, y)
    return surf and inside(x, y) and Permissions.isWater(coll(x, y))
      and not Permissions.isWhirlpool(coll(x, y)) and not Permissions.isWaterfall(coll(x, y))
  end
  local function open(x, y) return land(x, y) or water(x, y) end
  local reach, queue = {}, {}
  local function add(x, y)
    local k = y * 1024 + x
    if not reach[k] then
      reach[k] = true
      queue[#queue + 1] = { x, y }
    end
  end
  local def = map.def or {}
  for _, wp in ipairs(def.warps or {}) do
    if wp.x and wp.y and inside(wp.x, wp.y) then add(wp.x, wp.y) end
  end
  local conns = map.connections
  local function edge(dir)
    return type(conns) ~= "table" or conns[dir] ~= nil
  end
  for x = 0, w - 1 do
    if edge("north") and open(x, 0) then add(x, 0) end
    if edge("south") and open(x, h - 1) then add(x, h - 1) end
  end
  for y = 0, h - 1 do
    if edge("west") and open(0, y) then add(0, y) end
    if edge("east") and open(w - 1, y) then add(w - 1, y) end
  end
  local function from(x, y)
    local hops = Permissions.ledgeFacings(coll(x, y))
    for _, dir in ipairs(STEP_ORDER) do
      local d = STEPS[dir]
      local nx, ny = x + d[1], y + d[2]
      local stepped = map:stepPermitted(x, y, dir) and open(nx, ny)
      if stepped then add(nx, ny) end
      if hops and hops[dir] and not stepped and land(x + 2 * d[1], y + 2 * d[2]) then
        add(x + 2 * d[1], y + 2 * d[2])
      end
    end
  end
  local qi = 1
  while queue[qi] do
    from(queue[qi][1], queue[qi][2])
    qi = qi + 1
  end
  return reach
end

-- The free cells of `map` (the engine's Map, or anything with
-- isWalkableCell, isGrassCell, widthCells, heightCells and def): `grass`
-- true for grass cells only, false for cells that are not grass.  Only
-- cells Spots.reachable reaches, when the map can say: on foot
-- first, so a route walked into before Surf (HM03 comes with the fourth
-- badge) never puts one across the water; with Surf only when no cell of
-- the kind is reached on foot (an island, a coast's far shore).
local function freeCells(map, grass, reach, ring)
  local out = {}
  local blocked = Spots.blocked(map.def)
  local e = Spots.EDGE + ring - 1
  local NEIGHBOURS = square(ring)
  for y = e, map.heightCells - 1 - e do
    for x = e, map.widthCells - 1 - e do
      local isGrass = map.isGrassCell and map:isGrassCell(x, y) or false
      if isGrass == (grass and true or false) and (not reach or reach[y * 1024 + x]) then
        local ok = true
        for _, d in ipairs(NEIGHBOURS) do
          local nx, ny = x + d[1], y + d[2]
          if blocked[ny * 1024 + nx] or not map:isWalkableCell(nx, ny)
              or (map.isWarpTileCell and map:isWarpTileCell(nx, ny)) then
            ok = false
            break
          end
        end
        if ok then out[#out + 1] = { x = x, y = y } end
      end
    end
  end
  return out
end

-- `ring` 1 (the default) for an object that stands, Spots.WALK for one
-- that walks.
function Spots.tiles(map, grass, ring)
  if not (map and map.isWalkableCell and map.widthCells and map.heightCells) then return {} end
  ring = ring or 1
  local reach = Spots.reachable(map, false)
  local out = freeCells(map, grass, reach, ring)
  if reach and #out == 0 then out = freeCells(map, grass, Spots.reachable(map, true), ring) end
  return out
end

-- The free cells of the map `mapId` in `world` (built from its def and
-- tileset; kept per map and kind for the session).
Spots.cache = {}
-- The engine's Map for `mapId` (built from its def and tileset), or nil.
function Spots.mapOf(world, mapId)
  local def = world and world.maps and world.maps[mapId]
  local tileset = def and world.tilesets and world.tilesets[def.tileset]
  if not (def and tileset) then return nil end
  local ok, Map = pcall(require, "src.world.gen2.Map")
  if not ok then return nil end
  local okM, map = pcall(Map.new, def, tileset)
  return okM and map or nil
end
function Spots.tilesOf(world, mapId, grass, ring)
  local key = tostring(mapId) .. (grass and ":grass:" or ":ground:") .. tostring(ring or 1)
  local hit = Spots.cache[key]
  if hit then return hit end
  local map = Spots.mapOf(world, mapId)
  if not map then return {} end
  local list = Spots.tiles(map, grass, ring)
  Spots.cache[key] = list
  return list
end

return Spots
