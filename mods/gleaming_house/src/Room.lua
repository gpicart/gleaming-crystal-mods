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
-- The stairs' warp: the third, after the two cells of the rug.
Room.STAIRS_WARP = 3
-- The bedroom's own scripts: its PC (PlayersHousePC) and its radio.
Room.PC_FROM = { x = 2, y = 1 }
Room.RADIO_FROM = { x = 3, y = 1 }

-- bg events: BGEVENT_READ and BGEVENT_UP.
local BG_READ, BG_UP = 0, 1

local function key(name) return Room.KEY .. ":" .. name end
Room.SCRIPT_BED = key("bed")
Room.SCRIPT_TABLE = key("table")
Room.SCRIPT_STAIRS = key("stairs")
Room.SCRIPT_PIECE = key("piece")
Room.SCRIPT_TROPHIES = key("trophies")
-- The mod command the case and the table's TROPHIES run (src/TrophyRoom.lua).
Room.TROPHIES = "gleaming_house:trophies"
-- The Champion Photo: A on it shows the Hall of Fame (src/TrophyRoom.lua).
Room.SCRIPT_PHOTO = key("photo")
Room.PHOTO = "gleaming_house:photo"
-- The mod commands the table runs: its menu (DECORATE, GUEST BOOK), the
-- decorating mode.
Room.DECORATE = "gleaming_house:decorate"
-- The house's own blocks by Decor.FIXED's names, at Room.BLOCKS' places.
Room.FIXED_AT = { pc = 2, backdoor = 4, stairs = 6, table = 15, door = 21 }
Room.TABLE_MENU = "gleaming_house:table"
Room.SCRIPT_RADIO = key("radio")
-- The mod command the radio asks once the RECORD PLAYER is bought.
Room.RADIO_MENU = "gleaming_house:radio_menu"
-- The mod command the table runs: the guest book (src/Guests.lua).
Room.GUEST_BOOK = "gleaming_house:guest_book"
-- The mod command the bed asks: 1 when Gleaming Clock's bed is there.
Room.HAS_CLOCK = "gleaming_house:clock_bed"
Room.CLOCK_BED = "gleaming_clock:bed"

Room.PIECE_TEXT = "It's the\n%s."
Room.TEXT = {
  bed = "A comfy bed.\nTake a rest?",
  rested = "Your #MON are\nfully rested!",
  table = "Your own table.",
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
  -- The table: its menu (1 DECORATE, 2 GUEST BOOK, 3 TROPHIES, 0 CANCEL),
  -- then the mode, the guest book or the trophy case.
  s[Room.SCRIPT_TABLE] = {
    { op = "opentext" }, { op = "modcommand", verb = Room.TABLE_MENU },
    { op = "ifequal", value = 1, script = key("decorate") },
    { op = "ifequal", value = 2, script = key("guests") },
    { op = "ifequal", value = 3, script = Room.SCRIPT_TROPHIES .. ":table" },
    { op = "closetext" }, { op = "end" },
  }
  s[key("decorate")] = { { op = "closetext" }, { op = "modcommand", verb = Room.DECORATE }, { op = "end" } }
  s[key("guests")] = { { op = "modcommand", verb = Room.GUEST_BOOK }, { op = "closetext" }, { op = "end" } }
  s[Room.SCRIPT_TROPHIES .. ":table"] = { { op = "modcommand", verb = Room.TROPHIES }, { op = "closetext" },
    { op = "end" } }
  s[Room.SCRIPT_TROPHIES] = { { op = "opentext" }, { op = "modcommand", verb = Room.TROPHIES }, { op = "closetext" },
    { op = "end" } }
  s[Room.SCRIPT_PHOTO] = { { op = "modcommand", verb = Room.PHOTO }, { op = "end" } }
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

local function events(def, tiles, bed, open, record)
  def.bgEvents = {}
  for _, c in ipairs(bed or Room.BED) do table.insert(def.bgEvents, bg(BG_READ, c, Room.SCRIPT_BED)) end
  for _, c in ipairs(Room.TABLE) do table.insert(def.bgEvents, bg(BG_READ, c, Room.SCRIPT_TABLE)) end
  if not open then table.insert(def.bgEvents, bg(BG_UP, Room.STAIRS, Room.SCRIPT_STAIRS)) end
  local pc, radio = scriptAt(tiles, Room.PC_FROM), scriptAt(tiles, Room.RADIO_FROM)
  if pc then table.insert(def.bgEvents, bg(BG_UP, Room.PC, pc)) end
  -- With the RECORD PLAYER the radio asks first: RADIO (the bedroom's
  -- script) or the record player.
  if radio then table.insert(def.bgEvents, bg(BG_READ, Room.RADIO, record and Room.SCRIPT_RADIO or radio)) end
end

-- The decorations' objects: the old ones out, `objects` ({ key, x, y,
-- sprite, big }) in, each reading its name.
function Room.placeObjects(def, objects)
  def.objects = def.objects or {}
  for i = #def.objects, 1, -1 do
    local obj = def.objects[i]
    if type(obj) == "table" and obj.gleamingHouse == Room.TAG then table.remove(def.objects, i) end
  end
  local n = 0
  for _, obj in ipairs(def.objects) do n = math.max(n, obj.index or 0) end
  for _, o in ipairs(objects or {}) do
    n = n + 1
    table.insert(def.objects, {
      index = n, type = 0, sprite = o.sprite, movement = o.big and Room.MOVE_BIGDOLL or Room.MOVE_STILL,
      x = o.x, y = o.y, radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
      eventFlag = 0xFFFF, scriptKey = Room.SCRIPT_PIECE .. ":" .. o.key, gleamingHouse = Room.TAG, decor = o.key,
      gleamingOnTop = o.onTop or nil,
    })
  end
end
-- The book on the table (playtest 2026-12-15: an empty table did not say
-- it was the house's menu): Crystal's open Pokedex (Oak's lab's), still,
-- on the table's left top cell, read for the table's menu.  On the top
-- (`gleamingOnTop`): in 3D, Gleaming Voxel stands it on the table.  The
-- visitor's cell, (5, 3), stays clear in front of the right half.  As the
-- Gleaming cartridge's guest book (House.BOOK).
Room.BOOK = { x = 4, y = 4, sprite = "SPRITE_POKEDEX" }
Room.BOOK_TAG = "gleaming_house:book"
function Room.placeBook(def)
  def.objects = def.objects or {}
  local found = false
  for _, obj in ipairs(def.objects) do
    if type(obj) == "table" and obj.gleamingHouse == Room.BOOK_TAG then found = true end
  end
  if not found then
    table.insert(def.objects, {
      type = 0, sprite = Room.BOOK.sprite, movement = Room.MOVE_STILL, x = Room.BOOK.x, y = Room.BOOK.y,
      radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0, eventFlag = 0xFFFF,
      scriptKey = Room.SCRIPT_TABLE, gleamingHouse = Room.BOOK_TAG, gleamingOnTop = true,
    })
  end
  -- The engine finds an object by its place in the list (World's
  -- disappearObject reads def.objects[index]): the indices follow the
  -- places again after the pieces were taken out and put back.
  for i, obj in ipairs(def.objects) do
    if type(obj) == "table" then obj.index = i end
  end
end

-- SPRITEMOVEDATA_STILL and SPRITEMOVEDATA_BIGDOLL, as the bedroom's objects.
Room.MOVE_STILL, Room.MOVE_BIGDOLL = 1, 33

-- The decorations (src/DecorRoom.lua's layoutFor): the room's blocks, its
-- objects, each read for its name.  Answers the blocks and the bed's block.
function Room.decorate(data, def, blocks, decor)
  local fixed = {}
  for name, i in pairs(Room.FIXED_AT) do fixed[name] = blocks[i] end
  local d = decor(fixed)
  if not d then return blocks, nil end
  Room.placeObjects(def, d.objects)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for _, obj in ipairs(d.objects or {}) do
    local k = Room.SCRIPT_PIECE .. ":" .. obj.key
    data.gen2Text[k] = Room.PIECE_TEXT:format(obj.name or "")
    data.gen2Scripts[k] = { { op = "opentext" }, { op = "writetext", text = k }, { op = "waitbutton" },
      { op = "closetext" }, { op = "end" } }
  end
  return d.blocks or blocks, d.bed, d.reads
end

-- The way out, to the town's door (its warp is the lot's, Town.lua).
function Room.doors(def, townWarp)
  def.warps = {}
  for _, c in ipairs(Room.DOOR) do
    def.warps[#def.warps + 1] = { x = c.x, y = c.y, destMap = Room.TOWN, destWarp = townWarp or 1,
      gleamingHouse = Room.TAG }
  end
end

-- The bed's two readable cells (its left column), or nil for Room.BED.
local function bedCells(bed)
  if not bed then return nil end
  return { { x = bed.x * 2, y = bed.y * 2 }, { x = bed.x * 2, y = bed.y * 2 + 1 } }
end

-- The radio with the RECORD PLAYER: the mod command asks RADIO or RECORD
-- PLAYER (and plays the record player itself), its answer 1 for the radio.
function Room.radioScript(radio)
  return {
    { op = "opentext" },
    { op = "modcommand", verb = Room.RADIO_MENU, args = {} },
    { op = "closetext" },
    { op = "iftrue", script = radio },
    { op = "end" },
  }
end

-- The room's texts and scripts into the game's tables.
local function write(data, special, radio)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(Room.TEXT) do data.gen2Text[key(name)] = body end
  for k, rows in pairs(Room.scripts(special or function() return nil end)) do data.gen2Scripts[k] = rows end
  if radio then data.gen2Scripts[Room.SCRIPT_RADIO] = Room.radioScript(radio) end
end

-- The room's blocks before the decorations: the rug, the stairs (Crystal's
-- own block, leading down, with the basement of pull request 8; else shut)
-- and the back door (with the yard of pull request 5; else wall).
function Room.blocks(ts, open, yard)
  local rug, shut = Room.madeBlocks(ts)
  local back = yard and Room.backBlock(ts) or B.WALL
  local blocks = {}
  for i, b in ipairs(Room.BLOCKS) do
    blocks[i] = (b == Room.RUG and rug) or (b == Room.SHUT and (open and B.STAIRS or shut))
      or (b == Room.BACK and back) or b
  end
  return blocks
end

-- The warps after the way out: the stairs down (Room.STAIRS_WARP when
-- there) and the back door, to the yard's only warp (Room.backWarp finds
-- its index).
function Room.innerWarps(def, basement, yard)
  if basement then
    def.warps[#def.warps + 1] = { x = Room.STAIRS.x, y = Room.STAIRS.y, destMap = basement, destWarp = 1,
      gleamingHouse = Room.TAG }
  end
  if yard then
    def.warps[#def.warps + 1] = { x = Room.BACK_DOOR.x, y = Room.BACK_DOOR.y, destMap = yard.id,
      destWarp = 1, destGroup = yard.group, destMapNum = yard.map, gleamingHouse = Room.TAG }
  end
end

-- o = { townWarp = the town door's warp index, special = function(name),
--       basement = the basement's map id, or nil: the stairs shut,
--       record = true: the RECORD PLAYER bought, the radio asks first,
--       tileset = the room's own tileset id (src/Tiles.lua),
--       decor = function(fixed) -> { blocks, objects, bed } (src/Decor.lua's
--       layout, `fixed` the house's own blocks by name),
--       yard = { id, group, map } when the yard is registered: the back door
--       opens }
function Room.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[Room.ID]
  if type(def) ~= "table" then return false end
  look(def, maps)
  if o.tileset and data.gen2Tilesets and data.gen2Tilesets[o.tileset] then def.tileset = o.tileset end
  local ts = data.gen2Tilesets and data.gen2Tilesets[def.tileset]
  if not (ts and ts.blocks and ts.collision) then return false end
  local open = o.basement ~= nil
  local blocks = Room.blocks(ts, open, o.yard ~= nil)
  local bed, reads
  if o.decor then blocks, bed, reads = Room.decorate(data, def, blocks, o.decor) end
  Room.placeBook(def)
  for i, b in ipairs(blocks) do def.blocks[i] = b end
  Room.doors(def, o.townWarp)
  Room.innerWarps(def, o.basement, o.yard)
  local tiles = maps[Room.TILES_FROM]
  local radio = scriptAt(tiles, Room.RADIO_FROM)
  local record = o.record == true and radio ~= nil
  events(def, tiles, bedCells(bed), open, record)
  -- The trophy case (pull request 11): A on it opens the trophies.
  for _, r in ipairs(reads or {}) do
    if r.opens == "trophies" then table.insert(def.bgEvents, bg(BG_READ, r, Room.SCRIPT_TROPHIES)) end
    if r.opens == "photo" then table.insert(def.bgEvents, bg(BG_READ, r, Room.SCRIPT_PHOTO)) end
  end
  write(data, o.special, radio)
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
