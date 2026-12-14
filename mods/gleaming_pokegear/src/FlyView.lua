-- The Fly map and the town map on the wall in Gleaming's look, pure
-- (docs/dev/screens-rest-plan.md, decision 11; Gleaming Crystal's Fly
-- screen, gpicart/gleaming-crystal cart/runtime/ui/MapBar.lua).
--
-- Both are the map card's layout (src/MapView.lua): the map one tile row
-- higher in a thin frame and the bar under it with the place's name, in
-- mixed case.  Over the first two rows a dark title bar takes the place of
-- Crystal's "Where?" bubble or the wall map's rule:
--
--   Fly       [wing] Fly  3/7                         Johto
--   Town map  [map]  Town Map                         Kanto
--
-- "3/7" is the cursor's place among the places Fly can reach.  A ring sits
-- on each of those places, the one under the cursor in yellow.  The bar's
-- second line names the keys, which are Crystal's: A flies, B leaves.
--
-- Pure: game-font text is { call = "text" }, drawn by the caller.
local base = tostring(...):gsub("FlyView$", "")
local MapView = require(base .. "MapView")

local FlyView = {}

FlyView.KINDS = {
  fly = { name = "Fly", colour = { 56, 136, 216 }, keys = { { "A ", "Fly" }, { "B ", "Back" } }, rows = {
    "................",
    "................",
    "...........###..",
    ".........#####..",
    ".......######...",
    "..##########....",
    ".##########.....",
    "................",
    "..########......",
    "...######.......",
    "................",
    "....#####.......",
    ".....###........",
    "................",
    "................",
    "................",
  } },
  town = { name = "Town Map", colour = { 48, 152, 64 }, keys = { { "B ", "Back" } }, rows = {
    "................",
    "................",
    "......####......",
    ".....######.....",
    "....###..###....",
    "....##....##....",
    "....##....##....",
    "....###..###....",
    ".....######.....",
    ".....######.....",
    "......####......",
    ".......##.......",
    "................",
    "....########....",
    "................",
    "................",
  } },
}

-- Pixels.
FlyView.BAR_H = 16
FlyView.BUTTON_X, FlyView.BUTTON_Y, FlyView.BUTTON = 1, 0, 16
FlyView.NAME_X, FlyView.NAME_Y = 20, 4
FlyView.COUNT_GAP, FlyView.COUNT_Y = 6, 5
FlyView.KEY_GAP = 6
FlyView.COLOURS = {
  bar = { 0, 0, 0 }, name = { 248, 248, 248 }, count = { 160, 168, 176 },
  ring = { 248, 248, 248 }, ringEdge = { 40, 40, 48 }, here = { 248, 208, 56 },
}

-- A ring, nine by nine: '#' the ring, 'o' its dark edge.
FlyView.RING = {
  "...ooo...",
  "..o###o..",
  ".o#ooo#o.",
  "o#o...o#o",
  "o#o...o#o",
  "o#o...o#o",
  ".o#ooo#o.",
  "..o###o..",
  "...ooo...",
}
FlyView.RING_HALF = 4

-- The screen's view.  `kind` "fly" or "town", `region` the map's, `name`
-- the place under the cursor (Crystal's capitals; `title` turns it to
-- mixed case), `index` and `count` the cursor among Fly's places (fly).
function FlyView.view(kind, region, name, index, count, title)
  local v = MapView.view(region, name, nil, title)
  v.kind = FlyView.KINDS[kind] and kind or "town"
  if v.kind == "fly" and (count or 0) > 0 then
    v.count = ("%d/%d"):format(index or 1, count)
  end
  return v
end

-- The rings on the places Fly can reach: `rows` the engine's fly rows
-- ({ landmark }), `landmarks` the game's by key, `here` the row under the
-- cursor (nil: none).  In map pixels, as the landmarks are.
function FlyView.rings(rows, landmarks, here)
  local C = FlyView.COLOURS
  local out = {}
  for i, row in ipairs(rows or {}) do
    local e = landmarks and landmarks[row.landmark]
    if e and e.x and e.y then
      out[#out + 1] = { glyph = FlyView.RING, x = e.x - FlyView.RING_HALF, y = e.y - FlyView.RING_HALF,
        colour = i == here and C.here or C.ring, inks = { o = C.ringEdge }, ring = row.landmark,
        here = i == here or nil }
    end
  end
  return out
end

-- The title bar, the frame and the bar under the map.  `width` the small
-- font's.
function FlyView.list(v, width)
  local C, M = FlyView.COLOURS, MapView.COLOURS
  local kind = FlyView.KINDS[v.kind]
  local out = {}
  -- The title bar.
  out[#out + 1] = { rect = C.bar, x = 0, y = 0, w = 160, h = FlyView.BAR_H, bar = v.kind }
  local s, x, y = FlyView.BUTTON, FlyView.BUTTON_X, FlyView.BUTTON_Y
  local foot = { math.floor(kind.colour[1] * 0.6), math.floor(kind.colour[2] * 0.6), math.floor(kind.colour[3] * 0.6) }
  out[#out + 1] = { rect = foot, x = x, y = y, w = s, h = s, r = 2 }
  out[#out + 1] = { rect = kind.colour, x = x, y = y, w = s, h = s - 2, r = 2 }
  out[#out + 1] = { glyph = kind.rows, x = x, y = y - 1, colour = C.name, icon = v.kind }
  out[#out + 1] = { call = "text", text = kind.name, x = FlyView.NAME_X, y = FlyView.NAME_Y,
    ink = C.name, paper = C.bar, title = true }
  if v.count then
    out[#out + 1] = { small = v.count, x = FlyView.NAME_X + 8 * #kind.name + FlyView.COUNT_GAP,
      y = FlyView.COUNT_Y, colour = C.count, count = true }
  end
  if v.region ~= "" then
    out[#out + 1] = { small = v.region, x = MapView.REGION_RIGHT - width(v.region), y = MapView.REGION_Y,
      colour = C.name, region = true }
  end
  -- The frame.
  local F = MapView.FRAME
  out[#out + 1] = { rect = M.frame, x = F.left, y = F.top, w = 1, h = F.bottom - F.top }
  out[#out + 1] = { rect = M.frame, x = F.right, y = F.top, w = 1, h = F.bottom - F.top }
  out[#out + 1] = { rect = M.frame, x = F.left, y = F.top, w = F.right - F.left + 1, h = 1 }
  -- The bar: the place, then the keys at the right of its second line.
  out[#out + 1] = { rect = M.paper, x = 1, y = MapView.BAR_Y, w = 158, h = 1 }
  out[#out + 1] = { rect = M.paper, x = 0, y = MapView.BAR_Y + 1, w = 160, h = 144 - MapView.BAR_Y - 1 }
  if v.name ~= "" then
    out[#out + 1] = { call = "text", text = v.name, x = MapView.NAME_X, y = MapView.NAME_Y,
      ink = M.ink, paper = M.paper, name = true }
  end
  local total = 0
  for i, k in ipairs(kind.keys) do
    total = total + width(k[1]) + width(k[2]) + (i > 1 and FlyView.KEY_GAP or 0)
  end
  local kx = MapView.RIGHT - total
  for i, k in ipairs(kind.keys) do
    if i > 1 then kx = kx + FlyView.KEY_GAP end
    out[#out + 1] = { small = k[1], x = kx, y = MapView.LINE_Y, colour = M.key, key = k[2] }
    kx = kx + width(k[1])
    out[#out + 1] = { small = k[2], x = kx, y = MapView.LINE_Y, colour = M.hint }
    kx = kx + width(k[2])
  end
  return out
end

return FlyView
