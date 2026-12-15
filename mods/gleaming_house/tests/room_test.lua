-- Gleaming House PR 2 (docs/dev/house-plan.md): the room (src/Room.lua).
-- Pure Lua, no ROM: the bedroom's tileset and the template maps are small
-- stand-ins.  The real room (walked, slept in, saved in) is the driver's
-- (tests/drivers/room.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Room = require("mods.gleaming_house.src.Room")

local function fake()
  local ts = { blocks = {}, collision = {} }
  for id = 0, 127 do
    local tiles = {}
    for i = 1, 16 do tiles[i] = id * 16 + i end
    ts.blocks[id + 1] = tiles
    ts.collision[id + 1] = { id, id + 1, id + 2, id + 3 }
  end
  local maps = {
    [Room.ID] = Room.record(),
    PLAYERS_HOUSE_2F = { tileset = Room.TILESET, tilesetId = Room.TILESET_ID, bgEvents = {
      { x = 2, y = 1, kind = 1, scriptKey = "pc" }, { x = 3, y = 1, kind = 0, scriptKey = "radio" } } },
    CHERRYGROVE_GYM_SPEECH_HOUSE = { music = 38, palette = "PALETTE_DAY", environment = "INDOOR",
      environmentId = 4, landmark = 3 },
  }
  return { gen2Maps = maps, gen2Tilesets = { [Room.TILESET] = ts } }, maps[Room.ID], ts
end

local function at(def, x, y) return def.blocks[y * def.width + x + 1] end
local function events(def, script)
  local out = {}
  for _, e in ipairs(def.bgEvents) do if e.scriptKey == script then out[#out + 1] = e end end
  return out
end

-- The record: Cherrygrove's group, a number of the mod's own, a whole grid.
do
  local r = Room.record()
  T.eq(r.group, 26, "in Cherrygrove's group")
  T.check(r.map >= 110 and r.map <= 119, "numbered in the house's range")
  T.eq(#r.blocks, r.width * r.height, "a whole grid")
  T.eq(r.width * 2, 12, "12 cells wide")
  T.eq(r.height * 2, 8, "8 cells high")
  for _, k in ipairs({ "warps", "coordEvents", "bgEvents", "callbacks", "connections", "sceneScripts", "objects" }) do
    T.check(type(r[k]) == "table", "has " .. k)
  end
end

-- Furnished.
do
  local data, def, ts = fake()
  local specials = { FadeOutToBlack = 1, HealParty = 2, FadeInFromBlack = 3 }
  T.check(Room.apply(data, { townWarp = 6, special = function(n) return specials[n] end }), "furnished")
  T.eq(def.music, 38, "Cherrygrove's houses' song")
  T.eq(def.landmark, 3, "and landmark")
  T.eq(at(def, 1, 0), Room.B.PC, "the PC on the north wall")
  T.eq(at(def, 0, 1), Room.B.BED, "the bed")
  T.eq(at(def, 2, 2), Room.B.TABLE, "the table")
  local rug = at(def, 2, 3)
  T.check(rug >= 128, "the rug is a block of its own")
  T.eq(ts.blocks[rug + 1][1], Room.B.CARPET * 16 + 1, "drawn as Crystal's carpet")
  local c = ts.collision[rug + 1]
  T.check(c[3] == 0x70 and c[4] == 0x70, "its bottom cells lead out, downwards")
  local shut = at(def, 5, 0)
  T.check(shut >= 128, "the stairs are shut")
  T.eq(ts.collision[shut + 1][2], ts.collision[shut + 1][1], "the stairs' cell is a wall")
  T.eq(#def.warps, 2, "two cells out")
  for i, w in ipairs(def.warps) do
    T.check(w.destMap == Room.TOWN and w.destWarp == 6, "warp " .. i .. " to the town's door")
    T.eq(math.floor(w.y / 2), 3, "on the rug's row")
    T.eq(math.floor(w.x / 2), 2, "in the rug's column")
    T.eq(w.y % 2, 1, "its bottom cells")
  end
  T.eq(#events(def, Room.SCRIPT_BED), 2, "the bed's two cells read")
  for _, e in ipairs(events(def, Room.SCRIPT_BED)) do
    T.eq(math.floor(e.x / 2) .. "," .. math.floor(e.y / 2), "0,1", "on the bed's block")
  end
  T.eq(#events(def, Room.SCRIPT_TABLE), 4, "the table's four cells read")
  T.eq(#events(def, "pc"), 1, "the bedroom's PC")
  T.eq(events(def, "pc")[1].kind, 1, "read facing up")
  T.eq(#events(def, "radio"), 1, "and its radio")
  T.eq(#events(def, Room.SCRIPT_STAIRS), 1, "the stairs read")
  local bed = data.gen2Scripts[Room.SCRIPT_BED]
  local ids = {}
  for _, row in ipairs(bed) do if row.op == "special" then ids[#ids + 1] = row.id end end
  T.eq(table.concat(ids, ","), "1,2,3", "fade out, heal, fade in")
  local asks
  for i, row in ipairs(bed) do
    if row.op == "modcommand" and row.verb == Room.HAS_CLOCK then asks = i end
  end
  T.check(asks and bed[asks + 1].op == "iftrue" and bed[asks + 1].script == Room.CLOCK_BED,
    "then Gleaming Clock's bed, when there")

  Room.apply(data, { townWarp = 6 })
  T.eq(#ts.blocks, 130, "the two blocks are made once")
  T.eq(#def.bgEvents, 9, "the events are not doubled")
end

-- Without the specials, the bed still asks and answers.
do
  local data = fake()
  Room.apply(data, {})
  local bed = data.gen2Scripts[Room.SCRIPT_BED]
  for _, row in ipairs(bed) do T.check(row.op ~= "special", "no special without its id") end
end

-- The texts fit the box (18 characters a line).
do
  for name, body in pairs(Room.TEXT) do
    for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
      T.check(#(line:gsub("#", "POKé")) <= 18, name .. ": '" .. line .. "' fits")
    end
  end
end

-- The book on the table (playtest 2026-12-15): put once, read for the
-- table's menu, standing on the top; the indices follow the list's places
-- (the engine finds an object by its place) after pieces come and go.
do
  local def = { objects = { { index = 1, gleamingHouse = Room.TAG }, { index = 2, gleamingHouse = "visitor" } } }
  Room.placeBook(def)
  T.eq(#def.objects, 3, "the book is put in")
  local book = def.objects[3]
  T.check(book.x == 4 and book.y == 4 and book.scriptKey == Room.SCRIPT_TABLE, "on the table, read for its menu")
  T.check(book.gleamingOnTop == true and book.sprite == "SPRITE_POKEDEX", "Crystal's open Pokedex, on the top")
  table.remove(def.objects, 1)
  Room.placeBook(def)
  T.eq(#def.objects, 2, "only one book")
  T.check(def.objects[1].index == 1 and def.objects[2].index == 2, "the indices follow the places")
end

T.finish("gleaming_house room")
