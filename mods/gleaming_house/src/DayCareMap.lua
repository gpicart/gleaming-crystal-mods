-- The house's Day-Care (docs/dev/house-plan.md, decision 3; pull request
-- 9): a second basement under the first, down the stairs DAY CARE opens in
-- the first basement's north-west corner.
--
--   DayCareMap.record()        the map, for mod.content.maps:register
--   DayCareMap.apply(data, o)  its look, blocks, stairs, people, scripts
--
-- 12 by 8 cells (6 by 4 blocks) of the first basement's tiles (Crystal's
-- ground floor, TILESET_PLAYERS_HOUSE), its stairs up where the first's go
-- down:
--
--   23 05 05 1b 05 05    the stairs up (Crystal's block 23, its stairs the
--   03 03 03 03 03 03    top left cell), a bookcase; Crystal's kitchen
--   03 03 03 03 08 09    table with its stools (two blocks over two, as in
--   03 03 03 03 0c 0d    New Bark); plain floor, where the Day-Care lady
--                        stands and the two Pokemon left
--                        with her walk about.
--
-- The map is in Cherrygrove's group (26), number 113.  Pure but for the
-- game's data tables `apply` writes.
local DayCareMap = {}

DayCareMap.ID = "GLEAMING_HOUSE_B2F"
DayCareMap.GROUP, DayCareMap.MAP = 26, 113
DayCareMap.TILES_FROM = "PLAYERS_HOUSE_1F"
DayCareMap.LOOK_FROM = "CHERRYGROVE_GYM_SPEECH_HOUSE"
DayCareMap.TILESET, DayCareMap.TILESET_ID = "TILESET_PLAYERS_HOUSE", 19
DayCareMap.W, DayCareMap.H = 6, 4
DayCareMap.TAG = "gleaming_house:daycare"
DayCareMap.KEY = "gleaming_house:daycare"

DayCareMap.B = { WALL = 0x05, FLOOR = 0x03, SHELF = 0x1b, UP = 0x23, TABLE_L = 0x08, TABLE_R = 0x09,
  TABLE_BL = 0x0c, TABLE_BR = 0x0d }
local B = DayCareMap.B
DayCareMap.BLOCKS = {
  B.UP, B.WALL, B.WALL, B.SHELF, B.WALL, B.WALL,
  B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR,
  B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.TABLE_L, B.TABLE_R,
  B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.TABLE_BL, B.TABLE_BR,
}

-- The stairs up: block 23's top left cell, to the first basement's second
-- warp (its stairs down).
DayCareMap.STAIRS = { x = 0, y = 0 }

-- The lady (Crystal's granny, as Route 34's Day-Care lady), and where the
-- two Pokemon left with her stand (the man's place first): row 1 stays
-- free from the stairs across.
DayCareMap.LADY = { sprite = "SPRITE_GRANNY", x = 5, y = 2 }
DayCareMap.MON_CELLS = { { x = 2, y = 5 }, { x = 6, y = 6 } }
-- SPRITEMOVEDATA_STANDING_DOWN, and the Pokemon's walk about (Crystal's
-- SPRITEMOVEDATA_POKEMON, as the pen's visitors), a cell each way.
DayCareMap.STANDING_DOWN, DayCareMap.MOVE_POKEMON = 6, 0x16
DayCareMap.WANDER = 1

DayCareMap.SCRIPT_LADY = DayCareMap.KEY .. ":lady"
function DayCareMap.monScript(i) return DayCareMap.KEY .. ":mon:" .. i end

local function blank()
  return {
    generation = 2, palette = "PALETTE_DAY", phoneService = true, source = "gleaming_house",
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

function DayCareMap.record()
  local def = blank()
  def.id, def.group, def.map = DayCareMap.ID, DayCareMap.GROUP, DayCareMap.MAP
  def.tileset, def.tilesetId = DayCareMap.TILESET, DayCareMap.TILESET_ID
  def.width, def.height, def.borderBlock = DayCareMap.W, DayCareMap.H, 0
  def.blocks = {}
  for i, b in ipairs(DayCareMap.BLOCKS) do def.blocks[i] = b end
  def.environment, def.environmentId = "INDOOR", 4
  def.music, def.landmark = 38, 0
  return def
end

local function look(def, maps)
  local tiles = maps[DayCareMap.TILES_FROM]
  if type(tiles) == "table" and tiles.tileset then
    def.tileset, def.tilesetId = tiles.tileset, tiles.tilesetId
  end
  local from = maps[DayCareMap.LOOK_FROM]
  if type(from) ~= "table" then return end
  for _, k in ipairs({ "music", "palette", "environment", "environmentId", "landmark" }) do
    if from[k] ~= nil then def[k] = from[k] end
  end
end

local function object(n, sprite, cell, movement, script)
  return {
    index = n, type = 0, sprite = sprite, movement = movement, x = cell.x, y = cell.y,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
    eventFlag = 0xFFFF, scriptKey = script, gleamingHouse = DayCareMap.TAG,
  }
end

-- The lady and the Pokemon left with her into the map's objects.  `mons`:
-- { [1] = sprite def or nil, [2] = ... } (the man's place, the lady's).
function DayCareMap.people(def, mons)
  def.objects = {}
  def.objects[1] = object(1, DayCareMap.LADY.sprite, DayCareMap.LADY, DayCareMap.STANDING_DOWN,
    DayCareMap.SCRIPT_LADY)
  for i, cell in ipairs(DayCareMap.MON_CELLS) do
    local sprite = mons and mons[i]
    if sprite then
      local o = object(#def.objects + 1, sprite, cell, DayCareMap.MOVE_POKEMON, DayCareMap.monScript(i))
      o.radius = { x = DayCareMap.WANDER, y = DayCareMap.WANDER }
      o.dayCarePlace = i
      def.objects[#def.objects + 1] = o
    end
  end
end

-- o = { basement = the first basement's map id, basementWarp = its stairs
--       down's warp index, mons = see people, scripts = { [key] = rows } }
function DayCareMap.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[DayCareMap.ID]
  if type(def) ~= "table" then return false end
  look(def, maps)
  for i, b in ipairs(DayCareMap.BLOCKS) do def.blocks[i] = b end
  def.warps = { { x = DayCareMap.STAIRS.x, y = DayCareMap.STAIRS.y, destMap = o.basement or "GLEAMING_HOUSE_B1F",
    destWarp = o.basementWarp or 2, gleamingHouse = DayCareMap.TAG } }
  def.bgEvents = {}
  DayCareMap.people(def, o.mons)
  data.gen2Scripts = data.gen2Scripts or {}
  for k, rows in pairs(o.scripts or {}) do data.gen2Scripts[k] = rows end
  return true
end

return DayCareMap
