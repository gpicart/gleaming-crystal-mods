-- Gleaming Pokegear PR 3 (docs/dev/ui-plan.md): the map card's coverage
-- table (src/MapCells.lua) on a made-up map, the cursor's moves and the
-- bar (src/MapView.lua), and the patches (src/Map.lua) on a stand-in
-- Pokegear.  The real game is the driver's (tests/drivers/map.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local MapCells = require("mods.gleaming_pokegear.src.MapCells")
local MapView = require("mods.gleaming_pokegear.src.MapView")
local Map = require("mods.gleaming_pokegear.src.Map")
local Phone = require("mods.gleaming_pokegear.src.Phone")
local Patch = require("mods.gleaming_pokegear.src.Patch")

-- A 20 x 18 tilemap: land ($11) but for a road ($1a) from (2,5) to (9,5)
-- and two towns ($0a) at its ends, in map squares (x 0 to 17, y 0 to 13).
local function tilemap()
  local m = {}
  for i = 1, 360 do m[i] = 0x11 end
  local function put(x, y, t) m[(y + MapCells.ROW0) * 20 + x + MapCells.COL0 + 1] = t end
  for x = 3, 8 do put(x, 5, 0x1a) end
  put(2, 5, 0x0a) put(9, 5, 0x0a)
  return m
end
local function point(x, y) return MapCells.centre(x, y) end
local function landmarks()
  local ax, ay = point(2, 5)
  local bx, by = point(9, 5)
  local rx, ry = point(4, 5)
  return {
    { key = "WEST_TOWN", x = ax, y = ay, index = 1 },
    { key = "ROUTE_1", x = rx, y = ry, index = 2 },
    { key = "EAST_TOWN", x = bx, y = by, index = 3 },
    { key = "EAST_TOWER", x = bx + 1, y = by - 1, index = 4 },
  }
end

-- ------------------------------------------------------- the coverage

do
  local t = MapCells.build(tilemap(), landmarks(), {})
  T.eq(t.cells[5][5][1], "ROUTE_1", "the road next to the route's point is the route's")
  T.eq(t.cells[5][7][1], "EAST_TOWN", "the road nearer the east town is the town's")
  T.eq(#t.cells[5][9], 2, "two points in one square stack")
  T.eq(t.cells[5][9][2], "EAST_TOWER", "in the table's order")
  T.eq(#t.cells[0][0], 0, "plain land names nobody")
  T.eq(t.home.ROUTE_1.x, 4, "the route's home is its point's square")
  local o = MapCells.build(tilemap(), landmarks(), { { 7, 5, "ROUTE_1" }, { 9, 5, "EAST_TOWN" } })
  T.eq(o.cells[5][7][1], "ROUTE_1", "an override gives a square to another place")
  T.eq(#o.cells[5][9], 1, "an override takes a place out of a stack")
  T.eq(o.home.EAST_TOWER, nil, "a place in no square has no home")
  T.eq(#MapCells.visible(t, 9, 5, function(k) return k ~= "EAST_TOWER" end), 1, "hidden places read as gone")
  T.eq(MapCells.tile(tilemap(), 3, 5), 0x1a, "the tile under a square")
end

-- ------------------------------------------------------- the drawing

do
  local MapArt = require("mods.gleaming_pokegear.src.MapArt")
  -- Land ($11, palette 2, shade 1) everywhere but a sea row at the bottom
  -- ($18), the road and the west town of tilemap() above, a cave east.
  local m = tilemap()
  for x = 0, 17 do m[(13 + MapArt.ROW0) * 20 + x + MapArt.COL0 + 1] = 0x18 end
  m[(5 + MapArt.ROW0) * 20 + 9 + MapArt.COL0 + 1] = 0x0c
  local palMap = {}
  for t = 0, 63 do palMap[t + 1] = 2 end
  local function shade(t) return t == 0x18 and 2 or 1 end
  local px = MapArt.pixels(m, shade, palMap, function(x, y) return x == 9 and y == 5 and "DARK_CAVE" or nil end)
  T.eq(#px, 112, "112 rows")
  T.eq(#px[1], 144, "144 columns")
  T.eq(px[1][1], 1, "land")
  T.check(px[112][1] == 4 or px[112][1] == 5, "sea at the bottom")
  T.eq(px[13 * 8][1], 2, "the land's rim over the sea")
  T.eq(px[5 * 8 + 5][5 * 8 + 1], 6, "the road white in the middle")
  T.eq(px[5 * 8 + 1][5 * 8 + 1], 7, "with a dark edge")
  T.eq(px[5 * 8 + 3][2 * 8 + 4], 24, "the town a house: its red roof")
  T.eq(px[5 * 8 + 4][2 * 8 + 4], 7, "the roof's edge")
  T.eq(px[5 * 8 + 5][2 * 8 + 4], 27, "the wall")
  T.eq(px[5 * 8 + 4][9 * 8 + 4], 7, "the cave's dark mouth")
  T.eq(MapArt.kind(0x0a, "NEW_BARK_TOWN"), "house", "a town a house")
  T.eq(MapArt.kind(0x0a, "VIOLET_CITY"), "city", "a city a blue-roofed house")
  T.eq(MapArt.kind(0x0a, "GOLDENROD_CITY"), "building", "Goldenrod a tower")
  T.eq(MapArt.kind(0x0e, "ILEX_FOREST"), "forest", "a forest")
  T.eq(MapArt.kind(0x0e, "LAKE_OF_RAGE"), "lake", "the lake")
  T.eq(MapArt.kind(0x0d, "SPROUT_TOWER"), "place", "anything else a place")
  T.eq(MapArt.kind(0x0d, "SILVER_CAVE"), "peak", "Mt. Silver a big peak")
  -- The decoration: a mountain square, seven of land, sea after.
  local cls = {}
  for y = 1, 112 do
    cls[y] = {}
    for x = 1, 144 do cls[y][x] = x <= 8 and 3 or (x <= 64 and 1 or 4) end
  end
  local decor = MapArt.decor(cls, {}, { { 10, 1 } }, {})
  local kinds = {}
  for _, d in ipairs(decor) do kinds[d[1] .. "," .. d[2]] = d[3] end
  T.eq(kinds["0,0"], "hill", "a hill on whole mountain")
  T.eq(kinds["4,0"], "tree", "a tree on open land here and there")
  T.eq(kinds["1,0"], nil, "not everywhere")
  T.eq(kinds["9,0"], "whirl", "a whirlpool by the Whirl Islands")
  local lone = { { 1, 1, 1 }, { 1, 4, 1 }, { 1, 1, 1 } }
  T.eq(MapArt.smooth(lone)[2][2], 1, "a lone sea pixel in the land is smoothed away")
end

-- ---------------------------------------------------------- the cursor

do
  local c = MapView.moveCell({ x = 0, y = 0, pick = 2 }, -1, -1)
  T.check(c.x == 0 and c.y == 0 and c.pick == 1, "stops at the top left, pick back to 1")
  c = MapView.moveCell({ x = 17, y = 13 }, 1, 1)
  T.check(c.x == 17 and c.y == 13, "stops at the bottom right")
  T.check(MapView.repeatStep(0), "a step on the press")
  T.check(not MapView.repeatStep(1) and not MapView.repeatStep(15), "none while it waits")
  T.check(MapView.repeatStep(16) and MapView.repeatStep(20) and not MapView.repeatStep(18), "then one every 4")
  local down = { right = true }
  local dx, _, hold = MapView.heldStep(function(b) return b == "right" end, function(b) return down[b] end, nil)
  T.check(dx == 1 and hold.frames == 0, "a press steps")
  local steps = 0
  for _ = 1, 24 do
    dx, _, hold = MapView.heldStep(function() return false end, function(b) return down[b] end, hold)
    if dx ~= 0 then steps = steps + 1 end
  end
  T.eq(steps, 3, "held 24 frames: three more steps (16, 20, 24)")
  down.right = false
  dx, _, hold = MapView.heldStep(function() return false end, function(b) return down[b] end, hold)
  T.check(dx == 0 and hold == nil, "released: no step")
end

-- ------------------------------------------------------------- the bar

do
  local w = function(text) return #text * 4 end
  local v = MapView.view("johto", "GOLDENROD\nCITY", { index = 1, count = 2 }, Phone.title)
  T.eq(v.name, "Goldenrod City", "the name in mixed case")
  T.eq(v.stack, "1/2", "which of two")
  T.eq(v.region, "Johto", "the region")
  local list = MapView.list(v, w)
  local found = {}
  for _, d in ipairs(list) do
    if d.name then found.name = d.text end
    if d.stack then found.stack = d.small end
    if d.region then found.region = d.small end
  end
  T.check(found.name == "Goldenrod City" and found.stack == "1/2" and found.region == "Johto", "all drawn")
  T.eq(MapView.view("kanto", "MT.MOON", { count = 1 }, Phone.title).stack, nil, "one place: no count")
  T.eq(MapView.view("kanto", "DRAGON'S DEN", nil, Phone.title).name, "Dragon's Den", "an apostrophe")
  T.eq(MapView.view("kanto", nil, nil, Phone.title).name, "", "an empty square")
end

-- --------------------------------------------------- the patches

do
  local Pokegear = {}
  Pokegear.__index = Pokegear
  local paged = {}
  function Pokegear.mapCursorIndex() return "engine" end
  function Pokegear.moveMapCursor() paged.engine = true end
  function Pokegear.drawMap() paged.drawn = true end
  function Pokegear:card() return self.cards[self.cardIndex] end
  function Pokegear.switchCard(_, id) paged.to = id return true end
  -- A region with no overrides of its own.
  function Pokegear.region() return "test" end
  function Pokegear.landmarkIndex(_, id)
    return ({ NEW_BARK_TOWN = 1, SILVER_CAVE = 4 })[id]
  end
  function Pokegear.cursorLimits() return 3, 1 end
  local records = {}
  for _, l in ipairs(landmarks()) do
    records["LANDMARK_" .. l.key] = { index = l.index, x = l.x, y = l.y, name = l.key }
  end
  local on = true
  Map.install(Patch, { Pokegear = Pokegear }, { SmallFont = { width = function(t) return #t * 4 end } },
    function() return on end, function() end, {})
  local pressed, down = {}, {}
  local g = setmetatable({ cards = { { id = "map" } }, cardIndex = 1, currentLandmark = "LANDMARK_ROUTE_1",
    landmarks = { landmarks = records }, gfx = { maps = { test = tilemap() } } }, Pokegear)
  local input = {
    wasPressed = function(_, b) if pressed[b] then pressed[b] = nil return true end return false end,
    isDown = function(_, b) return down[b] or false end,
  }
  local function press(b) pressed[b] = true g:moveMapCursor(input) end
  T.eq(g:mapCursorIndex(), 2, "starts on the player's place (Route 1)")
  press("right") press("right") press("right") press("right") press("right")
  T.eq(g:mapCursorIndex(), 3, "five squares right: the east town")
  press("start")
  T.eq(g:mapCursorIndex(), 3, "the tower is past the limits: START does nothing")
  press("up")
  T.eq(g:mapCursorIndex(), nil, "up: plain land, nobody")
  g.mapCursor = 1
  T.eq(g:mapCursorIndex(), 1, "a landmark index written to mapCursor moves the cursor there")
  g.gleamingCell = { x = 17, y = 3, pick = 1 }
  press("right")
  T.eq(paged.to, "phone", "a fresh press at the right edge pages to the phone")
  paged.to = nil
  g.gleamingCell = { x = 0, y = 3, pick = 1 }
  press("left")
  T.eq(paged.to, "clock", "at the left edge: home")
  on = false
  T.eq(g:mapCursorIndex(), "engine", "CRYSTAL: the engine's cursor")
  g:moveMapCursor(input)
  T.check(paged.engine, "CRYSTAL: the engine's buttons")
  g:drawMap()
  T.check(paged.drawn, "CRYSTAL: the engine's card")
  on = true
  g.cards[1].id = "phone"
  T.eq(g:mapCursorIndex(), "engine", "another card: the engine's")
end

T.finish("gleaming_pokegear map")
