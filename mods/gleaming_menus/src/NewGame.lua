-- The new game's clock, Mom's weekday and the boy-or-girl question
-- (docs/dev/screens-rest-plan.md, PR 6), from Gleaming Crystal's own
-- (cart/runtime/ui/ClockCard.lua).
--
-- The engine's screens keep their logic: InitClock's phases, its values and
-- their wraparound, Elm's lines and the yes / no after the hour and after the
-- minutes (Elm's lines, so they stay), Clock.setTime and Clock.setWeekday;
-- GenderSelect's cursor, its sound and the write.  This module draws them:
--
--   the clock   the dark "New game" bar, a card with the four digit cells
--               (the hour's or the minutes' lit, arrows over and under them)
--               and the period's pill (Morning, Day, Night: the hours the
--               world is lit by); while Elm asks "is that right?", Yes and
--               No as two buttons on the card.  The question box stays the
--               game's, with a "???" tab (nobody has said who talks yet)
--   the weekday the same card alone over Mom's room, the weekday in one cell
--   boy or girl two licence cards with Crystal's two pictures, the picked
--               one lit
--
-- Left and right move between Yes and No too (the buttons sit side by
-- side); up and down still do.  NewGame.clockView / dayView / genderView
-- and the layouts are pure; NewGame.install draws.
local MODULE = ...
local ROOT = (MODULE or "NewGame"):gsub("NewGame$", "")
local FileCard = require(ROOT .. "FileCard")
local Text = require(ROOT .. "Text")

local NewGame = {}

NewGame.drawn = { clock = 0, day = 0, gender = 0 }

NewGame.LABELS = {
  bar = "New game", clock = "Clock", day = "Weekday", gender = "You",
  time = "What time is it?", weekday = "What day is it?", yes = "Yes", no = "No",
  boy = "Boy", girl = "Girl", speaker = "???",
}
-- The period pills, by the world's own ladder (Palettes.clockDaytime: MORN
-- from 4, DAY from 10, NITE from 18 on Crystal).
NewGame.PERIODS = {
  MORN = { label = "Morning", colour = { 248, 200, 64 } },
  DAY = { label = "Day", colour = { 96, 176, 232 } },
  NITE = { label = "Night", colour = { 88, 88, 168 } },
}
NewGame.HOURS = { MORN = 4, DAY = 10, NITE = 18 }

-- Pixels.
NewGame.CARD = { x = 12, y = 24, w = 136, h = 50, hAsk = 65 }
NewGame.DAY_CARD = { x = 28, y = 18, w = 104, h = 44, hAsk = 60 }
NewGame.CELL_W, NewGame.CELL_H, NewGame.CELL_GAP, NewGame.COLON = 11, 14, 1, 6
NewGame.BUTTON_W, NewGame.BUTTON_H, NewGame.BUTTON_GAP = 40, 13, 6
NewGame.LICENCE = { y = 22, w = 68, h = 73, gap = 8 }
NewGame.PIC = 56

local Draw, SmallFont, C
local PAPER = FileCard.PAPER
function NewGame.use(kit)
  Draw, SmallFont, C = kit.Draw, kit.SmallFont, kit.Palette.COL
  FileCard.use(kit)
end

-- ------------------------------------------------------------ pure parts

-- The period of `hour`: its pill and its key.  `daytime(hour)` answers
-- "MORN", "DAY" or "NITE" (the engine's Palettes.clockDaytime); without
-- it, NewGame.HOURS.
function NewGame.period(hour, daytime)
  hour = math.floor(hour or 0) % 24
  local key = daytime and daytime(hour)
  if not NewGame.PERIODS[key] then
    local h = NewGame.HOURS
    key = "NITE"
    if hour >= h.MORN and hour < h.DAY then key = "MORN"
    elseif hour >= h.DAY and hour < h.NITE then key = "DAY" end
  end
  return NewGame.PERIODS[key], key
end

-- Which pair is lit: "hour" while it is set or asked about, "minute" the
-- same, nil on Elm's other lines.  `asking` is the yes / no.
function NewGame.clockView(menu)
  local phase = menu.phase
  local hot, asking
  if phase == "hour" or phase == "confirm-hour" then hot = "hour" end
  if phase == "minute" or phase == "confirm-minute" then hot = "minute" end
  if phase == "confirm-hour" or phase == "confirm-minute" then asking = true end
  local text = ("%02d%02d"):format(math.floor(menu.hour or 0) % 24, math.floor(menu.minute or 0) % 60)
  local cells = {}
  for i = 1, 4 do cells[i] = text:sub(i, i) end
  return { cells = cells, hot = hot, arrows = hot ~= nil and not asking, asking = asking,
    choice = menu.yesNo == 2 and 2 or 1, hour = math.floor(menu.hour or 0) % 24 }
end

-- Mom's wheel: the weekday's name in mixed case ("SUNDAY" -> "Sunday").
function NewGame.dayView(menu, dayName)
  local asking = menu.phase == "confirm-day"
  return { day = Text.mixedCase(dayName or ""), hot = menu.phase == "day" or asking, arrows = menu.phase == "day",
    asking = asking, choice = menu.yesNo == 2 and 2 or 1 }
end

-- The boy-or-girl cards: which is lit (none before the menu opens).
function NewGame.genderView(menu, open)
  return { lit = open and (menu.cursor == 2 and 2 or 1) or nil }
end

local function triangle(out, cx, y, up)
  local rows = up and { "..#..", ".###.", "#####" } or { "#####", ".###.", "..#.." }
  out[#out + 1] = { glyph = rows, x = cx - 2, y = y, colour = C.pickedOutline }
end

local function centred(out, text, x, w, y, colour)
  out[#out + 1] = { small = text, x = x + math.floor((w - SmallFont.width(text)) / 2), y = y, colour = colour }
end

-- A cell: a panel with `text` in the game's font, lit or not.
local function cell(out, x, y, w, h, text, lit)
  out[#out + 1] = { rect = lit and C.pickedOutline or C.rule, x = x, y = y, w = w, h = h, r = 2 }
  out[#out + 1] = { rect = lit and C.picked or C.panel, x = x + 1, y = y + 1, w = w - 2, h = h - 2, r = 1 }
  local tx = x + math.floor((w - 8 * #text) / 2)
  out[#out + 1] = { call = "text", text = text, x = tx, y = y + math.floor((h - 8) / 2),
    paper = lit and C.picked or C.panel, ink = C.ink }
end

-- Yes and No, side by side, centred in the card at `y`.
local function yesNo(out, K, y, choice)
  local w, gap = NewGame.BUTTON_W, NewGame.BUTTON_GAP
  local x = K.x + math.floor((K.w - 2 * w - gap) / 2)
  Draw.button(out, x, y, w, NewGame.BUTTON_H, NewGame.LABELS.yes, choice ~= 2)
  Draw.button(out, x + w + gap, y, w, NewGame.BUTTON_H, NewGame.LABELS.no, choice == 2)
end

-- The clock's draw list (the whole screen above the question box).
function NewGame.clockLayout(view)
  local out = {}
  out[#out + 1] = { rect = C.panel, x = 0, y = 0, w = Draw.W, h = 144 }
  Draw.bar(out, NewGame.LABELS.bar, C.blue, nil, NewGame.LABELS.clock)
  local K = NewGame.CARD
  local h = view.asking and K.hAsk or K.h
  Draw.card(out, K.x, K.y, K.w, h, PAPER)
  centred(out, NewGame.LABELS.time, K.x, K.w, K.y + 5, C.grey)
  local cw, gap, colon = NewGame.CELL_W, NewGame.CELL_GAP, NewGame.COLON
  local total = 4 * cw + 2 * gap + colon
  local x0 = K.x + math.floor((K.w - total) / 2)
  local y = K.y + 18
  local xs = { x0, x0 + cw + gap, x0 + 2 * cw + gap + colon, x0 + 3 * cw + 2 * gap + colon }
  for i, d in ipairs(view.cells or {}) do
    local lit = (view.hot == "hour" and i <= 2) or (view.hot == "minute" and i >= 3)
    cell(out, xs[i], y, cw, NewGame.CELL_H, d, lit)
  end
  local cx = xs[2] + cw + gap + 2
  out[#out + 1] = { rect = C.ink, x = cx, y = y + 4, w = 2, h = 2 }
  out[#out + 1] = { rect = C.ink, x = cx, y = y + 9, w = 2, h = 2 }
  if view.arrows then
    local ax = view.hot == "hour" and (xs[1] + cw) or (xs[3] + cw)
    triangle(out, ax, y - 5, true)
    triangle(out, ax, y + NewGame.CELL_H + 2, false)
  end
  local period = view.period or NewGame.period(view.hour)
  local w = SmallFont.width(period.label) + 12
  local px = K.x + math.floor((K.w - w) / 2)
  out[#out + 1] = { rect = period.colour, x = px, y = K.y + 36, w = w, h = 11, r = 5 }
  out[#out + 1] = { small = period.label, x = px + 6, y = K.y + 38, colour = C.white }
  if view.asking then yesNo(out, K, K.y + 50, view.choice) end
  return out
end

-- Mom's weekday: the card alone, over her room.
function NewGame.dayLayout(view)
  local out = {}
  local K = NewGame.DAY_CARD
  Draw.card(out, K.x, K.y, K.w, view.asking and K.hAsk or K.h, PAPER)
  centred(out, NewGame.LABELS.weekday, K.x, K.w, K.y + 5, C.grey)
  local w = 84
  local x = K.x + math.floor((K.w - w) / 2)
  local y = K.y + 20
  cell(out, x, y, w, 16, view.day or "", view.hot)
  if view.arrows then
    triangle(out, x + w / 2, y - 5, true)
    triangle(out, x + w / 2, y + 18, false)
  end
  if view.asking then yesNo(out, K, K.y + 43, view.choice) end
  return out
end

-- The boy-or-girl question: two licence cards, Crystal's two pictures.
function NewGame.genderLayout(view)
  local out = {}
  out[#out + 1] = { rect = C.panel, x = 0, y = 0, w = Draw.W, h = 144 }
  Draw.bar(out, NewGame.LABELS.bar, C.blue, nil, NewGame.LABELS.gender)
  local L = NewGame.LICENCE
  local x0 = math.floor((Draw.W - 2 * L.w - L.gap) / 2)
  for i, def in ipairs({ { "male", NewGame.LABELS.boy, C.male }, { "female", NewGame.LABELS.girl, C.female } }) do
    local x = x0 + (i - 1) * (L.w + L.gap)
    local lit = view.lit == i
    Draw.card(out, x, L.y, L.w, L.h, PAPER)
    if lit then
      out[#out + 1] = { outline = C.pickedOutline, x = x, y = L.y, w = L.w, h = L.h }
      out[#out + 1] = { outline = C.pickedOutline, x = x + 1, y = L.y + 1, w = L.w - 2, h = L.h - 2 }
    end
    local p = NewGame.PIC
    out[#out + 1] = { call = "call", name = "pic", gender = def[1], x = x + math.floor((L.w - p) / 2), y = L.y + 3,
      w = p, h = p, paper = PAPER }
    local w = SmallFont.width(def[2]) + 12
    local px = x + math.floor((L.w - w) / 2)
    out[#out + 1] = { rect = def[3], x = px, y = L.y + 59, w = w, h = 11, r = 5 }
    out[#out + 1] = { small = def[2], x = px + 6, y = L.y + 61, colour = C.white }
  end
  return out
end

-- ------------------------------------------------------------ drawing

-- The draw list in true colours (FileCard.draw's), plus { call = "pic" }:
-- a whole picture on its card's paper.
local function draw(list, game)
  FileCard.draw(list, { game = game, calls = { pic = function(d)
    local image, colours = FileCard.picture(d.gender, game and game.data and game.data.gen2Palettes)
    if not image then return end
    if colours then colours = { d.paper, colours[2], colours[3], colours[4] } end
    FileCard.paint(colours, function() love.graphics.draw(image, d.x, d.y) end)
  end } })
end

-- The fade the engine paints with the palette (IntroFade): over true
-- colours it is a veil.
local function veil(fade, w, h)
  if not fade then return end
  local G = love.graphics
  local shader = G.getShader and G.getShader() or nil
  if shader then G.setShader() end
  fade:draw(w, h)
  if shader then G.setShader(shader) end
end

-- ------------------------------------------------------------ the patches

-- `engine`: InitClock, GenderSelect, Chrome, Typer, Clock, Palettes.
-- `on()` says whether NEW GAME is GLEAMING; `broken(why)` turns it off.
-- `kit` is gleaming_ui's (its Speaker draws the "???" tab).
function NewGame.install(Patch, engine, kit, on, broken)
  NewGame.use(kit)
  local InitClock, GenderSelect = engine.InitClock, engine.GenderSelect
  local Chrome, Typer, Clock, Palettes = engine.Chrome, engine.Typer, engine.Clock, engine.Palettes
  local TAG = "gleaming_menus.newgame"
  local W, H = Chrome.SCREEN_W * 8, Chrome.SCREEN_H * 8
  local daytime = Palettes and Palettes.clockDaytime and function(h)
    local ok, key = pcall(Palettes.clockDaytime, h)
    return ok and key or nil
  end

  -- Yes and No side by side: left and right move between them too.
  Patch.wrap(InitClock, "update", TAG, function(update, self, dt, ...)
    local input = self.game and self.game.input
    if on() and input and not self.fade and self:confirming() and not self:morePages()
        and not (self.typer and not self.typer:done())
        and (input:wasPressed("left") or input:wasPressed("right")) then
      self.yesNo = self.yesNo == 1 and 2 or 1
      return
    end
    return update(self, dt, ...)
  end)

  local function question(self, palette)
    Chrome.paletteBox(0, 12, 20, 6, palette)
    Chrome.printWrapped(table.concat(Typer.text(self, {}), "\n"), 1, 14, 18, 2, 2, palette)
  end

  local function drawClock(self)
    local data = self:romData()
    if self.mode == "day" then
      local view = NewGame.dayView(self, Clock.setDayName(self.day + 1, data))
      draw(NewGame.dayLayout(view), self.game)
      question(self, Chrome.DEFAULT_BOX_PALETTE)
      NewGame.drawn.day = NewGame.drawn.day + 1
      return
    end
    local view = NewGame.clockView(self)
    view.period = NewGame.period(view.hour, daytime)
    draw(NewGame.clockLayout(view), self.game)
    question(self, Chrome.DEFAULT_BOX_PALETTE)
    if kit.Speaker and kit.tabOn and kit.tabOn() then
      pcall(kit.Speaker.drawTab, { boxTx = 0, boxTy = 12 }, NewGame.LABELS.speaker)
    end
    NewGame.drawn.clock = NewGame.drawn.clock + 1
  end

  Patch.wrap(InitClock, "drawPanel", TAG, function(drawPanel, self, ...)
    if not on() or self.blank then return drawPanel(self, ...) end
    local ok, err = pcall(drawClock, self)
    if not ok then
      broken(err)
      return drawPanel(self, ...)
    end
    love.graphics.setColor(1, 1, 1, 1)
  end)

  local function drawGender(self)
    draw(NewGame.genderLayout(NewGame.genderView(self, self:menuOpen())), self.game)
    question(self, GenderSelect.PALETTE)
    NewGame.drawn.gender = NewGame.drawn.gender + 1
  end
  Patch.wrap(GenderSelect, "drawPanel", TAG, function(drawPanel, self, ...)
    if not on() then return drawPanel(self, ...) end
    local ok, err = pcall(drawGender, self)
    if not ok then
      broken(err)
      return drawPanel(self, ...)
    end
    love.graphics.setColor(1, 1, 1, 1)
  end)

  -- The intro's fades darken the palette; over true colours they are a
  -- veil on top, and the edges of a wide window take the panel's colour.
  for _, Screen in ipairs({ InitClock, GenderSelect }) do
    Patch.wrap(Screen, "drawBody", TAG, function(drawBody, self, ...)
      if not on() or self.blank or (Screen == InitClock and self.mode == "day") then return drawBody(self, ...) end
      local fade = self.fade
      self.fade = nil
      local ok, err = pcall(drawBody, self, ...)
      self.fade = fade
      if not ok then error(err, 0) end
      veil(fade, W, H)
    end)
    Patch.wrap(Screen, "drawWidescreen", TAG, function(drawWidescreen, self, winW, winH, ...)
      if not on() or self.blank or (Screen == InitClock and self.mode == "day") then
        return drawWidescreen(self, winW, winH, ...)
      end
      local r, g, b = C.panel[1] / 255, C.panel[2] / 255, C.panel[3] / 255
      if self.fade then r, g, b = self.fade:blend(r, g, b) end
      Chrome.withPanel(winW, winH, r, g, b, function() self:drawBody() end)
    end)
  end
end

return NewGame
