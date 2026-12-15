-- The room's decorations (docs/dev/house-plan.md, "What the player sees" 4;
-- pull request 4): what stands where, what fits, and the way kept open.
-- Pure: the game's pieces come in a registry (src/DecorPieces.lua builds it).
--
-- The room is 12 by 8 cells, 6 by 4 blocks (src/Room.lua).  Five blocks are
-- the house's and never move: the PC with the radio, the back door, the
-- stairs, the table and the rug by the door.  Everything else is a piece:
--
--   wall   a block of the north row (a poster, a TV, a bookcase...)
--   block  a block of the floor rows (a plant, the bed, a flower box...)
--   wide   two floor blocks side by side (the dining table)
--   rug    a floor block walked on (Crystal's carpets); a cell piece may
--          stand on it
--   cell   one cell (a doll, a console, a trophy)
--   big    two cells by two (a big doll)
--
-- The layout (save key "decor"): { pieces = { { key, x, y } }, cover,
-- owned }.  (x, y) a block for block kinds, a cell for cell kinds; `cover`
-- the bed's look (a Crystal bed's DECO id); `owned` the catalogue's pieces
-- bought (src/Catalogue.lua).  The bed is always in: it moves, it is never
-- put away.
--
-- A piece fits when its blocks or cells are free and the way stays open:
-- from the door to the PC, the stairs, the back door, the bed, the table
-- and the visitors' cell, (5, 3).
local Decor = {}

Decor.W, Decor.H = 12, 8
Decor.BW, Decor.BH = 6, 4
Decor.FLOOR, Decor.WALL = 0x05, 0x04

-- The house's own blocks.
Decor.FIXED = {
  ["1,0"] = "pc", ["3,0"] = "backdoor", ["5,0"] = "stairs", ["2,2"] = "table", ["2,3"] = "door",
}
Decor.DOOR = { { 4, 7 }, { 5, 7 } }
-- Cells that must be reached (a cell itself, walked on).
Decor.REACH = { pc = { 2, 2 }, stairs = { 11, 1 }, backdoor = { 6, 1 }, visitor = { 5, 3 } }
Decor.TABLE = { 4, 4, 2, 2 }
-- Tops (the Gleaming cartridge's furniture plan, PR 3): a cell piece (a
-- doll, a console, a trophy) may stand on a table as well as on the floor.
-- The room's table is one: its top row (the bottom row is its legs, walked
-- past), but for the book's cell (the table's own, read for its menu:
-- Room.BOOK); so are the solid cells of a piece whose
-- registry row says `surface` (Nora's DINING TABLE and BIG TABLE).  A piece
-- on a top changes no solid cell, so the way is not affected.  Moving a
-- table with something on it is refused; putting it away puts what stands
-- on it away too.  A big doll stands on the floor only.
Decor.BOOK = { 4, 4 }
Decor.TABLE_TOP = { { 5, 4 } }

Decor.BLOCK_KINDS = { wall = true, block = true, wide = true, rug = true }
Decor.CELL_KINDS = { cell = true, big = true }

-- A new house's room: as pull request 2 made it.
function Decor.default()
  return {
    pieces = {
      { key = "bed", x = 0, y = 1 },
      { key = "house:shelf", x = 4, y = 0 },
      { key = "house:plant", x = 5, y = 2 },
      { key = "house:case", x = 2, y = 0 },
    },
    cover = 2,
  }
end

local function k(x, y) return x .. "," .. y end

-- The layout from the save, mended: a missing bed put back, pieces the
-- registry no longer knows dropped.
function Decor.layout(rec, reg)
  local out = { pieces = {}, cover = 2, owned = {} }
  if type(rec) == "table" and type(rec.owned) == "table" then
    for id, v in pairs(rec.owned) do out.owned[id] = v end
  end
  if type(rec) ~= "table" or type(rec.pieces) ~= "table" then
    local d = Decor.default()
    if type(rec) == "table" and rec.cover then d.cover = rec.cover end
    rec = d
  end
  out.cover = tonumber(rec.cover) or 2
  local bed = false
  for _, p in ipairs(rec.pieces) do
    if type(p) == "table" and reg.pieces[p.key] and tonumber(p.x) and tonumber(p.y) then
      out.pieces[#out.pieces + 1] = { key = p.key, x = tonumber(p.x), y = tonumber(p.y) }
      if p.key == "bed" then bed = true end
    end
  end
  if not bed then table.insert(out.pieces, 1, { key = "bed", x = 0, y = 1 }) end
  return out
end

function Decor.kind(reg, key)
  local p = reg.pieces[key]
  return p and p.kind
end

-- The blocks a block piece takes.
function Decor.blocksOf(reg, p)
  local kind = Decor.kind(reg, p.key)
  if kind == "wide" then return { { p.x, p.y }, { p.x + 1, p.y } } end
  if Decor.BLOCK_KINDS[kind] then return { { p.x, p.y } } end
  return {}
end

-- The cells a cell piece takes.
function Decor.cellsOf(reg, p)
  local kind = Decor.kind(reg, p.key)
  if kind == "big" then return { { p.x, p.y }, { p.x + 1, p.y }, { p.x, p.y + 1 }, { p.x + 1, p.y + 1 } } end
  if kind == "cell" then return { { p.x, p.y } } end
  return {}
end

-- The block id each block piece paints, by block.
function Decor.pieceBlocks(layout, reg)
  local out = {}
  for _, p in ipairs(layout.pieces) do
    local def = reg.pieces[p.key]
    local blocks = Decor.blocksOf(reg, p)
    for i, b in ipairs(blocks) do
      local id = def.block
      if p.key == "bed" then id = reg.cover(layout.cover) or def.block end
      if i == 2 then id = def.right end
      out[k(b[1], b[2])] = id
    end
  end
  return out
end

-- The room's 24 blocks, row by row.  reg.fixed[name] the house's own.
function Decor.blocks(layout, reg)
  local painted = Decor.pieceBlocks(layout, reg)
  local out = {}
  for by = 0, Decor.BH - 1 do
    for bx = 0, Decor.BW - 1 do
      local fixed = Decor.FIXED[k(bx, by)]
      local id = fixed and reg.fixed[fixed] or painted[k(bx, by)]
      if id == nil then id = by == 0 and Decor.WALL or Decor.FLOOR end
      out[#out + 1] = id
    end
  end
  return out
end

-- The solid cells: the blocks' collision (reg.coll(block) -> four bytes,
-- 0 is floor) and the cell pieces.  `skip` a piece index left out.
function Decor.solid(layout, reg, skip)
  local blocks = Decor.blocks(layout, reg)
  local out = {}
  for by = 0, Decor.BH - 1 do
    for bx = 0, Decor.BW - 1 do
      local c = reg.coll(blocks[by * Decor.BW + bx + 1]) or { 7, 7, 7, 7 }
      for i = 1, 4 do
        local dx, dy = (i - 1) % 2, math.floor((i - 1) / 2)
        if (c[i] or 0) ~= 0 then out[k(bx * 2 + dx, by * 2 + dy)] = true end
      end
    end
  end
  -- The way out: the rug's warp cells are walked onto.
  for _, d in ipairs(Decor.DOOR) do out[k(d[1], d[2])] = nil end
  for i, p in ipairs(layout.pieces) do
    if i ~= skip then
      for _, c in ipairs(Decor.cellsOf(reg, p)) do out[k(c[1], c[2])] = true end
    end
  end
  return out
end

-- The bed's cells that are walked on (it is read from one of them).
function Decor.bedCells(layout, reg)
  for _, p in ipairs(layout.pieces) do
    if p.key == "bed" then
      local c = reg.coll(reg.cover(layout.cover) or reg.pieces.bed.block) or {}
      local out = {}
      for i = 1, 4 do
        if (c[i] or 0) == 0 then
          out[#out + 1] = { p.x * 2 + (i - 1) % 2, p.y * 2 + math.floor((i - 1) / 2) }
        end
      end
      return out, p
    end
  end
  return {}, nil
end

-- The cells reached from the door.
function Decor.reached(layout, reg, skip)
  local solid = Decor.solid(layout, reg, skip)
  local seen, queue = {}, {}
  for _, d in ipairs(Decor.DOOR) do
    seen[k(d[1], d[2])] = true
    queue[#queue + 1] = d
  end
  local head = 1
  while queue[head] do
    local c = queue[head]
    head = head + 1
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local x, y = c[1] + d[1], c[2] + d[2]
      if x >= 0 and y >= 0 and x < Decor.W and y < Decor.H and not seen[k(x, y)] and not solid[k(x, y)] then
        seen[k(x, y)] = true
        queue[#queue + 1] = { x, y }
      end
    end
  end
  return seen
end

-- Whether a cell beside the table (not a corner) is reached.
local function besideTable(seen)
  local t = Decor.TABLE
  for x = t[1] - 1, t[1] + t[3] do
    for y = t[2] - 1, t[2] + t[4] do
      local inside = x >= t[1] and x < t[1] + t[3] and y >= t[2] and y < t[2] + t[4]
      local corner = (x == t[1] - 1 or x == t[1] + t[3]) and (y == t[2] - 1 or y == t[2] + t[4])
      if not inside and not corner and seen[k(x, y)] then return true end
    end
  end
  return false
end

-- Whether every place the player needs is reached from the door.
function Decor.reachable(layout, reg, skip)
  local seen = Decor.reached(layout, reg, skip)
  for _, c in pairs(Decor.REACH) do
    if not seen[k(c[1], c[2])] then return false end
  end
  if not besideTable(seen) then return false end
  local bed = Decor.bedCells(layout, reg)
  if #bed == 0 then return true end
  for _, c in ipairs(bed) do if seen[k(c[1], c[2])] then return true end end
  return false
end

-- The piece at a cell: a cell piece standing there first, then the block
-- piece under it.  Answers its index, or nil.
function Decor.at(layout, reg, x, y)
  for i, p in ipairs(layout.pieces) do
    for _, c in ipairs(Decor.cellsOf(reg, p)) do
      if c[1] == x and c[2] == y then return i end
    end
  end
  local bx, by = math.floor(x / 2), math.floor(y / 2)
  for i, p in ipairs(layout.pieces) do
    for _, b in ipairs(Decor.blocksOf(reg, p)) do
      if b[1] == bx and b[2] == by then return i end
    end
  end
  return nil
end

-- Where a piece would go with the cursor on cell (x, y): its (x, y).
function Decor.target(reg, key, x, y)
  if Decor.BLOCK_KINDS[Decor.kind(reg, key)] then return math.floor(x / 2), math.floor(y / 2) end
  return x, y
end

-- A block piece's blocks: inside, on the right row, not the house's, not
-- another's.  Answers nil, or why not.
local function blocksFree(layout, reg, probe, skip)
  local kind = Decor.kind(reg, probe.key)
  for _, b in ipairs(Decor.blocksOf(reg, probe)) do
    if b[1] < 0 or b[1] >= Decor.BW or b[2] < 0 or b[2] >= Decor.BH then return "out" end
    if kind == "wall" and b[2] ~= 0 then return "wall" end
    if kind ~= "wall" and b[2] == 0 then return "floor" end
    if Decor.FIXED[k(b[1], b[2])] then return "taken" end
    for i, p in ipairs(layout.pieces) do
      if i ~= skip then
        for _, o in ipairs(Decor.blocksOf(reg, p)) do
          if o[1] == b[1] and o[2] == b[2] then return "taken" end
        end
      end
    end
  end
  return nil
end

-- Whether a cell piece (not `skip`) stands on one of `cells`.
local function cellPieceOn(layout, reg, cells, skip)
  for _, c in ipairs(cells) do
    for n, p in ipairs(layout.pieces) do
      if n ~= skip then
        for _, cc in ipairs(Decor.cellsOf(reg, p)) do
          if cc[1] == c[1] and cc[2] == c[2] then return true end
        end
      end
    end
  end
  return false
end

-- The tops a cell piece may stand on: { ["x,y"] = the index of the piece
-- whose top it is, or 0 for the room's table }.  `skip`: a piece left out
-- (being moved).
function Decor.surfaces(layout, reg, skip)
  local out = {}
  for _, c in ipairs(Decor.TABLE_TOP) do out[k(c[1], c[2])] = 0 end
  for i, p in ipairs(layout.pieces) do
    local def = i ~= skip and reg.pieces[p.key]
    if def and def.surface and Decor.BLOCK_KINDS[def.kind] then
      for _, c in ipairs(Decor.solidCells(layout, reg, p)) do out[k(c[1], c[2])] = i end
    end
  end
  return out
end

-- The cell pieces standing on piece `index`'s top (indices, ascending).
function Decor.riders(layout, reg, index)
  local out = {}
  local p = layout.pieces[index]
  local def = p and reg.pieces[p.key]
  if not (def and def.surface) then return out end
  local top = {}
  for _, c in ipairs(Decor.solidCells(layout, reg, p)) do top[k(c[1], c[2])] = true end
  for i, q in ipairs(layout.pieces) do
    if i ~= index and Decor.CELL_KINDS[Decor.kind(reg, q.key)] then
      for _, c in ipairs(Decor.cellsOf(reg, q)) do
        if top[k(c[1], c[2])] then out[#out + 1] = i break end
      end
    end
  end
  return out
end

-- A cell piece's cells: inside, walked on (or a top, for a one-cell
-- piece), not the way out.
local function cellsFree(layout, reg, probe, skip)
  local solid = Decor.solid(layout, reg, skip)
  local tops = Decor.kind(reg, probe.key) == "cell" and Decor.surfaces(layout, reg, skip) or {}
  for _, c in ipairs(Decor.cellsOf(reg, probe)) do
    if c[1] < 0 or c[1] >= Decor.W or c[2] < 0 or c[2] >= Decor.H then return "out" end
    if tops[k(c[1], c[2])] then
      if cellPieceOn(layout, reg, { c }, skip) then return "taken" end
    elseif solid[k(c[1], c[2])] then return "taken" end
    for _, d in ipairs(Decor.DOOR) do
      if d[1] == c[1] and d[2] == c[2] then return "taken" end
    end
  end
  return nil
end

-- The cells a block piece makes solid.
function Decor.solidCells(layout, reg, probe)
  local def = reg.pieces[probe.key]
  local out = {}
  for i, b in ipairs(Decor.blocksOf(reg, probe)) do
    local block = def.block
    if probe.key == "bed" then block = reg.cover(layout.cover) or block end
    if i == 2 then block = def.right end
    local c = reg.coll(block) or {}
    for j = 1, 4 do
      if (c[j] or 0) ~= 0 then
        out[#out + 1] = { b[1] * 2 + (j - 1) % 2, b[2] * 2 + math.floor((j - 1) / 2) }
      end
    end
  end
  return out
end

-- Whether piece `key` fits at its (x, y), the piece `skip` (being moved)
-- left out.  Answers true, or false and why: "wall" (it goes on the wall),
-- "floor" (on the floor), "taken", "out", "blocked".
function Decor.fits(layout, reg, key, x, y, skip)
  local kind = Decor.kind(reg, key)
  if not kind then return false, "taken" end
  local probe = { key = key, x = x, y = y }
  local block = Decor.BLOCK_KINDS[kind]
  local why
  if block then why = blocksFree(layout, reg, probe, skip) else why = cellsFree(layout, reg, probe, skip) end
  if why then return false, why end
  -- A block piece is refused where its solid cells fall on a cell piece.
  if block and cellPieceOn(layout, reg, Decor.solidCells(layout, reg, probe), skip) then return false, "taken" end
  local trial = { pieces = {}, cover = layout.cover }
  for i, p in ipairs(layout.pieces) do if i ~= skip then trial.pieces[#trial.pieces + 1] = p end end
  trial.pieces[#trial.pieces + 1] = probe
  if not Decor.reachable(trial, reg) then return false, "blocked" end
  return true
end

-- Sets up `key` at (x, y) (after `fits`).  Answers the new piece's index.
function Decor.place(layout, key, x, y)
  layout.pieces[#layout.pieces + 1] = { key = key, x = x, y = y }
  return #layout.pieces
end

function Decor.move(layout, index, x, y)
  local p = layout.pieces[index]
  if p then p.x, p.y = x, y end
end

-- Puts a piece away (never the bed).  Answers its key.
function Decor.remove(layout, index)
  local p = layout.pieces[index]
  if not p or p.key == "bed" then return nil end
  table.remove(layout.pieces, index)
  return p.key
end

-- Puts a piece away with what stands on its top.  Answers its key (nil
-- for the bed) and how many riders went with it.
function Decor.putAway(layout, reg, index)
  local p = layout.pieces[index]
  if not p or p.key == "bed" then return nil, 0 end
  local riders = Decor.riders(layout, reg, index)
  local key = Decor.remove(layout, index)
  for n = #riders, 1, -1 do
    local r = riders[n]
    Decor.remove(layout, r > index and r - 1 or r)
  end
  return key, #riders
end

-- Puts everything away but the bed.  Answers how many.
function Decor.clear(layout)
  local n = 0
  for i = #layout.pieces, 1, -1 do
    if Decor.remove(layout, i) then n = n + 1 end
  end
  return n
end

-- Whether a piece stands in the room.
function Decor.placed(layout, key)
  for i, p in ipairs(layout.pieces) do if p.key == key then return i end end
  return nil
end

-- The cells read for a piece that opens a screen: the trophy case's lower
-- left cell, faced from the floor below; a picture's (`onWall`) two wall
-- cells.  Answers
-- { { x, y, opens } }.
function Decor.reads(layout, reg)
  local out = {}
  for _, p in ipairs(layout.pieces) do
    local def = reg.pieces[p.key]
    if def and def.opens and def.kind == "wall" and def.onWall then
      -- A picture on the wall (the photo): its two wall cells, read from
      -- the floor below them.
      out[#out + 1] = { x = p.x * 2, y = p.y * 2, opens = def.opens }
      out[#out + 1] = { x = p.x * 2 + 1, y = p.y * 2, opens = def.opens }
    elseif def and def.opens and def.kind == "wall" then
      out[#out + 1] = { x = p.x * 2, y = p.y * 2 + 1, opens = def.opens }
    end
  end
  return out
end

-- The cell pieces as the room's objects: { key, x, y, sprite, big, onTop
-- (on a table, not the floor) }.
function Decor.objects(layout, reg)
  local out = {}
  local tops = Decor.surfaces(layout, reg)
  for _, p in ipairs(layout.pieces) do
    local def = reg.pieces[p.key]
    if Decor.CELL_KINDS[def.kind] then
      out[#out + 1] = { key = p.key, x = p.x, y = p.y, sprite = def.sprite, big = def.kind == "big",
        onTop = def.kind == "cell" and tops[k(p.x, p.y)] ~= nil or nil }
    end
  end
  return out
end

return Decor
