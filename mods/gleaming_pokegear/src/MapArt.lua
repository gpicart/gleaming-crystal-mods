-- The map card's own drawing, in the look of Gleaming Crystal's map
-- (asked for by gpicart, 2026-12-09): Crystal's geography redrawn, no
-- picture of anyone else's.
--
--   * the land bright green with a light rim where it meets the sea or the
--     mountains, the mountains tan, the sea lilac with fine diagonal lines;
--     the coasts smoothed (Crystal's are steps of whole tiles);
--   * the roads thick and white with a dark edge, joining the squares
--     Crystal draws as road, town or place; the sea routes blue;
--   * each town a little house (a city's roof blue, Goldenrod and
--     Saffron a tower), each place an icon of its
--     kind: a cave's arch, a tree for a forest, a blue node for a lake, a
--     big snowy peak for Mt. Silver, a green node for the rest;
--   * decoration of our own: hills on the mountains, trees on open land
--     and round the forests, whirlpools round the Whirl Islands.
--
-- Pure Lua: MapArt.pixels answers the 144 x 112 picture as rows of colour
-- indices (MapArt.COLOURS), which src/Map.lua puts in an image once per
-- region.  `shade(tile, px, py)` reads Crystal's tile sheet (0 light to 3
-- dark), `palMap[tile + 1]` the tile's palette (1 to 6).
local MapArt = {}

MapArt.W, MapArt.H = 18, 14
MapArt.PX_W, MapArt.PX_H = 144, 112
MapArt.COL0, MapArt.ROW0, MapArt.STRIDE = 1, 3, 20

MapArt.COLOURS = {
  { 104, 200, 40 },   -- 1 land
  { 176, 240, 112 },  -- 2 land's rim
  { 208, 160, 80 },   -- 3 mountain
  { 136, 144, 232 },  -- 4 sea
  { 160, 168, 248 },  -- 5 sea's lines
  { 248, 248, 248 },  -- 6 road
  { 24, 24, 32 },     -- 7 ink
  { 248, 152, 168 },  -- 8 town
  { 255, 192, 200 },  -- 9 town's shine
  { 72, 176, 72 },    -- 10 place
  { 152, 224, 128 },  -- 11 place's shine
  { 96, 120, 232 },   -- 12 lake
  { 168, 192, 255 },  -- 13 lake's shine
  { 176, 120, 56 },   -- 14 cave
  { 224, 176, 104 },  -- 15 cave's shine
  { 40, 136, 56 },    -- 16 tree
  { 104, 208, 96 },   -- 17 tree's shine
  { 56, 56, 160 },    -- 18 (unused)
  { 176, 112, 48 },   -- 19 hill
  { 232, 192, 128 },  -- 20 hill's shine
  { 232, 240, 255 },  -- 21 whirlpool
  { 128, 128, 140 },  -- 22 peak's shade
  { 192, 192, 204 },  -- 23 peak
  { 216, 64, 72 },    -- 24 town's lower half
  { 40, 128, 48 },    -- 25 place's lower half
  { 64, 80, 200 },    -- 26 lake's lower half
  { 232, 208, 160 },  -- 27 a house's wall
  { 248, 216, 96 },   -- 28 a window
  { 88, 96, 136 },    -- 29 a tower
  { 152, 160, 200 },  -- 30 a tower's light side
}
local LAND, RIM, MOUNTAIN, SEA, SEA_LINE, ROAD, INK = 1, 2, 3, 4, 5, 6, 7
local SEA_ROAD = 12

-- Crystal's TownMapGFX tiles.
MapArt.DRAWN = { [0x0a] = true, [0x0c] = true, [0x0d] = true, [0x0e] = true, [0x0f] = true, [0x1a] = true }
MapArt.SEA_ROUTE = { [0x08] = true, [0x09] = true, [0x19] = true }
MapArt.SEA_TILE = 0x18
MapArt.TOWN, MapArt.ROAD = 0x0a, 0x1a
-- The region's name box (Crystal prints JOHTO / KANTO in a corner): sea
-- here, the title bar names the region.
MapArt.LABEL = { [0x1b] = true, [0x1c] = true }
for t = 0x28, 0x2f do MapArt.LABEL[t] = true end

MapArt.CAVES = { UNION_CAVE = true, DARK_CAVE = true, MT_MORTAR = true, ICE_PATH = true, SILVER_CAVE = true,
  MT_MOON = true, ROCK_TUNNEL = true, DIGLETTS_CAVE = true, VICTORY_ROAD = true, SEAFOAM_ISLANDS = true,
  WHIRL_ISLANDS = true, TOHJO_FALLS = true, DRAGONS_DEN = true, SLOWPOKE_WELL = true }
MapArt.FORESTS = { ILEX_FOREST = true, NATIONAL_PARK = true }
MapArt.LAKES = { LAKE_OF_RAGE = true }

-- The icons, 8 x 8 (the peak 16 x 16): k ink, f the kind's colour, s its
-- shine, d its lower half or shade, w white.
MapArt.ICONS = {
  node = { "..kkkk..", ".kfssfk.", "kfsffffk", "kffffffk", "kddddddk", "kddddddk", ".kddddk.", "..kkkk.." },
  cave = { "..kkkk..", ".kfssfk.", "kfsffffk", "kffkkffk", "kfkkkkfk", "kfkkkkfk", "kfkkkkfk", "kkkkkkkk" },
  tree = { "...kk...", "..ksfk..", ".ksfffk.", ".kfffffk", "ksfffffk", "kkkkkkkk", "...kk...", "...kk..." },
  hill = { "........", "...kk...", "..ksfk..", ".ksfffk.", ".kfffdk.", "kffffddk", "kkkkkkkk", "........" },
  whirl = { "........", "..wwww..", ".w....w.", ".w.ww.w.", ".w.w..w.", ".w.www..", "..w.....", "........" },
  house = {
    "....kk....",
    "...kssk...",
    "..ksfffk..",
    ".kfffffffk",
    "kkkkkkkkkk",
    ".kwwwwwwk.",
    ".kwwwwdwk.",
    ".kwwwwdwk.",
    ".kkkkkkkk.",
  },
  city = {
    "....kk....",
    "...kssk...",
    "..ksfffk..",
    ".kfffffffk",
    "kkkkkkkkkk",
    ".kwwwwwwk.",
    ".kykwwdwk.",
    ".kwwwwdwk.",
    ".kkkkkkkk.",
  },
  building = {
    "....kk....",
    "...kssk...",
    "..ksfffk..",
    "..ksyfyk..",
    "..ksfffk..",
    "..ksyfyk..",
    "..ksfffk..",
    "kkksyfykkk",
    "ksssfffffk",
    "ksyfyfyfyk",
    "ksffffdffk",
    "kkkkkkkkkk",
  },
  peak = {
    ".......kk.......",
    "......kwwk......",
    ".....kwwwdk.....",
    ".....kwwwdk.....",
    "....kssswddk....",
    "....ksssfddk....",
    "...kssfffdddk...",
    "...ksffffdddk...",
    "..ksfffffddddk..",
    "..kfffffkkdddk..",
    ".kfffffkkkkdddk.",
    ".kffffkkkkkkddk.",
    "kffffkkkkkkkkddk",
    "kfffkkkkkkkkkddk",
    "kkkkkkkkkkkkkkkk",
    "................",
  },
}
MapArt.KINDS = {
  town = { "node", 8, 9, 24 }, place = { "node", 10, 11, 25 }, lake = { "node", 12, 13, 26 },
  cave = { "cave", 14, 15 }, forest = { "tree", 16, 17 }, hill = { "hill", 19, 20, 3 },
  tree = { "tree", 16, 17 }, whirl = { "whirl" }, peak = { "peak", 23, 6, 22 },
  house = { "house", 24, 8, 14, 27 }, city = { "city", 26, 13, 14, 27 }, building = { "building", 29, 30, 14 },
}
-- Where each drawing sits on its square (x, y in pixels).
MapArt.OFFSETS = { peak = { -4, -8 }, city = { -1, -1 }, house = { -1, -1 }, building = { -1, -4 } }
-- The big cities' towers.
MapArt.BUILDINGS = { GOLDENROD_CITY = true, SAFFRON_CITY = true }
MapArt.PEAKS = { SILVER_CAVE = true }
MapArt.WHIRLS = { WHIRL_ISLANDS = true }

function MapArt.tile(map, x, y)
  local raw = map and map[(y + MapArt.ROW0) * MapArt.STRIDE + x + MapArt.COL0 + 1] or 0
  return raw % 0x40
end

-- What a pixel of a tile is: land, mountain or sea.
local function classOf(t, s, pal)
  if MapArt.LABEL[t] or MapArt.SEA_ROUTE[t] or t == MapArt.SEA_TILE then return SEA end
  if MapArt.DRAWN[t] then return LAND end
  if pal == 2 then return (s == 1 or s == 3) and LAND or SEA end
  if pal == 3 then return s == 2 and MOUNTAIN or LAND end
  return LAND
end

local function grid(w, h, v)
  local g = {}
  for y = 1, h do
    g[y] = {}
    for x = 1, w do g[y][x] = v end
  end
  return g
end

-- Land, mountain and sea, pixel by pixel.
function MapArt.classes(map, shade, palMap)
  local cls = grid(MapArt.PX_W, MapArt.PX_H, LAND)
  for y = 0, MapArt.H - 1 do
    for x = 0, MapArt.W - 1 do
      local t = MapArt.tile(map, x, y)
      local pal = palMap and palMap[t + 1] or 1
      for py = 0, 7 do
        for px = 0, 7 do
          local s = shade(t, px, py)
          cls[y * 8 + py + 1][x * 8 + px + 1] = classOf(t, s, pal)
        end
      end
    end
  end
  return cls
end

-- A pixel takes the class most of its 3 x 3 neighbours have (5 of 9 or
-- more), twice: the steps of the coasts round off.
function MapArt.smooth(cls, passes)
  local h, w = #cls, #cls[1]
  for _ = 1, passes or 2 do
    local out = {}
    for y = 1, h do
      out[y] = {}
      for x = 1, w do
        local count, best, bestN = {}, cls[y][x], 0
        for dy = -1, 1 do
          local row = cls[y + dy]
          for dx = -1, 1 do
            local c = row and row[x + dx]
            if c then
              count[c] = (count[c] or 0) + 1
              if count[c] > bestN then best, bestN = c, count[c] end
            end
          end
        end
        out[y][x] = bestN >= 5 and best or cls[y][x]
      end
    end
    cls = out
  end
  return cls
end

-- The colours: the rim on land beside anything else, the sea's lines.
function MapArt.paint(cls)
  local h, w = #cls, #cls[1]
  local out = grid(w, h, LAND)
  for y = 1, h do
    for x = 1, w do
      local c = cls[y][x]
      if c == SEA then
        out[y][x] = (x + y) % 6 == 0 and SEA_LINE or SEA
      elseif c == MOUNTAIN then
        out[y][x] = MOUNTAIN
      else
        local edge = false
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local row = cls[y + d[2]]
          local n = row and row[x + d[1]]
          if n and n ~= LAND then edge = true end
        end
        out[y][x] = edge and RIM or LAND
      end
    end
  end
  return out
end

local function fill(px, x0, y0, x1, y1, c)
  for y = math.max(1, y0 + 1), math.min(#px, y1 + 1) do
    local row = px[y]
    for x = math.max(1, x0 + 1), math.min(#row, x1 + 1) do row[x] = c end
  end
end

-- The squares Crystal draws as road, town, place or sea route: { [x,y] =
-- tile } by "x,y".
function MapArt.drawn(map)
  local out = {}
  for y = 0, MapArt.H - 1 do
    for x = 0, MapArt.W - 1 do
      local t = MapArt.tile(map, x, y)
      if MapArt.DRAWN[t] or MapArt.SEA_ROUTE[t] then out[x .. "," .. y] = t end
    end
  end
  return out
end

-- The joins between neighbouring drawn squares: { a = {x,y}, b = {x,y},
-- sea = true for a sea route }.
function MapArt.joins(drawn)
  local out = {}
  for y = 0, MapArt.H - 1 do
    for x = 0, MapArt.W - 1 do
      local t = drawn[x .. "," .. y]
      if t then
        for _, d in ipairs({ { 1, 0 }, { 0, 1 } }) do
          local u = drawn[(x + d[1]) .. "," .. (y + d[2])]
          if u then
            out[#out + 1] = { a = { x, y }, b = { x + d[1], y + d[2] },
              sea = MapArt.SEA_ROUTE[t] ~= nil or MapArt.SEA_ROUTE[u] ~= nil }
          end
        end
      end
    end
  end
  return out
end

-- The roads: a dark band of 8 under a white one of 6, square centre to
-- square centre; the sea routes as dots.
function MapArt.roads(px, drawn, joins)
  local function band(j, grow, c)
    local ax, ay, bx, by = j.a[1] * 8 + 4, j.a[2] * 8 + 4, j.b[1] * 8 + 4, j.b[2] * 8 + 4
    fill(px, math.min(ax, bx) - grow, math.min(ay, by) - grow, math.max(ax, bx) + grow - 1,
      math.max(ay, by) + grow - 1, c)
  end
  local function spot(key, grow, c)
    local x, y = key:match("(%d+),(%d+)")
    x, y = tonumber(x) * 8 + 4, tonumber(y) * 8 + 4
    fill(px, x - grow, y - grow, x + grow - 1, y + grow - 1, c)
  end
  for _, j in ipairs(joins) do band(j, 4, INK) end
  for key, t in pairs(drawn) do if t == MapArt.ROAD or MapArt.SEA_ROUTE[t] then spot(key, 4, INK) end end
  for _, j in ipairs(joins) do if j.sea then band(j, 3, SEA_ROAD) end end
  for key, t in pairs(drawn) do if MapArt.SEA_ROUTE[t] then spot(key, 3, SEA_ROAD) end end
  for _, j in ipairs(joins) do if not j.sea then band(j, 3, ROAD) end end
  for key, t in pairs(drawn) do if t == MapArt.ROAD then spot(key, 3, ROAD) end end
end

-- A square all of one class (land, mountain, sea).
local function whole(cls, x, y, c)
  for py = y * 8 + 1, y * 8 + 8 do
    for px = x * 8 + 1, x * 8 + 8 do
      if cls[py][px] ~= c then return false end
    end
  end
  return true
end

-- Nothing drawn on a square or its eight neighbours.
local function clear(drawn, x, y)
  for dy = -1, 1 do
    for dx = -1, 1 do
      if drawn[(x + dx) .. "," .. (y + dy)] then return false end
    end
  end
  return true
end

-- The decoration, our own: hills on every other square of whole
-- mountain, a tree here and there on open land, whirlpools round the
-- Whirl Islands, more trees round a forest.  `whirls` and `forests` the
-- squares of those places.  Answers { { x, y, kind } } in squares.
local function near(list, x, y, rx, ry)
  for _, w in ipairs(list or {}) do
    if math.abs(w[1] - x) <= rx and math.abs(w[2] - y) <= ry then return true end
  end
  return false
end
function MapArt.decor(cls, drawn, whirls, forests)
  local out = {}
  for y = 0, MapArt.H - 1 do
    for x = 0, MapArt.W - 1 do
      if not drawn[x .. "," .. y] then
        if whole(cls, x, y, MOUNTAIN) and (x + y) % 2 == 0 and clear(drawn, x, y) then
          out[#out + 1] = { x, y, "hill" }
        elseif whole(cls, x, y, LAND) and near(forests, x, y, 1, 1) then
          out[#out + 1] = { x, y, "tree" }
        elseif whole(cls, x, y, LAND) and clear(drawn, x, y) and (x * 7 + y * 3) % 4 == 0 then
          out[#out + 1] = { x, y, "tree" }
        elseif near(whirls, x, y, 1, 2) and whole(cls, x, y, SEA) and (x + y) % 2 == 1 then
          out[#out + 1] = { x, y, "whirl" }
        end
      end
    end
  end
  return out
end

-- The kind of a drawn town or place square, from the landmark on it.
function MapArt.kind(t, key)
  if t == MapArt.TOWN then
    if MapArt.BUILDINGS[key] then return "building" end
    if key and key:find("_CITY$") then return "city" end
    return "house"
  end
  if MapArt.PEAKS[key] then return "peak" end
  if MapArt.CAVES[key] then return "cave" end
  if MapArt.FORESTS[key] then return "forest" end
  if MapArt.LAKES[key] then return "lake" end
  return "place"
end

function MapArt.icon(px, x, y, kind)
  local k = MapArt.KINDS[kind]
  local rows = MapArt.ICONS[k[1]]
  for j, row in ipairs(rows) do
    for i = 1, #row do
      local ch = row:sub(i, i)
      local c = (ch == "k" and INK) or (ch == "f" and k[2]) or (ch == "s" and k[3]) or (ch == "d" and k[4])
        or (ch == "w" and (k[5] or 21)) or (ch == "y" and 28) or nil
      if c then fill(px, x + i - 1, y + j - 1, x + i - 1, y + j - 1, c) end
    end
  end
end

-- The whole picture.  `keyAt(x, y)` the landmark key on a square (nil:
-- none).
function MapArt.pixels(map, shade, palMap, keyAt)
  local cls = MapArt.smooth(MapArt.classes(map, shade, palMap))
  local px = MapArt.paint(cls)
  local drawn = MapArt.drawn(map)
  local places, whirls, forests = {}, {}, {}
  for key, t in pairs(drawn) do
    local x, y = key:match("(%d+),(%d+)")
    x, y = tonumber(x), tonumber(y)
    local k = keyAt and keyAt(x, y)
    if t ~= MapArt.ROAD and not MapArt.SEA_ROUTE[t] then
      places[#places + 1] = { x, y, MapArt.kind(t, k) }
      if MapArt.WHIRLS[k] then whirls[#whirls + 1] = { x, y } end
    end
    -- A forest drawn as road (Ilex Forest) has its trees too.
    if MapArt.FORESTS[k] then forests[#forests + 1] = { x, y } end
  end
  for _, d in ipairs(MapArt.decor(cls, drawn, whirls, forests)) do MapArt.icon(px, d[1] * 8, d[2] * 8, d[3]) end
  MapArt.roads(px, drawn, MapArt.joins(drawn))
  -- Places in a fixed order, so the big peak is drawn the same way each
  -- time.
  table.sort(places, function(a, b) return a[2] * 100 + a[1] < b[2] * 100 + b[1] end)
  for _, p in ipairs(places) do
    local o = MapArt.OFFSETS[p[3]] or { 0, 0 }
    MapArt.icon(px, p[1] * 8 + o[1], p[2] * 8 + o[2], p[3])
  end
  return px
end

return MapArt
