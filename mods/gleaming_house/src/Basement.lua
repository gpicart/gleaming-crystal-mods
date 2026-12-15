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
--   DN 05 05 1b 05 0a    the Day-Care's way down (DN: Crystal's stairs-
--   03 03 03 CT CT 03    down block 24 once DAY CARE is bought, a wall
--   03 03 03 03 03 03    before; pull request 9), the bookcase, the stairs
--   03 03 03 03 03 03    up; a shop counter (CT) with the clerk and the TM
--                        man behind it; plain floor, where the dummy, the
--                        Tutor Master and the trainer stand.
--
-- The counter is Crystal's kitchen counter (block 25, the floor above, the
-- counter below) made a block of its own whose counter cells are talked
-- across (COLL_COUNTER), as a mart's.
--
-- The RECORD PLAYER is the room's radio (src/Room.lua).  The map is in
-- Cherrygrove's group (26), number 112.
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
  WALL = 0x05, FLOOR = 0x03, SHELF = 0x1b, STAIRS = 0x0a,
}
local B = Basement.B
Basement.CT = "counter"
Basement.DN = "down"
B.DOWN = 0x24
B.COUNTER = 0x25
Basement.COLL_COUNTER = 0x90
Basement.BLOCKS = {
  Basement.DN, B.WALL, B.WALL, B.SHELF, B.WALL, B.STAIRS,
  B.FLOOR, B.FLOOR, B.FLOOR, Basement.CT, Basement.CT, B.FLOOR,
  B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR,
  B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR, B.FLOOR,
}

-- The stairs up: the block's top right, as the room's stairs down.
Basement.STAIRS = { x = 11, y = 0 }
-- The stairs down to the Day-Care (src/DayCareMap.lua): block 24's top
-- left cell, the basement's second warp.
Basement.DOWN = { x = 0, y = 0 }
Basement.DOWN_WARP = 2

-- The services' people: where they stand, Crystal's sprites.  The TM man
-- behind the counter beside the clerk; the Tutor Master wears the move
-- tutors' sprite of gleaming_moveset (o.sprites.tutor), the only mod he
-- comes with.
Basement.PEOPLE = {
  shop = { sprite = "SPRITE_CLERK", x = 7, y = 2, facing = "down" },
  tms = { sprite = "SPRITE_SUPER_NERD", x = 9, y = 2, facing = "down" },
  dummy = { sprite = "SPRITE_SUDOWOODO", x = 2, y = 5, facing = "down", still = true },
  tutor = { sprite = "SPRITE_SCIENTIST", x = 5, y = 5, facing = "down" },
  trainer = { sprite = "SPRITE_COOLTRAINER_M", x = 9, y = 5, facing = "down" },
}
Basement.ORDER = { "shop", "tms", "dummy", "tutor", "trainer" }
-- SPRITEMOVEDATA_STANDING_DOWN (6) and _STILL (1).
Basement.STANDING_DOWN, Basement.STILL = 6, 1

local function key(name) return Basement.KEY .. ":" .. name end
Basement.SCRIPT_SHOP = key("shop")
Basement.SCRIPT_DUMMY = key("dummy")
Basement.SCRIPT_TMS = key("tms")
Basement.SCRIPT_TUTOR = key("tutor")
Basement.SCRIPT_TRAINER = key("trainer")
Basement.SCRIPTS = { shop = Basement.SCRIPT_SHOP, dummy = Basement.SCRIPT_DUMMY, tms = Basement.SCRIPT_TMS,
  tutor = Basement.SCRIPT_TUTOR, trainer = Basement.SCRIPT_TRAINER }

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

-- The counter's two blocks in the tileset `ts` (made once): Crystal's
-- kitchen counter whole, closed at the bottom (the owner saw the ROM's
-- block 25 alone as a cut table, 2026-12-15): its top edge on the block's
-- second row, its body on the third and its bottom edge (block 27's first
-- row, under it in New Bark) on the fourth; cut in a left and a right
-- half, so the two read as one counter (the middle tiles repeated where
-- Crystal's block has its other end), their bottom cells talked across.
Basement.BOTTOM = 0x27
function Basement.counter(ts)
  local coll = {}
  for i, v in ipairs(ts.collision[B.COUNTER + 1]) do coll[i] = v end
  coll[3], coll[4] = Basement.COLL_COUNTER, Basement.COLL_COUNTER
  local src = ts.blocks[B.COUNTER + 1]
  local under = ts.blocks[Basement.BOTTOM + 1] or {}
  local whole = {}
  for i = 1, 4 do
    whole[i] = src[i]
    whole[4 + i] = src[8 + i]
    whole[8 + i] = src[12 + i]
    whole[12 + i] = under[i] or src[12 + i]
  end
  local left, right = {}, {}
  for i, v in ipairs(whole) do left[i], right[i] = v, v end
  -- Rows 2 to 4 (tiles 5-16): 2 and 3 are the counter's middle; 1 its
  -- left end, 4 its right end.
  for _, row in ipairs({ 4, 8, 12 }) do
    left[row + 4] = whole[row + 2]
    right[row + 1] = whole[row + 2]
  end
  return Room.block(ts, left, coll), Room.block(ts, right, coll)
end

-- The blocks; `counter` the counter's two block ids, `down` the stairs to
-- the Day-Care open.  Answers how many blocks changed (a map already drawn
-- must be redrawn then).
function Basement.paint(def, counter, down)
  local changed = 0
  local seen = 0
  for i, b in ipairs(Basement.BLOCKS) do
    local want = b
    if b == Basement.CT then
      seen = seen + 1
      want = counter and counter[seen] or B.COUNTER
    elseif b == Basement.DN then
      want = down and B.DOWN or B.WALL
    end
    if def.blocks[i] ~= want then
      def.blocks[i] = want
      changed = changed + 1
    end
  end
  return changed
end

-- The services' people into the map's objects, those bought only.
-- `sprites`: { [who] = sprite name } in place of Basement.PEOPLE's.
function Basement.people(def, has, sprites)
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
        index = n, type = 0, sprite = (sprites and sprites[who]) or p.sprite,
        movement = p.still and Basement.STILL or Basement.STANDING_DOWN,
        x = p.x, y = p.y, radius = { x = 0, y = 0 }, hours = { -1, -1 },
        sight = 0, eventFlag = 0xFFFF, scriptKey = Basement.SCRIPTS[who],
        gleamingHouse = who,
      })
    end
  end
end

-- o = { roomWarp = the room's stairs' warp index, has = fn(key),
--       daycare = the Day-Care's map id (its stairs open with DAY CARE),
--       sprites = { [who] = sprite }, scripts = { [key] = rows },
--       text = { [key] = text } }
function Basement.apply(data, o)
  o = o or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[Basement.ID]
  if type(def) ~= "table" then return false end
  look(def, maps)
  local has = o.has or function() return false end
  local ts = data.gen2Tilesets and data.gen2Tilesets[def.tileset]
  if not (ts and ts.blocks and ts.collision and ts.blocks[B.COUNTER + 1]) then return false end
  local down = o.daycare ~= nil and has("daycare")
  Basement.paint(def, { Basement.counter(ts) }, down)
  def.warps = { { x = Basement.STAIRS.x, y = Basement.STAIRS.y, destMap = "GLEAMING_HOUSE_1F",
    destWarp = o.roomWarp or 3, gleamingHouse = Basement.TAG } }
  if down then
    def.warps[Basement.DOWN_WARP] = { x = Basement.DOWN.x, y = Basement.DOWN.y, destMap = o.daycare,
      destWarp = 1, gleamingHouse = Basement.TAG }
  end
  def.bgEvents = {}
  Basement.people(def, has, o.sprites)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for k, body in pairs(o.text or {}) do data.gen2Text[k] = body end
  for k, rows in pairs(o.scripts or {}) do data.gen2Scripts[k] = rows end
  return true
end

return Basement
