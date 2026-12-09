-- The Pokedex's other screens in Gleaming Crystal's look
-- (docs/dev/dex-dexnav-box-plan.md, gleaming_dex PR 4): the option screen
-- (SELECT), the search (START) and the Unown dex.  The engine keeps their
-- model and keys (PokedexMenu optionIndex / optionRows, searchIndex /
-- searchType / searchMessage, unownIndex / unownDex); these build what each
-- shows and its draw list in gleaming_ui's format.
--
--   MenuView.optionView(menu)   { rows = { label, text, current }, index }
--   MenuView.searchView(menu)   { types = { t1, t2 }, index, message }
--   MenuView.unownView(menu, words)  { letters, index, letter, word, count }
--
-- The pictures (the Unown's) are { call = ... } entries the screen draws.
-- Pure: `kit` is gleaming_ui's exports.
local here = (...):gsub("MenuView$", "")
local Dex = require(here .. "Dex")

local MenuView = {}

MenuView.W, MenuView.H = 160, 144
MenuView.CHIP, MenuView.CHIP_COLOUR = "Pok\195\169dex", { 216, 56, 48 }
MenuView.TITLE_COLOUR = { 72, 78, 104 }
MenuView.ORANGE = { 232, 120, 32 }

MenuView.LABELS = {
  option = "Option", search = "Search", unown = "Unown",
  type1 = "Type 1", type2 = "Type 2", any = "Any", begin = "Search", cancel = "Cancel",
  current = "In use", pick = "A Pick", back = "B Back", letters = "Letter",
  caught = "%d of 26", noneCaught = "No Unown caught yet.",
}
local TEXT = MenuView.LABELS

-- The option screen's rows: the engine's own rows (mode or Unown), with
-- this mod's names and lines.
MenuView.OPTIONS = {
  NEW = { label = "Johto order", text = "Listed in Johto's own order, by evolution." },
  OLD = { label = "National order", text = "Listed in the national order, by number." },
  ["A-Z"] = { label = "A to Z", text = "Listed by name, from A to Z." },
  UNOWN = { label = "Unown words", text = "The Unown you caught, in the order you caught them." },
}

-- The arrows as glyphs (the small font has no ‹).
MenuView.LEFT_ARROW = { "..#", ".##", "###", ".##", "..#" }
MenuView.RIGHT_ARROW = { "#..", "##.", "###", "##.", "#.." }

local function right(kit, out, text, x, y, colour)
  out[#out + 1] = { small = text, x = x - kit.SmallFont.width(text), y = y, colour = colour }
end

-- The bar: the red Pokedex chip and the screen's name on a pill.
function MenuView.bar(kit, out, title, note)
  local Draw, SmallFont = kit.Draw, kit.SmallFont
  Draw.bar(out, MenuView.CHIP, MenuView.CHIP_COLOUR, nil, note)
  local chipRight = 3 + SmallFont.width(MenuView.CHIP) + 8
  Draw.pill(out, title, chipRight + 4, 4, MenuView.TITLE_COLOUR)
end

function MenuView.page(kit, out)
  out[#out + 1] = { rect = kit.Palette.COL.paper, x = 0, y = 20, w = MenuView.W, h = MenuView.H - 20 }
end

function MenuView.footer(kit, out, leftText, rightText)
  local C = kit.Palette.COL
  out[#out + 1] = { rect = C.rule, x = 4, y = 129, w = 152, h = 1 }
  if leftText then out[#out + 1] = { small = leftText, x = 6, y = 133, colour = C.grey } end
  if rightText then right(kit, out, rightText, 156, 133, C.grey) end
end

-- ------------------------------------------------------------ option

function MenuView.optionView(menu)
  local ok, rows = pcall(menu.optionRows, menu)
  rows = ok and rows or {}
  local mode = Dex.modeOf(menu)
  local out = {}
  for _, r in ipairs(rows) do
    local key = r.unown and "UNOWN" or r.mode
    local o = MenuView.OPTIONS[key] or { label = tostring(key), text = "" }
    out[#out + 1] = { key = key, label = o.label, text = o.text, current = not r.unown and r.mode == mode }
  end
  return { rows = out, index = menu.optionIndex or 1 }
end

function MenuView.wrap(kit, text, max)
  local out, line = {}, ""
  for word in tostring(text or ""):gmatch("%S+") do
    local try = line == "" and word or (line .. " " .. word)
    if line ~= "" and kit.SmallFont.width(try) > max then
      out[#out + 1] = line
      line = word
    else
      line = try
    end
  end
  if line ~= "" then out[#out + 1] = line end
  return out
end

function MenuView.option(kit, view)
  local C, Draw = kit.Palette.COL, kit.Draw
  local out = {}
  MenuView.bar(kit, out, TEXT.option)
  MenuView.page(kit, out)
  for i, r in ipairs(view.rows) do
    local y = 26 + (i - 1) * 18
    Draw.button(out, 10, y, 140, 15, "", i == view.index)
    out[#out + 1] = { small = r.label, x = 18, y = y + 4, colour = C.ink }
    if r.current then
      local w = Draw.pillWidth(TEXT.current)
      Draw.pill(out, TEXT.current, 146 - w, y + 2, C.green)
    end
  end
  out[#out + 1] = { rect = C.rule, x = 4, y = 102, w = 152, h = 1 }
  local picked = view.rows[view.index]
  for i, line in ipairs(MenuView.wrap(kit, picked and picked.text or "", 148)) do
    if i > 2 then break end
    out[#out + 1] = { small = line, x = 6, y = 107 + (i - 1) * 9, colour = C.ink }
  end
  MenuView.footer(kit, out, TEXT.pick, TEXT.back)
  return out
end

-- ------------------------------------------------------------ search

-- engine searchType[slot] is an index into PokedexMenu.SEARCH_TYPES (0 = any).
function MenuView.searchView(menu, searchTypes)
  local types = {}
  for slot = 1, 2 do
    local n = menu.searchType and menu.searchType[slot] or 0
    types[slot] = n ~= 0 and searchTypes and searchTypes[n] or nil
  end
  return { types = types, index = menu.searchIndex or 1, message = menu.searchMessage ~= nil }
end

MenuView.NO_MATCH = "None of the Pok\195\169mon you have seen match."

function MenuView.search(kit, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local out = {}
  MenuView.bar(kit, out, TEXT.search)
  MenuView.page(kit, out)
  for slot = 1, 2 do
    local y = 26 + (slot - 1) * 20
    Draw.button(out, 6, y, 148, 17, "", view.index == slot)
    out[#out + 1] = { small = slot == 1 and TEXT.type1 or TEXT.type2, x = 14, y = y + 5, colour = C.grey }
    out[#out + 1] = { glyph = MenuView.LEFT_ARROW, x = 66, y = y + 6, colour = MenuView.ORANGE }
    out[#out + 1] = { glyph = MenuView.RIGHT_ARROW, x = 145, y = y + 6, colour = MenuView.ORANGE }
    local t = view.types[slot]
    if t then
      local w = Draw.pillWidth(Draw.typeName(t))
      Draw.typePill(out, t, 107 - math.floor(w / 2), y + 3)
    else
      local w = SmallFont.width(TEXT.any)
      out[#out + 1] = { small = TEXT.any, x = 107 - math.floor(w / 2), y = y + 5, colour = C.grey }
    end
  end
  if view.message then
    for i, line in ipairs(MenuView.wrap(kit, MenuView.NO_MATCH, 140)) do
      out[#out + 1] = { small = line, x = 10, y = 72 + (i - 1) * 9, colour = MenuView.CHIP_COLOUR }
    end
  end
  Draw.button(out, 30, 92, 100, 15, TEXT.begin, view.index == 3)
  Draw.button(out, 30, 110, 100, 15, TEXT.cancel, view.index == 4)
  MenuView.footer(kit, out, nil, nil)
  out[#out + 1] = { small = "A " .. TEXT.begin, x = 6, y = 133, colour = C.grey }
  right(kit, out, TEXT.back, 156, 133, C.grey)
  return out
end

-- ------------------------------------------------------------ Unown

-- list: the engine's unownDex (letters in the order caught); words(letter)
-- Crystal's word for a letter.
function MenuView.unownView(menu, list, words)
  local index = math.min(menu.unownIndex or 0, math.max(0, #list - 1))
  local letter = list[index + 1]
  local caught = {}
  for _, l in ipairs(list) do caught[l] = true end
  return {
    letters = list, caught = caught, index = index, letter = letter, count = #list,
    word = letter and Dex.mixedCase(words and words(letter) or "") or nil,
  }
end

MenuView.ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

function MenuView.unown(kit, view)
  local C, SmallFont = kit.Palette.COL, kit.SmallFont
  local out = {}
  MenuView.bar(kit, out, TEXT.unown, TEXT.caught:format(view.count or 0))
  MenuView.page(kit, out)
  out[#out + 1] = { rect = C.rule, x = 4, y = 24, w = 60, h = 60, r = 4 }
  out[#out + 1] = { rect = C.paper, x = 5, y = 25, w = 58, h = 58, r = 3 }
  if view.letter then
    out[#out + 1] = { call = "unown", letter = view.letter, x = 6, y = 26 }
    out[#out + 1] = { small = view.letter, x = 72, y = 30, colour = C.grey }
    out[#out + 1] = { small = view.word or "", x = 72, y = 42, colour = C.ink }
  else
    out[#out + 1] = { small = TEXT.noneCaught, x = 72, y = 42, colour = C.grey }
  end
  -- The 26 letters, two rows of 13: caught ones in ink, the picked one on
  -- the highlight, the rest faint.
  for i = 1, 26 do
    local l = MenuView.ALPHABET:sub(i, i)
    local col, row = (i - 1) % 13, math.floor((i - 1) / 13)
    local x, y = 6 + col * 11, 94 + row * 15
    if l == view.letter then
      out[#out + 1] = { rect = C.pickedOutline, x = x, y = y, w = 10, h = 13, r = 3 }
      out[#out + 1] = { rect = C.picked, x = x + 1, y = y + 1, w = 8, h = 11, r = 2 }
    elseif view.caught[l] then
      out[#out + 1] = { rect = C.panel, x = x, y = y, w = 10, h = 13, r = 3 }
    end
    local w = SmallFont.width(l)
    out[#out + 1] = { small = l, x = x + math.floor((10 - w) / 2), y = y + 3,
      colour = view.caught[l] and C.ink or C.rule }
  end
  MenuView.footer(kit, out, nil, TEXT.back)
  out[#out + 1] = { glyph = MenuView.LEFT_ARROW, x = 6, y = 134, colour = C.grey }
  out[#out + 1] = { glyph = MenuView.RIGHT_ARROW, x = 11, y = 134, colour = C.grey }
  out[#out + 1] = { small = TEXT.letters, x = 17, y = 133, colour = C.grey }
  return out
end

return MenuView
