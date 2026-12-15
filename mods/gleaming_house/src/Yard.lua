-- The yard (docs/dev/house-plan.md, "What the player sees" 5; pull request
-- 5): a map of the mod's own behind the room's back door, Gleaming's yard
-- laid out with Crystal's own Johto blocks.
--
--   Yard.record()        the map, for mod.content.maps:register
--   Yard.apply(data, o)  its blocks, doors, events, people, scripts and
--                        texts as the save says; again on every call
--
-- 14 by 12 blocks (28 by 24 cells).  In the middle the yard, fenced all
-- round (Crystal's fence blocks 40-4a), the house's back on its north side
-- (the same front, 14 15, its door the yard's only warp); round it, out of
-- reach, a Cherrygrove of the yard's own: the sea and its shore on the
-- west, the Pokemon Center and the Mart on the north, houses, streets and
-- the town's trees.  Inside:
--
--   * the garden: the field of plots, cells 8..19 by 12..15 (src/Garden.lua
--     for the rules; src/GardenTiles.lua draws the path's earth, the plot's bed, the sprout and the tree).
--     Two rows of six plots, a free cell between two plots, two rows to walk
--     between the rows.  Plots 9 to 12 (the GARDEN upgrade) are grass until
--     bought;
--   * the pen in the north-east corner as Gleaming's, cells 15..20 by
--     7..10, its gate (14,9) on the west fence, its sign (13,10) outside
--     the gate, the honey tree (17,7) inside against the north fence (pull
--     request 6);
--   * the lawn between the honey tree and the pen, where the four Pokemon
--     will be (pull request 7);
--   * the gardener at (8,11), once hired.
--
-- Group 26 (Cherrygrove's), number 111.  Nothing of the ROM is here: the
-- block numbers are Crystal's; the field's blocks are made at `apply` from
-- the drawn tiles.  Pure but for the game's data tables `apply` writes.
local base = (...):gsub("Yard$", "")
local Tiles = require(base .. "GardenTiles")

local Yard = {}

Yard.ID = "GLEAMING_HOUSE_YARD"
Yard.GROUP, Yard.MAP = 26, 111
Yard.TOWN = "CHERRYGROVE_CITY"
Yard.TILESET, Yard.TILESET_ID = "TILESET_JOHTO", 1
Yard.W, Yard.H = 14, 12
Yard.TAG = "gleaming_house:yard"
Yard.KEY = "gleaming_house:yard"

-- Made at `apply`: the pen's gate (the fence's bottom 49 with its bottom
-- left cell open) and the field's blocks (one plot each, in its top
-- right or bottom right cell).
Yard.GATE = "gate"
local F = "field"
-- Made at `apply` too, Gleaming's pen fence (its Tilesets.PEN_BLOCKS) from
-- Crystal's fence blocks' quarters: the sign on grass, the south-west
-- corner, the south side, the east side's corner.
local SIGN, CORNER, SOUTH, EAST = "sign", "corner", "south", "east"

Yard.BLOCKS = {
  0x35, 0x59, 0x05, 0x05, 0x05, 0x05, 0x05, 0x05, 0x5b, 0x5f, 0x05, 0x63, 0x67, 0x05,
  0x35, 0x59, 0x14, 0x15, 0x01, 0x60, 0x04, 0x01, 0x7c, 0x1b, 0x01, 0x7d, 0x17, 0x05,
  0x35, 0x59, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x45, 0x01, 0x05,
  0x35, 0x59, 0x01, 0x40, 0x41, 0x41, 0x14, 0x15, 0x41, 0x41, 0x42, 0x02, 0x04, 0x05,
  0x35, 0x59, 0x60, 0x44, 0x02, 0x02, 0x01, Yard.GATE, 0x02, 0x02, 0x46, 0x60, 0x60, 0x05,
  0x35, 0x59, 0x04, 0x44, 0x02, 0x04, SIGN, CORNER, SOUTH, SOUTH, EAST, 0x02, 0x04, 0x05,
  0x35, 0x59, 0x01, 0x44, F, F, F, F, F, F, 0x46, 0x14, 0x15, 0x05,
  0x35, 0x59, 0x01, 0x44, F, F, F, F, F, F, 0x46, 0x01, 0x01, 0x05,
  0x35, 0x59, 0x01, 0x48, 0x49, 0x49, 0x49, 0x49, 0x49, 0x49, 0x4a, 0x04, 0x02, 0x05,
  0x35, 0x59, 0x01, 0x14, 0x15, 0x04, 0x60, 0x01, 0x14, 0x15, 0x04, 0x14, 0x15, 0x05,
  0x35, 0x59, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x05,
  0x35, 0x59, 0x60, 0x05, 0x05, 0x05, 0x60, 0x05, 0x05, 0x05, 0x05, 0x60, 0x05, 0x05,
}
Yard.B = { GRASS = 0x02, TREES = 0x05, FENCE_BOTTOM = 0x49, SAND = 0x06 }
-- The house's back: its door cell is the yard's only warp.
Yard.DOOR = { x = 13, y = 7 }
-- The plots, in the save's numbering (src/Garden.lua): the west four of
-- each row, then GARDEN's two at each row's east end.
Yard.PLOTS = {
  { x = 9, y = 12 }, { x = 11, y = 12 }, { x = 13, y = 12 }, { x = 15, y = 12 },
  { x = 9, y = 15 }, { x = 11, y = 15 }, { x = 13, y = 15 }, { x = 15, y = 15 },
  { x = 17, y = 12 }, { x = 19, y = 12 }, { x = 17, y = 15 }, { x = 19, y = 15 },
}
Yard.FIELD = { x1 = 8, y1 = 12, x2 = 19, y2 = 15 }
-- The pen as Gleaming's: inside cells 15..20 by 7..10, its gate on the west
-- fence, its sign outside the gate, the honey tree inside against the
-- north fence (an object, Crystal's fruit tree).
Yard.HONEY_TREE = { x = 17, y = 7 }
Yard.PEN = { x1 = 15, y1 = 7, x2 = 20, y2 = 10 }
Yard.PEN_GATE = { x = 14, y = 9 }
Yard.PEN_SIGN = { x = 13, y = 10 }
Yard.TREE_SPRITE = "SPRITE_FRUIT_TREE"
Yard.GARDENER = { x = 8, y = 11 }
-- The fenced part's walkable cells' box, for the tests and the drivers.
Yard.INSIDE = { x1 = 7, y1 = 7, x2 = 20, y2 = 16 }

-- Crystal's object movements (constants/map_object_constants.asm):
-- SPRITEMOVEDATA_STANDING_DOWN, SPRITEMOVEDATA_POKEMON (the Day-Care's
-- bouncing Pokemon).
Yard.STANDING_DOWN = 6
Yard.MOVE_POKEMON = 0x16
-- bg events: BGEVENT_READ.
local BG_READ = 0

local function key(name) return Yard.KEY .. ":" .. name end
Yard.SCRIPT_PEN_SIGN = key("pen_sign")
Yard.SCRIPT_GARDENER = key("gardener")
Yard.SCRIPT_TREE = key("tree")
function Yard.plotScript(i) return key("plot" .. i) end
-- The mod commands the scripts ask (main.lua answers them).
Yard.PLOT_COMMAND = "gleaming_house:plot"
Yard.PEN_COMMAND = "gleaming_house:pen"
Yard.SIGN_COMMAND = "gleaming_house:pen_sign"
Yard.HONEY_COMMAND = "gleaming_house:honey"
Yard.LOT_COMMAND = "gleaming_house:lot"
function Yard.lotScript(i) return key("lot" .. i) end
function Yard.visitorScript(cell) return key("visitor" .. cell) end
Yard.GARDENER_COMMAND = "gleaming_house:gardener"

Yard.TEXT = {
  pen_sign = "GARDEN PEN\fWild #MON will\ncome to stay here\vone day.",
  tree = "A big tree. Its\nbark smells sweet.",
}

-- `pen` true: the pen's sign, its tree and its visitors run the pen's
-- commands (pull request 6); else the sign and the tree are plain texts.
function Yard.scripts(pen)
  local function say(text)
    return { { op = "opentext" }, { op = "writetext", text = key(text) },
      { op = "waitbutton" }, { op = "closetext" }, { op = "end" } }
  end
  local function command(verb, args, face)
    local rows = { { op = "opentext" }, { op = "modcommand", verb = verb, args = args or {} },
      { op = "closetext" }, { op = "end" } }
    if face then table.insert(rows, 1, { op = "faceplayer" }) end
    return rows
  end
  local s = {
    [Yard.SCRIPT_PEN_SIGN] = pen and command(Yard.SIGN_COMMAND) or say("pen_sign"),
    [Yard.SCRIPT_TREE] = pen and command(Yard.HONEY_COMMAND) or say("tree"),
    [Yard.SCRIPT_GARDENER] = { { op = "faceplayer" }, { op = "opentext" },
      { op = "modcommand", verb = Yard.GARDENER_COMMAND, args = {} }, { op = "closetext" }, { op = "end" } },
  }
  for i = 1, #Yard.PLOTS do
    s[Yard.plotScript(i)] = { { op = "opentext" },
      { op = "modcommand", verb = Yard.PLOT_COMMAND, args = { i } }, { op = "closetext" }, { op = "end" } }
  end
  for n = 1, 3 do s[Yard.visitorScript(n)] = command(Yard.PEN_COMMAND, { n }, true) end
  for n = 1, 4 do s[Yard.lotScript(n)] = command(Yard.LOT_COMMAND, { n }, true) end
  return s
end

local function blank()
  return {
    generation = 2, palette = "PALETTE_AUTO", phoneService = true, source = "gleaming_house",
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

-- The map as registered: the blocks with plain grass for what `apply`
-- makes; the town's look comes at `apply`.
function Yard.record()
  local def = blank()
  def.id, def.group, def.map = Yard.ID, Yard.GROUP, Yard.MAP
  def.tileset, def.tilesetId = Yard.TILESET, Yard.TILESET_ID
  def.width, def.height, def.borderBlock = Yard.W, Yard.H, Yard.B.TREES
  def.blocks = {}
  for i, b in ipairs(Yard.BLOCKS) do def.blocks[i] = type(b) == "number" and b or Yard.B.GRASS end
  def.environment, def.environmentId = "TOWN", 1
  def.music, def.landmark = 0, 0
  return def
end

local function same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
  for i = 1, #a do if a[i] ~= b[i] then return false end end
  return true
end

local function copy(t)
  local out = {}
  for i, v in ipairs(t) do out[i] = v end
  return out
end

-- A block id for these tiles and collisions: an existing one that matches,
-- else a new one at the end of the tileset.
function Yard.block(ts, tiles, coll)
  for id = 1, #ts.blocks do
    if same(ts.blocks[id], tiles) and same(ts.collision[id], coll) then return id - 1 end
  end
  local id = #ts.blocks + 1
  ts.blocks[id], ts.collision[id] = tiles, coll
  return id - 1
end

-- A block's cells by their tiles' places: top left, top right, bottom
-- left, bottom right.
local CELL = { { 1, 2, 5, 6 }, { 3, 4, 7, 8 }, { 9, 10, 13, 14 }, { 11, 12, 15, 16 } }
local function setCell(tiles, q, four)
  for i, idx in ipairs(CELL[q]) do tiles[idx] = four[i] end
end
-- COLL_FLOOR, COLL_WALL.
local FLOOR, WALL = 0x00, 0x07

-- The field's block with its plot in the top right (`top`) or bottom
-- right cell, the plot looking `look` ("soil", "sprout", "tree"); the
-- other three cells plain earth to walk on.
function Yard.fieldBlock(ts, top, look)
  local ground = Tiles.ids("ground")
  local tiles = {}
  for q = 1, 4 do setCell(tiles, q, ground) end
  setCell(tiles, top and 2 or 4, Tiles.ids(look) or Tiles.ids("soil"))
  local coll = top and { FLOOR, WALL, FLOOR, FLOOR } or { FLOOR, FLOOR, FLOOR, WALL }
  return Yard.block(ts, tiles, coll)
end

-- A block of four quarters of the tileset's blocks: `quads` is
-- { { block, quarter } x 4 } (top left, top right, bottom left, bottom
-- right; the quarters numbered the same way), each with its collision.
function Yard.quadBlock(ts, quads)
  local tiles, coll = {}, {}
  for q = 1, 4 do
    local b, from = quads[q][1], quads[q][2]
    local src = ts.blocks[b + 1] or {}
    local four = {}
    for i, idx in ipairs(CELL[from]) do four[i] = src[idx] or 0 end
    setCell(tiles, q, four)
    coll[q] = (ts.collision[b + 1] or {})[from] or FLOOR
  end
  return Yard.block(ts, tiles, coll)
end

-- Gleaming's pen fence: { [name] = quarters }.  West side 44, south side
-- 49, south-west corner 48, east side 46 and corner 4a; the gate a cell
-- of the path (01) in the west side; the sign the towns' wooden one (45).
local V, G, D = { 0x44, 1 }, { 0x02, 1 }, { 0x01, 1 }
local SW, S = { 0x48, 3 }, { 0x49, 3 }
Yard.PEN_QUADS = {
  [Yard.GATE] = { V, G, D, G },
  [SIGN] = { G, { 0x45, 1 }, { 0x02, 3 }, { 0x02, 4 } },
  [CORNER] = { V, G, SW, S },
  [SOUTH] = { G, G, S, S },
  [EAST] = { { 0x46, 1 }, { 0x46, 2 }, { 0x4a, 3 }, { 0x4a, 4 } },
}

-- The pen's gate (the west side with its bottom left cell open).
function Yard.gateBlock(ts) return Yard.quadBlock(ts, Yard.PEN_QUADS[Yard.GATE]) end

local function index(x, y) return y * Yard.W + x + 1 end

-- The block of a plot's cell.
function Yard.plotBlock(i)
  local c = Yard.PLOTS[i]
  if not c then return nil end
  return math.floor(c.x / 2), math.floor(c.y / 2)
end

-- The blocks the field shows: { [map index] = block id }.  `looks[i]` is
-- what plot i looks like (Garden.looks); a plot past `looks` (not bought)
-- is grass.
function Yard.fieldBlocks(ts, looks)
  local out = {}
  for i, c in ipairs(Yard.PLOTS) do
    local bx, by = Yard.plotBlock(i)
    local look = looks and looks[i]
    if look then
      out[index(bx, by)] = Yard.fieldBlock(ts, c.y % 2 == 0, look)
    else
      out[index(bx, by)] = Yard.B.GRASS
    end
  end
  return out
end

-- Every field block for these looks, by plot: { [i] = { x, y, block } },
-- for World:changeBlock after a plot changes on the map shown.
function Yard.changes(ts, looks)
  local out = {}
  local blocks = Yard.fieldBlocks(ts, looks)
  for i = 1, #Yard.PLOTS do
    local bx, by = Yard.plotBlock(i)
    out[i] = { x = bx, y = by, block = blocks[index(bx, by)] }
  end
  return out
end

-- The town's look: its tileset, colours, song, weather and landmark.
local function look(def, maps)
  local town = maps[Yard.TOWN]
  if type(town) ~= "table" then return end
  for _, k in ipairs({ "tileset", "tilesetId", "music", "palette", "environment", "environmentId",
      "landmark", "weather" }) do
    if town[k] ~= nil then def[k] = town[k] end
  end
end

local function person(n, sprite, cell, script)
  return {
    index = n, type = 0, sprite = sprite, movement = Yard.STANDING_DOWN, x = cell.x, y = cell.y,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
    eventFlag = 0xFFFF, scriptKey = script, gleamingHouse = Yard.TAG,
  }
end

-- The pen's visitors: { { cell = { x, y }, n = Pen cell number, sprite =
-- the species' icon sprite def (World:breedmonSpriteDef) } }.
-- The lot's Pokemon (pull request 7) the same way, `n` their lot cell.
local function visitors(def, list, lot)
  for _, v in ipairs(list or {}) do
    local obj = person(#def.objects + 1, v.sprite, v.cell, lot and Yard.lotScript(v.n) or Yard.visitorScript(v.n))
    obj.movement = Yard.MOVE_POKEMON
    if lot then obj.lotCell = v.n else obj.penCell = v.n end
    def.objects[#def.objects + 1] = obj
  end
end

-- o = { roomWarp = the room's back door's warp index, roomGroup,
--       roomMap, looks = Garden.looks, gardener = true when hired,
--       visitors = the pen's (see above), lot = the lot's (the same
--       shape, `n` the lot's cell), pen = true: the sign and the
--       tree run the pen's commands }
function Yard.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[Yard.ID]
  if type(def) ~= "table" then return false end
  look(def, maps)
  local ts = data.gen2Tilesets and data.gen2Tilesets[def.tileset]
  if not (ts and ts.blocks and ts.collision) then return false end
  Tiles.install(ts)
  local made = {}
  for name, quads in pairs(Yard.PEN_QUADS) do made[name] = Yard.quadBlock(ts, quads) end
  local field = Yard.fieldBlocks(ts, o.looks or {})
  for i, b in ipairs(Yard.BLOCKS) do
    if made[b] then def.blocks[i] = made[b]
    elseif b == F then def.blocks[i] = field[i] or Yard.B.GRASS
    else def.blocks[i] = b end
  end
  def.borderBlock = Yard.B.TREES
  def.warps = { { x = Yard.DOOR.x, y = Yard.DOOR.y, destMap = o.room or "GLEAMING_HOUSE_1F",
    destWarp = o.roomWarp or 3, destGroup = o.roomGroup, destMapNum = o.roomMap, gleamingHouse = Yard.TAG } }
  def.bgEvents = {}
  local function bg(cell, script)
    def.bgEvents[#def.bgEvents + 1] = { kind = BG_READ, x = cell.x, y = cell.y, scriptKey = script,
      gleamingHouse = Yard.TAG }
  end
  for i, c in ipairs(Yard.PLOTS) do
    if (o.looks or {})[i] then bg(c, Yard.plotScript(i)) end
  end
  bg(Yard.PEN_SIGN, Yard.SCRIPT_PEN_SIGN)
  def.objects = {}
  local tree = person(#def.objects + 1, Yard.TREE_SPRITE, Yard.HONEY_TREE, Yard.SCRIPT_TREE)
  tree.honeyTree = true
  def.objects[#def.objects + 1] = tree
  if o.gardener then
    def.objects[#def.objects + 1] = person(#def.objects + 1, "SPRITE_GRAMPS", Yard.GARDENER, Yard.SCRIPT_GARDENER)
  end
  visitors(def, o.visitors)
  visitors(def, o.lot, true)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(Yard.TEXT) do data.gen2Text[key(name)] = body end
  for k, rows in pairs(Yard.scripts(o.pen)) do data.gen2Scripts[k] = rows end
  return true
end

return Yard
