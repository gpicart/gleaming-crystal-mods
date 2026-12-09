-- The Pokegear's apps (docs/dev/ui-plan.md, gleaming_pokegear PR 1): the
-- three cards' buttons and the title bar that takes the place of Crystal's
-- icon strip and its arrow.
--
-- A button is a drawing (sixteen rows of sixteen, '#' white) on a rounded
-- tile in the app's colour with a darker foot, at 20 pixels on the home's
-- dock and 16 on the bar.  The drawings keep to rows and columns 2 to 13,
-- so they sit in the middle of either size.  Gleaming Crystal's own
-- (gpicart/gleaming-crystal, cart/runtime/ui/GearApps.lua).
--
-- The bar, over the screen's first two tile rows:
--
--   home  [ Pokégear                      Wednesday ]  the whole width
--   app   [btn] Phone |  the card's own right half  |  the strip's eight
--                                                      tiles only
--
-- On an app the bar covers only the eight tiles Crystal's icons took
-- (64 pixels), so what the card prints right of them (the map's place
-- name, the phone's signal, the radio's dial) stays.
--
-- Pure: game-font text is { call = "text" }, drawn by the caller.
local Apps = {}

Apps.ORDER = { "map", "phone", "radio" }
Apps.NAMES = { clock = "Pokégear", map = "Map", phone = "Phone", radio = "Radio" }

Apps.APPS = {
  map = { colour = { 48, 152, 64 }, rows = {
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
  phone = { colour = { 104, 88, 216 }, rows = {
    "................",
    "................",
    ".........#......",
    ".........#......",
    "....#######.....",
    "....#.....#.....",
    "....#.....#.....",
    "....#.....#.....",
    "....#######.....",
    "....#.#.#.#.....",
    "....#######.....",
    "....#.#.#.#.....",
    "....#######.....",
    "................",
    "................",
    "................",
  } },
  radio = { colour = { 216, 56, 48 }, rows = {
    "................",
    "................",
    ".........##.....",
    ".......##.......",
    ".....##.........",
    "..############..",
    "..#..........#..",
    "..#.#.#..##..#..",
    "..#.....#..#.#..",
    "..#.#.#.#..#.#..",
    "..#......##..#..",
    "..#.#.#......#..",
    "..############..",
    "................",
    "................",
    "................",
  } },
}

-- Another mod's app (exports.addApp in main.lua): `def` = { id, name,
-- colour, rows (sixteen of sixteen, '#' white) }.  Answers false for an id
-- already taken.
function Apps.add(def)
  if type(def) ~= "table" or type(def.id) ~= "string" or Apps.APPS[def.id] or Apps.NAMES[def.id] then
    return false
  end
  Apps.APPS[def.id] = { colour = def.colour, rows = def.rows }
  Apps.NAMES[def.id] = def.name
  Apps.ORDER[#Apps.ORDER + 1] = def.id
  return true
end

-- Pixels.
Apps.DOCK_SIZE, Apps.BAR_SIZE = 20, 16
Apps.BAR_H = 16
Apps.STRIP_W = 64
Apps.BUTTON_X, Apps.BUTTON_Y = 1, 0
Apps.NAME_X, Apps.HOME_NAME_X, Apps.NAME_Y = 20, 4, 4
Apps.WEEKDAY_RIGHT, Apps.WEEKDAY_Y = 156, 5
Apps.COLOURS = { bar = { 0, 0, 0 }, name = { 248, 248, 248 } }

local function shade(c, f)
  return { math.floor(c[1] * f), math.floor(c[2] * f), math.floor(c[3] * f) }
end

-- Adds `card`'s button at (x, y), `size` 20 or 16.  Nothing for a card
-- with no button (the clock).
function Apps.button(out, card, x, y, size)
  local def = Apps.APPS[card]
  if not def then return false end
  size = size or Apps.DOCK_SIZE
  local r = size >= 20 and 3 or 2
  out[#out + 1] = { rect = shade(def.colour, 0.6), x = x, y = y, w = size, h = size, r = r }
  out[#out + 1] = { rect = def.colour, x = x, y = y, w = size, h = size - 2, r = r }
  local o = math.floor((size - 16) / 2)
  out[#out + 1] = { glyph = def.rows, x = x + o, y = y + o - 1, colour = Apps.COLOURS.name, app = card }
  return true
end

-- The bar of `card`.  `weekday` goes at the home's right (in the small
-- font, `width` its width).
function Apps.bar(out, card, weekday, width)
  local C = Apps.COLOURS
  local home = Apps.APPS[card] == nil
  out[#out + 1] = { rect = C.bar, x = 0, y = 0, w = home and 160 or Apps.STRIP_W, h = Apps.BAR_H, bar = card }
  if not home then Apps.button(out, card, Apps.BUTTON_X, Apps.BUTTON_Y, Apps.BAR_SIZE) end
  out[#out + 1] = { call = "text", text = Apps.NAMES[card] or "", x = home and Apps.HOME_NAME_X or Apps.NAME_X,
    y = Apps.NAME_Y, ink = C.name, paper = C.bar }
  if home and weekday and weekday ~= "" then
    out[#out + 1] = { small = weekday, x = Apps.WEEKDAY_RIGHT - width(weekday), y = Apps.WEEKDAY_Y,
      colour = C.name }
  end
  return out
end

return Apps
