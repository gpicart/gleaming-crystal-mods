-- The house on the town (docs/dev/house-plan.md, pull request 1):
-- Cherrygrove's north-east clearing, where Crystal has a pond over two
-- blocks of grass, becomes the house's lot.
--
--   Town.apply(data, state)  puts the lot as `state` says, or takes it away
--   Town.restore(data)       Crystal's clearing again (same as state.on false)
--
-- state = { on = HOUSE option, owned = the house is the player's,
--           room = map id the door leads to, roomGroup, roomMap }
--
-- What changes on CHERRYGROVE_CITY (20 by 9 blocks, TILESET_JOHTO):
--   (17,0) (18,0)  the pond's water        -> the fenced yard (two blocks
--                                             made here from the fence and
--                                             flower blocks, drawn in code)
--   (17,1) (18,1)  grass                    -> a house's front (14 15, the
--                                             same front as Cherrygrove's
--                                             own houses)
--   (17,2)         trees                    -> sand, the path to the door
--   (18,2)         trees                    -> sand with a sign (45)
-- The door is cell (35,3).  While the house is for sale the door's cell is
-- a wall (a copy of the front block with that one cell shut) and reading it
-- says so; once owned it is a door again, with a warp to the room.
--
-- Nothing of the ROM is written here: the blocks are Crystal's own, taken
-- from the player's game; the yard's two are copies of them with some of
-- their tiles swapped.  Pure but for the data tables it writes.
local Town = {}

Town.MAP = "CHERRYGROVE_CITY"
Town.TILESET = "TILESET_JOHTO"
Town.W, Town.H = 20, 9
Town.TAG = "gleaming_house:town"
Town.KEY = "gleaming_house:town"

-- Crystal's blocks the lot is made of.
Town.B = {
  SAND = 0x01, GRASS = 0x02, FLOWERS = 0x04, TREES = 0x05,
  FRONT_L = 0x14, FRONT_R = 0x15, SIGN = 0x45,
  FENCE_TL = 0x40, FENCE_TR = 0x42,
}
-- What the clearing is in Crystal, block by block, to check the map is the
-- one this was written for before touching it.
Town.CRYSTAL = {
  { x = 17, y = 0, b = 0x58 }, { x = 18, y = 0, b = 0x59 },
  { x = 17, y = 1, b = 0x64 }, { x = 18, y = 1, b = 0x02 },
  { x = 17, y = 2, b = 0x05 }, { x = 18, y = 2, b = 0x05 },
}

-- Cells.
Town.DOOR = { x = 35, y = 3 }
Town.SIGN_AT = { x = 36, y = 4 }
-- Where the player stands coming out of the house: on the path, below the
-- door.
Town.OUTSIDE = { x = 35, y = 4 }

-- bg events: BGEVENT_READ and BGEVENT_UP.
local BG_READ, BG_UP = 0, 1

local function key(name) return Town.KEY .. ":" .. name end
Town.SCRIPT_SIGN = key("sign")
Town.SCRIPT_DOOR = key("door")

Town.TEXT = {
  forSale = "FOR SALE\fA cozy house with\na yard.\vAsk at GOLDENROD\vDEPT.STORE.",
  owned = "{PLAYER}'s HOUSE",
  locked = "The door is\nlocked.",
}

function Town.scripts(owned)
  local function say(text)
    return { { op = "opentext" }, { op = "writetext", text = text },
      { op = "waitbutton" }, { op = "closetext" }, { op = "end" } }
  end
  return {
    [Town.SCRIPT_SIGN] = say(owned and key("owned") or key("forSale")),
    [Town.SCRIPT_DOOR] = say(key("locked")),
  }
end

local function index(x, y) return y * Town.W + x + 1 end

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
function Town.block(ts, tiles, coll)
  for id = 1, #ts.blocks do
    if same(ts.blocks[id], tiles) and same(ts.collision[id], coll) then return id - 1 end
  end
  local id = #ts.blocks + 1
  ts.blocks[id], ts.collision[id] = tiles, coll
  return id - 1
end

-- The yard's two blocks.  A block is 4 by 4 tiles over 2 by 2 cells
-- (tiles row by row, collisions top-left, top-right, bottom-left,
-- bottom-right).  The fence corner keeps its fence (the top two rows and
-- the post's column) and takes the flower bed's tiles inside.  Every cell
-- is solid like the trees: the yard is seen from the town, walked in its
-- own map.
function Town.yardBlocks(ts)
  local B = Town.B
  local function make(corner, postCol)
    local fence, bed = ts.blocks[corner + 1], ts.blocks[B.FLOWERS + 1]
    local tiles = copy(fence)
    for row = 2, 3 do
      for col = 0, 3 do
        if col ~= postCol then tiles[row * 4 + col + 1] = bed[row * 4 + col + 1] end
      end
    end
    return Town.block(ts, tiles, copy(ts.collision[B.TREES + 1]))
  end
  return make(B.FENCE_TL, 0), make(B.FENCE_TR, 3)
end

-- The front with its door shut: the door cell (bottom right) takes the
-- collision of the wall beside it (bottom left).
function Town.shutFront(ts)
  local B = Town.B
  local coll = copy(ts.collision[B.FRONT_L + 1])
  coll[4] = coll[3]
  return Town.block(ts, copy(ts.blocks[B.FRONT_L + 1]), coll)
end

-- Is this the map the lot was planned on?  Every block in the clearing as
-- Crystal has it, or as this module left it.
function Town.fits(def)
  if type(def) ~= "table" or def.width ~= Town.W or def.height ~= Town.H
      or type(def.blocks) ~= "table" then
    return false
  end
  if def.gleamingHouse then return true end
  for _, c in ipairs(Town.CRYSTAL) do
    if def.blocks[index(c.x, c.y)] ~= c.b then return false end
  end
  return true
end

local function drop(list)
  local out = {}
  for _, e in ipairs(list or {}) do
    if e.gleamingHouse ~= Town.TAG then out[#out + 1] = e end
  end
  return out
end

function Town.restore(data)
  local def = data and data.gen2Maps and data.gen2Maps[Town.MAP]
  if type(def) ~= "table" or not def.gleamingHouse then return false end
  for i, b in pairs(def.gleamingHouse) do def.blocks[i] = b end
  def.gleamingHouse = nil
  def.warps, def.bgEvents = drop(def.warps), drop(def.bgEvents)
  return true
end

-- Returns true when the lot is as `state` says.
function Town.apply(data, state)
  state = state or {}
  local maps = data and data.gen2Maps
  local def = maps and maps[Town.MAP]
  if not state.on then Town.restore(data) return true end
  if not Town.fits(def) then return false end
  local ts = data.gen2Tilesets and data.gen2Tilesets[def.tileset or Town.TILESET]
  if not (ts and ts.blocks and ts.collision) then return false end
  local B = Town.B
  local yardL, yardR = Town.yardBlocks(ts)
  local front = state.owned and B.FRONT_L or Town.shutFront(ts)
  local want = {
    [index(17, 0)] = yardL, [index(18, 0)] = yardR,
    [index(17, 1)] = front, [index(18, 1)] = B.FRONT_R,
    [index(17, 2)] = B.SAND, [index(18, 2)] = B.SIGN,
  }
  def.gleamingHouse = def.gleamingHouse or {}
  for i, b in pairs(want) do
    if def.gleamingHouse[i] == nil then def.gleamingHouse[i] = def.blocks[i] end
    def.blocks[i] = b
  end
  def.warps, def.bgEvents = drop(def.warps), drop(def.bgEvents)
  table.insert(def.bgEvents, { kind = BG_READ, x = Town.SIGN_AT.x, y = Town.SIGN_AT.y,
    scriptKey = Town.SCRIPT_SIGN, gleamingHouse = Town.TAG })
  if state.owned and state.room then
    table.insert(def.warps, { x = Town.DOOR.x, y = Town.DOOR.y, destMap = state.room, destWarp = 1,
      destGroup = state.roomGroup, destMapNum = state.roomMap, gleamingHouse = Town.TAG })
  else
    table.insert(def.bgEvents, { kind = BG_UP, x = Town.DOOR.x, y = Town.DOOR.y,
      scriptKey = Town.SCRIPT_DOOR, gleamingHouse = Town.TAG })
  end
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(Town.TEXT) do data.gen2Text[key(name)] = body end
  for k, rows in pairs(Town.scripts(state.owned)) do data.gen2Scripts[k] = rows end
  return true
end

-- The lot's warp, when there is one (for the room's door out, PR 2).
function Town.warpIndex(def)
  for i, w in ipairs(def and def.warps or {}) do
    if w.gleamingHouse == Town.TAG then return i end
  end
  return nil
end

return Town
