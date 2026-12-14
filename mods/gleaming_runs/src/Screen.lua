-- The "Run rules" screen at NEW GAME (docs/dev/runs-plan.md, PR 1).
--
-- It is the engine's own OPTION screen (src/ui/gen2/OptionsMenu.lua) opened
-- as a page, the way its groups open: the same textbox, rows, cursor,
-- scrolling and sounds, so Crystal's look comes from the engine and
-- Gleaming Menus' look (OPTIONS GLEAMING) draws it as its other pages, with
-- the title, each row's description and its default.  The rows edit a
-- table of this screen's own, never the options file.
--
--   A / LEFT / RIGHT   step a row (A on SEED edits its digits)
--   START GAME, START  begins the game with these rules
--   B                  back to the title menu, nothing kept
--
-- opts: rules (the starting values), locks ({ nuzlocke = id, starter = id }),
-- roll() (a new seed), hardcoreNote (the HARDCORE description's ending),
-- onStart(rules), onBack().
local MODULE = ...
local ROOT = (MODULE or "Screen"):gsub("Screen$", "")
local Rules = require(ROOT .. "Rules")

local Screen = {}

Screen.TITLE = "Run rules"

-- What each row does, for Gleaming's footer (two short lines).
Screen.DESC = {
  nuzlocke = "One catch per area. A Pokemon that faints is gone.",
  challenge = {
    off = "A challenge on top: one type, one Pokemon, no items...",
    monotype = "Only Pokemon of the type below may battle.",
    solo = "Only your first battle's Pokemon battles.",
    noItems = "No items from the bag in trainer battles.",
    hardcore = "Nuzlocke and No Items, held on, and SET style.",
    inverse = "Every battle on the inverse type chart.",
  },
  type = "The one type your Pokemon must have.",
  randomizer = "Wild: the wild Pokemon change. All: trainers' too.",
  seed = "The same seed makes the same mix. A: edit it.",
  seedEditing = "Left/Right: a digit. Up/Down: change it. A: done.",
  starter = "Any: you choose the three Pokemon in Elm's lab.",
  start = "Begin with these rules. They stay with this save.",
  locked = "Held by another mod.",
  heldHardcore = "Hardcore holds it on.",
  heldAll = "Randomizer All picks the starters too.",
}

-- The rows shown for `r`: TYPE only under Monotype, SEED only with the
-- randomizer on.
function Screen.keys(r)
  local out = { "nuzlocke", "challenge" }
  if r.challenge == "monotype" then out[#out + 1] = "type" end
  out[#out + 1] = "randomizer"
  if r.randomizer ~= "off" then out[#out + 1] = "seed" end
  out[#out + 1] = "starter"
  return out
end

local LABEL = { nuzlocke = "NUZLOCKE", challenge = "CHALLENGE", type = "TYPE", randomizer = "RANDOMIZER",
  seed = "SEED", starter = "STARTER" }

-- The value a row shows for `r`.  While the seed is edited, the digit
-- being edited blinks (`blink` true: its half of the beat drawn blank).
function Screen.valueText(r, key, editing, blink)
  if key == "nuzlocke" then return r.nuzlocke and "ON" or "OFF" end
  if key == "challenge" then return Rules.label(Rules.CHALLENGES, r.challenge) end
  if key == "type" then return r.type or Rules.TYPES[1] end
  if key == "randomizer" then return Rules.label(Rules.RANDOMIZERS, r.randomizer) end
  if key == "starter" then return Rules.label(Rules.STARTERS, r.starter) end
  if key == "seed" then
    local text = Rules.seedText(r.seed)
    if editing and blink then
      return text:sub(1, editing - 1) .. " " .. text:sub(editing + 1)
    end
    return text
  end
  return ""
end

-- `r` after `dir` on row `key` (a copy, normalized).  `roll` gives a seed.
function Screen.stepRule(r, locks, key, dir, roll)
  if Rules.heldBy(r, locks, key) then return r end
  local n = {}
  for k, v in pairs(r) do n[k] = v end
  if key == "nuzlocke" then n.nuzlocke = not n.nuzlocke
  elseif key == "challenge" then
    n.challenge = Rules.step(Rules.CHALLENGES, n.challenge, dir)
    if n.challenge == "monotype" and not n.type then n.type = Rules.TYPES[1] end
  elseif key == "type" then n.type = Rules.step(Rules.TYPES, n.type or Rules.TYPES[1], dir)
  elseif key == "randomizer" then
    n.randomizer = Rules.step(Rules.RANDOMIZERS, n.randomizer, dir)
    if n.randomizer ~= "off" and n.seed == nil then n.seed = roll and roll() or 0 end
  elseif key == "seed" then n.seed = roll and roll() or n.seed
  elseif key == "starter" then n.starter = Rules.step(Rules.STARTERS, n.starter, dir)
  end
  -- The seed and the type are kept while their row is hidden, so stepping
  -- past them and back finds them again.
  local out = Rules.normalize(n, locks)
  if out.seed == nil then out.seed = n.seed end
  if out.type == nil then out.type = n.type end
  return out
end

-- Opens the screen over the title menu.  `OptionsMenu` is the engine's
-- (gen 2) class; `game` the running game.
function Screen.open(game, OptionsMenu, opts)
  opts = opts or {}
  local locks = opts.locks or {}
  local r = Rules.normalize(opts.rules or Rules.defaults(), locks)
  if r.type == nil then r.type = Rules.TYPES[1] end

  local page = setmetatable({}, OptionsMenu)
  page.game = game
  page.options = {}
  page.index, page.scroll, page.sub = 1, 0, true
  page.screenId = "GleamingRunsRules"
  page.cartTitle, page.cartTileId = Screen.TITLE, "gleaming.rules"
  page.editing = nil

  local function sound(name)
    local data = game and game.data
    if not data then return end
    pcall(function() require("src.core.Sound").play(data, name) end)
  end

  local function rowFor(key)
    local row = { id = "gleaming_runs." .. key, key = nil, label = LABEL[key], romLabel = true,
      gleamingMod = "gleaming_runs" }
    row.value = function()
      local blink = page.editing ~= nil and math.floor((page.frames or 0) / 16) % 2 == 1
      return Screen.valueText(r, key, page.editing, blink)
    end
    row.step = function(_, dir)
      if page.editing then return false end
      r = Screen.stepRule(r, locks, key, dir or 1, opts.roll)
      page.refresh()
      return true
    end
    if key == "seed" then
      row.activate = nil
    end
    return row
  end

  -- The rows' looks, after every change: Gleaming's lock, switch, default
  -- and description.
  local function decorate(row, key)
    local held = Rules.heldBy(r, locks, key)
    row.gleamingLocked, row.gleamingToggle, row.gleamingDefault = nil, nil, nil
    if held then
      row.gleamingLocked = (Screen.valueText(r, key):gsub("^(%a)(%a*)", function(a, b) return a .. b:lower() end))
    elseif key == "nuzlocke" then
      row.gleamingToggle = true
      row.gleamingDefault = "Off"
    elseif key == "challenge" or key == "randomizer" then
      row.gleamingDefault = "Off"
    elseif key == "starter" then
      row.gleamingDefault = "Classic"
    end
    local desc = Screen.DESC[key]
    if key == "challenge" then
      desc = Screen.DESC.challenge[r.challenge] or Screen.DESC.challenge.off
      if r.challenge == "hardcore" and opts.hardcoreNote then desc = desc .. " " .. opts.hardcoreNote end
    elseif key == "seed" and page.editing then
      desc = Screen.DESC.seedEditing
    end
    if held == "hardcore" then desc = Screen.DESC.heldHardcore
    elseif held == "all" then desc = Screen.DESC.heldAll
    elseif held then desc = Screen.DESC.locked .. " (" .. held .. ")" end
    row.desc = desc
  end

  local rows = {}
  local startRow = { label = "START GAME", romLabel = true, cancel = true, id = "cancel", desc = Screen.DESC.start }

  function page.refresh()
    local current = page.view and page.view[page.index]
    local keys = Screen.keys(r)
    page.rows, page.view = {}, {}
    for _, key in ipairs(keys) do
      rows[key] = rows[key] or rowFor(key)
      decorate(rows[key], key)
      page.rows[#page.rows + 1] = rows[key]
      page.view[#page.view + 1] = rows[key]
    end
    page.view[#page.view + 1] = startRow
    for i, row in ipairs(page.view) do
      if row == current then page.index = i end
    end
    if page.index > #page.view then page.index = #page.view end
    if page.ensureVisible then page:ensureVisible() end
  end

  function page.rules() return r end

  -- START GAME, START: the game begins.  The engine's leave_ calls onDone.
  page.onDone = function()
    if game.stack and game.stack:top() == page then game.stack:pop() end
    if opts.onStart then opts.onStart(Rules.normalize(r, locks)) end
  end

  local update = OptionsMenu.update
  function page.update(self, dt)
    local input = game.input
    if not input then return end
    self.frames = (self.frames or 0) + 1
    if self.editing then
      if input:wasPressed("left") then self.editing = math.max(1, self.editing - 1)
      elseif input:wasPressed("right") then self.editing = math.min(5, self.editing + 1)
      elseif input:wasPressed("up") then r.seed = Rules.seedDigit(r.seed, self.editing, 1)
      elseif input:wasPressed("down") then r.seed = Rules.seedDigit(r.seed, self.editing, -1)
      elseif input:wasPressed("a") or input:wasPressed("b") or input:wasPressed("start") then
        self.editing = nil
        sound("Sfx_ReadText2")
      end
      self.refresh()
      return
    end
    if input:wasPressed("b") then
      sound("Press_AB")
      if game.stack:top() == self then game.stack:pop() end
      if opts.onBack then opts.onBack() end
      return
    end
    local row = self:row()
    if input:wasPressed("a") and row and row.id == "gleaming_runs.seed" and not Rules.heldBy(r, locks, "seed") then
      self.editing, self.frames = 1, 0
      sound("Sfx_ReadText2")
      self.refresh()
      return
    end
    return update(self, dt)
  end

  page.refresh()
  game.stack:push(page)
  return page
end

return Screen
