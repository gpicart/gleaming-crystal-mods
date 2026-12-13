-- The basement (docs/dev/house-plan.md, pull request 8): the house's first
-- basement, a map of the mod's own down the room's stairs.
--
--   Basement.record()          the map, for mod.content.maps:register
--   Basement.apply(data, o)    its look, blocks, stairs, events, scripts
--   Basement.people(def, has)  the services' people in or out, by upgrade
--
-- 12 by 8 cells (6 by 4 blocks) of Crystal's ground floor tiles
-- (TILESET_PLAYERS_HOUSE, PLAYERS_HOUSE_1F's), so its stairs go up where
-- the room's go down:
--
--   05 RP 05 1b 05 0a    the Day-Care's way down (pull request 9), the
--   03 03 03 CT CT 03    record player, the bookcase, the stairs up; a
--   03 03 03 03 03 03    shop counter (CT) with the clerk behind it; plain
--   03 03 03 03 03 03    floor, where the dummy and the others stand.
--
-- The counter is Crystal's kitchen counter (block 25, the floor above, the
-- counter below) made a block of its own whose counter cells are talked
-- across (COLL_COUNTER), as a mart's.
--
-- RP is the RECORD PLAYER's place: Crystal's radio stand (block 1a) once it
-- is bought, the bare wall before.  The map is in Cherrygrove's group (26),
-- number 112.
--
-- Pure but for the game's data tables `apply` writes.
local Room = require((...):gsub("Basement$", "") .. "Room")
local Basement = {}

Basement.ID = "GLEAMING_HOUSE_B1F"
Basement.GROUP, Basement.MAP = 26, 112
Basement.TILES_FROM = "PLAYERS_HOUSE_1F"
Basement.LOOK_FROM = "CHERRYGROVE_GYM_SPEECH_HOUSE"
Basement.TILESET, Basement.TILESET_ID = "TILESET_PLAYERS_HOUSE", 19
Basement.W, Basement.H = 6, 4
Basement.TAG = "gleaming_house:basement"
Basement.KEY = "gleaming_house:basement"

Basement.B = {
  WALL = 0x05, CORNER = 0x05, FLOOR = 0x03, SHELF = 0x1b, STAIRS = 0x0a, RECORD = 0x1a,
}
local B = Basement.B
-- The record player's block: RECORD once bought, WALL before.
Basement.RP = "record"
Basement.CT = "counter"
B.COUNTER = 0x25
Basement.COLL_COUNTER = 0x90
Basement.BLOCKS = {
  B.WALL, Basement.RP, B.WALL, B.SHELF, B.WALL, B.STAIRS,
  B.FLOOR, B.FLOOR, B.FLOOR, Basement.CT, Basement.CT, B.FLOOR,
  B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR,
  B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR,
}
Basement.RECORD_BLOCK = { x = 1, y = 0 }

-- Cells.  The stairs up (the block's top right, as the room's stairs
-- down); the record player (the radio stand's cell), read from below.
Basement.STAIRS = { x = 11, y = 0 }
Basement.RECORD = { x = 2, y = 1 }

-- The services' people: where they stand, Crystal's sprites.  Pull
-- request 9's (the TM counter, the Tutor Master, the trainer) keep their
-- places free.
Basement.PEOPLE = {
  shop = { sprite = "SPRITE_CLERK", x = 7, y = 2, facing = "down" },
  dummy = { sprite = "SPRITE_SUDOWOODO", x = 2, y = 5, facing = "down", still = true },
}
Basement.ORDER = { "shop", "dummy" }
-- SPRITEMOVEDATA_STANDING_DOWN (6) and _STILL (1).
Basement.STANDING_DOWN, Basement.STILL = 6, 1

local function key(name) return Basement.KEY .. ":" .. name end
Basement.SCRIPT_RECORD = key("record")
Basement.SCRIPT_SHOP = key("shop")
Basement.SCRIPT_DUMMY = key("dummy")
Basement.SCRIPTS = { shop = Basement.SCRIPT_SHOP, dummy = Basement.SCRIPT_DUMMY }

-- bg events: BGEVENT_READ.
local BG_READ = 0

local function blank()
  return {
    generation = 2, palette = "PALETTE_DAY", phoneService = true, source = "gleaming_house",
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

function Basement.record()
  local def = blank()
  def.id, def.group, def.map = Basement.ID, Basement.GROUP, Basement.MAP
  def.tileset, def.tilesetId = Basement.TILESET, Basement.TILESET_ID
  def.width, def.height, def.borderBlock = Basement.W, Basement.H, 0
  def.blocks = {}
  for i = 1, Basement.W * Basement.H do def.blocks[i] = B.FLOOR end
  def.environment, def.environmentId = "INDOOR", 4
  def.music, def.landmark = 38, 0
  return def
end

local function look(def, maps)
  local tiles = maps[Basement.TILES_FROM]
  if type(tiles) == "table" and tiles.tileset then
    def.tileset, def.tilesetId = tiles.tileset, tiles.tilesetId
  end
  local from = maps[Basement.LOOK_FROM]
  if type(from) ~= "table" then return end
  for _, k in ipairs({ "music", "palette", "environment", "environmentId", "landmark" }) do
    if from[k] ~= nil then def[k] = from[k] end
  end
end

-- The counter's two blocks in the tileset `ts` (made once): the kitchen
-- counter cut in a left and a right half, so the two read as one counter
-- (the middle tiles repeated where Crystal's block has its other end),
-- their bottom cells talked across.
function Basement.counter(ts)
  local coll = {}
  for i, v in ipairs(ts.collision[B.COUNTER + 1]) do coll[i] = v end
  coll[3], coll[4] = Basement.COLL_COUNTER, Basement.COLL_COUNTER
  local src = ts.blocks[B.COUNTER + 1]
  local left, right = {}, {}
  for i, v in ipairs(src) do left[i], right[i] = v, v end
  -- Rows 3 and 4 of the block (tiles 9-12, 13-16): 2 and 3 are the
  -- counter's middle; 1 its left end, 4 its right end.
  for _, row in ipairs({ 8, 12 }) do
    left[row + 4] = src[row + 2]
    right[row + 1] = src[row + 2]
  end
  return Room.block(ts, left, coll), Room.block(ts, right, coll)
end

-- The blocks for `has(key)` (the upgrades bought); `counter` the
-- counter's two block ids.  Answers how many blocks changed (a map already
-- drawn must be redrawn then).
function Basement.paint(def, has, counter)
  local changed = 0
  local seen = 0
  for i, b in ipairs(Basement.BLOCKS) do
    local want = b
    if b == Basement.RP then want = has("record") and B.RECORD or B.WALL end
    if b == Basement.CT then
      seen = seen + 1
      want = counter and counter[seen] or B.COUNTER
    end
    if def.blocks[i] ~= want then
      def.blocks[i] = want
      changed = changed + 1
    end
  end
  return changed
end

-- The services' people into the map's objects, those bought only.
function Basement.people(def, has)
  def.objects = def.objects or {}
  for i = #def.objects, 1, -1 do
    local o = def.objects[i]
    if type(o) == "table" and o.gleamingHouse then table.remove(def.objects, i) end
  end
  local n = 0
  for _, o in ipairs(def.objects) do n = math.max(n, o.index or 0) end
  for _, who in ipairs(Basement.ORDER) do
    local p = Basement.PEOPLE[who]
    if has(who) then
      n = n + 1
      table.insert(def.objects, {
        index = n, type = 0, sprite = p.sprite,
        movement = p.still and Basement.STILL or Basement.STANDING_DOWN,
        x = p.x, y = p.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
        sight = 0, eventFlag = 0xFFFF, scriptKey = Basement.SCRIPTS[who],
        gleamingHouse = who,
      })
    end
  end
end

-- o = { roomWarp = the room's stairs' warp index, has = fn(key),
--       scripts = { [key] = rows }, text = { [key] = text } }
function Basement.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[Basement.ID]
  if type(def) ~= "table" then return false end
  look(def, maps)
  local has = o.has or function() return false end
  local ts = data.gen2Tilesets and data.gen2Tilesets[def.tileset]
  if not (ts and ts.blocks and ts.collision and ts.blocks[B.COUNTER + 1]) then return false end
  Basement.paint(def, has, { Basement.counter(ts) })
  def.warps = { { x = Basement.STAIRS.x, y = Basement.STAIRS.y, destMap = "GLEAMING_HOUSE_1F",
    destWarp = o.roomWarp or 3, gleamingHouse = Basement.TAG } }
  def.bgEvents = {}
  if has("record") then
    table.insert(def.bgEvents, { kind = BG_READ, x = Basement.RECORD.x, y = Basement.RECORD.y,
      scriptKey = Basement.SCRIPT_RECORD, gleamingHouse = Basement.TAG })
  end
  Basement.people(def, has)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for k, body in pairs(o.text or {}) do data.gen2Text[k] = body end
  for k, rows in pairs(o.scripts or {}) do data.gen2Scripts[k] = rows end
  return true
end

return Basement
