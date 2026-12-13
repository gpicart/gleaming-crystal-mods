-- The room (docs/dev/house-plan.md, pull request 2): the house's ground
-- floor, a map of the mod's own behind the door in Cherrygrove.
--
--   Room.record()        the map, for mod.content.maps:register
--   Room.apply(data, o)  its blocks, doors, events, scripts and texts;
--                        again on every call, it only puts what is missing
--
-- 12 by 8 cells (6 by 4 blocks) of Crystal's bedroom tiles
-- (TILESET_PLAYERS_ROOM, PLAYERS_HOUSE_2F's), so Crystal's own decorations
-- can stand in it later (pull request 4):
--
--   04 01 04 BD 03 1f    wall, the PC and the radio, wall, the back door,
--   1b 05 05 05 05 05    the shelf and TV, the stairs down; the bed; the table; a
--   05 05 07 05 05 20    plant; the way out on a red rug (Crystal's carpet
--   05 05 RG 05 05 05    block 09 with its bottom cells COLL_WARP_CARPET_DOWN)
--
-- The back door (pull request 5) is the wall block with a dark doorway in
-- its left cell, (6,0), a door's collision: stepping up into it leads to
-- the yard (src/Yard.lua).  It stays a wall when the yard could not be
-- registered.
-- The stairs are shut (their cell a wall, a line on it) until the basement
-- comes (pull request 8).  The map is in Cherrygrove's group (26), number
-- 110: Gleaming House's maps are 110 to 119 there.
--
-- Nothing of the ROM is written here: the block numbers are Crystal's, the
-- PC's and the radio's scripts are the bedroom's own, called by their keys.
-- Pure but for the game's data tables `apply` writes.
local Room = {}

Room.ID = "GLEAMING_HOUSE_1F"
Room.GROUP, Room.MAP = 26, 110
Room.TOWN = "CHERRYGROVE_CITY"
-- The tiles, and the house whose song and colours the room takes.
Room.TILES_FROM = "PLAYERS_HOUSE_2F"
Room.LOOK_FROM = "CHERRYGROVE_GYM_SPEECH_HOUSE"
Room.TILESET, Room.TILESET_ID = "TILESET_PLAYERS_ROOM", 20
Room.W, Room.H = 6, 4
Room.TAG = "gleaming_house:room"
Room.KEY = "gleaming_house:room"

Room.B = {
  WALL = 0x04, PC = 0x01, SHELF = 0x03, STAIRS = 0x1f, BED = 0x1b,
  FLOOR = 0x05, TABLE = 0x07, PLANT = 0x20, CARPET = 0x09,
}
-- The rug, the shut stairs and the back door are made at `apply` (block
-- ids past the tileset's own); RUG, SHUT and BACK stand for them here.
Room.RUG, Room.SHUT, Room.BACK = "rug", "shut", "back"
local B = Room.B
Room.BLOCKS = {
  B.WALL, B.PC, B.WALL, Room.BACK, B.SHELF, Room.SHUT,
  B.BED, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR,
  B.FLOOR, B.FLOOR, B.TABLE, B.FLOOR, B.FLOOR, B.PLANT,
  B.FLOOR, B.FLOOR, Room.RUG, B.FLOOR, B.FLOOR, B.FLOOR,
}
-- COLL_WARP_CARPET_DOWN: step down on it and the warp takes you.
Room.COLL_CARPET_DOWN = 0x70
-- COLL_DOOR, the back door's cell; the dark tile of the tileset's block 0.
Room.COLL_DOOR = 0x71
Room.DARK_FROM = 0x00

-- Cells.  The way out is the rug's bottom row; the bed is the block's left
-- column; the PC and the radio are read facing up from the row below, as
-- in Crystal's bedroom; the table's four cells; the stairs' cell.
Room.DOOR = { { x = 4, y = 7 }, { x = 5, y = 7 } }
Room.BED = { { x = 0, y = 2 }, { x = 0, y = 3 } }
Room.PC = { x = 2, y = 1 }
Room.RADIO = { x = 3, y = 1 }
Room.TABLE = { { x = 4, y = 4 }, { x = 5, y = 4 }, { x = 4, y = 5 }, { x = 5, y = 5 } }
Room.STAIRS = { x = 11, y = 0 }
Room.BACK_DOOR = { x = 6, y = 0 }
-- The back door's warp when it is the room's only other warp; other warps
-- (the basement's stairs) may come before it, so ask Room.backWarp(def).
Room.BACK_WARP = 3
-- The bedroom's own scripts: its PC (PlayersHousePC) and its radio.
Room.PC_FROM = { x = 2, y = 1 }
Room.RADIO_FROM = { x = 3, y = 1 }

-- bg events: BGEVENT_READ and BGEVENT_UP.
local BG_READ, BG_UP = 0, 1

local function key(name) return Room.KEY .. ":" .. name end
Room.SCRIPT_BED = key("bed")
Room.SCRIPT_TABLE = key("table")
Room.SCRIPT_STAIRS = key("stairs")
-- The mod command the table runs: the guest book (src/Guests.lua).
Room.GUEST_BOOK = "gleaming_house:guest_book"
-- The mod command the bed asks: 1 when Gleaming Clock's bed is there.
Room.HAS_CLOCK = "gleaming_house:clock_bed"
Room.CLOCK_BED = "gleaming_clock:bed"

Room.TEXT = {
  bed = "A comfy bed.\nTake a rest?",
  rested = "Your #MON are\nfully rested!",
  stairs = "The stairs lead\nto an empty\vbasement.\fNot yet!",
}

-- `special(name)` answers a special's id in Crystal's order (nil drops
-- that row: the fades, or the heal on a game without it).
function Room.scripts(special)
  local function close(rows)
    rows[#rows + 1] = { op = "waitbutton" }
    rows[#rows + 1] = { op = "closetext" }
    rows[#rows + 1] = { op = "end" }
    return rows
  end
  local s = {}
  s[key("no")] = { { op = "closetext" }, { op = "end" } }
  -- The table: the guest book.
  s[Room.SCRIPT_TABLE] = { { op = "opentext" }, { op = "modcommand", verb = Room.GUEST_BOOK },
    { op = "closetext" }, { op = "end" } }
  s[Room.SCRIPT_STAIRS] = close({ { op = "opentext" }, { op = "writetext", text = key("stairs") } })
  local bed = { { op = "opentext" }, { op = "writetext", text = key("bed") }, { op = "yesorno" },
    { op = "iffalse", script = key("no") }, { op = "closetext" } }
  local fadeOut, heal, fadeIn = special("FadeOutToBlack"), special("HealParty"), special("FadeInFromBlack")
  if fadeOut then bed[#bed + 1] = { op = "special", id = fadeOut } end
  if heal then bed[#bed + 1] = { op = "special", id = heal } end
  if fadeIn then bed[#bed + 1] = { op = "special", id = fadeIn } end
  bed[#bed + 1] = { op = "opentext" }
  bed[#bed + 1] = { op = "writetext", text = key("rested") }
  bed[#bed + 1] = { op = "waitbutton" }
  -- With Gleaming Clock: its "Sleep until…" after the rest.
  bed[#bed + 1] = { op = "modcommand", verb = Room.HAS_CLOCK }
  bed[#bed + 1] = { op = "iftrue", script = Room.CLOCK_BED }
  bed[#bed + 1] = { op = "closetext" }
  bed[#bed + 1] = { op = "end" }
  s[Room.SCRIPT_BED] = bed
  return s
end

local function blank()
  return {
    generation = 2, palette = "PALETTE_DAY", phoneService = true, source = "gleaming_house",
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

-- The map as registered: plain floor; `apply` puts the room's blocks in
-- once the tileset is there to make the rug and the shut stairs from.
function Room.record()
  local def = blank()
  def.id, def.group, def.map = Room.ID, Room.GROUP, Room.MAP
  def.tileset, def.tilesetId = Room.TILESET, Room.TILESET_ID
  def.width, def.height, def.borderBlock = Room.W, Room.H, 0
  def.blocks = {}
  for i = 1, Room.W * Room.H do def.blocks[i] = B.FLOOR end
  def.environment, def.environmentId = "INDOOR", 4
  def.music, def.landmark = 38, 0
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
function Room.block(ts, tiles, coll)
  for id = 1, #ts.blocks do
    if same(ts.blocks[id], tiles) and same(ts.collision[id], coll) then return id - 1 end
  end
  local id = #ts.blocks + 1
  ts.blocks[id], ts.collision[id] = tiles, coll
  return id - 1
end

-- The rug: Crystal's carpet, its bottom two cells the way out.  The shut
-- stairs: the stairs block with the stairs' cell (top right) a wall like
-- the cell beside it.
function Room.madeBlocks(ts)
  local coll = copy(ts.collision[B.CARPET + 1])
  coll[3], coll[4] = Room.COLL_CARPET_DOWN, Room.COLL_CARPET_DOWN
  local rug = Room.block(ts, copy(ts.blocks[B.CARPET + 1]), coll)
  local scoll = copy(ts.collision[B.STAIRS + 1])
  scoll[2] = scoll[1]
  local shut = Room.block(ts, copy(ts.blocks[B.STAIRS + 1]), scoll)
  return rug, shut
end

-- The back door: the wall block with its top left cell (four tiles) the
-- dark tile, and a door's collision there.
function Room.backBlock(ts)
  local tiles = copy(ts.blocks[B.WALL + 1])
  local dark = ts.blocks[Room.DARK_FROM + 1][1]
  for _, i in ipairs({ 1, 2, 5, 6 }) do tiles[i] = dark end
  local coll = copy(ts.collision[B.WALL + 1])
  coll[1] = Room.COLL_DOOR
  return Room.block(ts, tiles, coll)
end

local function bg(kind, cell, script)
  return { kind = kind, x = cell.x, y = cell.y, scriptKey = script, gleamingHouse = Room.TAG }
end

-- The bedroom's bg event at a cell: its script key, or nil.
local function scriptAt(def, cell)
  for _, e in ipairs(def and def.bgEvents or {}) do
    if e.x == cell.x and e.y == cell.y then return e.scriptKey end
  end
  return nil
end

-- The tileset from the bedroom; the song, colours and landmark from
-- Cherrygrove's houses.
local function look(def, maps)
  local tiles = maps[Room.TILES_FROM]
  if type(tiles) == "table" and tiles.tileset then
    def.tileset, def.tilesetId = tiles.tileset, tiles.tilesetId
  end
  local from = maps[Room.LOOK_FROM]
  if type(from) ~= "table" then return end
  for _, k in ipairs({ "music", "palette", "environment", "environmentId", "landmark" }) do
    if from[k] ~= nil then def[k] = from[k] end
  end
end

local function events(def, tiles)
  def.bgEvents = {}
  for _, c in ipairs(Room.BED) do table.insert(def.bgEvents, bg(BG_READ, c, Room.SCRIPT_BED)) end
  for _, c in ipairs(Room.TABLE) do table.insert(def.bgEvents, bg(BG_READ, c, Room.SCRIPT_TABLE)) end
  table.insert(def.bgEvents, bg(BG_UP, Room.STAIRS, Room.SCRIPT_STAIRS))
  local pc, radio = scriptAt(tiles, Room.PC_FROM), scriptAt(tiles, Room.RADIO_FROM)
  if pc then table.insert(def.bgEvents, bg(BG_UP, Room.PC, pc)) end
  if radio then table.insert(def.bgEvents, bg(BG_READ, Room.RADIO, radio)) end
end

-- o = { townWarp = the town door's warp index, special = function(name),
--       yard = { id, group, map } when the yard is registered }
function Room.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[Room.ID]
  if type(def) ~= "table" then return false end
  look(def, maps)
  local ts = data.gen2Tilesets and data.gen2Tilesets[def.tileset]
  if not (ts and ts.blocks and ts.collision) then return false end
  local rug, shut = Room.madeBlocks(ts)
  local made = { [Room.RUG] = rug, [Room.SHUT] = shut, [Room.BACK] = o.yard and Room.backBlock(ts) or B.WALL }
  for i, b in ipairs(Room.BLOCKS) do def.blocks[i] = made[b] or b end
  -- The way out, to the town's door (its warp is the lot's, Town.lua).
  def.warps = {}
  for _, c in ipairs(Room.DOOR) do
    def.warps[#def.warps + 1] = { x = c.x, y = c.y, destMap = Room.TOWN, destWarp = o.townWarp or 1,
      gleamingHouse = Room.TAG }
  end
  -- The back door, to the yard's only warp (Room.backWarp finds its index).
  if o.yard then
    def.warps[#def.warps + 1] = { x = Room.BACK_DOOR.x, y = Room.BACK_DOOR.y, destMap = o.yard.id,
      destWarp = 1, destGroup = o.yard.group, destMapNum = o.yard.map, gleamingHouse = Room.TAG }
  end
  events(def, maps[Room.TILES_FROM])
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(Room.TEXT) do data.gen2Text[key(name)] = body end
  for k, rows in pairs(Room.scripts(o.special or function() return nil end)) do data.gen2Scripts[k] = rows end
  return true
end

-- The index of the back door's warp in the room's map, or nil.
function Room.backWarp(def)
  for i, w in ipairs(def and def.warps or {}) do
    if w.x == Room.BACK_DOOR.x and w.y == Room.BACK_DOOR.y then return i end
  end
  return nil
end

return Room
