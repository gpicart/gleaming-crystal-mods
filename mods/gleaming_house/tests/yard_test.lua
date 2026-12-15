-- Gleaming House PR 5 (docs/dev/house-plan.md): the yard (src/Yard.lua),
-- the garden's tiles (src/Tiles.lua) and the room's back door
-- (src/Room.lua).  Pure Lua, no ROM: the Johto tileset is a stand-in that
-- carries Crystal's collisions for the blocks the yard uses (as the game's
-- import has them), so the layout's rules are walked here.  The real yard
-- is the driver's (tests/drivers/yard.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Yard = require("mods.gleaming_house.src.Yard")
local Tiles = require("mods.gleaming_house.src.GardenTiles")
local Room = require("mods.gleaming_house.src.Room")

-- Crystal's TILESET_JOHTO collisions (top left, top right, bottom left,
-- bottom right) for the blocks the yard's fenced part touches; every other
-- block is solid here.
local W, F, D, H = 0x07, 0x00, 0x71, 0x15
local COLL = {
  [0x01] = { F, F, F, F }, [0x02] = { F, F, F, F }, [0x04] = { F, F, F, F }, [0x06] = { F, F, F, F },
  [0x14] = { W, W, W, D }, [0x15] = { W, W, W, W }, [0x3c] = { H, F, F, F },
  [0x40] = { W, W, W, F }, [0x41] = { W, W, F, F }, [0x42] = { W, W, F, W },
  [0x44] = { W, F, W, F }, [0x46] = { F, W, F, W }, [0x47] = { F, F, F, W },
  [0x48] = { W, F, W, W }, [0x49] = { F, F, W, W }, [0x4a] = { F, W, W, W },
}

local function fakeJohto()
  local ts = { blocks = {}, collision = {}, tileAttrs = {}, tilePalettes = {} }
  for id = 0, 127 do
    local tiles = {}
    for i = 1, 16 do tiles[i] = (id * 16 + i) % 0x60 end
    ts.blocks[id + 1] = tiles
    ts.collision[id + 1] = COLL[id] or { W, W, W, W }
  end
  ts.tileAttrs[0x48 + 1] = { palette = 6 }
  ts.tileAttrs[0x03 + 1] = { palette = 2 }
  return ts
end

local function fake()
  local ts = fakeJohto()
  local maps = {
    [Yard.ID] = Yard.record(),
    CHERRYGROVE_CITY = { tileset = Yard.TILESET, tilesetId = 1, music = 9, palette = "PALETTE_AUTO",
      environment = "TOWN", environmentId = 1, landmark = 3 },
  }
  return { gen2Maps = maps, gen2Tilesets = { [Yard.TILESET] = ts } }, maps[Yard.ID], ts
end

local function blockAt(def, x, y) return def.blocks[y * def.width + x + 1] end
-- A cell's collision.
local function coll(def, ts, x, y)
  if x < 0 or y < 0 or x >= def.width * 2 or y >= def.height * 2 then return W end
  local b = blockAt(def, math.floor(x / 2), math.floor(y / 2))
  local q = (y % 2) * 2 + (x % 2) + 1
  return ts.collision[b + 1][q]
end
-- Every floor cell reached from `start`, walking.
local function walk(def, ts, start)
  local seen, todo = { [start.x .. "," .. start.y] = true }, { start }
  while #todo > 0 do
    local c = table.remove(todo)
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local x, y = c.x + d[1], c.y + d[2]
      local k = x .. "," .. y
      if not seen[k] and coll(def, ts, x, y) == F then
        seen[k] = true
        todo[#todo + 1] = { x = x, y = y }
      end
    end
  end
  return seen
end

local ALL = { "tree", "sprout", "soil", "tree", "soil", "sprout", "soil", "soil" }

-- The tiles: three cells, 16 by 16, four shades.
do
  for _, cell in ipairs(Tiles.CELLS) do
    local art = Tiles.ART[cell]
    T.eq(#art, 16, cell .. ": 16 rows")
    for i, row in ipairs(art) do
      T.check(#row == 16 and row:match("^[0-3]+$") ~= nil, cell .. " row " .. i .. ": 16 shades")
    end
    local ids = Tiles.ids(cell)
    T.check(ids[1] >= 0xe0 and ids[4] <= 0xff, cell .. ": in the sheet's free slots")
    T.eq(#Tiles.quarter(cell, 4), 8, cell .. ": a quarter is 8 rows")
  end
  T.eq(Tiles.grey(0), 1, "shade 0 is white")
  T.eq(Tiles.grey(3), 0, "shade 3 is black")
  local ts = fakeJohto()
  T.check(Tiles.install(ts) and Tiles.installed(ts), "installed")
  T.eq(ts.tileAttrs[Tiles.ids("soil")[1] + 1].palette, 6, "the soil wears the soil's palette")
  T.eq(ts.tileAttrs[Tiles.ids("tree")[1] + 1].palette, 2, "the crown the flowers'")
  T.eq(ts.tileAttrs[Tiles.ids("tree")[3] + 1].palette, 6, "the trunk the soil's")
  local px = {}
  local sheet = { setPixel = function(_, x, y, r) px[x .. "," .. y] = r end }
  Tiles.paint(sheet, 16)
  T.eq(px["0,112"], Tiles.grey(1), "painted in the sheet's rows 14 and 15")
end

-- The record.
do
  local r = Yard.record()
  T.eq(r.group, 26, "in Cherrygrove's group")
  T.eq(r.map, 111, "number 111")
  T.eq(#r.blocks, r.width * r.height, "a whole grid")
  T.eq(r.width * 2 .. "x" .. r.height * 2, "28x24", "28 by 24 cells")
  for _, k in ipairs({ "warps", "coordEvents", "bgEvents", "callbacks", "connections", "sceneScripts", "objects" }) do
    T.check(type(r[k]) == "table", "has " .. k)
  end
end

-- Laid out: the town's look, the door, the plots.
do
  local data, def, ts = fake()
  T.check(Yard.apply(data, { room = Room.ID, roomGroup = 26, roomMap = 110, roomWarp = Room.BACK_WARP,
    looks = ALL }), "laid out")
  T.eq(def.music, 9, "Cherrygrove's song")
  T.eq(def.landmark, 3, "and landmark")
  T.eq(#def.warps, 1, "one warp")
  local w = def.warps[1]
  T.check(w.x == Yard.DOOR.x and w.y == Yard.DOOR.y and w.destMap == Room.ID and w.destWarp == Room.BACK_WARP,
    "the door back into the room")
  T.eq(coll(def, ts, Yard.DOOR.x, Yard.DOOR.y), D, "on the house's door cell")
  T.eq(#def.objects, 1, "the honey tree alone: no gardener until hired")
  local plots = 0
  for _, e in ipairs(def.bgEvents) do if e.scriptKey:find(":plot", 1, true) then plots = plots + 1 end end
  T.eq(plots, 8, "eight plots read")
  for i = 1, 8 do
    local c = Yard.PLOTS[i]
    T.eq(coll(def, ts, c.x, c.y), W, "plot " .. i .. " is solid")
    local bx, by = Yard.plotBlock(i)
    local tiles = ts.blocks[blockAt(def, bx, by) + 1]
    local q = (c.y % 2 == 0) and { 3, 4, 7, 8 } or { 11, 12, 15, 16 }
    T.eq(tiles[q[1]], Tiles.ids(ALL[i])[1], "plot " .. i .. " looks " .. ALL[i])
  end
  for i = 9, 12 do
    local bx, by = Yard.plotBlock(i)
    T.eq(blockAt(def, bx, by), Yard.B.GRASS, "plot " .. i .. " is grass without GARDEN")
  end
  local n = #ts.blocks
  Yard.apply(data, { looks = ALL })
  T.eq(#ts.blocks, n, "the made blocks are made once")
  T.eq(data.gen2Scripts[Yard.plotScript(3)][2].args[1], 3, "plot 3's script asks for plot 3")
  -- With GARDEN and the gardener.
  local twelve = {}
  for i = 1, 12 do twelve[i] = "soil" end
  Yard.apply(data, { looks = twelve, gardener = true })
  local bx, by = Yard.plotBlock(12)
  T.check(blockAt(def, bx, by) ~= Yard.B.GRASS, "GARDEN: plot 12 is soil")
  T.eq(#def.objects, 2, "the honey tree and the gardener, hired")
  T.eq(def.objects[2].x .. "," .. def.objects[2].y, Yard.GARDENER.x .. "," .. Yard.GARDENER.y, "at his place")
end

-- The layout's rules, walked on Crystal's collisions.
do
  local data, def, ts = fake()
  local twelve = {}
  for i = 1, 12 do twelve[i] = "tree" end
  Yard.apply(data, { looks = twelve, gardener = true })
  local start = { x = Yard.DOOR.x, y = Yard.DOOR.y + 1 }
  T.eq(coll(def, ts, start.x, start.y), F, "the door's arrival cell is floor")
  local seen = walk(def, ts, start)
  local box = Yard.INSIDE
  local inside = true
  for k in pairs(seen) do
    local x, y = k:match("(%-?%d+),(%-?%d+)")
    x, y = tonumber(x), tonumber(y)
    if x < box.x1 or x > box.x2 or y < box.y1 or y > box.y2 then inside = false end
  end
  T.check(inside, "the fence is closed: nothing walked outside the yard")
  for i, c in ipairs(Yard.PLOTS) do
    local front = (c.y % 2 == 0) and (c.x .. "," .. (c.y + 1)) or (c.x .. "," .. (c.y - 1))
    T.check(seen[front], "plot " .. i .. " is picked from the walkway (" .. front .. ")")
  end
  local t = Yard.HONEY_TREE
  local tree = def.objects[1]
  T.eq(tree and tree.sprite, Yard.TREE_SPRITE, "the honey tree is Crystal's fruit tree")
  T.eq(tree and (tree.x .. "," .. tree.y), t.x .. "," .. t.y, "standing in the pen")
  T.eq(tree and tree.scriptKey, Yard.SCRIPT_TREE, "with the tree's script")
  local pp = Yard.PEN
  T.check(t.x >= pp.x1 and t.x <= pp.x2 and t.y >= pp.y1 and t.y <= pp.y2, "inside the pen, as Gleaming's")
  T.check(seen[t.x .. "," .. (t.y + 1)], "the honey tree's front is reached")
  local g = Yard.PEN_GATE
  T.check(seen[g.x .. "," .. g.y], "the pen's gate is open")
  local p = Yard.PEN
  -- (15,7) is the house's back wall's corner, as in Gleaming.
  local HOUSE_CORNER = p.x1 .. "," .. p.y1
  for x = p.x1, p.x2 do
    for y = p.y1, p.y2 do
      local k = x .. "," .. y
      if k ~= HOUSE_CORNER then T.check(seen[k], ("the pen's cell %d,%d is reached"):format(x, y)) end
    end
  end
  T.check(not seen[HOUSE_CORNER], "the house's back corner stands")
  -- The pen is shut but for its gate: from inside, without the gate, its
  -- cells only.
  local saved = ts.collision[blockAt(def, math.floor(g.x / 2), math.floor(g.y / 2)) + 1][3]
  ts.collision[blockAt(def, math.floor(g.x / 2), math.floor(g.y / 2)) + 1][3] = W
  local pen = walk(def, ts, { x = p.x1, y = p.y1 + 1 })
  local n = 0
  for _ in pairs(pen) do n = n + 1 end
  local all = (p.x2 - p.x1 + 1) * (p.y2 - p.y1 + 1) - 1
  T.eq(n, all, "the pen is fenced all round but for its gate")
  ts.collision[blockAt(def, math.floor(g.x / 2), math.floor(g.y / 2)) + 1][3] = saved
  local s = Yard.PEN_SIGN
  T.eq(coll(def, ts, s.x, s.y), W, "the pen's sign stands")
  T.check(seen[s.x .. "," .. (s.y - 1)] and seen[(s.x - 1) .. "," .. s.y], "and is read from the north or the west")
  local gd = Yard.GARDENER
  T.check(seen[(gd.x + 1) .. "," .. gd.y], "the gardener is reached")
end

-- The room's back door.
do
  local rts = { blocks = {}, collision = {} }
  for id = 0, 127 do
    local tiles = {}
    for i = 1, 16 do tiles[i] = id * 16 + i end
    rts.blocks[id + 1] = tiles
    rts.collision[id + 1] = { id, id + 1, id + 2, id + 3 }
  end
  local maps = {
    [Room.ID] = Room.record(),
    PLAYERS_HOUSE_2F = { tileset = Room.TILESET, tilesetId = Room.TILESET_ID, bgEvents = {} },
  }
  local data = { gen2Maps = maps, gen2Tilesets = { [Room.TILESET] = rts } }
  local def = maps[Room.ID]
  Room.apply(data, { townWarp = 6 })
  T.eq(blockAt(def, 3, 0), Room.B.WALL, "without the yard the back door is a wall")
  T.eq(#def.warps, 2, "and no warp")
  Room.apply(data, { townWarp = 6, yard = { id = Yard.ID, group = 26, map = 111 } })
  local back = blockAt(def, 3, 0)
  T.check(back >= 128, "the back door is a block of its own")
  T.eq(rts.collision[back + 1][1], Room.COLL_DOOR, "a door's cell")
  T.eq(rts.blocks[back + 1][1], rts.blocks[Room.DARK_FROM + 1][1], "dark")
  T.eq(rts.blocks[back + 1][3], rts.blocks[Room.B.WALL + 1][3], "beside the wall")
  T.eq(#def.warps, 3, "a third warp")
  T.eq(Room.backWarp(def), Room.BACK_WARP, "found by its cell")
  local w = def.warps[Room.backWarp(def)]
  T.check(w.x == Room.BACK_DOOR.x and w.y == Room.BACK_DOOR.y and w.destMap == Yard.ID and w.destWarp == 1,
    "to the yard's door")
end

-- The texts fit the box (18 characters a line).
do
  for name, body in pairs(Yard.TEXT) do
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      T.check(#(line:gsub("#", "POKé")) <= 18, name .. ": '" .. line .. "' fits")
    end
  end
end

T.finish("gleaming_house yard")
