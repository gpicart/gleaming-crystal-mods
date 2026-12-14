-- The elevator, drawn in the bag's look (docs/dev/screens-rest-plan.md,
-- PR 5; Gleaming Crystal's ElevatorView).
--
-- The engine's ElevatorMenu keeps the model: the floors, the cursor, the
-- floor you got in on and the ride.  This module draws it as a full screen:
--
--   the bar    the bag's dark bar, a steel tile with the lift's arrows and
--              "Elevator"; "Now on 1F" at the right in the small font
--   the rows   every floor, 17 px each from y 22 (seven fit; a longer list
--              scrolls by pixels to keep the picked row in view): the
--              floor's name on a navy pill, green for the floor you are on,
--              what is there in the small font (ElevatorView.LABELS),
--              "Here" at the right of the current floor (picking it closes
--              without a ride, as Crystal does)
--
-- The pure parts (the rows, the scroll) work without LOVE, for the tests.
local MODULE = ...
local BagView = require((MODULE:gsub("ElevatorView$", "BagView")))

local ElevatorView = {}

ElevatorView.TOP, ElevatorView.ROW_H = 22, 17
ElevatorView.PILL_X, ElevatorView.PILL_W, ElevatorView.PILL_H = 10, 34, 13
ElevatorView.LABEL_X = 50
ElevatorView.TITLE = "Elevator"
ElevatorView.NOW_ON = "Now on "
ElevatorView.HERE = "Here"
ElevatorView.COLOURS = { green = { 40, 168, 72 }, barText = { 190, 196, 214 } }

-- What is on each floor, in a few words, by the floor's map: this
-- repository's own text, checked against the stores' shelves in Gold,
-- Silver and Crystal (pokecrystal data/items/marts.asm).  A floor with no
-- entry shows only its name (the Rocket Hideout's lift).
ElevatorView.LABELS = {
  GOLDENROD_DEPT_STORE_B1F = "Storage",
  GOLDENROD_DEPT_STORE_1F = "Service counter",
  GOLDENROD_DEPT_STORE_2F = "Balls, medicine",
  GOLDENROD_DEPT_STORE_3F = "Battle items",
  GOLDENROD_DEPT_STORE_4F = "Vitamins",
  GOLDENROD_DEPT_STORE_5F = "TMs",
  GOLDENROD_DEPT_STORE_6F = "Vending machines",
  CELADON_DEPT_STORE_1F = "Service counter",
  CELADON_DEPT_STORE_2F = "Balls, medicine",
  CELADON_DEPT_STORE_3F = "TMs",
  CELADON_DEPT_STORE_4F = "Dolls, mail",
  CELADON_DEPT_STORE_5F = "Vitamins, X items",
  CELADON_DEPT_STORE_6F = "Vending machines",
}

-- A floor's name: the engine's FLOOR_* strings, by the row's floorId.
function ElevatorView.floorName(menu, row)
  local names = menu.floorNames
  local name = type(names) == "table" and row and row.floorId and names[row.floorId + 1]
  return name or "?"
end

-- The rows: { floor, label, here, picked, map } per floor, in the script's
-- order.
function ElevatorView.rows(menu)
  local out = {}
  for i, row in ipairs(menu.floors or {}) do
    out[#out + 1] = { floor = ElevatorView.floorName(menu, row), label = ElevatorView.LABELS[row.destMap],
      here = i == menu.origin, picked = i == menu.index, map = row.destMap }
  end
  return out
end

-- "Now on 1F", or nil with no current floor.
function ElevatorView.nowOn(menu)
  local origin = menu.origin and menu.floors and menu.floors[menu.origin]
  if not origin then return nil end
  return ElevatorView.NOW_ON .. ElevatorView.floorName(menu, origin)
end

-- How many pixels the list is scrolled: 0 while every row fits; otherwise
-- the least change from `prev` that keeps the picked row whole on screen.
function ElevatorView.scroll(index, count, prev, height)
  height = height or BagView.H
  local view = height - ElevatorView.TOP
  local total = count * ElevatorView.ROW_H
  if total <= view then return 0 end
  local s = prev or 0
  local top = (index - 1) * ElevatorView.ROW_H
  if top < s then s = top end
  if top + ElevatorView.ROW_H > s + view then s = top + ElevatorView.ROW_H - view end
  return math.max(0, math.min(s, total - view))
end

-- ------------------------------------------------------------ drawing

local COL = BagView.COLOURS
local EC = ElevatorView.COLOURS
local function P() return BagView.paint end

function ElevatorView.drawBar(menu)
  local p = P()
  local SmallFont = BagView.SmallFont
  p.fill(COL.bar, 0, 0, BagView.W, BagView.BAR_H)
  p.fill(COL.barRule, 0, BagView.BAR_H - 1, BagView.W, 1)
  local w = BagView.NAME_DX + SmallFont.width(ElevatorView.TITLE) + 5
  BagView.drawTile("LIFT", BagView.BAR_X, BagView.TILE_Y, w, true, nil, ElevatorView.TITLE)
  local now = ElevatorView.nowOn(menu)
  if now then SmallFont.print(now, BagView.RIGHT - SmallFont.width(now), 6, EC.barText) end
end

function ElevatorView.drawRow(row, y, first)
  local p = P()
  local SmallFont = BagView.SmallFont
  if row.picked then p.fill(COL.picked, 0, y, BagView.W, ElevatorView.ROW_H)
  elseif not first then p.fill(COL.rule, 8, y, BagView.W - 16, 1) end
  local pill = row.here and EC.green or COL.bar
  p.fill(pill, ElevatorView.PILL_X, y + 2, ElevatorView.PILL_W, ElevatorView.PILL_H, 6)
  local w = p.textWidth(row.floor)
  p.text(row.floor, ElevatorView.PILL_X + math.floor((ElevatorView.PILL_W - w) / 2), y + 5, pill, COL.white)
  if row.label then
    SmallFont.print(row.label, ElevatorView.LABEL_X, y + 5, row.here and COL.grey or COL.ink)
  end
  if row.here then
    SmallFont.print(ElevatorView.HERE, BagView.RIGHT - SmallFont.width(ElevatorView.HERE), y + 5, EC.green)
  end
  if row.picked then p.cursor(0, y + 5) end
end

function ElevatorView.draw(menu)
  local p = P()
  p.fill(COL.paper, 0, 0, BagView.W, BagView.H)
  local rows = ElevatorView.rows(menu)
  menu.gleamingScroll = ElevatorView.scroll(menu.index or 1, #rows, menu.gleamingScroll)
  -- The bar is drawn last, over a row scrolled under it.
  for i, row in ipairs(rows) do
    local y = ElevatorView.TOP + (i - 1) * ElevatorView.ROW_H - menu.gleamingScroll
    if y + ElevatorView.ROW_H > BagView.BAR_H and y < BagView.H then ElevatorView.drawRow(row, y, i == 1) end
  end
  ElevatorView.drawBar(menu)
  love.graphics.setColor(1, 1, 1, 1)
end

return ElevatorView
