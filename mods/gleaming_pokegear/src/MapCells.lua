-- The town map's squares and the places each one names (ported from
-- Gleaming Crystal's free cursor, its "coverage table", with Crystal's
-- tiles and corrections of its own).
--
-- The Pokégear's map is 18 by 14 squares of 8 px (the tilemap's columns 1
-- to 18, rows 3 to 16).  A landmark is one point; a route drawn over four
-- squares has its point in one.  This module answers, for a region, which
-- landmarks every square belongs to, so a free cursor can name a route
-- wherever on it it stands.
--
-- Built from the region's tilemap (the engine's Pokegear art), never stored:
--
--   1. every landmark keeps the square its point is in (its home); several
--      points in one square stack there, in the table's order;
--   2. the squares whose tile is a road, a town, a cave, a forest, a sea
--      route... (MapCells.DRAWN) are filled breadth first from every home
--      at once, so each drawn square takes the landmark nearest along the
--      drawing (the first of a stack only);
--   3. MapCells.OVERRIDES, by hand, for what the fill gets wrong.  An
--      override names a square and the landmarks it holds (none: empty).
--
-- A landmark an override moves out of its point's square has its home on
-- the first square that names it.  Plain Lua, no LOVE.
local MapCells = {}

MapCells.W, MapCells.H = 18, 14
-- The tilemap's first column and row (PG.MAP_COLS.first, PG.MAP_ROWS.first).
MapCells.COL0, MapCells.ROW0 = 1, 3
-- The tilemap's width in tiles (the screen's).
MapCells.STRIDE = 20

-- Crystal's TownMapGFX tiles that are part of a route, a town or a place.
-- The rest is land, mountains, coast, sea and the region's name.
--   $0a          a town or city
--   $0c-$0f      a place: a cave, a tower, a forest, a lake...
--   $1a          a road
--   $08 $09 $19  the sea routes' lines (across, a bend, down)
MapCells.DRAWN = {}
for _, t in ipairs({ 0x08, 0x09, 0x0a, 0x0c, 0x0d, 0x0e, 0x0f, 0x19, 0x1a }) do
  MapCells.DRAWN[t] = true
end

-- The hand-written corrections, per region: { x, y, key, ... } (x 0 to 17,
-- y 0 to 13), the square's landmarks, the main one first.  Written from
-- MapCells.dump's grids (tests/drivers/map.lua prints them).
MapCells.OVERRIDES = {
  johto = {
    -- The roads either side of Ecruteak and Violet are the routes'.
    { 6, 2, "ROUTE_38" }, { 8, 2, "ROUTE_42" },
    { 6, 4, "ROUTE_36" }, { 8, 4, "ROUTE_36" },
    -- Route 32 runs south from Violet past the Ruins' turning.
    { 9, 5, "ROUTE_32" }, { 9, 6, "ROUTE_32" },
    -- Goldenrod's road north is Route 35, south Route 34.
    { 5, 7, "ROUTE_35" }, { 5, 9, "ROUTE_34" },
    -- Cherrygrove: Route 30 north, Route 29 east.
    { 11, 8, "ROUTE_30" }, { 12, 9, "ROUTE_29" },
    -- Blackthorn's road south is Route 45.
    { 15, 3, "ROUTE_45" },
    -- Route 33 between Azalea and Union Cave, the cave on its own square.
    { 8, 12, "ROUTE_33" }, { 9, 12, "UNION_CAVE" },
  },
  kanto = {
    -- Pewter to Cerulean: Route 3, Mt. Moon, Route 4, Route 9.
    { 6, 3, "ROUTE_3" }, { 9, 3, "ROUTE_4" }, { 12, 3, "ROUTE_9" },
    -- Viridian: Route 22 west, Route 26 south of the League's gate.
    { 4, 5, "ROUTE_22" }, { 2, 6, "ROUTE_26" },
    -- Saffron's east is Route 8, Vermilion's Route 11, Lavender's south
    -- Route 12.
    { 12, 5, "ROUTE_8" }, { 12, 7, "ROUTE_11" }, { 15, 6, "ROUTE_12" },
    -- Pallet: Route 1 north, Route 21 south; Fuchsia: Route 19 south;
    -- Cinnabar: Route 20 east.
    { 5, 9, "ROUTE_1" }, { 5, 11, "ROUTE_21" }, { 10, 12, "ROUTE_19" }, { 6, 13, "ROUTE_20" },
  },
}

-- The square a landmark's point is in: its pixel position on the screen
-- (the cursor's centre), the map card unshifted.  nil off the map.
function MapCells.cellOf(px, py)
  if type(px) ~= "number" or type(py) ~= "number" then return nil end
  local x = math.floor(px / 8) - MapCells.COL0
  local y = math.floor(py / 8) - MapCells.ROW0
  if x < 0 or y < 0 or x >= MapCells.W or y >= MapCells.H then return nil end
  return x, y
end

-- A square's centre in screen pixels, the same space as a landmark's x, y.
function MapCells.centre(x, y)
  return (x + MapCells.COL0) * 8 + 4, (y + MapCells.ROW0) * 8 + 4
end

-- The tile at square (x, y) of a region's tilemap (the cache's 20 x 18
-- bytes, attributes in the top two bits).
function MapCells.tile(map, x, y)
  local raw = map and map[(y + MapCells.ROW0) * MapCells.STRIDE + x + MapCells.COL0 + 1] or 0
  return raw % 0x40
end

-- 1. The points: every landmark on its point's square, stacks in order.
local function points(cells, list)
  local W = MapCells.W
  local queue, owner, known = {}, {}, {}
  for _, l in ipairs(list) do
    local x, y = MapCells.cellOf(l.x, l.y)
    if x then
      known[l.key] = true
      local stack = cells[y][x]
      if #stack == 0 then
        queue[#queue + 1] = { x, y }
        owner[y * W + x] = l.key
      end
      stack[#stack + 1] = l.key
    end
  end
  return queue, owner, known
end

-- 2. The fill over drawn squares, from every point at once.
local function fill(map, cells, queue, owner)
  local W, H = MapCells.W, MapCells.H
  local head = 1
  while head <= #queue do
    local x, y = queue[head][1], queue[head][2]
    head = head + 1
    local key = owner[y * W + x]
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local nx, ny = x + d[1], y + d[2]
      if nx >= 0 and ny >= 0 and nx < W and ny < H and owner[ny * W + nx] == nil
          and MapCells.DRAWN[MapCells.tile(map, nx, ny)] then
        owner[ny * W + nx] = key
        cells[ny][nx] = { key }
        queue[#queue + 1] = { nx, ny }
      end
    end
  end
end

-- 3. The overrides (only landmarks of this table).
local function override(cells, overrides, known)
  for _, o in ipairs(overrides or {}) do
    local x, y = o[1], o[2]
    if cells[y] and cells[y][x] then
      local keys = {}
      for i = 3, #o do
        if known[o[i]] then keys[#keys + 1] = o[i] end
      end
      cells[y][x] = keys
    end
  end
end

-- The homes: the point's square if it still names the landmark, else the
-- first square that does.
local function homes(cells, list)
  local home = {}
  for _, l in ipairs(list) do
    local x, y = MapCells.cellOf(l.x, l.y)
    for _, k in ipairs(x and cells[y][x] or {}) do
      if k == l.key then home[l.key] = { x = x, y = y } end
    end
  end
  for y = 0, MapCells.H - 1 do
    for x = 0, MapCells.W - 1 do
      for _, k in ipairs(cells[y][x]) do
        if not home[k] then home[k] = { x = x, y = y } end
      end
    end
  end
  return home
end

-- `map` the region's tilemap, `landmarks` { { key, x, y, index } } (the
-- region's, any order), `overrides` { { x, y, key, ... } }.  Answers
-- cells[y][x] = { key, ... } (y, x from 0) and home[key] = { x, y }.
function MapCells.build(map, landmarks, overrides)
  local cells = {}
  for y = 0, MapCells.H - 1 do
    cells[y] = {}
    for x = 0, MapCells.W - 1 do cells[y][x] = {} end
  end
  local list = {}
  for _, l in ipairs(landmarks or {}) do list[#list + 1] = l end
  table.sort(list, function(a, b) return (a.index or 0) < (b.index or 0) end)
  local queue, owner, known = points(cells, list)
  fill(map, cells, queue, owner)
  override(cells, overrides, known)
  return { cells = cells, home = homes(cells, list) }
end

-- The keys of a square that `visible(key)` lets through, in order.
function MapCells.visible(table_, x, y, visible)
  local row = table_ and table_.cells[y]
  local out = {}
  for _, k in ipairs(row and row[x] or {}) do
    if not visible or visible(k) then out[#out + 1] = k end
  end
  return out
end

-- A landmark's place in its home square's visible list (1 when it is not
-- there).
function MapCells.pickOf(table_, key, visible)
  local h = table_ and table_.home[key]
  if not h then return 1 end
  for i, k in ipairs(MapCells.visible(table_, h.x, h.y, visible)) do
    if k == key then return i end
  end
  return 1
end

-- The dump: a grid of one character a square, a legend.  `legend` gets
-- the characters by key.  '.' land or sea, '?' drawn but nobody's, '*'
-- after a character: a stack.
MapCells.LETTERS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789#$%&+=@^~<>"
function MapCells.dump(map, t, order)
  local char = {}
  for i, key in ipairs(order) do char[key] = MapCells.LETTERS:sub(i, i) end
  local lines = { "    " }
  local digits = "0123456789abcdefgh"
  for x = 0, MapCells.W - 1 do lines[1] = lines[1] .. digits:sub(x + 1, x + 1) .. " " end
  for y = 0, MapCells.H - 1 do
    local row = { ("%2d  "):format(y) }
    for x = 0, MapCells.W - 1 do
      local keys = t.cells[y][x]
      local c
      if #keys == 0 then
        c = MapCells.DRAWN[MapCells.tile(map, x, y)] and "? " or ". "
      else
        c = (char[keys[1]] or "!") .. (#keys > 1 and "*" or " ")
      end
      row[#row + 1] = c
    end
    lines[#lines + 1] = table.concat(row)
  end
  local legend = {}
  for _, key in ipairs(order) do
    local h = t.home[key]
    legend[#legend + 1] = ("%s %s %s"):format(char[key], key, h and ("(%d,%d)"):format(h.x, h.y) or "UNREACHABLE")
  end
  for y = 0, MapCells.H - 1 do
    for x = 0, MapCells.W - 1 do
      local keys = t.cells[y][x]
      if #keys > 1 then legend[#legend + 1] = ("stack (%d,%d): %s"):format(x, y, table.concat(keys, ", ")) end
    end
  end
  return table.concat(lines, "\n"), table.concat(legend, "\n")
end

return MapCells
