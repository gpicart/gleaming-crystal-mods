-- The party menu as a draw list (docs/dev/ui-plan.md, gleaming_party PR 1),
-- in gleaming_ui's format (its src/Draw.lua):
--
--   the bar    20 px, dark: a red PARTY chip with a ball, the prompt at the
--              right in the small font (no prompt box, no CANCEL row: B
--              leaves)
--   the list   six rows of 20 px from y 21, 96 px wide: the icon, the name
--              and gender, the status badge at the right; the HP bar and
--              the HP in numbers under them (a TM's ABLE / NOT ABLE /
--              LEARNED on a badge in place of the numbers).  The picked row
--              in the highlight, the switch's held row outlined, a fainted
--              one in grey
--   the card   x 96 to 159: the picked Pokemon's picture in a white box
--              with the shiny star, its types with the level at their
--              right, its held item, a rule, its four moves; an egg's card
--              is its picture and the hatch line
--
-- The icon and the picture are { call = "icon" } and { call = "pic" }
-- entries the screen draws.  Each row's free room after the name (where
-- gleaming_comforts' CAN EVOLVE goes) is answered by PartyView.layout.
--
-- Ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/PartyView.lua and MonCard.lua).  Pure: `kit` is
-- gleaming_ui's exports.
local PartyView = {}

PartyView.W, PartyView.H = 160, 144
PartyView.BAR_H = 20
PartyView.ROW_Y, PartyView.ROW_H, PartyView.LIST_W = 21, 20, 96
PartyView.ICON_X, PartyView.ICON_DY = 3, 2
PartyView.NAME_X = 20
PartyView.RIGHT = 93
PartyView.BAR_X, PartyView.BAR_W = 20, 37
PartyView.CARD_X = 96
PartyView.ROWS = 6

-- The card's places, from the panel's top-left corner.
PartyView.CARD_W = 64
-- `item2`, `rule2`, `moves2` are the places under two lines of types.
PartyView.CARD = { inset = 4, pic = 56, types = 63, typesRight = 40, item = 86, rule = 94, moves = 96,
  item2 = 89, rule2 = 96, moves2 = 97, moveH = 7, eggLineH = 9, eggLines = 6 }

-- The chip's ball, 7x7, in white.
PartyView.BALL = { "..###..", ".#####.", "#######", "#..#..#", "#.....#", ".#...#.", "..###.." }
-- The held item's pouch, 5x7.
PartyView.POUCH = { ".###.", ".#.#.", "#####", "#...#", "#...#", "#####", "....." }
-- The shiny star, 7x7.
PartyView.STAR = { "...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", "#.....#" }

PartyView.CHIP = "Party"
PartyView.CHIP_COLOUR = { 224, 72, 56 }

-- A label's colour (a TM's).
function PartyView.labelColour(kit, label)
  local C = kit.Palette.COL
  local colours = { ["Able"] = C.green, ["Not able"] = C.grey, ["Learned"] = C.blue }
  return colours[label] or C.bar
end

-- A prompt for the bar: one line, no final period, the ROM's #MON and
-- <PK><MN> spelled out.
function PartyView.prompt(text)
  local s = tostring(text or "")
  s = s:gsub("<PK><MN>", "Pokémon"):gsub("<PKMN>", "Pokémon"):gsub("#MON", "Pokémon")
    :gsub("POKéMON", "Pokémon")
  s = s:gsub("[\n\v\f]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  return (s:gsub("%.$", ""))
end

function PartyView.rowY(n)
  return PartyView.ROW_Y + (n - 1) * PartyView.ROW_H
end

-- One row.  `n` its place, `picked` and `held` whether the cursor or the
-- switch's first pick is on it.  Returns the row's free place after the
-- name: { x, y, room }.
function PartyView.row(kit, out, row, n, picked, held)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local y = PartyView.rowY(n)
  if picked then
    out[#out + 1] = { rect = C.picked, x = 0, y = y, w = PartyView.LIST_W, h = PartyView.ROW_H }
  elseif n > 1 then
    out[#out + 1] = { rect = C.rule, x = 4, y = y, w = PartyView.LIST_W - 8, h = 1 }
  end
  if held then
    out[#out + 1] = { outline = C.moving, x = 0, y = y, w = PartyView.LIST_W, h = PartyView.ROW_H }
  end
  out[#out + 1] = { call = "icon", slot = n, x = PartyView.ICON_X, y = y + PartyView.ICON_DY }
  local ink = row.fainted and C.grey or C.ink
  if row.egg then
    out[#out + 1] = { small = row.name or "Egg", x = PartyView.NAME_X, y = y + 2, colour = ink }
    return nil
  end
  -- The badge first: the name is cut to the room it leaves.
  local badgeX = PartyView.RIGHT + 1
  if row.status then badgeX = Draw.badge(out, row.status, PartyView.RIGHT, y + 1) end
  local mark, markColour = Draw.gender(row.gender)
  local room = badgeX - 1 - PartyView.NAME_X - (mark and SmallFont.width(mark) + 1 or 0)
  local name = Draw.fit(row.name or "?", room)
  out[#out + 1] = { small = name, x = PartyView.NAME_X, y = y + 2, colour = ink }
  local x = PartyView.NAME_X + SmallFont.width(name) + 1
  if mark then
    out[#out + 1] = { small = mark, x = x, y = y + 2, colour = markColour }
    x = x + SmallFont.width(mark) + 1
  end
  if row.label then
    -- The bar ends short of a long label ("Not able").
    local labelX = Draw.badge(out, row.label, PartyView.RIGHT, y + 10, PartyView.labelColour(kit, row.label))
    Draw.hpBar(out, PartyView.BAR_X, y + 12, math.min(PartyView.BAR_W, labelX - 2 - PartyView.BAR_X),
      row.hp, row.maxHp)
  else
    Draw.hpBar(out, PartyView.BAR_X, y + 12, PartyView.BAR_W, row.hp, row.maxHp)
    local hp = ("%d/%d"):format(row.hp or 0, row.maxHp or 0)
    out[#out + 1] = { small = hp, x = PartyView.RIGHT - SmallFont.width(hp), y = y + 11, colour = ink }
  end
  return { x = x, y = y + 2, room = badgeX - 1 - x }
end

-- The bar: the chip and the prompt.
function PartyView.bar(kit, out, prompt)
  kit.Draw.bar(out, PartyView.CHIP, PartyView.CHIP_COLOUR, PartyView.BALL, PartyView.prompt(prompt))
end

-- The types' pills from (x, y), a second one on the next line (TYPE_GAP
-- under the first) when the two do not fit before `right`.
PartyView.TYPE_GAP = 2
function PartyView.typePills(kit, out, types, x, y, right)
  local Draw = kit.Draw
  local cx, cy = x, y
  local lines = 1
  for i, t in ipairs(types or {}) do
    local w = Draw.pillWidth(Draw.typeName(t))
    if i > 1 and cx + w > right then cx, cy, lines = x, cy + Draw.PILL_H + PartyView.TYPE_GAP, 2 end
    Draw.typePill(out, t, cx, cy)
    cx = cx + w + 2
  end
  return lines
end

-- The picked Pokemon's card at the panel's corner (x, y).  `card` = { egg,
-- eggText (lines), level, shiny, types, itemName, moves }.
function PartyView.card(kit, out, card, x, y)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local L = PartyView.CARD
  local left, right = x + L.inset, x + PartyView.CARD_W - L.inset
  local px, py, size = left, y + L.inset, L.pic
  out[#out + 1] = { rect = C.rule, x = px - 1, y = py - 1, w = size + 2, h = size + 2, r = 4 }
  out[#out + 1] = { rect = C.paper, x = px, y = py, w = size, h = size, r = 3 }
  out[#out + 1] = { call = "pic", x = px, y = py, egg = card.egg }
  if card.egg then
    for j, line in ipairs(card.eggText or {}) do
      if j > L.eggLines then break end
      out[#out + 1] = { small = line, x = left, y = y + L.types + 2 + (j - 1) * L.eggLineH, colour = C.ink }
    end
    return
  end
  if card.shiny then out[#out + 1] = { glyph = PartyView.STAR, x = px + size - 8, y = py + 1, colour = C.gold } end
  local level = card.level and ("Lv%d"):format(card.level) or nil
  local levelW = level and SmallFont.width(level) or 0
  -- The level sits at the right of the first line of types; a second type
  -- that does not fit beside the first and the level goes under it.
  local lines = PartyView.typePills(kit, out, card.types, left, y + L.types,
    math.min(left + L.typesRight, right - levelW - 2))
  -- Two lines of types push the item, the rule and the moves down.
  local item, rule, moves = L.item, L.rule, L.moves
  if lines > 1 then item, rule, moves = L.item2, L.rule2, L.moves2 end
  if level then
    out[#out + 1] = { small = level, x = right - levelW, y = y + L.types + 2, colour = C.ink }
  end
  if card.itemName then
    out[#out + 1] = { glyph = PartyView.POUCH, x = left, y = y + item, colour = C.grey }
    out[#out + 1] = { small = Draw.fit(card.itemName, right - left - 7), x = left + 7, y = y + item,
      colour = C.grey }
  end
  out[#out + 1] = { rect = C.rule, x = left, y = y + rule, w = right - left, h = 1 }
  for j, move in ipairs(card.moves or {}) do
    if j > 4 then break end
    out[#out + 1] = { small = Draw.fit(move, right - left + 1), x = left, y = y + moves + (j - 1) * L.moveH,
      colour = C.ink }
  end
end

-- Wraps `text` to lines of `max` pixels of the small font.
function PartyView.wrap(kit, text, max)
  local lines, line = {}, ""
  for word in tostring(text or ""):gmatch("%S+") do
    local try = line == "" and word or (line .. " " .. word)
    if line ~= "" and kit.SmallFont.width(try) > max then
      lines[#lines + 1] = line
      line = word
    else
      line = try
    end
  end
  if line ~= "" then lines[#lines + 1] = line end
  return lines
end

-- The whole screen but the engine's boxes (a message, the submenu).
-- `view` = Party.view's: { rows, cursor, held, prompt, card }.  Returns the
-- list and each row's free place after its name ({ [n] = { x, y, room } }).
function PartyView.layout(kit, view)
  local C = kit.Palette.COL
  local out, places = {}, {}
  out[#out + 1] = { rect = C.paper, x = 0, y = 0, w = PartyView.W, h = PartyView.H }
  PartyView.bar(kit, out, view.prompt)
  local x0 = PartyView.CARD_X
  out[#out + 1] = { rect = C.panel, x = x0, y = PartyView.BAR_H, w = PartyView.W - x0,
    h = PartyView.H - PartyView.BAR_H }
  out[#out + 1] = { rect = C.rule, x = x0, y = PartyView.BAR_H, w = 1, h = PartyView.H - PartyView.BAR_H }
  if view.card then PartyView.card(kit, out, view.card, x0, PartyView.BAR_H) end
  for n, row in ipairs(view.rows or {}) do
    if n > PartyView.ROWS then break end
    places[n] = PartyView.row(kit, out, row, n, n == view.cursor, n == view.held and n ~= view.cursor)
  end
  return out, places
end

-- The submenu's box in tiles: { left, top, w, h, labelX, firstY }.  The
-- field's is right-aligned over the card, as narrow as its longest label
-- lets it, bottom-aligned at row 17 (the engine's .GetTopCoord); the
-- battle's (11, 11) as Crystal's BattleMonMenu.
PartyView.SUBMENU_RIGHT, PartyView.SUBMENU_BOTTOM = 19, 17
PartyView.BATTLE_LEFT, PartyView.BATTLE_TOP = 11, 11
PartyView.CARD_COLUMN = 12
function PartyView.submenuBox(menu)
  local items = menu.items or {}
  if menu.battle then
    return { left = PartyView.BATTLE_LEFT, top = PartyView.BATTLE_TOP, w = 9, h = 7,
      labelX = PartyView.BATTLE_LEFT + 2, firstY = PartyView.BATTLE_TOP + 1 }
  end
  local longest = 0
  for _, item in ipairs(items) do
    local n = 0
    for _ in tostring(item.label or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
    longest = math.max(longest, n)
  end
  local left = math.max(0, math.min(PartyView.CARD_COLUMN, PartyView.SUBMENU_RIGHT - 2 - longest))
  local top = math.max(0, 1 + PartyView.SUBMENU_BOTTOM - 2 * (#items + 1))
  return { left = left, top = top, w = PartyView.SUBMENU_RIGHT - left + 1,
    h = PartyView.SUBMENU_BOTTOM - top + 1, labelX = left + 2, firstY = top + 2 }
end

return PartyView
