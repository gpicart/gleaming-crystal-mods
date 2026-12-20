-- The basements' posters, plants, crib and rug, as Gleaming Crystal's
-- (cart/runtime/HouseBasementDecor.lua; gpicart, 2026-12-20).
--
-- Both basements are drawn with Crystal's ground floor tiles
-- (TILESET_PLAYERS_HOUSE), which hold no poster and no plant.  Crystal's
-- bedroom (TILESET_PLAYERS_ROOM) has them: its posters, plants, beds and
-- carpets.  Their 8x8 tiles are copied from the player's own ROM picture of
-- the bedroom's tiles into free slots of the ground floor's sheet (at run
-- time, World:atlasFor in main.lua), and blocks of the ground floor's own
-- wall and floor with those pieces on them are added to its tileset, past
-- its own.  Nothing of the ROM is shipped.
--
--   BasementDecor.plan()                 pure: the copies and the blocks
--   BasementDecor.register(ph, room, TA) the blocks and tile palettes into
--                                        the ground floor's tileset: ids
--   BasementDecor.paint(def, ids)        the pieces into a basement's map
--   BasementDecor.repaint(atlas, roomData, per) the sheet with the tiles
local BasementDecor = {}

BasementDecor.TILESET = "TILESET_PLAYERS_HOUSE"
BasementDecor.FROM = "TILESET_PLAYERS_ROOM"
-- Free slots of the ground floor's sheet (bank 0 past what it fills).
BasementDecor.FIRST = 0x60

-- Crystal's collision values: floor, wall.
local F, W = 0x00, 0x07
-- A bedroom tile: "r" .. its id; a number is the ground floor's own tile
-- ($11 its wall, $01 its floor).
local function r(id) return { room = id } end
local WL, FL = 0x11, 0x01

-- The pieces: 16 tiles (four rows of four) and the four cells' collision
-- (top left, top right, bottom left, bottom right).
BasementDecor.PIECES = {
  -- The bedroom's posters (blocks $23-$25): the picture on the block's
  -- left half, the ground floor's wall on its right.
  { id = "pikachu", tiles = { r(0x4e), r(0x4f), WL, WL, r(0x5e), r(0x5f), WL, WL, FL, FL, FL, FL, FL, FL, FL, FL },
    coll = { W, W, F, F } },
  { id = "clefairy", tiles = { r(0x0e), r(0x0f), WL, WL, r(0x1e), r(0x1f), WL, WL, FL, FL, FL, FL, FL, FL, FL, FL },
    coll = { W, W, F, F } },
  { id = "jigglypuff", tiles = { r(0x2e), r(0x2f), WL, WL, r(0x3e), r(0x3f), WL, WL, FL, FL, FL, FL, FL, FL, FL,
    FL }, coll = { W, W, F, F } },
  -- The Tropicplant (block $21): on the block's right column, its top cell
  -- solid.
  { id = "plant", tiles = { FL, FL, r(0x47), r(0x48), FL, FL, r(0x57), r(0x58), FL, FL, r(0x46), r(0x56), FL, FL,
    FL, FL }, coll = { F, W, F, F } },
  -- The crib: the pink bed (block $1c, its left column), with the plant on
  -- the right column.
  { id = "crib", tiles = { r(0x03), r(0x04), r(0x47), r(0x48), r(0x09), r(0x0a), r(0x57), r(0x58), r(0x19), r(0x1a),
    r(0x46), r(0x56), r(0x33), r(0x34), FL, FL }, coll = { W, W, W, F } },
  -- The red carpet's fill (block $09), a rug walked on.
  { id = "rug", tiles = { r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d),
    r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d), r(0x0d) }, coll = { F, F, F, F } },
}
BasementDecor.BY_ID = {}
for _, p in ipairs(BasementDecor.PIECES) do BasementDecor.BY_ID[p.id] = p end

-- Where they go: { bx, by, piece } by map (the maps' own blocks stay
-- elsewhere; src/Basement.lua and src/DayCareMap.lua).
BasementDecor.LAYOUT = {
  GLEAMING_HOUSE_B1F = {
    { 1, 0, "pikachu" },    -- beside the Day-Care's stairs
    { 4, 0, "clefairy" },   -- beside the stairs up
    { 5, 3, "plant" },      -- the south-east corner
  },
  GLEAMING_HOUSE_B2F = {
    { 1, 0, "jigglypuff" },
    { 2, 0, "pikachu" },
    { 5, 1, "crib" },       -- against the east wall, above the toys' table
    { 2, 1, "rug" },        -- before the lady
    { 3, 1, "rug" },
  },
}

-- The plan, pure: { copies = { { tile, slot } }, blocks = { [id] = { tiles,
-- coll } } }, in BasementDecor.PIECES' order.
function BasementDecor.plan()
  local slotOf, copies, blocks = {}, {}, {}
  local nextSlot = BasementDecor.FIRST
  for _, p in ipairs(BasementDecor.PIECES) do
    local out = {}
    for i, t in ipairs(p.tiles) do
      if type(t) == "table" then
        local slot = slotOf[t.room]
        if not slot then
          slot = nextSlot
          nextSlot = nextSlot + 1
          slotOf[t.room] = slot
          copies[#copies + 1] = { tile = t.room, slot = slot }
        end
        out[i] = slot
      else
        out[i] = t
      end
    end
    local coll = {}
    for i, c in ipairs(p.coll) do coll[i] = c end
    blocks[p.id] = { tiles = out, coll = coll }
  end
  return { copies = copies, blocks = blocks }
end

-- The blocks and the copied tiles' palettes into the ground floor's
-- tileset, once: answers { [piece id] = block id }.  `TileAttrs` the
-- engine's (a bedroom tile's palette and bank).
function BasementDecor.register(ph, room, TileAttrs)
  if type(ph) ~= "table" or type(ph.blocks) ~= "table" then return nil end
  if ph.gleamingHouseBasement then return ph.gleamingHouseBasement end
  local plan = BasementDecor.plan()
  ph.collision = ph.collision or {}
  ph.tileAttrs = ph.tileAttrs or {}
  ph.tilePalettes = ph.tilePalettes or {}
  for _, c in ipairs(plan.copies) do
    local a = TileAttrs and TileAttrs.forTile(room, c.tile) or { palette = 1 }
    c.sheet = TileAttrs and TileAttrs.sheetTileId(c.tile, a) or c.tile
    ph.tileAttrs[c.slot + 1] = { palette = a.palette or 1, vramBank = 0, priority = a.priority or false,
      xFlip = a.xFlip or false, yFlip = a.yFlip or false }
    ph.tilePalettes[c.slot + 1] = a.palette or 1
  end
  local ids = {}
  for _, p in ipairs(BasementDecor.PIECES) do
    local b = plan.blocks[p.id]
    ph.blocks[#ph.blocks + 1] = b.tiles
    ph.collision[#ph.blocks] = b.coll
    ids[p.id] = #ph.blocks - 1
  end
  ph.gleamingHouseBasement = ids
  ph.gleamingHouseBasementCopies = plan.copies
  return ids
end

-- The pieces into a basement's blocks (after its own are painted).
-- Answers how many blocks changed.
function BasementDecor.paint(def, ids)
  local list = type(def) == "table" and BasementDecor.LAYOUT[def.id]
  if not (list and ids and type(def.blocks) == "table" and def.width) then return 0 end
  local n = 0
  for _, b in ipairs(list) do
    local id = ids[b[3]]
    local at = b[2] * def.width + b[1] + 1
    if id and def.blocks[at] ~= id then
      def.blocks[at] = id
      n = n + 1
    end
  end
  return n
end

-- The copied tiles into a picture of the ground floor's sheet (anything
-- with setPixel), from the bedroom's sheet's picture (anything with
-- getPixel); `per` tiles a row.
function BasementDecor.copyInto(data, roomData, copies, per)
  per = per or 16
  for _, c in ipairs(copies or {}) do
    local from = c.sheet or c.tile
    local sx, sy = (from % 16) * 8, math.floor(from / 16) * 8
    local dx, dy = (c.slot % per) * 8, math.floor(c.slot / per) * 8
    for y = 0, 7 do
      for x = 0, 7 do
        data:setPixel(dx + x, dy + y, roomData:getPixel(sx + x, sy + y))
      end
    end
  end
  return data
end

-- The game's sheet as drawn with the tiles copied in: a new Image.  Needs
-- LOVE's graphics.
function BasementDecor.repaint(atlas, roomData, copies, per)
  local w, h = atlas:getDimensions()
  local canvas = love.graphics.newCanvas(w, h)
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setBlendMode("replace")
  love.graphics.draw(atlas, 0, 0)
  love.graphics.pop()
  local data = BasementDecor.copyInto(canvas:newImageData(), roomData, copies, per)
  local image = love.graphics.newImage(data)
  image:setFilter("nearest", "nearest")
  return image
end

return BasementDecor
