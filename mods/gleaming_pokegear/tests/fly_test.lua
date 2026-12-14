-- Gleaming Pokegear's Fly map and town map on the wall
-- (docs/dev/screens-rest-plan.md, PR 7): the view (src/FlyView.lua), the
-- places with a ring and the patch (src/FlyMap.lua) on a stand-in
-- Pokegear.  The real game is the driver's (tests/drivers/flymap.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local FlyView = require("mods.gleaming_pokegear.src.FlyView")
local FlyMap = require("mods.gleaming_pokegear.src.FlyMap")
local MapView = require("mods.gleaming_pokegear.src.MapView")
local Phone = require("mods.gleaming_pokegear.src.Phone")
local Patch = require("mods.gleaming_pokegear.src.Patch")

local function width(text) return #text * 4 end
local function find(list, key)
  for _, d in ipairs(list) do
    if d[key] then return d end
  end
end

-- ------------------------------------------------------------- the view

do
  local v = FlyView.view("fly", "johto", "NEW BARK\nTOWN", 3, 10, Phone.title)
  T.eq(v.kind, "fly", "the Fly screen")
  T.eq(v.name, "New Bark Town", "the place in mixed case")
  T.eq(v.count, "3/10", "the cursor among Fly's places")
  T.eq(v.region, "Johto", "the region")
  local list = FlyView.list(v, width)
  T.eq(find(list, "bar").w, 160, "the title bar the whole width")
  T.eq(find(list, "title").text, "Fly", "the title")
  T.eq(find(list, "icon").icon, "fly", "the wing on its button")
  T.eq(find(list, "count").small, "3/10", "the count in the bar")
  T.eq(find(list, "region").small, "Johto", "the region at the right")
  T.eq(find(list, "region").x, MapView.REGION_RIGHT - width("Johto"), "right-aligned")
  T.eq(find(list, "name").text, "New Bark Town", "the place in the bar under the map")
  local keys = {}
  for _, d in ipairs(list) do
    if d.key then keys[#keys + 1] = d.key end
  end
  T.eq(table.concat(keys, " "), "Fly Back", "A Fly, B Back")
  local last = list[#list]
  T.eq(last.x + width(last.small), MapView.RIGHT, "the keys end at the bar's right")

  local town = FlyView.view("town", "kanto", "SAFFRON CITY", nil, 7, Phone.title)
  T.eq(town.count, nil, "the wall map has no count")
  local tl = FlyView.list(town, width)
  T.eq(find(tl, "title").text, "Town Map", "the wall map's title")
  T.eq(find(tl, "icon").icon, "town", "the map on its button")
  T.eq(find(tl, "count"), nil, "nothing counted")
  keys = {}
  for _, d in ipairs(tl) do
    if d.key then keys[#keys + 1] = d.key end
  end
  T.eq(table.concat(keys, " "), "Back", "only B Back: A takes nothing there")
  T.eq(FlyView.view("fly", "johto", "LAKE OF\nRAGE", 1, 1, Phone.title).name, "Lake of Rage", "'of' stays small")
  T.eq(FlyView.view("odd", "johto", nil, nil, nil, Phone.title).kind, "town", "an unknown kind reads as the wall map")
  T.eq(find(FlyView.list(FlyView.view("fly", "johto", nil, 1, 0, Phone.title), width), "name"), nil,
    "no place: no name")
  for _, kind in pairs(FlyView.KINDS) do
    T.eq(#kind.rows, 16, kind.name .. ": sixteen rows")
    for _, r in ipairs(kind.rows) do
      if #r ~= 16 then T.check(false, kind.name .. ": a row of " .. #r) end
    end
  end
end

-- ------------------------------------------------------------- the rings

do
  local marks = {
    LANDMARK_A = { x = 40, y = 50 },
    LANDMARK_B = { x = 80, y = 30 },
  }
  local rows = { { landmark = "LANDMARK_A" }, { landmark = "LANDMARK_GONE" }, { landmark = "LANDMARK_B" } }
  local rings = FlyView.rings(rows, marks, 3)
  T.eq(#rings, 2, "a ring on each place with a point")
  T.check(rings[1].x == 36 and rings[1].y == 46, "centred on the place")
  T.eq(rings[1].colour, FlyView.COLOURS.ring, "white")
  T.check(rings[2].here and rings[2].colour == FlyView.COLOURS.here, "the cursor's in yellow")
  T.eq(#FlyView.RING, 9, "nine rows")
  T.eq(#FlyView.rings(nil, marks), 0, "no rows, no rings")
end

-- ------------------------------------------------------------- the places

do
  local asked
  local FieldMoves = {
    flyPoints = function(_, _, region)
      asked = region
      if region == "kanto" then return { { landmark = "X" } }, "johto" end
      return { { landmark = "A" }, { landmark = "B" } }, "johto"
    end,
  }
  local rows, here = FlyMap.rows({ fly = { { landmark = "F" } }, flyIndex = 1 }, "johto", FieldMoves)
  T.check(#rows == 1 and here == 1, "Fly: its own rows and its cursor")
  rows, here = FlyMap.rows({ townMap = true }, "johto", FieldMoves)
  T.check(#rows == 2 and here == nil and asked == "johto", "the wall: the visited flypoints, no cursor")
  rows = FlyMap.rows({ townMap = true }, "kanto", FieldMoves)
  T.eq(#rows, 0, "the wall: Kanto's withheld until Indigo, no rings")
  T.eq(#FlyMap.rows({ townMap = true }, "johto", nil), 0, "no FieldMoves: none")
  local broken = { flyPoints = function() error("no landmarks") end }
  T.eq(#FlyMap.rows({ townMap = true }, "johto", broken), 0, "an error: none")
end

-- --------------------------------------------------------- the patch

do
  local Pokegear = {}
  Pokegear.__index = Pokegear
  local drawn = 0
  function Pokegear.drawMap() drawn = drawn + 1 end
  local on = true
  local logged
  FlyMap.install(Patch, { Pokegear = Pokegear }, { SmallFont = { width = width } }, {},
    function() return on end, function(fmt, ...) logged = fmt:format(...) end, {})
  T.check(not FlyMap.install(Patch, { Pokegear = Pokegear }, { SmallFont = { width = width } }, {},
    function() return on end, nil, {}) or true, "a second install does not stack")
  local card = setmetatable({}, Pokegear)
  card:drawMap()
  T.eq(drawn, 1, "the map card: the engine's (src/Map.lua's)")
  local fly = setmetatable({ fly = {} }, Pokegear)
  on = false
  fly:drawMap()
  T.eq(drawn, 2, "FLY MAP CRYSTAL: Crystal's screen")
  T.check(not FlyMap.active(fly), "not active")
  on = true
  T.check(FlyMap.active(fly), "FLY MAP GLEAMING: drawn here")
  T.check(FlyMap.active(setmetatable({ townMap = true }, Pokegear)), "the wall map too")
  -- No LOVE here: drawing fails, Crystal's takes over for the session.
  local had = love
  love = nil
  fly:drawMap()
  love = had
  T.eq(drawn, 3, "a failed drawing falls back to Crystal's at once")
  T.check(FlyMap.failed ~= nil and logged ~= nil, "and says why")
  T.check(not FlyMap.active(fly), "Crystal's for the rest of the session")
  FlyMap.failed = nil
end

T.finish("gleaming_pokegear fly")
