-- The naming screen and the mail's keyboard, drawn in Gleaming's look
-- (docs/dev/screens-rest-plan.md, PR 3; Gleaming Crystal's design A,
-- gpicart/gleaming-crystal cart/runtime/ui/Naming.lua and MailView.lua).
--
-- The engine's NamingScreen and MailCompose keep everything but the drawing:
-- the boards (Crystal's, from the player's ROM, or another mod's through
-- ui.naming.grid), the cursor and its moves, the case, the lengths, the
-- three targets of the bottom row and the callers.  This module draws:
--
--   the bar      20 px, the bag's dark bar: a chip saying what is being
--                named (red for a Pokemon, blue for a person, the box's
--                colour for a box, pink for a letter), "SEL" and the
--                board's case on an orange pill at the right
--   the subject  (naming) the icon in a small white box (the Pokemon's
--                mini, the player's or rival's walking sprite, a box), the
--                species with its gender and shiny star or the box's name,
--                and "5/10" at the right
--   the entry    a white field with a navy outline: the letters typed, an
--                orange underline on the next slot, grey ones on the rest.
--                The letter's two lines of sixteen on a card, the count
--                ("12/32") on the bar
--   the board    each cell a white key, the picked one in the bag grid's
--                yellow with the orange outline; a blank cell that types a
--                space shows a short grey line
--   the buttons  "SEL Shift", "B Del", "START OK" (green): the engine's
--                case / DEL / END targets, each with the button that does
--                the same
--
-- The pure parts (the state, the layout, the cursor's rectangle) work
-- without LOVE, for the tests; NamingView.draw walks the list with
-- gleaming_ui's Draw.list.
local NamingView = {}

local kit -- gleaming_ui's exports (Draw, Palette, SmallFont)
function NamingView.use(k) kit = k end

local function SmallFont() return kit.SmallFont end
local function COL() return kit.Palette.COL end

NamingView.W, NamingView.H = 160, 144

-- The colours of Gleaming Crystal's naming screen not in gleaming_ui's
-- palette.
NamingView.COLOURS = {
  keyLine = { 206, 212, 226 }, navy = { 44, 52, 84 }, pill = { 232, 152, 32 },
  ok = { 56, 160, 88 }, okHint = { 220, 236, 224 },
  mon = { 216, 56, 48 }, person = { 48, 144, 216 }, box = { 58, 150, 84 }, mail = { 232, 104, 152 },
}
local NC = NamingView.COLOURS

-- The chip's label by the kind of name; a caller's own prompt is used in
-- its place.
NamingView.LABELS = {
  nickname = "Nickname", player = "Your name", rival = "Rival's name",
  mom = "Mom's name", box = "Box name", mail = "Mail",
}
NamingView.SEL = "SEL"
NamingView.BUTTONS = {
  { label = "Shift", hint = "SEL" },
  { label = "Del", hint = "B" },
  { label = "OK", hint = "START", colour = NC.ok },
}

-- The chip's drawings (7 px high, white): a pen, a box, a letter.
NamingView.PEN = {
  ".....##",
  "....###",
  "...###.",
  "..###..",
  ".###...",
  "##.....",
  "#......",
}
NamingView.BOX = {
  "#######",
  "#.....#",
  "#######",
  "#.....#",
  "#..#..#",
  "#.....#",
  "#######",
}
NamingView.LETTER = {
  "#######",
  "##...##",
  "#.#.#.#",
  "#..#..#",
  "#.....#",
  "#.....#",
  "#######",
}

-- Places, in pixels.
NamingView.PILL_RIGHT, NamingView.PILL_Y, NamingView.PILL_H = 157, 5, 10
NamingView.ICON_BOX = { x = 8, y = 23, s = 22 }
NamingView.ICON_X, NamingView.ICON_Y = 11, 26
NamingView.SUBJECT_X, NamingView.SUBJECT_Y, NamingView.COUNTER_RIGHT = 34, 22, 151
NamingView.FIELD_X, NamingView.FIELD_Y, NamingView.FIELD_H = 34, 30, 16
NamingView.SLOT, NamingView.FIELD_RIGHT = 10, 156
NamingView.RULE_Y = 48
NamingView.KEY_X, NamingView.KEY_W, NamingView.KEY_DX = 9, 14, 16
NamingView.KEY_TOP, NamingView.KEYS_BOTTOM = 51, 124
NamingView.BUTTON_Y, NamingView.BUTTON_H, NamingView.BUTTON_W = 127, 13, 46
NamingView.BUTTON_X = { 9, 57, 105 }

-- The mail's keyboard: ten columns, the letter's card.
NamingView.MAIL = {
  card = { x = 3, y = 23, w = 154, h = 31 }, lineX = 16, lineY = { 27, 41 }, cell = 8, lineLength = 16,
  keyX = 6, keyY = 57, keyW = 13, keyH = 12, keyDX = 15, keyDY = 14, cols = 10, rows = 5,
  buttonY = 129, buttonH = 13, buttonW = 48, buttonX = { 6, 56, 106 },
}

-- ------------------------------------------------------------ pure parts

-- The glyphs of a name, one a board cell ("<PK>" and "'d" are one each).
function NamingView.glyphs(text)
  local out, i = {}, 1
  text = text or ""
  while i <= #text do
    local unit = text:match("^<[^>]*>", i) or text:match("^'[dlmrstv]", i)
    if not unit then
      local b = text:byte(i)
      unit = text:sub(i, i + (b >= 0xf0 and 3 or b >= 0xe0 and 2 or b >= 0xc0 and 1 or 0))
    end
    out[#out + 1] = unit
    i = i + #unit
  end
  return out
end

-- What the layout needs from the engine's NamingScreen (and what
-- src/Naming.lua noted from its opts).
function NamingView.state(screen)
  local onBottom = screen:onBottomRow()
  local mon = screen.mon
  return {
    kind = screen.gleamingKind or (screen.isBox and "box") or (mon and "nickname") or "player",
    label = screen.gleamingLabel,
    text = screen.text or "",
    maxLength = screen.maxLength or 7,
    lower = screen.lower and true or false,
    rows = screen:rows(),
    row = screen.row or 0,
    col = screen.col or 0,
    bottom = onBottom and screen:bottomTarget() or nil,
    monName = mon and (screen.monName or mon.name or mon.species) or nil,
    gender = mon and (screen.monGender or mon.gender) or nil,
    shiny = mon and mon.shiny and true or false,
    boxName = screen.gleamingBoxName,
    tileColour = screen.gleamingColour,
    icon = screen.iconImage ~= nil,
  }
end

-- What the layout needs from the engine's MailCompose.  `characters` is the
-- engine's Mail.characters.
function NamingView.mailState(menu, characters, maxLength)
  local bottom = menu:onBottomRow() and menu:bottomTarget() or nil
  return {
    kind = "mail", chars = characters(menu.text or ""), maxLength = maxLength or 32,
    lower = menu.lower and true or false, rows = menu:rows(), row = menu.row or 0, col = menu.col or 0,
    bottom = bottom,
  }
end

function NamingView.label(state)
  return state.label or NamingView.LABELS[state.kind] or "Name"
end

function NamingView.tileColour(state)
  if state.kind == "mail" then return NC.mail end
  if state.kind == "box" then return state.tileColour or NC.box end
  if state.kind == "nickname" or state.monName then return NC.mon end
  return NC.person
end

-- The rows' pitch and the keys' height: four rows (a name's board) roomy,
-- five (a box's) as Gleaming Crystal's, a hooked board with more squeezed
-- into the same room above the buttons.
function NamingView.rowPitch(n)
  if n <= 4 then return 18, 15 end
  if n == 5 then return 15, 13 end
  local pitch = math.max(4, math.floor((NamingView.KEYS_BOTTOM - NamingView.KEY_TOP) / n))
  return pitch, math.max(3, pitch - 2)
end

-- The slots' pitch in the field: 10 px, less when a long maximum would run
-- past the right edge.
function NamingView.slotPitch(maxLength)
  local room = NamingView.FIELD_RIGHT - NamingView.FIELD_X - 6
  return math.max(6, math.min(NamingView.SLOT, math.floor(room / math.max(1, maxLength))))
end

-- A key's or a button's rectangle: { x, y, w, h }.
function NamingView.keyRect(col, row, nRows)
  local pitch, h = NamingView.rowPitch(nRows or 5)
  return { x = NamingView.KEY_X + col * NamingView.KEY_DX, y = NamingView.KEY_TOP + row * pitch,
    w = NamingView.KEY_W, h = h }
end
function NamingView.buttonRect(target)
  return { x = NamingView.BUTTON_X[target], y = NamingView.BUTTON_Y, w = NamingView.BUTTON_W,
    h = NamingView.BUTTON_H }
end
function NamingView.mailKeyRect(col, row)
  local M = NamingView.MAIL
  return { x = M.keyX + col * M.keyDX, y = M.keyY + row * M.keyDY, w = M.keyW, h = M.keyH }
end
function NamingView.mailButtonRect(target)
  local M = NamingView.MAIL
  return { x = M.buttonX[target], y = M.buttonY, w = M.buttonW, h = M.buttonH }
end

-- The picked key's or button's rectangle.
function NamingView.cursorRect(state)
  if state.kind == "mail" then
    if state.bottom then return NamingView.mailButtonRect(state.bottom) end
    return NamingView.mailKeyRect(state.col, state.row)
  end
  if state.bottom then return NamingView.buttonRect(state.bottom) end
  return NamingView.keyRect(state.col, state.row, #(state.rows or {}))
end

-- A rounded box with a 1 px outline.
local function box(out, x, y, w, h, fill, line, r)
  if line then
    out[#out + 1] = { rect = line, x = x, y = y, w = w, h = h, r = r }
    out[#out + 1] = { rect = fill, x = x + 1, y = y + 1, w = w - 2, h = h - 2, r = math.max(0, r - 1) }
  else
    out[#out + 1] = { rect = fill, x = x, y = y, w = w, h = h, r = r }
  end
end
NamingView.box = box

-- One key at rectangle `k` with the glyph `ch` (" " a space's line, nil an
-- empty key), picked in the highlight.
function NamingView.key(out, k, ch, picked)
  local C = COL()
  local paper = picked and C.picked or C.paper
  box(out, k.x, k.y, k.w, k.h, paper, picked and C.pickedOutline or NC.keyLine, 3)
  if ch == nil then return end
  if ch == " " then
    out[#out + 1] = { rect = C.grey, x = k.x + 4, y = k.y + k.h - 5, w = k.w - 8, h = 1, space = true }
  else
    out[#out + 1] = { call = "glyph", ch = ch, x = k.x + math.floor((k.w - 8) / 2),
      y = k.y + math.floor((k.h - 8) / 2), paper = paper, ink = C.ink, key = ch }
  end
end

-- One button at rectangle `r`: `b` = { label, hint, colour }.  A coloured
-- button has no outline and white words.
function NamingView.button(out, r, b, picked)
  local C, F = COL(), SmallFont()
  local fill = picked and C.picked or b.colour or C.paper
  local line = picked and C.pickedOutline or (not b.colour and NC.keyLine or nil)
  box(out, r.x, r.y, r.w, r.h, fill, line, 4)
  local onColour = b.colour and not picked
  local tw = F.width(b.hint) + 3 + F.width(b.label)
  local tx = r.x + math.floor((r.w - tw) / 2)
  local ty = r.y + math.floor((r.h - F.HEIGHT) / 2)
  out[#out + 1] = { small = b.hint, x = tx, y = ty, colour = onColour and NC.okHint or C.grey }
  out[#out + 1] = { small = b.label, x = tx + F.width(b.hint) + 3, y = ty,
    colour = onColour and C.white or C.ink, button = b.label }
end

-- The bar: the chip, then "SEL" and the case's pill at the right; `note`
-- (the mail's count) before them.
function NamingView.bar(out, state, note)
  local C, F, Draw = COL(), SmallFont(), kit.Draw
  local case = state.lower and "abc" or "ABC"
  local pw = F.width(case) + 8
  local px = NamingView.PILL_RIGHT - pw
  local selX = px - 4 - F.width(NamingView.SEL)
  local noteX = note and (selX - 6 - F.width(note)) or selX
  local icon = state.kind == "box" and NamingView.BOX or state.kind == "mail" and NamingView.LETTER
    or NamingView.PEN
  local room = noteX - 6 - 3 - (#icon[1] + 3) - 8
  local label = Draw.fit(NamingView.label(state), room)
  Draw.bar(out, label, NamingView.tileColour(state), icon)
  out[#out + 1] = { rect = NC.pill, x = px, y = NamingView.PILL_Y, w = pw, h = NamingView.PILL_H, r = 4 }
  out[#out + 1] = { small = case, x = px + 4, y = NamingView.PILL_Y + 2, colour = C.white, pill = case }
  out[#out + 1] = { small = NamingView.SEL, x = selX, y = NamingView.PILL_Y + 2, colour = C.barNote }
  if note then
    out[#out + 1] = { small = note, x = noteX, y = NamingView.PILL_Y + 2, colour = C.barNote, counter = note }
  end
end

function NamingView.subject(out, state)
  local C, F, Draw = COL(), SmallFont(), kit.Draw
  if state.icon or state.kind == "box" then
    local b = NamingView.ICON_BOX
    box(out, b.x, b.y, b.s, b.s, C.paper, NC.keyLine, 4)
    if state.kind == "box" then
      out[#out + 1] = { glyph = NamingView.BOX, x = b.x + 8, y = b.y + 8, colour = NamingView.tileColour(state) }
    else
      out[#out + 1] = { call = "icon", x = NamingView.ICON_X, y = NamingView.ICON_Y }
    end
  end
  local counter = ("%d/%d"):format(#NamingView.glyphs(state.text), state.maxLength)
  local counterX = NamingView.COUNTER_RIGHT - F.width(counter)
  out[#out + 1] = { small = counter, x = counterX, y = NamingView.SUBJECT_Y, colour = C.grey, counter = counter }
  local line = state.monName or (state.kind == "box" and state.boxName) or nil
  if not line or line == "" then return end
  local mark, markColour = Draw.gender(state.gender)
  local tail = (mark and F.width(mark) + 2 or 0) + (state.shiny and F.width("★") + 2 or 0)
  line = Draw.fit(NamingView.plain(line), counterX - 4 - NamingView.SUBJECT_X - tail)
  out[#out + 1] = { small = line, x = NamingView.SUBJECT_X, y = NamingView.SUBJECT_Y, colour = C.grey, subject = line }
  local x = NamingView.SUBJECT_X + F.width(line) + 2
  if mark then
    out[#out + 1] = { small = mark, x = x, y = NamingView.SUBJECT_Y, colour = markColour, gender = mark }
    x = x + F.width(mark) + 2
  end
  if state.shiny then
    out[#out + 1] = { small = "★", x = x, y = NamingView.SUBJECT_Y, colour = C.gold, shiny = true }
  end
end

-- A species or box name for the small font: the game's tokens spelt out,
-- in mixed case ("FLAAFFY" -> "Flaaffy").
function NamingView.plain(name)
  name = tostring(name or ""):gsub("<PK><MN>", "Pokémon"):gsub("<PK>", "Pk"):gsub("<MN>", "Mn")
    :gsub("<[^>]*>", "")
  local Menus = kit and kit.Menus
  if Menus and Menus.label then return Menus.label(name) end
  return name
end

-- The field's slots: the glyph typed, the orange underline on the next
-- slot, a grey one on the rest.
local function slots(out, glyphs, first, count, x, y, pitch, paper)
  local C = COL()
  for i = 1, count do
    local index = first + i - 1
    local sx = x + (i - 1) * pitch
    if glyphs[index] then
      out[#out + 1] = { call = "glyph", ch = glyphs[index], x = sx, y = y, paper = paper, ink = C.ink, entry = index }
    elseif index == #glyphs + 1 then
      out[#out + 1] = { rect = C.pickedOutline, x = sx, y = y + 8, w = 7, h = 2, next = index }
    else
      out[#out + 1] = { rect = C.rule, x = sx, y = y + 9, w = 7, h = 1 }
    end
  end
end

function NamingView.field(out, state)
  local C = COL()
  local n = state.maxLength
  local pitch = NamingView.slotPitch(n)
  local x, y = NamingView.FIELD_X, NamingView.FIELD_Y
  box(out, x, y, n * pitch + 6, NamingView.FIELD_H, C.paper, NC.navy, 3)
  slots(out, NamingView.glyphs(state.text), 1, n, x + 4, y + 3, pitch, C.paper)
  out[#out + 1] = { rect = C.rule, x = 0, y = NamingView.RULE_Y, w = NamingView.W, h = 1 }
end

function NamingView.board(out, state)
  local rows = state.rows or {}
  for r, line in ipairs(rows) do
    for c = 1, 9 do
      local ch = line[c]
      if ch ~= nil and ch ~= "" then
        local picked = not state.bottom and state.row == r - 1 and state.col == c - 1
        NamingView.key(out, NamingView.keyRect(c - 1, r - 1, #rows), ch, picked)
      end
    end
  end
end

function NamingView.buttons(out, state, rectOf)
  for t, b in ipairs(NamingView.BUTTONS) do
    NamingView.button(out, rectOf(t), b, state.bottom == t)
  end
end

-- The naming screen as a draw list (gleaming_ui's Draw format, plus
-- { call = "glyph", ch, x, y, paper, ink } for the game's font and
-- { call = "icon", x, y } for the engine's icon).
function NamingView.layout(state)
  local C = COL()
  local out = {}
  out[#out + 1] = { rect = C.panel, x = 0, y = 0, w = NamingView.W, h = NamingView.H }
  NamingView.bar(out, state)
  NamingView.subject(out, state)
  NamingView.field(out, state)
  NamingView.board(out, state)
  NamingView.buttons(out, state, NamingView.buttonRect)
  return out
end

-- The mail's keyboard as a draw list: the bar with the count, the letter's
-- two lines on a card, the ten by five board, the three buttons.
function NamingView.mailLayout(state)
  local C = COL()
  local M = NamingView.MAIL
  local out = {}
  out[#out + 1] = { rect = C.panel, x = 0, y = 0, w = NamingView.W, h = NamingView.H }
  local chars = state.chars or {}
  NamingView.bar(out, state, ("%d/%d"):format(#chars, state.maxLength))
  local c = M.card
  box(out, c.x, c.y, c.w, c.h, C.paper, NC.navy, 3)
  for line = 1, 2 do
    slots(out, chars, (line - 1) * M.lineLength + 1, M.lineLength, M.lineX, M.lineY[line], M.cell, C.paper)
  end
  local rows = state.rows or {}
  for r = 1, M.rows do
    local line = rows[r] or {}
    for col = 1, M.cols do
      local ch = line[col]
      if ch == "" or ch == " " then ch = nil end -- the mail's blanks type nothing
      local picked = not state.bottom and state.row == r - 1 and state.col == col - 1
      NamingView.key(out, NamingView.mailKeyRect(col - 1, r - 1), ch, picked)
    end
  end
  NamingView.buttons(out, state, NamingView.mailButtonRect)
  return out
end

-- ------------------------------------------------------------ drawing

-- One glyph of the game's font at pixel (x, y), `ink` on `paper`.
function NamingView.drawGlyph(ch, x, y, paper, ink)
  local Chrome = require("src.ui.gen2.Chrome")
  love.graphics.push()
  love.graphics.translate(x, y)
  Chrome.printThrough(ch, 0, 0, { paper, paper, paper, ink }, false, true)
  love.graphics.pop()
end

-- The engine's header icon (its image, frame and palette) at (x, y).
function NamingView.drawIcon(screen, x, y)
  local G = love.graphics
  local img = screen.iconImage
  if not img then return end
  local GbcPalette = require("src.render.GbcPalette")
  local w, h = img:getDimensions()
  local frameY = (screen.iconFrame and screen:iconFrame() or 0) * 16
  if frameY + 16 > h then frameY = 0 end
  if not screen.gleamingQuad or screen.gleamingQuadImage ~= img then
    screen.gleamingQuad = G.newQuad(0, 0, math.min(16, w), math.min(16, h), w, h)
    screen.gleamingQuadImage = img
  end
  screen.gleamingQuad:setViewport(0, frameY, math.min(16, w), math.min(16, h), w, h)
  G.setColor(1, 1, 1, 1)
  if screen.iconColors and GbcPalette.available() and not (screen.iconTrueColor and GbcPalette.mode == "gbc") then
    GbcPalette.with(screen.iconColors, function() G.draw(img, screen.gleamingQuad, x, y) end)
  else
    G.draw(img, screen.gleamingQuad, x, y)
  end
end

local function glyph(d) NamingView.drawGlyph(d.ch, d.x, d.y, d.paper, d.ink) end

function NamingView.draw(screen)
  kit.Draw.list(NamingView.layout(NamingView.state(screen)), {
    glyph = glyph,
    icon = function(d) NamingView.drawIcon(screen, d.x, d.y) end,
  })
  love.graphics.setColor(1, 1, 1, 1)
end

function NamingView.drawMail(menu, characters, maxLength)
  kit.Draw.list(NamingView.mailLayout(NamingView.mailState(menu, characters, maxLength)), { glyph = glyph })
  love.graphics.setColor(1, 1, 1, 1)
end

return NamingView
