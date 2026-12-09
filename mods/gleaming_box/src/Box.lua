-- The box screen's view (docs/dev/dex-dexnav-box-plan.md, gleaming_box
-- PR 1): what src/BoxView.lua draws, read off the screen's state
-- (src/Grid.lua) and the save.
--
--   Box.view(state, save, env)  { boxName, boxCount, tileColour, onName,
--                                 mode, cells, party, partyCount, cursor,
--                                 held, heldMon, heldItem, card }
--
-- `env` = { Boxes, data, pokemon, moves, items, boxName(i), eggText(mon) }:
-- the engine's Boxes module and the game's tables.  Names are in mixed case
-- ("Quilava", "Thundershock", "Poké Ball"), as every Gleaming UI screen.
--
-- Pure: tested without LOVE.
local Grid = require((...):gsub("Box$", "Grid"))

local Box = {}

-- Words that stay in capitals in a mixed-case name.
local KEEP = { HP = true, PP = true, TM = true, HM = true, EXP = true, SS = true, BLK = true }

-- "THUNDERSHOCK" -> "Thundershock", "KING'S ROCK" -> "King's Rock",
-- "POKé BALL" -> "Poké Ball", "BOX1" -> "Box1".  A name that already has
-- lower case (but for the accent) is left as it is.
function Box.mixedCase(text)
  text = tostring(text or "")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    if KEEP[word] then return word end
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

local function isEgg(mon)
  return type(mon) == "table" and (mon.isEgg == true or mon.egg == true)
end
Box.isEgg = isEgg

local function held(mon)
  return mon.item and mon.item ~= 0 and mon.item ~= "" and mon.item ~= "NO_ITEM"
end

local function nameOf(rows, id)
  local row = rows and rows[id]
  return Box.mixedCase((row and row.name) or tostring(id))
end

-- A Pokemon's card: { name, gender, level, shiny, egg, eggText, types,
-- itemName, moves }.
function Box.card(mon, env)
  if not mon then return { empty = true } end
  if isEgg(mon) then
    return { egg = true, name = "Egg", eggText = env.eggText and env.eggText(mon) or {} }
  end
  local def = env.pokemon and env.pokemon[mon.species] or {}
  local card = {
    name = Box.mixedCase(mon.nickname or mon.name or def.name or mon.species or "?"),
    gender = mon.gender, level = mon.level, shiny = mon.shiny and true or false, types = {}, moves = {},
  }
  -- A single-typed species lists its type twice.
  for _, t in ipairs(mon.types or def.types or {}) do
    if t ~= card.types[1] then card.types[#card.types + 1] = t end
  end
  if held(mon) then card.itemName = nameOf(env.items, mon.item) end
  for _, entry in ipairs(mon.moves or {}) do
    local id = type(entry) == "table" and entry.id or entry
    if id and id ~= "NO_MOVE" then card.moves[#card.moves + 1] = nameOf(env.moves, id) end
  end
  return card
end

-- The view of the screen as it stands.
function Box.view(state, save, env)
  local Boxes = env.Boxes
  local list = Boxes.box(save, state.box)
  local party = (save and save.party) or {}
  local heldMon = state.held and Grid.monAt(save, Boxes, state.held) or nil
  local itemFrom = state.heldItem and Grid.monAt(save, Boxes, state.heldItem) or nil
  local itemMode = (state.mode or Grid.MENU) == Grid.ITEM
  local view = {
    mode = state.mode or Grid.MENU, heldItem = itemFrom and itemFrom.item or nil,
    boxName = Box.mixedCase(env.boxName and env.boxName(state.box) or ("BOX" .. state.box)),
    tileColour = env.colourOf and env.colourOf(state.box) or nil,
    boxCount = #list, partyCount = #party,
    onName = state.cursor.area == "name",
    cursor = state.cursor, held = state.held, heldMon = heldMon,
    cells = {}, party = {},
  }
  local function isHeld(area, slot)
    local h = state.held
    return h ~= nil and h.area == area and h.slot == slot and (area == "party" or h.box == state.box)
  end
  local function dim(mon) return itemMode and mon ~= nil and not Grid.holds(mon) end
  for slot = 1, Grid.SLOTS do
    view.cells[slot] = { mon = list[slot], dim = dim(list[slot]), held = isHeld("box", slot) }
  end
  for slot = 1, Grid.PARTY do
    view.party[slot] = { mon = party[slot], dim = dim(party[slot]), held = isHeld("party", slot) }
  end
  if state.cursor.area == "name" and not heldMon then
    view.card = { box = view.boxName, count = ("%d/%d"):format(#list, Grid.SLOTS) }
  else
    -- The card follows what is moved while it is held.
    view.card = Box.card(heldMon or Grid.monAt(save, Boxes, Grid.at(state)), env)
  end
  return view
end

-- ------------------------------------------------------------ the menus

-- The rows' labels, in mixed case in Crystal's font.
Box.LABELS = {
  WITHDRAW = "Withdraw", DEPOSIT = "Deposit", SUMMARY = "Summary", SWITCH = "Switch", ITEM = "Item",
  RELEASE = "Release", CANCEL = "Cancel", MOVE = "Move", BAG = "Bag", GIVE = "Give", MAIL = "Mail",
}
-- A Pokemon's menu (Gleaming Crystal's): a boxed one's, a party one's.
Box.MENUS = {
  box = { "WITHDRAW", "SUMMARY", "SWITCH", "ITEM", "RELEASE", "CANCEL" },
  party = { "DEPOSIT", "SUMMARY", "SWITCH", "ITEM", "RELEASE", "CANCEL" },
  -- ITEM: holding one, holding none.
  item = { "MOVE", "BAG", "CANCEL" },
  noItem = { "GIVE", "CANCEL" },
}

-- The box's own menu (A on its name).
Box.LABELS.CHANGE, Box.LABELS.RENAME, Box.LABELS.COLOUR = "Change", "Rename", "Colour"
Box.MENUS.name = { "CHANGE", "RENAME", "COLOUR", "CANCEL" }

-- The colours a box's tile can take (the mod's own save data): Gleaming
-- Crystal's tile green first, then eleven more, each dark enough for the
-- white name on it.
Box.COLOURS = {
  { name = "Green", rgb = { 58, 150, 84 } }, { name = "Red", rgb = { 200, 56, 48 } },
  { name = "Orange", rgb = { 216, 112, 32 } }, { name = "Yellow", rgb = { 184, 144, 24 } },
  { name = "Lime", rgb = { 104, 152, 40 } }, { name = "Teal", rgb = { 32, 136, 136 } },
  { name = "Blue", rgb = { 48, 112, 200 } }, { name = "Navy", rgb = { 48, 64, 136 } },
  { name = "Purple", rgb = { 120, 72, 176 } }, { name = "Pink", rgb = { 200, 72, 136 } },
  { name = "Brown", rgb = { 128, 88, 56 } }, { name = "Grey", rgb = { 104, 112, 128 } },
}

-- A box's colour index from the mod's save table ({ ["3"] = 7 }).
function Box.colourIndex(colours, box)
  local i = tonumber(colours and colours[tostring(box)])
  if i and Box.COLOURS[i] then return i end
  return 1
end

-- The lists over the card's side (Change, Colour): five rows, scrolled.
Box.LIST = { left = 9, top = 0, w = 11, h = 12, rows = 5 }

-- The list's first row in view so `index` (1..n) shows.
function Box.listOffset(index, offset, n, rows)
  rows = rows or Box.LIST.rows
  offset = math.max(0, math.min(offset or 0, math.max(0, n - rows)))
  if index - 1 < offset then offset = index - 1 end
  if index > offset + rows then offset = index - rows end
  return offset
end

-- A menu's rows: { id, label }.
function Box.menuRows(kind)
  local rows = {}
  for i, id in ipairs(Box.MENUS[kind] or {}) do rows[i] = { id = id, label = Box.LABELS[id] or id } end
  return rows
end

-- The menu's box in tiles, right-aligned over the card and bottom-aligned
-- at row 17 (gleaming_party's submenu): { left, top, w, h, labelX, firstY }.
function Box.menuBox(rows)
  local longest = 0
  for _, row in ipairs(rows) do longest = math.max(longest, #row.label) end
  local left = math.max(0, math.min(12, 19 - 2 - longest))
  local top = math.max(0, 18 - 2 * (#rows + 1))
  return { left = left, top = top, w = 20 - left, h = 18 - top, labelX = left + 2, firstY = top + 2 }
end

-- ------------------------------------------------------------ the menus

-- The rows' labels, in mixed case in Crystal's font.
Box.LABELS = {
  WITHDRAW = "Withdraw", DEPOSIT = "Deposit", SUMMARY = "Summary", SWITCH = "Switch", ITEM = "Item",
  RELEASE = "Release", CANCEL = "Cancel", MOVE = "Move", BAG = "Bag", GIVE = "Give", MAIL = "Mail",
}
-- A Pokemon's menu (Gleaming Crystal's): a boxed one's, a party one's.
Box.MENUS = {
  box = { "WITHDRAW", "SUMMARY", "SWITCH", "ITEM", "RELEASE", "CANCEL" },
  party = { "DEPOSIT", "SUMMARY", "SWITCH", "ITEM", "RELEASE", "CANCEL" },
  -- ITEM: holding one, holding none.
  item = { "MOVE", "BAG", "CANCEL" },
  noItem = { "GIVE", "CANCEL" },
}

-- The box's own menu (A on its name).
Box.LABELS.CHANGE, Box.LABELS.RENAME, Box.LABELS.COLOUR = "Change", "Rename", "Colour"
Box.MENUS.name = { "CHANGE", "RENAME", "COLOUR", "CANCEL" }

-- The colours a box's tile can take (the mod's own save data): Gleaming
-- Crystal's tile green first, then eleven more, each dark enough for the
-- white name on it.
Box.COLOURS = {
  { name = "Green", rgb = { 58, 150, 84 } }, { name = "Red", rgb = { 200, 56, 48 } },
  { name = "Orange", rgb = { 216, 112, 32 } }, { name = "Yellow", rgb = { 184, 144, 24 } },
  { name = "Lime", rgb = { 104, 152, 40 } }, { name = "Teal", rgb = { 32, 136, 136 } },
  { name = "Blue", rgb = { 48, 112, 200 } }, { name = "Navy", rgb = { 48, 64, 136 } },
  { name = "Purple", rgb = { 120, 72, 176 } }, { name = "Pink", rgb = { 200, 72, 136 } },
  { name = "Brown", rgb = { 128, 88, 56 } }, { name = "Grey", rgb = { 104, 112, 128 } },
}

-- A box's colour index from the mod's save table ({ ["3"] = 7 }).
function Box.colourIndex(colours, box)
  local i = tonumber(colours and colours[tostring(box)])
  if i and Box.COLOURS[i] then return i end
  return 1
end

-- The lists over the card's side (Change, Colour): five rows, scrolled.
Box.LIST = { left = 9, top = 0, w = 11, h = 12, rows = 5 }

-- The list's first row in view so `index` (1..n) shows.
function Box.listOffset(index, offset, n, rows)
  rows = rows or Box.LIST.rows
  offset = math.max(0, math.min(offset or 0, math.max(0, n - rows)))
  if index - 1 < offset then offset = index - 1 end
  if index > offset + rows then offset = index - rows end
  return offset
end

-- A menu's rows: { id, label }.
function Box.menuRows(kind)
  local rows = {}
  for i, id in ipairs(Box.MENUS[kind] or {}) do rows[i] = { id = id, label = Box.LABELS[id] or id } end
  return rows
end

-- The menu's box in tiles, right-aligned over the card and bottom-aligned
-- at row 17 (gleaming_party's submenu): { left, top, w, h, labelX, firstY }.
function Box.menuBox(rows)
  local longest = 0
  for _, row in ipairs(rows) do longest = math.max(longest, #row.label) end
  local left = math.max(0, math.min(12, 19 - 2 - longest))
  local top = math.max(0, 18 - 2 * (#rows + 1))
  return { left = left, top = top, w = 20 - left, h = 18 - top, labelX = left + 2, firstY = top + 2 }
end

return Box
