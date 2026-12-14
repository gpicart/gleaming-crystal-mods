-- The map card with a free cursor (docs/dev/ui-plan.md, gleaming_pokegear
-- PR 3).  Patches on the engine's Pokegear, for the map card only (Fly
-- and the wall's Town Map are src/FlyMap.lua's; it borrows Map.art):
--
--   mapCursorIndex  the place under the cursor's square (src/MapCells.lua),
--                   nil over sea, mountains or plain land
--   moveMapCursor   the four directions move the cursor a square (held,
--                   they repeat), START picks the next place of a square
--                   that has several; a fresh press against the left or
--                   right edge pages the gear as Crystal's card did
--   drawMap         the map one row higher in a thin frame, the player and
--                   the cursor, the region in the title bar and the bar
--                   with the place's name (src/MapView.lua)
--
-- gear.gleamingCell = { x, y, pick } is what the buttons move; it starts on
-- the player's square.  A landmark index written to gear.mapCursor (the
-- engine's own field: a mod, a driver) moves it there once.
local base = tostring(...):gsub("Map$", "")
local MapCells = require(base .. "MapCells")
local MapView = require(base .. "MapView")
local MapArt = require(base .. "MapArt")
local Phone = require(base .. "Phone")

local Map = {}
Map.drawn = 0

local function strip(key) return (tostring(key):gsub("^LANDMARK_", "")) end

function Map.install(Patch, engine, kit, active, fail, ctx, artOn)
  Map.artOn = artOn
  local Pokegear, Assets = engine.Pokegear, engine.Assets
  local function width(text) return kit.SmallFont.width(text) end

  local function onMap(gear)
    local card = gear:card()
    return active(gear) and card ~= nil and card.id == "map"
  end

  -- The landmarks by key (no LANDMARK_ prefix) and by index.
  local function entries(gear)
    local records = gear.landmarks and gear.landmarks.landmarks or {}
    if gear.gleamingEntries and gear.gleamingEntries.records == records then return gear.gleamingEntries end
    local byKey, byIndex = {}, {}
    for key, e in pairs(records) do
      if type(e) == "table" and e.index then
        byKey[strip(key)] = e
        byIndex[e.index] = strip(key)
      end
    end
    gear.gleamingEntries = { records = records, byKey = byKey, byIndex = byIndex }
    return gear.gleamingEntries
  end

  -- A region's coverage table, every landmark of the region (Kanto's whole
  -- range), built once per tilemap.
  local tables = setmetatable({}, { __mode = "k" })
  local function cellTable(gear, region)
    local map = gear.gfx and gear.gfx.maps and gear.gfx.maps[region]
    if not map then return nil end
    if tables[map] then return tables[map] end
    local first, last
    if region == "kanto" then
      first, last = gear:landmarkIndex("PALLET_TOWN"), gear:landmarkIndex("ROUTE_28")
    else
      first, last = gear:landmarkIndex("NEW_BARK_TOWN"), gear:landmarkIndex("SILVER_CAVE")
    end
    local list = {}
    for key, e in pairs(entries(gear).byKey) do
      if e.index >= first and e.index <= last then
        list[#list + 1] = { key = key, x = e.x, y = e.y, index = e.index }
      end
    end
    tables[map] = MapCells.build(map, list, MapCells.OVERRIDES[region])
    return tables[map]
  end
  Map.cellTable = cellTable

  -- A place the card shows now: inside the engine's limits (Kanto's
  -- narrower before the Hall of Fame).
  local function shown(gear, key)
    local e = entries(gear).byKey[key]
    if not e then return false end
    local last, first = gear:cursorLimits()
    return e.index >= first and e.index <= last
  end
  local function cellKeys(gear, cell)
    local t = cellTable(gear, gear:region())
    return MapCells.visible(t, cell.x, cell.y, function(k) return shown(gear, k) end)
  end
  Map.cellKeys = cellKeys

  local function cursorTo(gear, landmark)
    local E = entries(gear)
    local key = type(landmark) == "number" and E.byIndex[landmark] or (landmark and strip(landmark))
    local e = key and E.byKey[key]
    if not e or not shown(gear, key) then return false end
    local t = cellTable(gear, gear:region())
    local h = t and t.home[key]
    local x, y
    if h then x, y = h.x, h.y else x, y = MapCells.cellOf(e.x, e.y) end
    if not x then return false end
    local cell = { x = x, y = y, pick = 1 }
    for i, k in ipairs(cellKeys(gear, cell)) do
      if k == key then cell.pick = i end
    end
    gear.gleamingCell = cell
    return true
  end
  Map.cursorTo = cursorTo

  local function cell(gear)
    if gear.mapCursor then
      local index = gear.mapCursor
      gear.mapCursor = nil
      cursorTo(gear, index)
    end
    if not gear.gleamingCell then
      local _, first = gear:cursorLimits()
      if not (gear.currentLandmark and cursorTo(gear, gear.currentLandmark)) then
        if not cursorTo(gear, first) then gear.gleamingCell = { x = 0, y = 0, pick = 1 } end
      end
    end
    return gear.gleamingCell
  end
  Map.cell = cell

  Patch.wrap(Pokegear, "mapCursorIndex", "gleaming_pokegear", function(mapCursorIndex, self, ...)
    if not onMap(self) or not cellTable(self, self:region()) then return mapCursorIndex(self, ...) end
    local c = cell(self)
    local keys = cellKeys(self, c)
    if (c.pick or 1) > #keys or (c.pick or 1) < 1 then c.pick = 1 end
    local key = keys[c.pick]
    local e = key and entries(self).byKey[key]
    return e and e.index or nil
  end)

  Patch.wrap(Pokegear, "moveMapCursor", "gleaming_pokegear", function(moveMapCursor, self, input, ...)
    if not onMap(self) or not cellTable(self, self:region()) then return moveMapCursor(self, input, ...) end
    local c = cell(self)
    if input:wasPressed("start") then
      local n = #cellKeys(self, c)
      if n > 1 then c.pick = (c.pick or 1) % n + 1 end
      return
    end
    local dx, dy, hold = MapView.heldStep(function(b) return input:wasPressed(b) end,
      function(b) return input.isDown ~= nil and input:isDown(b) end, self.gleamingHold)
    self.gleamingHold = hold
    if dx == 0 and dy == 0 then return end
    local moved = MapView.moveCell(c, dx, dy)
    if moved.x ~= c.x or moved.y ~= c.y then
      self.gleamingCell = moved
    elseif dx ~= 0 and hold and hold.frames == 0 then
      -- A fresh press against the left or right edge pages the gear as
      -- Crystal's map card did: right the phone or the radio, left the
      -- clock (the home).  A held direction never does.
      if dx > 0 then self:switchCard("phone", "radio") else self:switchCard("clock") end
    end
  end)

  -- The map's own drawing (src/MapArt.lua), once per region: Crystal's
  -- tile sheet read through the engine's Assets, the landmarks' keys by
  -- square.
  local arts = setmetatable({}, { __mode = "k" })
  local function art(gear, region)
    local map = gear.gfx and gear.gfx.maps and gear.gfx.maps[region]
    if not (map and Assets and gear.gfx.tiles) then return nil end
    if arts[map] ~= nil then return arts[map] or nil end
    arts[map] = false
    local sheet = Assets.imageData(gear.gfx.tiles)
    local wide = gear.gfx.tilesWide or 16
    local function shade(t, px, py)
      local r = sheet:getPixel((t % wide) * 8 + px, math.floor(t / wide) * 8 + py)
      return math.floor((1 - r) * 3 + 0.5)
    end
    local t = cellTable(gear, region)
    local function keyAt(x, y)
      local row = t and t.cells[y]
      return row and row[x] and row[x][1]
    end
    local px = MapArt.pixels(map, shade, gear.gfx.palMap, keyAt)
    local data = love.image.newImageData(MapArt.PX_W, MapArt.PX_H)
    for y = 1, MapArt.PX_H do
      for x = 1, MapArt.PX_W do
        local c = MapArt.COLOURS[px[y][x]]
        data:setPixel(x - 1, y - 1, c[1] / 255, c[2] / 255, c[3] / 255, 1)
      end
    end
    local image = love.graphics.newImage(data)
    image:setFilter("nearest", "nearest")
    arts[map] = image
    return image
  end
  Map.art = art

  local function drawCard(self)
    local G = love.graphics
    local region = self:region()
    G.setColor(0, 0, 0, 1)
    G.rectangle("fill", 0, 0, 160, 144)
    G.setColor(1, 1, 1, 1)
    -- Crystal's map, its inside only (tile columns 1 to 18, rows 3 to 16),
    -- one row up.
    local map = self.gfx and self.gfx.maps and self.gfx.maps[region]
    local cells = {}
    for y = MapCells.ROW0, MapCells.ROW0 + MapCells.H - 1 do
      for x = MapCells.COL0, MapCells.COL0 + MapCells.W - 1 do
        local i = y * MapCells.STRIDE + x + 1
        cells[i] = map and map[i] or nil
      end
    end
    local picture = artOn() and art(self, region)
    G.push()
    Map.pushed = true
    G.translate(0, MapView.MAP_DY)
    if picture then
      G.setColor(1, 1, 1, 1)
      G.draw(picture, MapCells.COL0 * 8, MapCells.ROW0 * 8)
    else
      self:drawTilemap(cells)
    end
    Map.artDrawn = picture and true or false
    local player = self:playerLandmark()
    if player and player.x and player.y then self:drawPlayerIcon(player.x, player.y) end
    local c = cell(self)
    local cx, cy = MapCells.centre(c.x, c.y)
    self:mapCursorSprite(cx, cy)
    G.pop()
    Map.pushed = false
    local keys = cellKeys(self, c)
    local mark = self:mapLandmark()
    local v = MapView.view(region, mark and mark.name, { index = c.pick, count = #keys }, Phone.title)
    self.gleamingMapView = v
    local list = MapView.list(v, width)
    kit.Draw.list(list, ctx)
    self:drawStrip()
    Map.drawn = Map.drawn + 1
  end

  Patch.wrap(Pokegear, "drawMap", "gleaming_pokegear", function(drawMap, self, ...)
    if not onMap(self) or not cellTable(self, self:region()) then return drawMap(self, ...) end
    local ok, err = pcall(drawCard, self)
    if not ok then
      if Map.pushed then love.graphics.pop() Map.pushed = false end
      fail(err)
      return drawMap(self, ...)
    end
  end)
  return true
end

return Map
