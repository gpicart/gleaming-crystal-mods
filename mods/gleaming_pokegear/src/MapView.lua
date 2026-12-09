-- The map card's free cursor and its look, pure (docs/dev/ui-plan.md,
-- gleaming_pokegear PR 3; ported from Gleaming Crystal's free cursor and
-- MapBar).
--
--   * the cursor moves a square at a time over the 18 x 14 map, held
--     directions repeat, it stops at the edges;
--   * the bar under the map names the place of the square in the game's
--     font, in mixed case, and on a square with several places says which
--     one ("1/2", START the next);
--   * the map is drawn one tile row higher than Crystal's, in a thin frame,
--     under a title bar with the region's name.
local MapView = {}

MapView.W, MapView.H = 18, 14

-- Pixels.
MapView.MAP_DY = -8                   -- the map one tile row up
MapView.FRAME = { left = 7, top = 15, right = 152, bottom = 128 }
MapView.BAR_Y = 128
MapView.NAME_X, MapView.NAME_Y = 3, 128
MapView.LINE_Y = 137
MapView.RIGHT = 157
MapView.REGION_RIGHT, MapView.REGION_Y = 156, 5
MapView.REGIONS = { johto = "Johto", kanto = "Kanto" }
MapView.COLOURS = {
  paper = { 248, 248, 248 }, ink = { 0, 0, 0 }, frame = { 107, 107, 107 }, black = { 0, 0, 0 },
  title = { 248, 248, 248 }, key = { 240, 128, 32 }, hint = { 120, 128, 136 },
}

-- One square in a direction, held at the map's edges, the pick back on
-- the first place.
function MapView.moveCell(cell, dx, dy)
  local x = math.max(0, math.min(MapView.W - 1, (cell and cell.x or 0) + (dx or 0)))
  local y = math.max(0, math.min(MapView.H - 1, (cell and cell.y or 0) + (dy or 0)))
  return { x = x, y = y, pick = 1 }
end

-- A held direction: a step on the press (frame 0), the next after
-- REPEAT_DELAY frames, then one every REPEAT_EVERY.
MapView.REPEAT_DELAY, MapView.REPEAT_EVERY = 16, 4
function MapView.repeatStep(frames)
  if frames == 0 then return true end
  return frames >= MapView.REPEAT_DELAY and (frames - MapView.REPEAT_DELAY) % MapView.REPEAT_EVERY == 0
end

-- The direction the cursor takes this frame.  `pressed(btn)` and
-- `down(btn)` the input's; `hold` the last answer ({ dir, frames }) or nil.
-- Answers dx, dy (0, 0 for no step) and the hold.
MapView.DIRECTIONS = { { "up", 0, -1 }, { "down", 0, 1 }, { "left", -1, 0 }, { "right", 1, 0 } }
function MapView.heldStep(pressed, down, hold)
  for _, d in ipairs(MapView.DIRECTIONS) do
    if pressed(d[1]) then return d[2], d[3], { dir = d[1], frames = 0 } end
  end
  if hold and down(hold.dir) then
    local frames = hold.frames + 1
    for _, d in ipairs(MapView.DIRECTIONS) do
      if d[1] == hold.dir and MapView.repeatStep(frames) then return d[2], d[3], { dir = d[1], frames = frames } end
    end
    return 0, 0, { dir = hold.dir, frames = frames }
  end
  return 0, 0, nil
end

-- The card's view: `name` the place (Crystal's capitals, the plate's line
-- break), `stack` { index, count } on a square with several places.
-- `title(text)` the mixed-case rule.
function MapView.view(region, name, stack, title)
  local v = { region = MapView.REGIONS[region] or "", name = title(name or "") }
  if stack and (stack.count or 0) > 1 then
    v.stack = ("%d/%d"):format(stack.index or 1, stack.count)
  end
  return v
end

-- The frame, the bar, the region over the title bar.  `width` the small
-- font's.
function MapView.list(v, width)
  local C, F = MapView.COLOURS, MapView.FRAME
  local out = {}
  -- The title bar's free half and the region's name.
  out[#out + 1] = { rect = C.black, x = 64, y = 0, w = 96, h = 16 }
  if v.region ~= "" then
    out[#out + 1] = { small = v.region, x = MapView.REGION_RIGHT - width(v.region), y = MapView.REGION_Y,
      colour = C.title, region = true }
  end
  -- The frame.
  out[#out + 1] = { rect = C.frame, x = F.left, y = F.top, w = 1, h = F.bottom - F.top }
  out[#out + 1] = { rect = C.frame, x = F.right, y = F.top, w = 1, h = F.bottom - F.top }
  out[#out + 1] = { rect = C.frame, x = F.left, y = F.top, w = F.right - F.left + 1, h = 1 }
  -- The bar.
  out[#out + 1] = { rect = C.paper, x = 1, y = MapView.BAR_Y, w = 158, h = 1 }
  out[#out + 1] = { rect = C.paper, x = 0, y = MapView.BAR_Y + 1, w = 160, h = 144 - MapView.BAR_Y - 1 }
  if v.name ~= "" then
    out[#out + 1] = { call = "text", text = v.name, x = MapView.NAME_X, y = MapView.NAME_Y,
      ink = C.ink, paper = C.paper, name = true }
  end
  if v.stack then
    out[#out + 1] = { small = v.stack, x = MapView.NAME_X, y = MapView.LINE_Y, colour = C.key, stack = true }
    local hint, key = "next", "START "
    local x = MapView.RIGHT - width(key .. hint)
    out[#out + 1] = { small = key, x = x, y = MapView.LINE_Y, colour = C.key }
    out[#out + 1] = { small = hint, x = x + width(key), y = MapView.LINE_Y, colour = C.hint }
  end
  return out
end

return MapView
