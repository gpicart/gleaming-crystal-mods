-- The Fly map and the town map on the wall (docs/dev/screens-rest-plan.md,
-- decision 11, PR 7).  Both are the engine's Pokegear on one card
-- (gear.fly, gear.townMap); this patches its `drawMap` for them only:
--
--   the map card's drawing (src/Map.lua's art with MAP GLEAMING, Crystal's
--   tiles with MAP CRYSTAL), one row up in the thin frame; a ring on each
--   place Fly can reach; the player's icon and the cursor (the Fly
--   Pokemon's icon on Fly, the arrow on the wall map) where the engine puts
--   them; the title bar and the bar under the map (src/FlyView.lua).
--
-- The keys, the order of the places, A and B are the engine's: nothing of
-- `update` is touched.  FLY MAP CRYSTAL (read every frame) hands the
-- drawing back.  If drawing fails, Crystal's screens are back for the rest
-- of the session and the error is logged once.
local base = tostring(...):gsub("FlyMap$", "")
local FlyView = require(base .. "FlyView")
local MapCells = require(base .. "MapCells")
local MapView = require(base .. "MapView")
local Phone = require(base .. "Phone")

local FlyMap = {}
FlyMap.TAG = "gleaming_pokegear_fly"
FlyMap.drawn = 0
FlyMap.failed = nil

-- The places Fly can reach on `region`'s map: the fly screen's own rows,
-- or for the wall map the visited flypoints of that region (the engine's
-- FieldMoves.flyPoints, which keeps Kanto's back until Indigo Plateau is
-- visited).
function FlyMap.rows(gear, region, FieldMoves)
  if gear.fly then return gear.fly, gear.flyIndex or 1 end
  if not FieldMoves then return {}, nil end
  local ok, rows, shown = pcall(FieldMoves.flyPoints, gear.save, gear.landmarks, region)
  if not ok or shown ~= region then return {}, nil end
  return rows, nil
end

-- Crystal's tilemap, its inside only (tile columns 1 to 18, rows 3 to
-- 16), as the map card draws it.
function FlyMap.inside(map)
  local cells = {}
  for y = MapCells.ROW0, MapCells.ROW0 + MapCells.H - 1 do
    for x = MapCells.COL0, MapCells.COL0 + MapCells.W - 1 do
      local i = y * MapCells.STRIDE + x + 1
      cells[i] = map and map[i] or nil
    end
  end
  return cells
end

function FlyMap.install(Patch, engine, kit, Map, on, log, ctx)
  local Pokegear, FieldMoves = engine.Pokegear, engine.FieldMoves
  local function width(text) return kit.SmallFont.width(text) end

  local function active(gear)
    return not FlyMap.failed and on() and (gear.fly ~= nil or gear.townMap ~= nil)
  end
  FlyMap.active = active

  local function drawScreen(self)
    local G = love.graphics
    local region = (self.fly and self.flyRegion) or self:region()
    G.setColor(0, 0, 0, 1)
    G.rectangle("fill", 0, 0, 160, 144)
    G.setColor(1, 1, 1, 1)
    local picture = Map.art and Map.artOn() and Map.art(self, region)
    local rows, here = FlyMap.rows(self, region, FieldMoves)
    local marks = self.landmarks and self.landmarks.landmarks or {}
    G.push()
    FlyMap.pushed = true
    G.translate(0, MapView.MAP_DY)
    if picture then
      G.draw(picture, MapCells.COL0 * 8, MapCells.ROW0 * 8)
    else
      self:drawTilemap(FlyMap.inside(self.gfx and self.gfx.maps and self.gfx.maps[region]))
    end
    FlyMap.artDrawn = picture and true or false
    local rings = FlyView.rings(rows, marks, here)
    FlyMap.rings = #rings
    kit.Draw.list(rings, ctx)
    -- engine/pokegear/pokegear.asm:2264: no player icon on the other
    -- region's Fly map.
    local player = self:playerLandmark()
    if self.fly and region ~= self:region() then player = nil end
    if player and player.x and player.y then self:drawPlayerIcon(player.x, player.y) end
    local current = self:mapLandmark()
    if current and current.x and current.y then
      if not (self.fly and self:drawFlyMonCursor(current.x, current.y)) then
        self:mapCursorSprite(current.x, current.y)
      end
    end
    G.pop()
    FlyMap.pushed = false
    local v = FlyView.view(self.fly and "fly" or "town", region, current and current.name,
      here, #rows, Phone.title)
    self.gleamingFlyView = v
    kit.Draw.list(FlyView.list(v, width), ctx)
    FlyMap.drawn = FlyMap.drawn + 1
  end

  Patch.wrap(Pokegear, "drawMap", FlyMap.TAG, function(drawMap, self, ...)
    if not active(self) then return drawMap(self, ...) end
    local ok, err = pcall(drawScreen, self)
    if not ok then
      if FlyMap.pushed then love.graphics.pop() FlyMap.pushed = false end
      FlyMap.failed = tostring(err)
      if log then log("the Fly map failed to draw, Crystal's for the rest of the session: %s", FlyMap.failed) end
      return drawMap(self, ...)
    end
  end)
  return true
end

return FlyMap
