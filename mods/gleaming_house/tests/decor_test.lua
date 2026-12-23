-- Gleaming House PR 4 (docs/dev/house-plan.md): the decorations' model
-- (src/Decor.lua) and its pieces (src/DecorPieces.lua, src/Catalogue.lua).
-- Pure Lua, no ROM: the bedroom's collision bytes are Crystal's, written
-- here; the furniture's are stand-ins.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Decor = require("mods.gleaming_house.src.Decor")
local DecorPieces = require("mods.gleaming_house.src.DecorPieces")
local Catalogue = require("mods.gleaming_house.src.Catalogue")
local Decorations = require("src.core.gen2.Decorations")

-- TILESET_PLAYERS_ROOM's collision (0 is floor), and the house's blocks.
local COLL = {
  [0x01] = { 7, 7, 7, 7 }, [0x03] = { 7, 7, 0x97, 0x91 }, [0x04] = { 7, 7, 0, 0 },
  [0x05] = { 0, 0, 0, 0 }, [0x09] = { 0, 0, 0, 0 }, [0x07] = { 7, 7, 0, 0 }, [0x0c] = { 0, 0, 0, 0 },
  [0x1b] = { 7, 0, 7, 0 }, [0x1c] = { 7, 0, 7, 0 }, [0x20] = { 0, 7, 0, 0 },
  [0x21] = { 0, 7, 0, 0 }, [0x22] = { 0, 7, 0, 7 }, [0x23] = { 7, 0x7a, 0, 0 },
  -- The made rug (the way out) and the shut stairs.
  [0x80] = { 0, 0, 0x70, 0x70 }, [0x81] = { 0x95, 0x95, 0, 0 },
  -- Furniture: a wall piece solid at its foot, the table and the boxes.
  [0x90] = { 7, 7, 7, 7 }, [0x91] = { 0, 7, 0, 0 }, [0x92] = { 7, 0, 0, 0 }, [0x93] = { 7, 7, 7, 7 },
  [0x94] = { 7, 7, 0, 0 },
}
local FURN = { tv = 0x90, kitchen = 0x90, fridge = 0x90, bookshelf = 0x90, bookcase = 0x90,
  picture = 0x94, window = 0x94, dining = 0x91, ["dining:right"] = 0x92, bigtable = 0x94, flowers = 0x93 }
local SPRITES = {}
for _, a in pairs(Decorations.ATTRIBUTES) do SPRITES[a.sprite] = "SPRITE_" .. a.sprite end

local reg = DecorPieces.registry({
  attributes = Decorations.ATTRIBUTES, spriteOrder = SPRITES, furniture = FURN, catalogue = Catalogue,
  coll = function(b) return COLL[b] end,
  fixed = { pc = 0x01, backdoor = 0x04, stairs = 0x81, table = 0x07, door = 0x80 },
})

local function fresh() return Decor.layout(nil, reg) end

-- The registry: Crystal's pieces by type, the beds as covers.
do
  T.eq(reg.pieces["deco:7"].kind, "rug", "a carpet is a rug")
  T.eq(reg.pieces["deco:7"].block, 0x09, "on its fill block")
  T.eq(reg.pieces["deco:12"].kind, "block", "a plant is a floor block")
  T.eq(reg.pieces["deco:17"].kind, "wall", "a poster goes on the wall")
  T.eq(reg.pieces["deco:26"].kind, "big", "a big doll is two by two")
  T.eq(reg.pieces["deco:30"].kind, "cell", "a doll is one cell")
  T.eq(reg.pieces["deco:51"].kind, "cell", "a trophy is one cell")
  T.eq(reg.pieces["deco:22"].kind, "cell", "a console is one cell")
  T.check(reg.pieces["deco:2"] == nil, "a bed is no piece of its own")
  T.eq(reg.cover(3), 0x1c, "but a cover")
  T.eq(reg.pieces["furn:dining"].kind, "wide", "the dining table is two blocks")
  T.eq(reg.pieces["furn:dining"].right, 0x92, "with its right half")
end

-- The default room: pull request 2's, every place reached.
do
  local l = fresh()
  local b = Decor.blocks(l, reg)
  T.same(b, {
    0x04, 0x01, 0x04, 0x04, 0x03, 0x81,
    0x1b, 0x05, 0x05, 0x05, 0x05, 0x05,
    0x05, 0x05, 0x07, 0x05, 0x05, 0x20,
    0x05, 0x05, 0x80, 0x05, 0x05, 0x05,
  }, "the default blocks are the room's")
  T.check(Decor.reachable(l, reg), "the default room is open")
  l.cover = 3
  T.eq(Decor.blocks(l, reg)[7], 0x1c, "the bed wears its cover")
end

-- Fitting: the wall's row and the floor's, the house's blocks, the others.
do
  local l = fresh()
  T.check(Decor.fits(l, reg, "deco:17", 0, 0), "a poster on a free wall slot")
  local ok, why = Decor.fits(l, reg, "deco:17", 1, 0)
  T.check(not ok and why == "taken", "not on the PC")
  ok, why = Decor.fits(l, reg, "deco:17", 2, 1)
  T.check(not ok and why == "wall", "a poster goes on the wall (" .. tostring(why) .. ")")
  ok, why = Decor.fits(l, reg, "deco:12", 2, 0)
  T.check(not ok and why == "floor", "a plant goes on the floor")
  ok, why = Decor.fits(l, reg, "deco:12", 5, 2)
  T.check(not ok and why == "taken", "not on the house's plant")
  T.check(Decor.fits(l, reg, "deco:12", 4, 3), "on a free floor block")
  ok, why = Decor.fits(l, reg, "furn:dining", 5, 1)
  T.check(not ok and why == "out", "the dining table needs two blocks")
  T.check(Decor.fits(l, reg, "furn:dining", 3, 1), "two free blocks")
  ok, why = Decor.fits(l, reg, "deco:30", 4, 4)
  T.check(not ok and why == "taken", "no doll on the table")
  ok, why = Decor.fits(l, reg, "deco:30", 4, 7)
  T.check(not ok and why == "taken", "nor on the way out")
  T.check(Decor.fits(l, reg, "deco:30", 7, 6), "a doll on a free cell")
  ok, why = Decor.fits(l, reg, "deco:26", 10, 4)
  T.check(not ok, "a big doll not over the plant's cell (" .. tostring(why) .. ")")
  T.check(Decor.fits(l, reg, "deco:26", 8, 5), "a big doll on four free cells")
  -- A rug takes a doll on it; a block piece is refused over a doll's solid cell.
  local r = Decor.place(l, "deco:7", 3, 3)
  T.eq(Decor.at(l, reg, 6, 6), r, "the rug is at its cells")
  T.check(Decor.fits(l, reg, "deco:30", 6, 6), "a doll on the rug")
  local d = Decor.place(l, "deco:30", 6, 6)
  T.eq(Decor.at(l, reg, 6, 6), d, "the doll before the rug under it")
  Decor.place(l, "deco:31", 9, 6)
  ok = Decor.fits(l, reg, "deco:14", 4, 3)
  T.check(not ok, "a jumbo plant's solid cell over the doll at (9, 6): refused")
end

-- The way: the PC, the stairs, the back door, the visitors' cell, the
-- table and the bed stay reached.
do
  local l = fresh()
  local ok, why = Decor.fits(l, reg, "deco:30", 2, 2)
  T.check(not ok and why == "blocked", "not in front of the PC (" .. tostring(why) .. ")")
  ok, why = Decor.fits(l, reg, "deco:30", 5, 3)
  T.check(not ok and why == "blocked", "not on the visitors' cell")
  ok, why = Decor.fits(l, reg, "deco:30", 11, 1)
  T.check(not ok and why == "blocked", "not in front of the stairs")
  ok, why = Decor.fits(l, reg, "deco:30", 6, 1)
  T.check(not ok and why == "blocked", "not in front of the back door")
  -- Wall the way to the door off: a row of dolls across.
  local l2 = fresh()
  for x = 0, 11 do
    if Decor.fits(l2, reg, "deco:" .. (30 + x % 20), x, 6) then Decor.place(l2, "deco:" .. (30 + x % 20), x, 6) end
  end
  T.check(Decor.reachable(l2, reg), "the row stops short of shutting the door")
  local open = false
  for x = 0, 11 do if not Decor.at(l2, reg, x, 6) then open = true end end
  T.check(open, "a cell of row 6 left open")
  -- The bed boxed in: a doll on each of its free cells.
  local l3 = fresh()
  T.check(Decor.fits(l3, reg, "deco:30", 1, 2), "a doll beside the bed")
  Decor.place(l3, "deco:30", 1, 2)
  ok, why = Decor.fits(l3, reg, "deco:31", 1, 3)
  T.check(not ok and why == "blocked", "but not on both its free cells")
end

-- A save holding only what was bought: the default room, the pieces kept.
do
  local l = Decor.layout({ owned = { tv = true } }, reg)
  T.eq(#l.pieces, 3, "the default room")
  T.check(l.owned.tv, "and the TV still owned")
end

-- Moving, putting away, the bed kept.
do
  local l = fresh()
  local bed = Decor.placed(l, "bed")
  T.check(Decor.fits(l, reg, "bed", 4, 1, bed), "the bed moves to a free block")
  Decor.move(l, bed, 4, 1)
  T.check(Decor.reachable(l, reg), "and the room stays open")
  T.eq(Decor.remove(l, bed), nil, "the bed is never put away")
  local i = Decor.place(l, "deco:30", 7, 6)
  T.eq(Decor.remove(l, i), "deco:30", "a doll is")
  T.eq(Decor.clear(l), 2, "everything else goes: the shelf and the plant")
  T.eq(#l.pieces, 1, "the bed stays")
end

-- The save: a missing bed is put back, unknown keys dropped.
do
  local l = Decor.layout({ pieces = { { key = "deco:30", x = 7, y = 6 }, { key = "nothing", x = 1, y = 1 } },
    cover = 4, owned = { tv = true } }, reg)
  T.eq(#l.pieces, 2, "the doll and the bed")
  T.eq(l.pieces[1].key, "bed", "the bed put back")
  T.eq(l.cover, 4, "the cover kept")
  T.check(l.owned.tv, "what was bought kept")
  local objs = Decor.objects(l, reg)
  T.eq(#objs, 1, "one object")
  T.eq(objs[1].sprite, "SPRITE_" .. Decorations.ATTRIBUTES[30].sprite, "the doll's sprite")
end

-- The menu's lists: what is owned, Crystal's then the house's then Nora's.
do
  local owned = { ["deco:3"] = true, ["deco:12"] = true, ["furn:tv"] = true, ["furn:flowers"] = true }
  local function owns(key) return owned[key] == true end
  T.same(DecorPieces.keys(reg, "bed", owns), { "deco:3" }, "the beds owned")
  T.same(DecorPieces.keys(reg, "plant", owns), { "deco:12" }, "the plants owned")
  T.same(DecorPieces.keys(reg, "furniture", owns), { "house:shelf", "house:plant", "furn:tv", "furn:flowers" },
    "the house's pieces, then Nora's in her order")
end

-- Nora's catalogue: bought once.
do
  local data = {}
  local store = { get = function(_, key) return data[key] end, set = function(_, key, v) data[key] = v end }
  local money = 5000
  local env = { money = function() return money end, spend = function(n) money = money - n end }
  T.eq(#Catalogue.forSale(store), #Catalogue.PIECES, "everything for sale")
  T.check(Catalogue.buy(store, "tv", env), "the TV bought")
  T.eq(money, 1000, "for ¥4,000")
  local ok, why = Catalogue.buy(store, "tv", env)
  T.check(not ok and why == "owned", "only once")
  ok, why = Catalogue.buy(store, "kitchen", env)
  T.check(not ok and why == "poor", "not without the money")
  T.check(Catalogue.owns(store, "tv"), "owned")
  T.eq(#Catalogue.forSale(store), #Catalogue.PIECES - 1, "one less for sale")
  T.eq(#Catalogue.tiles(), #Catalogue.PIECES + 1, "the dining table's two blocks copied")
end

-- Crystal's decorations at her desk: offered while the player lacks them,
-- bought through the game's flags.
do
  local data = {}
  local store = { get = function(_, key) return data[key] end, set = function(_, key, v) data[key] = v end }
  local flags = { [8] = true }
  local decos = { owns = function(id) return flags[id] == true end, give = function(id) flags[id] = true end }
  local money = 3500
  local env = { money = function() return money end, spend = function(n) money = money - n end, decos = decos }
  T.eq(#Catalogue.DECOS, 13, "3 beds, 4 carpets, 3 plants, 3 posters")
  T.eq(#Catalogue.forSale(store, decos), #Catalogue.PIECES + 12, "the blue carpet already owned is not offered")
  T.eq(#Catalogue.forSale(store), #Catalogue.PIECES, "without the game's flags only her furniture")
  T.check(Catalogue.buy(store, "deco:3", env), "the pink bed bought")
  T.check(flags[3] == true and money == 500, "its flag set, ¥3,000 paid")
  local ok, why = Catalogue.buy(store, "deco:3", env)
  T.check(not ok and why == "owned", "only once")
  ok, why = Catalogue.buy(store, "deco:13", env)
  T.check(not ok and why == "poor", "not without the money")
  ok, why = Catalogue.buy(store, "deco:13", { money = function() return 1e6 end, spend = function() end })
  T.check(not ok and why == "unknown", "no flags, no sale")
  T.eq(Catalogue.price("deco:17", function(n) return math.floor(n / 2) end), 500, "CASUAL halves a poster")
  T.eq(Catalogue.owns(store, "deco:3"), false, "a decoration is not kept in the mod's save")
end

-- The mode, driven by its presses.
do
  local DecorMode = require("mods.gleaming_house.src.DecorMode")
  local layout = fresh()
  local owned = { ["deco:30"] = true, ["deco:17"] = true, ["deco:3"] = true, ["deco:2"] = true }
  local changes, closed = {}, nil
  local env = {
    layout = layout, reg = reg, player = { 4, 6 },
    name = function(key) return key end,
    available = function(category)
      local out = {}
      for _, key in ipairs(DecorPieces.keys(reg, category, function(key) return owned[key] or false end)) do
        if not Decor.placed(layout, key) then out[#out + 1] = key end
      end
      return out
    end,
    covers = function() return { 2, 3 } end,
    changed = function(what, key) changes[#changes + 1] = what .. ":" .. tostring(key) end,
    onClose = function(changed) closed = changed end,
  }
  local m = DecorMode.new(nil, env)
  local function press(...) for _, key in ipairs({ ... }) do m:press(key) end end
  T.eq(m.x .. "," .. m.y, "4,5", "the cursor starts above the player")
  T.eq(m:tint(), "no", "the table is the house's: red")
  -- A doll on (7, 6): right three, down one; A, the categories, DOLL.
  press("right", "right", "right", "down")
  T.eq(m.x .. "," .. m.y, "7,6", "moved")
  T.eq(m:tint(), "free", "a free cell is green")
  press("a")
  T.same(m.menu.labels, { "POSTER", "DOLL", "CANCEL" }, "the categories with something to set up")
  press("down", "a")
  T.same(m.menu.labels, { "deco:30", "CANCEL" }, "the dolls owned")
  press("a")
  T.eq(Decor.at(layout, reg, 7, 6) ~= nil, true, "the doll is set up")
  T.eq(changes[1], "setup:deco:30", "and saved")
  T.check(m.message ~= nil, "a line says so")
  press("a")
  T.eq(m:tint(), "taken", "a piece is yellow")
  -- The poster on the floor: refused with why.
  press("left", "a", "a", "a")
  T.eq(m.message, DecorMode.WHY.wall, "a poster on the floor: it goes on the wall")
  press("a", "b")
  -- Move the doll up one: A on it, MOVE, up, A.
  press("right", "a", "a", "up", "a")
  T.check(Decor.at(layout, reg, 7, 5) ~= nil and Decor.at(layout, reg, 7, 6) == nil, "the doll moved up")
  press("a")
  -- The bed: COVER.
  m.x, m.y = 1, 2
  press("a")
  T.same(m.menu.labels, { "MOVE", "COVER", "CANCEL" }, "the bed's own rows")
  press("down", "a", "down", "a")
  T.eq(layout.cover, 3, "the bed's cover changed")
  press("a")
  -- SELECT: everything away but the bed, after a yes.
  press("select")
  T.check(m.ask ~= nil, "it asks first")
  press("up", "a")
  T.eq(#layout.pieces, 1, "only the bed left")
  press("a", "b")
  T.eq(closed, true, "B closes it, changed")
  -- Never over the player's cell.
  local l2 = fresh()
  local m2 = DecorMode.new(nil, { layout = l2, reg = reg, player = { 7, 6 }, name = tostring,
    available = function() return { "deco:30" } end, covers = function() return { 2 } end })
  m2.x, m2.y = 7, 6
  local ok, why = m2:fits("deco:30")
  T.check(not ok and why == "player", "not on the player")
end

-- Tops (playtest 2026-12-15, as the Gleaming cartridge): a doll on the
-- room's table beside the book, on Nora's tables; moving a table with
-- something on it refused, putting it away puts the doll away too.
do
  local l = fresh()
  T.check(Decor.fits(l, reg, "deco:30", 5, 4), "a doll on the room's table")
  local ok, why = Decor.fits(l, reg, "deco:30", 4, 4)
  T.check(not ok and why == "taken", "not on the book's cell")
  ok = Decor.fits(l, reg, "deco:30", 4, 5)
  T.check(ok, "the table's legs row is floor, walked past")
  ok = Decor.fits(l, reg, "deco:26", 4, 3)
  T.check(not ok, "a big doll is not set on the table")
  local d = Decor.place(l, "deco:30", 5, 4)
  T.check(Decor.reachable(l, reg), "a doll on the table blocks nothing")
  ok, why = Decor.fits(l, reg, "deco:31", 5, 4)
  T.check(not ok and why == "taken", "one doll per top cell")
  local objs = Decor.objects(l, reg)
  T.check(objs[#objs].onTop == true, "the doll is marked on top")
  T.check(Decor.fits(l, reg, "deco:30", 5, 4, d), "moving it keeps its own cell free")
  -- Nora's big table (stand-in collision: its top row solid).
  T.check(reg.pieces["furn:bigtable"].surface, "the big table is a top")
  local t = Decor.place(l, "furn:bigtable", 1, 3)
  T.check(Decor.fits(l, reg, "deco:31", 2, 6), "a doll on the big table")
  ok = Decor.fits(l, reg, "deco:31", 2, 7)
  T.check(ok, "its floor row is floor")
  local r = Decor.place(l, "deco:31", 2, 6)
  T.same(Decor.riders(l, reg, t), { r }, "the doll rides the big table")
  T.same(Decor.riders(l, reg, d), {}, "a doll has no riders")
  local n = #l.pieces
  local key, riders = Decor.putAway(l, reg, t)
  T.eq(key, "furn:bigtable", "the table is put away")
  T.eq(riders, 1, "with its doll")
  T.eq(#l.pieces, n - 2, "both gone")
  T.check(Decor.placed(l, "deco:30") ~= nil, "the room's table doll stays")
  local objs2 = Decor.objects(l, reg)
  T.check(objs2[#objs2].onTop == true and objs2[#objs2].key == "deco:30", "still on top")
end

T.finish("gleaming_house decor")
