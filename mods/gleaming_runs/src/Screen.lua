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
-- pokemon (the game's species records, for ANY STARTER's list),
-- onStart(rules), onBack().
--
-- Under STARTER ANY a POKeMON row names the pick: left and right step the
-- list, A opens it as a page of its own (Screen.openList): one row per
-- species with its types, up and down a row, left and right a page, A picks,
-- B goes back without a change.
local MODULE = ...
local ROOT = (MODULE or "Screen"):gsub("Screen$", "")
local Rules = require(ROOT .. "Rules")
local Starter = require(ROOT .. "Starter")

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
  species = "The Pokemon in Elm's three balls. A: the list.",
  list = "A: this one. Left/Right: a page. B: back.",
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
  if r.starter == "any" then out[#out + 1] = "species" end
  return out
end

local LABEL = { nuzlocke = "NUZLOCKE", challenge = "CHALLENGE", type = "TYPE", randomizer = "RANDOMIZER",
  seed = "SEED", starter = "STARTER", species = "POKéMON" }

-- The value a row shows for `r`.  `pokemon` names the species.  While the seed is edited, the digit
-- being edited blinks (`blink` true: its half of the beat drawn blank).
function Screen.valueText(r, key, editing, blink, pokemon)
  if key == "nuzlocke" then return r.nuzlocke and "ON" or "OFF" end
  if key == "challenge" then return Rules.label(Rules.CHALLENGES, r.challenge) end
  if key == "type" then return r.type or Rules.TYPES[1] end
  if key == "randomizer" then return Rules.label(Rules.RANDOMIZERS, r.randomizer) end
  if key == "starter" then return Rules.label(Rules.STARTERS, r.starter) end
  if key == "species" then return r.species and Starter.name(pokemon, r.species) or "?" end
  if key == "seed" then
    local text = Rules.seedText(r.seed)
    if editing and blink then
      return text:sub(1, editing - 1) .. " " .. text:sub(editing + 1)
    end
    return text
  end
  return ""
end

-- `r` after `dir` on row `key` (a copy, normalized).  `roll` gives a seed,
-- `pokemon` the species for ANY STARTER.
function Screen.stepRule(r, locks, key, dir, roll, pokemon)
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
  elseif key == "starter" then
    n.starter = Rules.step(Rules.STARTERS, n.starter, dir)
    if n.starter == "any" and not n.species then n.species = Starter.list(pokemon)[1] end
  elseif key == "species" then n.species = Starter.step(pokemon, n.species, dir)
  end
  -- The seed and the type are kept while their row is hidden, so stepping
  -- past them and back finds them again.
  local out = Rules.normalize(n, locks)
  if out.seed == nil then out.seed = n.seed end
  if out.type == nil then out.type = n.type end
  if out.species == nil then out.species = n.species end
  return out
end

-- ANY STARTER's list as a page over the Run rules screen: the engine's
-- OPTION screen again, one row per species (its name, its types under it),
-- so it takes Crystal's look or Gleaming's like the screen does.
-- opts: pokemon, species (the row the cursor starts on), onPick(species).
function Screen.openList(game, OptionsMenu, opts)
  local pokemon = opts.pokemon
  local list = Starter.list(pokemon)
  local page = setmetatable({}, OptionsMenu)
  page.game = game
  page.options = {}
  page.index, page.scroll, page.sub = 1, 0, true
  page.screenId = "GleamingRunsStarters"
  page.cartTitle, page.cartTileId = "Choose a starter", "gleaming.rules"
  page.rows, page.view = {}, {}
  for i, species in ipairs(list) do
    local row = { id = "gleaming_runs.pick." .. species, label = Starter.name(pokemon, species), romLabel = true,
      gleamingMod = "gleaming_runs", species = species, desc = Screen.DESC.list }
    row.value = function() return Starter.types(pokemon, species) end
    row.activate = function()
      if game.stack:top() == page then game.stack:pop() end
      if opts.onPick then opts.onPick(species) end
    end
    page.rows[i], page.view[i] = row, row
    if species == opts.species then page.index = i end
  end
  page.view[#page.view + 1] = { label = "BACK", romLabel = true, cancel = true, id = "cancel" }
  page.onDone = function() end
  local update = OptionsMenu.update
  local PAGE = 6
  function page.update(self, dt)
    local input = game.input
    if not input then return end
    if input:wasPressed("left") or input:wasPressed("right") then
      local d = input:wasPressed("left") and -PAGE or PAGE
      self.index = math.max(1, math.min(#self.view, self.index + d))
      self:ensureVisible()
      return
    end
    return update(self, dt)
  end
  page:ensureVisible()
  game.stack:push(page)
  return page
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
      return Screen.valueText(r, key, page.editing, blink, opts.pokemon)
    end
    row.step = function(_, dir)
      if page.editing then return false end
      r = Screen.stepRule(r, locks, key, dir or 1, opts.roll, opts.pokemon)
      page.refresh()
      return true
    end
    if key == "species" then
      row.activate = function()
        if Rules.heldBy(r, locks, "species") then return end
        sound("Sfx_ReadText2")
        Screen.openList(game, OptionsMenu, { pokemon = opts.pokemon, species = r.species, onPick = function(species)
          r.species = species
          page.refresh()
        end })
      end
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
    if key == "species" and held then row.gleamingLocked = Screen.valueText(r, key, nil, nil, opts.pokemon) end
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
