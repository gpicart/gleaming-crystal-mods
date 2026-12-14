-- Saving and the title menu (docs/dev/ui-plan.md, gleaming_menus PR 6),
-- Gleaming Crystal's own (cart/runtime/ui/SaveView.lua, TitleView.lua).
--
-- The save screen: the engine's SaveMenu keeps its phases, timings, the
-- write and the sounds.  This module asks "Save the game?" once (no second
-- question about the file already there: it is this game's own) with two
-- buttons, "A Save" and "B Cancel"; draws the dark "Save" bar and the file
-- card (src/FileCard.lua) over the map and the question card under them;
-- while it writes, the engine's lines in that card; when it is done, the
-- card's green "Saved" pill.
--
-- The title menu: the engine's MainMenu keeps its list (CONTINUE, NEW GAME,
-- OPTION, EXIT GAME and any row another mod adds through
-- ui.title_menu.items, as Gleaming Comforts' AUTOSAVE), its order and its
-- cursor.  This module draws it: the bar with the game's weekday and time,
-- the file card as the CONTINUE row (lit with "A Play" when picked), the
-- other rows as buttons in rows of three; left and right move along a row
-- of buttons; CONTINUE goes in on one press (the card already shows what
-- Crystal's second panel did).
local MODULE = ...
local ROOT = (MODULE or "Saving"):gsub("Saving$", "")
local FileCard = require(ROOT .. "FileCard")
local Text = require(ROOT .. "Text")

local Saving = {}

Saving.drawn = { save = 0, title = 0 }

Saving.LABELS = { question = "Save the game?", save = "A Save", cancel = "B Cancel", bar = "Save",
  title = "Crystal" }
-- The title menu's bar names the game being played (gen1recomp's
-- GameVersion id).
Saving.TITLES = { crystal = "Crystal", gold = "Gold", silver = "Silver" }
function Saving.title(version)
  if version == nil then
    local ok, GameVersion = pcall(require, "src.core.GameVersion")
    version = ok and GameVersion.get and GameVersion.get() or "crystal"
  end
  return Saving.TITLES[version] or Saving.LABELS.title
end
Saving.CARD_Y, Saving.CARD_H = 98, 43
Saving.QUESTION_Y = 104
Saving.LINE_Y, Saving.LINE_STEP = 112, 16
Saving.BUTTON_Y, Saving.BUTTON_H = 119, 16
Saving.SAVE_X, Saving.SAVE_W = 8, 71
Saving.CANCEL_X, Saving.CANCEL_W = 82, 69

Saving.DAYS = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
Saving.COLS = 3
Saving.BUTTON_X, Saving.TITLE_BUTTON_W, Saving.BUTTON_STEP, Saving.TITLE_BUTTON_H = 4, 50, 51, 17
Saving.TITLE_BUTTON_Y, Saving.TITLE_BUTTON_Y_ALONE, Saving.ROW_STEP = 100, 28, 20

local Draw, C
local PAPER = FileCard.PAPER
function Saving.use(kit)
  Draw, C = kit.Draw, kit.Palette.COL
  FileCard.use(kit)
end

-- ------------------------------------------------------------ the save screen

-- The question card's draw list: `state` is { phase, lines, choice,
-- buttons (the yes/no is up) }.
function Saving.questionLayout(state, out)
  out = out or {}
  Draw.card(out, 2, Saving.CARD_Y, 155, Saving.CARD_H, PAPER)
  local lines = state.lines or {}
  if state.phase == "confirm" or state.phase == "overwrite" then
    out[#out + 1] = { call = "text", text = lines[1] or "", x = 8, y = Saving.QUESTION_Y, paper = PAPER,
      ink = C.ink }
    if state.buttons then
      Draw.button(out, Saving.SAVE_X, Saving.BUTTON_Y, Saving.SAVE_W, Saving.BUTTON_H, Saving.LABELS.save,
        state.choice ~= 2)
      Draw.button(out, Saving.CANCEL_X, Saving.BUTTON_Y, Saving.CANCEL_W, Saving.BUTTON_H, Saving.LABELS.cancel,
        state.choice == 2)
    end
  else
    for i = 1, 2 do
      out[#out + 1] = { call = "text", text = lines[i] or "", x = 8, y = Saving.LINE_Y + (i - 1) * Saving.LINE_STEP,
        paper = PAPER, ink = C.ink }
    end
  end
  return out
end

-- The "Saved" pill: only once the write has succeeded.
function Saving.saved(menu)
  return menu.phase == "done" and menu.saved == true
end

-- The file card's view of the save `menu` shows, read once (again when the
-- menu's save changes: Gleaming Comforts' AUTOSAVE row swaps it).
function Saving.fileView(menu, Save, data)
  local save = menu.save
  if menu.gleamingFileFor ~= save then
    menu.gleamingFileFor = save
    local map = type(save) == "table" and type(save.position) == "table" and save.position.map
    local place = FileCard.place(map, data and data.gen2Maps, data and data.gen2Landmarks, Text.mixedCase)
    local ok, summary = pcall(Save.summary, save)
    menu.gleamingFileView = FileCard.view(save, ok and summary or nil, place, Text.mixedCase) or false
  end
  return menu.gleamingFileView or nil
end

-- ------------------------------------------------------------ the title menu

-- "Tue 16:07": the game's clock is 24-hour.
function Saving.clockText(weekday, hour, minute)
  local day = Saving.DAYS[((weekday or 1) - 1) % 7 + 1]
  hour, minute = math.floor(hour or 0) % 24, math.floor(minute or 0) % 60
  return ("%s %d:%02d"):format(day, hour, minute)
end

-- Where each row sits: the CONTINUE row is the card (`card = true`), the
-- others are buttons in rows of three in the list's order.
function Saving.places(items, hasCard)
  local out, n = {}, 0
  local top = hasCard and Saving.TITLE_BUTTON_Y or Saving.TITLE_BUTTON_Y_ALONE
  for i, item in ipairs(items or {}) do
    if hasCard and item.value == "continue" then
      out[i] = { card = true }
    else
      local row, col = math.floor(n / Saving.COLS), n % Saving.COLS
      out[i] = { x = Saving.BUTTON_X + col * Saving.BUTTON_STEP, y = top + row * Saving.ROW_STEP,
        w = Saving.TITLE_BUTTON_W, h = Saving.TITLE_BUTTON_H, row = row, col = col }
      n = n + 1
    end
  end
  return out
end

-- A row's label in mixed case ("New Game", "Option", "Exit Game").
function Saving.label(item)
  return Text.mixedCase(tostring(item and item.label or ""))
end

-- The title menu's draw list.  view: { items, index, file (FileCard's view
-- or nil), clock (text or nil) }.
function Saving.titleLayout(view)
  local out = {}
  out[#out + 1] = { rect = C.panel, x = 0, y = 0, w = Draw.W, h = 144 }
  Saving.lastTitle = view.title or Saving.title()
  Draw.bar(out, Saving.lastTitle, C.blue, nil, view.clock)
  local hasCard = view.file ~= nil
  local places = Saving.places(view.items, hasCard)
  for i, item in ipairs(view.items or {}) do
    local p = places[i]
    if p.card then
      FileCard.layout(view.file, { lit = i == view.index }, out)
    else
      Draw.button(out, p.x, p.y, p.w, p.h, Saving.label(item), i == view.index)
    end
  end
  return out
end

-- Left and right on a button: the step up or down would take (none on the
-- card, a row of its own).
function Saving.sideStep(items, index, hasCard, dir)
  local item = items and items[index]
  if not item or (hasCard and item.value == "continue") then return nil end
  return dir == "left" and -1 or 1
end

-- Whether the menu shows the card: a save and a CONTINUE row.
function Saving.hasCard(menu)
  if not menu.hasSave then return false end
  for _, item in ipairs(menu.list and menu.list.items or {}) do
    if item.value == "continue" then return true end
  end
  return false
end

-- ------------------------------------------------------------ the patches

-- `engine`: SaveMenu, MainMenu, Save, Chrome, Typer, Strings.  `on()` says
-- whether SAVE SCREEN is GLEAMING; `broken(why)` turns it off.
function Saving.install(Patch, engine, kit, on, broken)
  Saving.use(kit)
  local SaveMenu, MainMenu, Save = engine.SaveMenu, engine.MainMenu, engine.Save
  local Chrome, Typer, Strings = engine.Chrome, engine.Typer, engine.Strings
  local TAG = "gleaming_menus.saving"

  Patch.wrap(SaveMenu, "new", TAG, function(new, game, opts, ...)
    if not on() then return new(game, opts, ...) end
    local copy = {}
    for k, v in pairs(opts or {}) do copy[k] = v end
    copy.existed = false
    return new(game, copy, ...)
  end)
  Patch.wrap(SaveMenu, "promptText", TAG, function(promptText, self, ...)
    if on() and self.phase == "confirm" then return Strings(Saving.LABELS.question) end
    return promptText(self, ...)
  end)
  Patch.wrap(SaveMenu, "update", TAG, function(update, self, dt, ...)
    local input = self.game and self.game.input
    if on() and input and self:yesNoVisible() and (input:wasPressed("left") or input:wasPressed("right")) then
      self.choice = self.choice == 1 and 2 or 1
      return
    end
    return update(self, dt, ...)
  end)
  Patch.wrap(SaveMenu, "drawPanel", TAG, function(drawPanel, self, ...)
    if not on() then return drawPanel(self, ...) end
    local ok, err = pcall(function()
      local data = self.game and self.game.data or {}
      local docked = Chrome.dockPush("topright")
      local top = {}
      Draw.bar(top, Saving.LABELS.bar, C.blue)
      local view = Saving.fileView(self, Save, data)
      if view then FileCard.layout(view, { saved = Saving.saved(self) }, top) end
      FileCard.draw(top, { game = self.game })
      Chrome.dockPop(docked)
      docked = Chrome.dockPush("bottom")
      local lines = self:prompt()
      if self.typedPhase == self.phase then lines = Typer.text(self, lines) end
      if type(lines) == "string" then
        local split = {}
        for line in (lines .. "\n"):gmatch("(.-)\n") do split[#split + 1] = line end
        lines = split
      end
      FileCard.draw(Saving.questionLayout({ phase = self.phase, lines = lines, choice = self.choice,
        buttons = self:yesNoVisible() }), { game = self.game })
      Chrome.dockPop(docked)
    end)
    if not ok then
      broken(err)
      return drawPanel(self, ...)
    end
    Saving.drawn.save = Saving.drawn.save + 1
  end)

  -- The title menu.
  Patch.wrap(MainMenu, "update", TAG, function(update, self, dt, ...)
    if not on() then return update(self, dt, ...) end
    -- CONTINUE on one press: Crystal's second panel is the card already.
    if self.phase == "confirm" then
      if self.onContinue then self.onContinue(self.save) end
      return
    end
    local input = self.game and self.game.input
    if input and self.phase == "menu" and self.list then
      for _, dir in ipairs({ "left", "right" }) do
        if input:wasPressed(dir) then
          local step = Saving.sideStep(self.list.items, self.list.index, Saving.hasCard(self), dir)
          if step then self.list:move(step) end
          return
        end
      end
    end
    return update(self, dt, ...)
  end)
  Patch.wrap(MainMenu, "drawPanel", TAG, function(drawPanel, self, ...)
    if not on() then return drawPanel(self, ...) end
    local ok, err = pcall(function()
      local data = self.game and self.game.data or {}
      Chrome.clear()
      local hasCard = Saving.hasCard(self)
      local file = hasCard and Saving.fileView(self, Save, data) or nil
      local clock
      if self.hasSave then
        local hour, minute, weekday = self:clockParts()
        clock = Saving.clockText(weekday, hour, minute)
      end
      FileCard.draw(Saving.titleLayout({ items = self.list and self.list.items or {},
        index = self.list and self.list.index or 1, file = file, clock = clock }), { game = self.game })
    end)
    if not ok then
      broken(err)
      return drawPanel(self, ...)
    end
    Saving.drawn.title = Saving.drawn.title + 1
  end)
end

return Saving
