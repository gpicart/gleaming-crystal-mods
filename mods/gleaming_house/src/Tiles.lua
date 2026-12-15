-- The room's tiles (docs/dev/house-plan.md, pull request 4): Crystal's
-- bedroom tileset (TILESET_PLAYERS_ROOM) with the furniture of Crystal's
-- other homes added to it, so the catalogue's pieces stand in the room.
--
--   Tiles.build(data, o)   makes TILESET_GLEAMING_HOUSE once and answers
--                          { id, blocks = { [piece id] = block id } }
--
-- Nothing is drawn and nothing of the ROM is shipped: the sheet is the
-- bedroom's own picture with the pieces' 8x8 tiles copied from the player's
-- ROM's other tileset pictures into the bedroom's unused tile slots, when
-- the engine first asks for it (Assets.compose).  Each copied tile keeps
-- its palette slot (every indoor tileset shares the same eight palettes).
-- A piece's floor and wall tiles are swapped for the bedroom's own, so a
-- piece from the Johto homes' chequered floor stands on the bedroom's wood.
--
-- A piece is a block of its tileset: { id, from, block }, plus `floor` and
-- `wall`, that tileset's floor and wall tile ids.  Its collision is the
-- source block's.
local Tiles = {}
local CaseArt = require((...):gsub("Tiles$", "") .. "CaseArt")
local PhotoArt = require((...):gsub("Tiles$", "") .. "PhotoArt")

Tiles.ID = "TILESET_GLEAMING_HOUSE"
Tiles.BASE = "TILESET_PLAYERS_ROOM"
Tiles.IMAGE = "gleaming_house/room_tiles.png"
-- The bedroom's floor and wall tiles.
Tiles.FLOOR, Tiles.WALL = 0x01, 0x02
-- The bedroom's plain wall block (its collision lends the case's).
Tiles.WALL_BLOCK = 0x04

-- Where Crystal's tilesets keep their floor and wall.
Tiles.FROM = {
  TILESET_PLAYERS_HOUSE = { floor = 0x01, wall = 0x11 },
  TILESET_HOUSE = { floor = 0x01, wall = 0x00 },
}

-- Tile slots the bedroom's picture leaves empty: the rest of VRAM bank 0
-- and all of bank 1.
function Tiles.freeSlots(base)
  local used = {}
  for _, b in ipairs(base.blocks or {}) do
    for _, t in ipairs(b) do used[t] = true end
  end
  local out = {}
  for t = 0x60, 0xff do
    if not used[t] then out[#out + 1] = t end
  end
  return out
end

local function copyList(t)
  local out = {}
  for i, v in ipairs(t or {}) do out[i] = v end
  return out
end

local function copyAttr(a)
  if type(a) ~= "table" then return nil end
  local out = {}
  for k, v in pairs(a) do out[k] = v end
  return out
end

-- The plan of the new tileset, pure: which source tiles go to which slot
-- and the blocks they make.  `pieces` as above; `tilesets` the game's.
-- Answers plan = { copies = { { from, tile, slot } }, blocks = { [id] =
-- { tiles, coll } } } or nil, why.
function Tiles.plan(base, pieces, tilesets)
  local free = Tiles.freeSlots(base)
  local nextFree = 1
  local slotOf = {}
  local copies, blocks = {}, {}
  for _, p in ipairs(pieces) do
    local src = tilesets[p.from]
    local where = Tiles.FROM[p.from]
    local tiles = src and src.blocks and src.blocks[p.block + 1]
    local coll = src and src.collision and src.collision[p.block + 1]
    if not (where and tiles and coll) then return nil, "no block " .. tostring(p.id) end
    local out = {}
    for i, t in ipairs(tiles) do
      if t == where.floor then
        out[i] = Tiles.FLOOR
      elseif t == where.wall then
        out[i] = Tiles.WALL
      else
        local key = p.from .. ":" .. t
        local slot = slotOf[key]
        if not slot then
          slot = free[nextFree]
          if not slot then return nil, "no room for " .. tostring(p.id) end
          nextFree = nextFree + 1
          slotOf[key] = slot
          copies[#copies + 1] = { from = p.from, tile = t, slot = slot }
        end
        out[i] = slot
      end
    end
    blocks[p.id] = { tiles = out, coll = copyList(coll) }
  end
  return { copies = copies, blocks = blocks, used = nextFree - 1 }
end

-- The sheet's tile at (slot) from tile `tile` of `img` (16 tiles a row).
local function blit(dst, src, tile, slot)
  local sx, sy = (tile % 16) * 8, math.floor(tile / 16) * 8
  local dx, dy = (slot % 16) * 8, math.floor(slot / 16) * 8
  dst:paste(src, dx, dy, sx, sy, 8, 8)
end

-- The bedroom's tileset copied: its blocks, collision and palettes, the
-- sheet ours; `firstFree` the first block after the bedroom's with tiles.
function Tiles.copy(base)
  local ts = {}
  for k, v in pairs(base) do ts[k] = v end
  ts.id, ts.gleamingHouse, ts.source = Tiles.ID, true, "gleaming_house"
  ts.blocks, ts.collision = {}, {}
  for i, b in ipairs(base.blocks) do ts.blocks[i] = copyList(b) end
  for i, c in ipairs(base.collision) do ts.collision[i] = copyList(c) end
  ts.tileAttrs, ts.tilePalettes = {}, {}
  for k, a in pairs(base.tileAttrs or {}) do ts.tileAttrs[k] = copyAttr(a) end
  for k, v in pairs(base.tilePalettes or {}) do ts.tilePalettes[k] = v end
  ts.image = Tiles.IMAGE
  local last = 0
  for i, b in ipairs(base.blocks) do
    for _, t in ipairs(b) do if t ~= 0 then last = i break end end
  end
  ts.firstFree = last
  return ts
end

-- The sheet, made when the engine first asks for it: the bedroom's picture
-- with the copied tiles pasted in.
function Tiles.compose(Assets, base, tilesets, copies, drawn)
  Assets.compose(Tiles.IMAGE, function()
    local out = Assets.imageData(base.image):clone()
    local cache = {}
    for _, c in ipairs(copies) do
      local from = tilesets[c.from].image
      cache[from] = cache[from] or Assets.imageData(from)
      blit(out, cache[from], c.sheet or c.tile, c.slot)
    end
    Tiles.paint(out, drawn or {})
    return out
  end)
end

-- ------------------------------------------------------------ drawn tiles
-- The trophy case (pull request 11) is drawn, not copied: src/CaseArt.lua.
-- Its block: the case's two tile columns on the left, the bedroom's wall
-- (top half) and floor (bottom half) on the right; the case's two cells
-- solid, the floor's walked on.

-- The case's eight tiles in the free slots after `used` copied ones:
-- { { slot, tx, ty, palette } }, or nil when there is no room.
function Tiles.caseTiles(base, used)
  local free = Tiles.freeSlots(base)
  local out = {}
  for ty = 0, 3 do
    for tx = 0, 1 do
      local slot = free[used + #out + 1]
      if not slot then return nil end
      out[#out + 1] = { slot = slot, tx = tx, ty = ty, palette = CaseArt.PALETTES[ty + 1] }
    end
  end
  return out
end

-- The case's block (16 tile ids, four rows of four) and its collision.
function Tiles.caseBlock(tiles, wallColl)
  local at = {}
  for _, t in ipairs(tiles) do at[t.ty * 2 + t.tx] = t.slot end
  local out = {}
  for r = 0, 3 do
    for c = 0, 3 do
      if c < 2 then out[#out + 1] = at[r * 2 + c]
      elseif r < 2 then out[#out + 1] = Tiles.WALL
      else out[#out + 1] = Tiles.FLOOR end
    end
  end
  local solid = (wallColl and wallColl[1]) or 7
  return out, { solid, solid, solid, 0 }
end

-- The Champion Photo (src/PhotoArt.lua): eight tiles, four by two, in the
-- free slots after `used` ones, in the wall tile's palette (its "." pixels
-- are the wall's own).
function Tiles.photoTiles(base, used, palette)
  local free = Tiles.freeSlots(base)
  local out = {}
  for ty = 0, 1 do
    for tx = 0, 3 do
      local slot = free[used + #out + 1]
      if not slot then return nil end
      out[#out + 1] = { slot = slot, tx = tx, ty = ty, palette = palette, art = "photo" }
    end
  end
  return out
end

-- The photo's block: the bedroom's wall block with the photo over its top
-- half; its collision the wall block's.
function Tiles.photoBlock(tiles, wallTiles, wallColl)
  local out = {}
  for i = 1, 16 do out[i] = wallTiles and wallTiles[i] or (i <= 8 and Tiles.WALL or Tiles.FLOOR) end
  for _, t in ipairs(tiles) do out[t.ty * 4 + t.tx + 1] = t.slot end
  return out, copyList(wallColl or { 7, 7, 0, 0 })
end

-- The sheet's grey for a shade: 0 white .. 3 black (the palette is put on
-- when the map is baked).
function Tiles.grey(shade) return (3 - shade) * 85 / 255 end

-- Draws the drawn tiles into a picture of the sheet (an ImageData, or
-- anything with setPixel), 16 tiles a row.
-- The photo's "." pixels copy the wall tile's (Tiles.WALL) from the same
-- picture.
function Tiles.paint(data, drawn)
  local wx, wy = (Tiles.WALL % 16) * 8, math.floor(Tiles.WALL / 16) * 8
  for _, t in ipairs(drawn) do
    local px = t.art == "photo" and PhotoArt.tile(t.tx, t.ty) or CaseArt.tile(t.tx, t.ty)
    local x0, y0 = (t.slot % 16) * 8, math.floor(t.slot / 16) * 8
    for y = 1, 8 do
      for x = 1, 8 do
        local shade = px[y][x]
        if shade == false then
          local r, g, b, a = data:getPixel(wx + x - 1, wy + y - 1)
          data:setPixel(x0 + x - 1, y0 + y - 1, r, g, b, a)
        else
          local g = Tiles.grey(shade)
          data:setPixel(x0 + x - 1, y0 + y - 1, g, g, g, 1)
        end
      end
    end
  end
  return data
end

-- Each copied tile's palette and flips, from its own tileset's.
function Tiles.attrs(ts, tilesets, copies, TileAttrs)
  for _, c in ipairs(copies) do
    local a = TileAttrs and TileAttrs.forTile(tilesets[c.from], c.tile) or { palette = 1 }
    c.sheet = TileAttrs and TileAttrs.sheetTileId(c.tile, a) or c.tile
    ts.tileAttrs[c.slot + 1] = { palette = a.palette or 1, vramBank = c.slot >= 0x80 and 1 or 0,
      priority = a.priority or false, xFlip = a.xFlip or false, yFlip = a.yFlip or false }
    ts.tilePalettes[c.slot + 1] = a.palette or 1
  end
end

-- The drawn pieces into `ts` after the furniture, from block `n`: the
-- trophy case, then the Champion Photo; their ids into `ids`.  Answers the
-- drawn tiles (for the sheet), or nil.
local function setAttr(ts, t)
  ts.tileAttrs[t.slot + 1] = { palette = t.palette, vramBank = t.slot >= 0x80 and 1 or 0,
    priority = false, xFlip = false, yFlip = false }
  ts.tilePalettes[t.slot + 1] = t.palette
end

function Tiles.addDrawn(ts, base, used, n, ids)
  local drawn = Tiles.caseTiles(base, used)
  if not drawn then return nil end
  for _, t in ipairs(drawn) do setAttr(ts, t) end
  ts.blocks[n + 1], ts.collision[n + 1] = Tiles.caseBlock(drawn, base.collision[Tiles.WALL_BLOCK + 1])
  ids.case = n
  local wallAttr = base.tileAttrs and base.tileAttrs[Tiles.WALL + 1]
  local wallPal = (type(wallAttr) == "table" and wallAttr.palette)
    or (base.tilePalettes and base.tilePalettes[Tiles.WALL + 1]) or 1
  local photo = Tiles.photoTiles(base, used + #drawn, wallPal)
  if photo then
    for _, t in ipairs(photo) do
      setAttr(ts, t)
      drawn[#drawn + 1] = t
    end
    ts.blocks[n + 2], ts.collision[n + 2] = Tiles.photoBlock(photo, base.blocks[Tiles.WALL_BLOCK + 1],
      base.collision[Tiles.WALL_BLOCK + 1])
    ids.photo = n + 1
  end
  return drawn
end

-- o = { Assets, TileAttrs } (the engine's modules; without Assets no sheet).
function Tiles.build(data, pieces, o)
  local tilesets = data and data.gen2Tilesets
  local base = tilesets and tilesets[Tiles.BASE]
  if not (base and base.blocks and base.image) then return nil, "no bedroom tiles" end
  local plan, why = Tiles.plan(base, pieces, tilesets)
  if not plan then return nil, why end
  local ts = tilesets[Tiles.ID]
  if type(ts) ~= "table" or not ts.gleamingHouse then
    ts = Tiles.copy(base)
    tilesets[Tiles.ID] = ts
  end
  Tiles.attrs(ts, tilesets, plan.copies, o and o.TileAttrs)
  local ids = {}
  local n = ts.firstFree
  for _, p in ipairs(pieces) do
    local b = plan.blocks[p.id]
    ts.blocks[n + 1], ts.collision[n + 1] = b.tiles, b.coll
    ids[p.id] = n
    n = n + 1
  end
  local drawn = Tiles.addDrawn(ts, base, plan.used, n, ids)
  if o and o.Assets and o.Assets.compose then Tiles.compose(o.Assets, base, tilesets, plan.copies, drawn) end
  return { id = Tiles.ID, blocks = ids, used = plan.used }
end

return Tiles
