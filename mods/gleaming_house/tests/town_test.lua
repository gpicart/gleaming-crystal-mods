-- Gleaming House PR 1 (docs/dev/house-plan.md): the house on the town
-- (src/Town.lua).  Pure Lua, no ROM: Cherrygrove and the Johto tileset are
-- small stand-ins with the clearing's blocks where Crystal has them.  The
-- real town (drawn, walked, read, saved) is the driver's
-- (tests/drivers/town.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Town = require("mods.gleaming_house.src.Town")

local function at(def, x, y) return def.blocks[y * def.width + x + 1] end

-- A stand-in of the game's data: a 20 by 9 Cherrygrove of trees with
-- Crystal's clearing, and a tileset whose blocks are told apart by their
-- first tile (the block's own id) and whose collisions by their value.
local function fake()
  local blocks = {}
  for i = 1, Town.W * Town.H do blocks[i] = 0x05 end
  local def = { width = Town.W, height = Town.H, tileset = Town.TILESET, blocks = blocks,
    warps = { { x = 17, y = 7, destMap = "CHERRYGROVE_GYM_SPEECH_HOUSE", destWarp = 1 } },
    bgEvents = { { x = 30, y = 8, kind = 0, scriptKey = "crystal" } }, objects = {} }
  for _, c in ipairs(Town.CRYSTAL) do def.blocks[c.y * Town.W + c.x + 1] = c.b end
  local ts = { blocks = {}, collision = {} }
  for id = 0, 127 do
    local tiles = {}
    for i = 1, 16 do tiles[i] = id * 16 + i end
    ts.blocks[id + 1] = tiles
    ts.collision[id + 1] = { id, id, id + 0x80, id + 0x81 }
  end
  return { gen2Maps = { [Town.MAP] = def }, gen2Tilesets = { [Town.TILESET] = ts } }, def, ts
end

local function find(list, pred)
  for _, e in ipairs(list or {}) do if pred(e) then return e end end
  return nil
end

-- For sale: the lot is drawn, the door is shut and reads, no warp.
do
  local data, def, ts = fake()
  local before = {}
  for i, b in ipairs(def.blocks) do before[i] = b end
  T.check(Town.fits(def), "Crystal's Cherrygrove is the map the lot was planned on")
  T.check(Town.apply(data, { on = true }), "the lot is put")
  T.eq(at(def, 18, 1), Town.B.FRONT_R, "the front's right half")
  T.eq(at(def, 17, 2), Town.B.SAND, "the path")
  T.eq(at(def, 18, 2), Town.B.SIGN, "the sign's block")
  T.check(at(def, 17, 0) >= 128 and at(def, 18, 0) >= 128, "the yard's two blocks are new ones")
  T.check(at(def, 17, 1) >= 128, "the front with the door shut is a new one too")
  T.eq(#ts.blocks, 131, "three blocks added to the tileset")
  local yard = ts.blocks[at(def, 17, 0) + 1]
  T.eq(yard[1], Town.B.FENCE_TL * 16 + 1, "the yard keeps the fence on top")
  T.eq(yard[9], Town.B.FENCE_TL * 16 + 9, "and the post down its left side")
  T.eq(yard[10], Town.B.FLOWERS * 16 + 10, "with the flower bed inside")
  T.eq(ts.collision[at(def, 18, 0) + 1][1], Town.B.TREES, "the yard is solid, like the trees")
  local shut = ts.collision[at(def, 17, 1) + 1]
  T.eq(shut[4], shut[3], "the door's cell is a wall while for sale")
  T.eq(ts.blocks[at(def, 17, 1) + 1][1], Town.B.FRONT_L * 16 + 1, "and looks like the front")
  for y = 0, Town.H - 1 do
    for x = 0, Town.W - 1 do
      if not (x >= 17 and x <= 18 and y <= 2) and at(def, x, y) ~= before[y * Town.W + x + 1] then
        T.check(false, ("block (%d,%d) is not the lot's and changed"):format(x, y))
      end
    end
  end
  T.eq(#def.warps, 1, "no warp while for sale")
  local sign = find(def.bgEvents, function(e) return e.scriptKey == Town.SCRIPT_SIGN end)
  T.check(sign and sign.x == Town.SIGN_AT.x and sign.y == Town.SIGN_AT.y, "the sign reads")
  T.eq(math.floor(sign.y / 2), 2, "on its block's row")
  local door = find(def.bgEvents, function(e) return e.scriptKey == Town.SCRIPT_DOOR end)
  T.check(door and door.x == Town.DOOR.x and door.y == Town.DOOR.y and door.kind == 1, "the door reads, facing up")
  T.eq(data.gen2Text["gleaming_house:town:forSale"], Town.TEXT.forSale, "the sign's text")
  local rows = data.gen2Scripts[Town.SCRIPT_SIGN]
  T.eq(rows[2].text, "gleaming_house:town:forSale", "the sign says FOR SALE")

  -- Again: nothing doubles.
  Town.apply(data, { on = true })
  T.eq(#ts.blocks, 131, "the blocks are made once")
  T.eq(#def.bgEvents, 3, "the events are not doubled")
end

-- Owned: the door is a door, with its warp; the sign has the name.
do
  local data, def = fake()
  Town.apply(data, { on = true })
  Town.apply(data, { on = true, owned = true, room = "ROOM", roomGroup = 26, roomMap = 110 })
  T.eq(at(def, 17, 1), Town.B.FRONT_L, "Crystal's own front, door open")
  local w = def.warps[Town.warpIndex(def)]
  T.check(w and w.x == Town.DOOR.x and w.y == Town.DOOR.y and w.destMap == "ROOM"
    and w.destGroup == 26 and w.destMapNum == 110, "the door's warp to the room")
  T.eq(Town.warpIndex(def), 2, "after Crystal's own warps")
  T.check(not find(def.bgEvents, function(e) return e.scriptKey == Town.SCRIPT_DOOR end), "the door no longer reads")
  T.eq(data.gen2Scripts[Town.SCRIPT_SIGN][2].text, "gleaming_house:town:owned", "the sign has the name")
  -- Owned but no room yet: the door stays shut.
  Town.apply(data, { on = true, owned = true })
  T.eq(Town.warpIndex(def), nil, "no room, no warp")
end

-- HOUSE off: Crystal's clearing, exactly.
do
  local data, def = fake()
  local before = {}
  for i, b in ipairs(def.blocks) do before[i] = b end
  Town.apply(data, { on = true, owned = true, room = "ROOM" })
  T.check(Town.apply(data, { on = false }), "off")
  local same = true
  for i, b in ipairs(before) do if def.blocks[i] ~= b then same = false end end
  T.check(same, "every block as Crystal has it")
  T.eq(#def.warps, 1, "Crystal's warps only")
  T.eq(#def.bgEvents, 1, "Crystal's signs only")
  T.eq(def.bgEvents[1].scriptKey, "crystal", "the one that was there")
  T.check(Town.apply(data, { on = true }), "and on again")
  T.eq(at(def, 18, 2), Town.B.SIGN, "the lot is back")
end

-- Another Cherrygrove (a mod that changed it): left alone.
do
  local data, def = fake()
  def.blocks[18 * 1 + 1] = 0x05
  def.blocks[1 * Town.W + 18 + 1] = 0x33
  T.check(not Town.fits(def), "a clearing that is not Crystal's does not fit")
  T.eq(Town.apply(data, { on = true }), false, "and the lot is not put")
  T.eq(at(def, 18, 1), 0x33, "the block stays")
end

-- The texts fit the box (18 characters a line, the name as 7).
do
  for name, body in pairs(Town.TEXT) do
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      T.check(#(line:gsub("{PLAYER}", "ABCDEFG")) <= 18, name .. ": '" .. line .. "' fits")
    end
  end
end

T.finish("gleaming_house town")
