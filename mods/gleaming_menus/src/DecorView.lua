-- The bedroom PC's DECORATION, drawn as rows (docs/dev/screens-rest-plan.md,
-- PR 5; Gleaming Crystal's DecorView).
--
-- The engine's DecorationMenu keeps the model and the keys: the kinds you
-- own and EXIT, one kind's rows with PUT IT AWAY and CANCEL, the side
-- question for the ornaments, Mom's lines, the room.  This module draws a
-- full screen with its two levels:
--
--   the kinds   a coloured tile a kind (grey when none of it is set up), its
--               name, how many you own; Exit last; the footer names what is
--               in the room from the picked kind, or "Nothing"
--   a list      the kind's decorations, "In room" on the one set up, Put It
--               Away and Cancel last; the footer says what picking the row
--               does
--
-- The side question and Mom's lines are the engine's boxes (gleaming_ui's
-- MENUS), over the list.
--
-- The pure parts (the kinds, the rows, the footer) work without LOVE, for
-- the tests.
local MODULE = ...
local BagView = require((MODULE:gsub("DecorView$", "BagView")))
local Text = require((MODULE:gsub("DecorView$", "Text")))

local DecorView = {}

DecorView.TITLE = "Decoration"
DecorView.IN_ROOM = "In the room"
DecorView.TAG = "In room"
DecorView.NOTHING = "Nothing"
DecorView.EXIT = "Exit"
DecorView.CANCEL = "Cancel"
DecorView.TOP, DecorView.ROW_H, DecorView.FOOT_Y = 22, 15, 128
DecorView.ROWS = 7
-- The kinds' colours, in the engine's category order (Decorations.CATEGORIES).
DecorView.KIND_COLOURS = {
  { 232, 104, 152 }, { 48, 112, 208 }, { 72, 160, 72 }, { 240, 128, 32 },
  { 136, 88, 200 }, { 40, 160, 168 }, { 216, 56, 48 },
}
DecorView.COLOURS = { off = { 176, 184, 200 }, green = { 40, 168, 72 }, well = { 236, 240, 246 } }

-- `K` = { Decorations (the engine's src.core.gen2.Decorations),
-- label(category) (the kind's name as the ROM has it) }.

-- The slots a category fills, from its PUT IT AWAY row's action.
function DecorView.slots(K, category)
  local attr = K.Decorations.attributes(category.id)
  local action = attr and attr.action and K.Decorations.ACTIONS[attr.action]
  if not action then return {} end
  if action.ornament then return { "leftOrnament", "rightOrnament" } end
  return { action.slot }
end

-- What is set up from a category: the decorations' ids, in slot order.
function DecorView.placed(K, state, category)
  local members = {}
  for _, id in ipairs(category.members or {}) do members[id] = true end
  local out = {}
  for _, slot in ipairs(DecorView.slots(K, category)) do
    local id = state and state[slot]
    if id and id ~= 0 and members[id] then out[#out + 1] = id end
  end
  return out
end

-- The names of what is set up, "A and B", or nil.
function DecorView.placedText(K, state, category)
  local names = {}
  for _, id in ipairs(DecorView.placed(K, state, category)) do
    names[#names + 1] = Text.mixedCase(K.Decorations.name(id))
  end
  if #names == 0 then return nil end
  return table.concat(names, " and ")
end

local function order(K, category)
  for j, c in ipairs(K.Decorations.CATEGORIES) do
    if c == category or (category and c.id == category.id) then return j end
  end
  return 1
end

-- The kinds: { label, owned, placed (text or nil), picked, colour (index) },
-- then Exit as { label, exit = true, picked }.
function DecorView.kinds(menu, K)
  local out = {}
  for i, category in ipairs(menu.categories or {}) do
    local rows = K.Decorations.rows(menu.events, category)
    out[i] = { label = Text.mixedCase(K.label(category)), owned = math.max(0, #rows - 2),
      placed = DecorView.placedText(K, menu.state, category), picked = i == menu.index,
      colour = order(K, category) }
  end
  out[#out + 1] = { label = DecorView.EXIT, exit = true, picked = menu.index == #out + 1 }
  return out
end

-- One kind's rows: { id, label, inRoom, putAway, cancel, picked }.
function DecorView.items(menu, K)
  local out = {}
  local placed = {}
  for _, id in ipairs(DecorView.placed(K, menu.state, menu.category or {})) do placed[id] = true end
  for i, id in ipairs(menu.rows or {}) do
    local putAway = menu.category ~= nil and id == menu.category.id
    out[#out + 1] = { id = id, picked = i == menu.index, cancel = id == 0, putAway = putAway or false,
      label = id == 0 and DecorView.CANCEL or Text.mixedCase(K.Decorations.name(id)),
      inRoom = placed[id] or false }
  end
  return out
end

DecorView.SETS_UP = "Sets it up in the room."
DecorView.REPLACES = "Replaces the %s."
DecorView.PUTS_AWAY = "Puts away the %s."
DecorView.NOTHING_OUT = "Nothing to put away."
DecorView.ALREADY = "It's in the room already."
DecorView.SIDE = "Asks which side it goes on."
DecorView.BACK = "Back to the kinds."

-- The footer of a list: what picking the row does.
function DecorView.footer(menu, K, row)
  if not row then return "" end
  if row.cancel then return DecorView.BACK end
  local current = DecorView.placedText(K, menu.state, menu.category or {})
  if row.putAway then
    return current and DecorView.PUTS_AWAY:format(current) or DecorView.NOTHING_OUT
  end
  local slots = DecorView.slots(K, menu.category or {})
  if #slots > 1 then return DecorView.SIDE end
  if row.inRoom then return DecorView.ALREADY end
  if current then return DecorView.REPLACES:format(current) end
  return DecorView.SETS_UP
end

-- The window of rows in view: the first row's index.
function DecorView.scroll(index, count, prev)
  local s = prev or 0
  if index - 1 < s then s = index - 1 end
  if index > s + DecorView.ROWS then s = index - DecorView.ROWS end
  return math.max(0, math.min(s, math.max(0, count - DecorView.ROWS)))
end

-- ------------------------------------------------------------ drawing

local COL = BagView.COLOURS
local DC = DecorView.COLOURS
local function P() return BagView.paint end

local function bar(label, colour, right)
  local p = P()
  local SmallFont = BagView.SmallFont
  p.fill(COL.bar, 0, 0, BagView.W, BagView.BAR_H)
  p.fill(COL.barRule, 0, BagView.BAR_H - 1, BagView.W, 1)
  local w = BagView.NAME_DX + SmallFont.width(label) + 5
  BagView.drawTile("LAMP", BagView.BAR_X, BagView.TILE_Y, w, true, colour, label)
  if right then SmallFont.print(right, BagView.RIGHT - SmallFont.width(right), 6, COL.dimGlyph) end
end

local function footer(left, text)
  local p = P()
  local SmallFont = BagView.SmallFont
  local y = DecorView.FOOT_Y
  p.fill(DC.well, 0, y, BagView.W, BagView.H - y)
  p.fill(COL.grey, 0, y, BagView.W, 1)
  local x = 6
  if left then
    SmallFont.print(left, x, y + 5, COL.grey)
    x = x + SmallFont.width(left) + 5
  end
  SmallFont.print(SmallFont.fit(text, BagView.W - x - 4), x, y + 5, left and COL.ink or COL.grey)
end

local function rowBack(k, y, picked)
  local p = P()
  if picked then p.fill(COL.picked, 0, y, BagView.W, DecorView.ROW_H)
  elseif k > 1 then p.fill(COL.rule, 8, y, BagView.W - 16, 1) end
end

-- The cursor is hollow while the side question or a line is over the list.
local function hollow(menu) return menu.mode == "side" or menu.pages ~= nil end

function DecorView.drawKinds(menu, K)
  local p = P()
  local SmallFont = BagView.SmallFont
  local kinds = DecorView.kinds(menu, K)
  bar(DecorView.TITLE, nil, #kinds > 1 and ("%d/%d"):format(math.min(menu.index or 1, #kinds - 1), #kinds - 1) or nil)
  menu.gleamingScroll = DecorView.scroll(menu.index or 1, #kinds, menu.gleamingScroll)
  local picked
  for k = 1, DecorView.ROWS do
    local kind = kinds[menu.gleamingScroll + k]
    if not kind then break end
    local y = DecorView.TOP + (k - 1) * DecorView.ROW_H
    rowBack(k, y, kind.picked)
    local paper = kind.picked and COL.picked or COL.paper
    if kind.exit then
      p.text(kind.label, 26, y + 4, paper, COL.grey)
    else
      local colour = kind.placed and DecorView.KIND_COLOURS[kind.colour] or DC.off
      p.fill(colour, 8, y + 2, 12, 11, 3)
      local img = require((MODULE:gsub("DecorView$", "BagIcons"))).image("LAMP")
      if img then
        p.colour(COL.white)
        love.graphics.draw(img, 9, y + 2)
      end
      p.text(kind.label, 26, y + 4, paper, COL.ink)
      local n = tostring(kind.owned)
      SmallFont.print(n, 148 - SmallFont.width(n), y + 4, kind.picked and COL.pickedGrey or COL.grey)
      SmallFont.print("\xe2\x80\xba", 152, y + 4, COL.grey)
    end
    if kind.picked then
      p.cursor(0, y + 4, hollow(menu))
      picked = kind
    end
  end
  if menu.gleamingScroll > 0 then p.arrow(0, DecorView.TOP - 1, true) end
  if menu.gleamingScroll + DecorView.ROWS < #kinds then p.arrow(0, DecorView.FOOT_Y - 4, false) end
  if picked and picked.exit then footer(nil, "")
  else footer(DecorView.IN_ROOM, picked and picked.placed or DecorView.NOTHING) end
end

function DecorView.drawItems(menu, K)
  local p = P()
  local SmallFont = BagView.SmallFont
  local rows = DecorView.items(menu, K)
  local owned = math.max(0, #rows - 2)
  bar(Text.mixedCase(K.label(menu.category)), DecorView.KIND_COLOURS[order(K, menu.category)],
    owned > 0 and ("%d owned"):format(owned) or nil)
  menu.gleamingScroll = DecorView.scroll(menu.index or 1, #rows, menu.gleamingScroll)
  local picked
  for k = 1, DecorView.ROWS do
    local row = rows[menu.gleamingScroll + k]
    if not row then break end
    local y = DecorView.TOP + (k - 1) * DecorView.ROW_H
    rowBack(k, y, row.picked)
    local paper = row.picked and COL.picked or COL.paper
    p.text(row.label, 10, y + 4, paper, (row.putAway or row.cancel) and COL.grey or COL.ink)
    if row.inRoom then
      local w = SmallFont.width(DecorView.TAG) + 6
      p.fill(DC.green, 155 - w, y + 3, w, 9, 2)
      SmallFont.print(DecorView.TAG, 158 - w, y + 4, COL.white)
    end
    if row.picked then
      p.cursor(0, y + 4, hollow(menu))
      picked = row
    end
  end
  if menu.gleamingScroll > 0 then p.arrow(0, DecorView.TOP - 1, true) end
  if menu.gleamingScroll + DecorView.ROWS < #rows then p.arrow(0, DecorView.FOOT_Y - 4, false) end
  footer(nil, DecorView.footer(menu, K, picked))
end

-- The list under the side question is the kind's (the engine's mode "side"
-- comes from "items").
function DecorView.draw(menu, K)
  P().fill(COL.paper, 0, 0, BagView.W, BagView.H)
  if menu.mode == "category" then DecorView.drawKinds(menu, K) else DecorView.drawItems(menu, K) end
  love.graphics.setColor(1, 1, 1, 1)
end

return DecorView
