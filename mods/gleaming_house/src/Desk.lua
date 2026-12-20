-- Nora's desk in Goldenrod's Dept. Store 1F (docs/dev/house-plan.md, pull
-- request 3; the picture the owner saw: house/pr3/maqueta-escritorio.png).
--
-- Against the store's east wall, as in Gleaming: a bar on x 14 from row 3
-- to row 6 that turns east into the wall on row 6, with the brown front of
-- the receptionist's counter; a potted plant on (15, 2)-(15, 3) closes the
-- top.  Nora stands on (15, 5) and the advisor on (15, 4), both facing
-- west, and the player talks to each across the bar, from (13, 5) and
-- (13, 4), as to the receptionist.
--
-- Made only of TILESET_MART's own tiles (nothing of the ROM is copied
-- here, only tile numbers): three blocks the mod adds to the tileset, past
-- its own, written into the store's three blocks of plain floor ($04) at
-- block (7, 1), (7, 2) and (7, 3).  When Nora is not there (the option off,
-- or fewer than four badges and no house) the floor stays.
local Desk = {}

Desk.MAP = "GOLDENROD_DEPT_STORE_1F"
Desk.TILESET = "TILESET_MART"
Desk.FLOOR = 0x04

-- Crystal's collision values: floor, counter (talked across).
local F, C = 0x00, 0x90

-- The three blocks: 16 tile numbers each (four rows of four) and the four
-- cells' collision (top left, top right, bottom left, bottom right).
-- Tiles: $01 floor; $2a/$2b the counter's top corners, $3e/$3f its upright
-- (edge and top); $2e/$1e the bottom corner and edge, $18/$1a the front;
-- $4a $4b $08 $09 $89 $8a $a7 $a8 the store's potted plant (block $0b).
Desk.BLOCKS = {
  { -- (7, 1): floor above, the bar's top corner and the top arm into the
    -- wall (src/DeskArt.lua's drawn tiles $60 top, $61 arm, $62 its end)
    -- with the counter's front under it
    bx = 7, by = 1,
    tiles = { 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x2a, 0x60, 0x61, 0x62, 0x3e, 0x3f, 0x1a, 0x1a },
    collision = { F, F, C, C },
  },
  { -- (7, 2): the bar, the advisor's cell and Nora's
    bx = 7, by = 2,
    tiles = { 0x3e, 0x3f, 0x01, 0x01, 0x3e, 0x3f, 0x01, 0x01, 0x3e, 0x3f, 0x01, 0x01, 0x3e, 0x3f, 0x01, 0x01 },
    collision = { C, F, C, F },
  },
  { -- (7, 3): the turn into the wall with its front, floor below
    bx = 7, by = 3,
    tiles = { 0x2e, 0x1e, 0x1e, 0x1e, 0x18, 0x1a, 0x1a, 0x1a, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01 },
    collision = { C, C, F, F },
  },
}

-- The people, and where the player talks to each from.
Desk.NORA = { x = 15, y = 5, talk = { 13, 5 } }
Desk.ADVISOR = { x = 15, y = 4, talk = { 13, 4 } }

-- The blocks into the tileset, once: answers their ids (the tileset's
-- next free ones, remembered on the tileset).
function Desk.register(tileset)
  if type(tileset) ~= "table" or type(tileset.blocks) ~= "table" then return nil end
  if tileset.gleamingHouseDesk then return tileset.gleamingHouseDesk end
  tileset.collision = tileset.collision or {}
  local ids = {}
  for i, b in ipairs(Desk.BLOCKS) do
    local tiles = {}
    for j, t in ipairs(b.tiles) do tiles[j] = t end
    local coll = {}
    for j, c in ipairs(b.collision) do coll[j] = c end
    tileset.blocks[#tileset.blocks + 1] = tiles
    tileset.collision[#tileset.blocks] = coll
    ids[i] = #tileset.blocks - 1
  end
  tileset.gleamingHouseDesk = ids
  return ids
end

-- The store's blocks as they should be: the desk (`here`) or the floor.
-- Writes only cells that hold the floor or the desk (a map another mod
-- changed there is left alone).  Answers how many cells changed.
function Desk.paint(def, ids, here)
  if not (type(def) == "table" and type(def.blocks) == "table" and def.width and ids) then return 0 end
  local n = 0
  for i, b in ipairs(Desk.BLOCKS) do
    local at = b.by * def.width + b.bx + 1
    local want = here and ids[i] or Desk.FLOOR
    local have = def.blocks[at]
    if (have == Desk.FLOOR or have == ids[i]) and have ~= want then
      def.blocks[at] = want
      n = n + 1
    end
  end
  return n
end

-- Whether the desk is in `def` now.
function Desk.painted(def, ids)
  if not (type(def) == "table" and type(def.blocks) == "table" and def.width and ids) then return false end
  local b = Desk.BLOCKS[1]
  return def.blocks[b.by * def.width + b.bx + 1] == ids[1]
end

return Desk
