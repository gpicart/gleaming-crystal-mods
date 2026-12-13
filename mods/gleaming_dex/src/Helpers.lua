-- Two small helpers around the Pokedex (docs/dev/helpers-plan.md, part 1):
--
--   From the summary  START on a Pokemon's summary (from the party or from a
--                     PC box, on any page) opens its species' entry, on the
--                     Moves tab while POKEDEX is GLEAMING (Crystal's entry
--                     with CRYSTAL); B comes back to the summary.  Not in
--                     battle, not for an Egg, not on the move screen's
--                     cursor, not before Prof. Oak's Pokedex.
--   After evolving    when a Pokemon evolves into a species not caught
--                     before, its new entry opens once the evolution is
--                     over (and its new moves learned), with the cry, as
--                     after a catch; A or B closes it.  Every kind of
--                     evolution (level, stone, trade, happiness, in or after
--                     a battle), always the engine's EvolutionAnim.
--
-- The rules (`canOpen`, `newSpecies`) are pure and tested without LOVE;
-- `install` puts the wraps on the engine's SummaryMenu, PokedexMenu and
-- EvolutionAnim.
local here = (...):gsub("Helpers$", "")
local Entry = require(here .. "Entry")

local Helpers = {}

Helpers.TAG = "gleaming_dex.helpers"

-- How many times each helper opened the Pokedex (the driver's count).
Helpers.fromSummary = 0
Helpers.afterEvolution = 0

-- Whether the save has Prof. Oak's Pokedex: ENGINE_POKEDEX (the START
-- menu's own test) or the drivers' override.
function Helpers.hasDex(save, flagId)
  if not save then return false end
  if save.pokedexReceived == true then return true end
  local engine = save.engineFlags or {}
  return flagId ~= nil and engine[flagId] == true
end

-- Whether a battle is anywhere on the screen stack (the summary opened
-- from the battle's party menu).  `isBattle(state)` answers for one state.
function Helpers.inBattle(states, isBattle)
  for _, state in ipairs(states or {}) do
    if isBattle(state) then return true end
  end
  return false
end

-- Whether START on this summary opens the Pokedex.  ctx: hasDex,
-- inBattle (booleans).
function Helpers.canOpen(menu, ctx)
  local mon = menu and menu.mon
  if type(mon) ~= "table" or mon.isEgg == true or not mon.species then return false end
  -- The move screen's cursor keeps START for itself (nothing today, but
  -- B and A there are the swap's).
  if menu.moveDetail then return false end
  return ctx.hasDex == true and ctx.inBattle ~= true
end

-- The species an evolution added to the Pokedex: `species` when it was
-- not caught before (`before` = the caught table's copy taken before the
-- evolution) and the Pokedex is the player's; nil otherwise.
function Helpers.newSpecies(species, before, hasDex)
  if not species or not hasDex then return nil end
  if before and before[species] then return nil end
  return species
end

-- The tab the summary opens: Moves when the entry has it (a caught
-- species, POKEDEX GLEAMING), Info otherwise.
function Helpers.openView(caught, gleaming)
  if caught and gleaming then return "gleaming_moves" end
  return "entry"
end

-- The row of `species` on the open Pokedex, trying the other orders when
-- the saved one does not list it.  Moves the cursor there and answers
-- true, or false when no order lists it.
function Helpers.findRow(menu, species)
  local function find()
    for index, row in ipairs(menu.rows or {}) do
      if row.species == species then return index end
    end
    return nil
  end
  local at = find()
  if not at and menu.rebuild then
    local start = menu.modeIndex or 1
    for step = 1, 3 do
      menu.modeIndex = ((start - 1 + step) % 3) + 1
      menu:rebuild()
      at = find()
      if at then break end
    end
    if not at then
      menu.modeIndex = start
      menu:rebuild()
    end
  end
  if not at then return false end
  menu.index = at
  if menu.ensureVisible then pcall(menu.ensureVisible, menu) end
  return true
end

local function copy(t)
  local out = {}
  for k, v in pairs(t or {}) do out[k] = v end
  return out
end

-- deps: Patch, SummaryMenu, PokedexMenu, EvolutionAnim, Screens, on() (POKEDEX
-- GLEAMING now), log, flagId (ENGINE_POKEDEX's id), isBattle(state).
function Helpers.install(deps)
  local Patch, Screens, on = deps.Patch, deps.Screens, deps.on

  local function ctxOf(game)
    return {
      hasDex = Helpers.hasDex(game and game.save, deps.flagId),
      inBattle = Helpers.inBattle(game and game.stack and game.stack.states, deps.isBattle),
    }
  end
  Helpers.ctxOf = ctxOf

  -- Opens the entry of `species` over the summary.
  local function openFrom(summary, species)
    local game = summary.game
    local stack = game and game.stack
    if not stack then return false end
    local save = game.save
    local lastMode = save and save.lastDexMode
    local dex
    dex = Screens.push(game, "Gen2PokedexMenu", {
      onClose = function()
        if save then save.lastDexMode = lastMode end
        if stack:top() == dex then stack:pop() end
      end,
    })
    if not Helpers.findRow(dex, species) then
      stack:pop()
      if save then save.lastDexMode = lastMode end
      return false
    end
    local row = dex.rows[dex.index]
    dex.gleamingFromSummary = true
    dex.view = Helpers.openView(row and row.caught == true, on())
    dex.page = 1
    Helpers.fromSummary = Helpers.fromSummary + 1
    return true
  end

  Patch.wrap(deps.SummaryMenu, "update", Helpers.TAG, function(original, self, ...)
    local input = self.game and self.game.input
    if input and input:wasPressed("start") then
      local ok, can = pcall(Helpers.canOpen, self, ctxOf(self.game))
      if ok and can then
        local opened, err = pcall(openFrom, self, self.mon.species)
        if not opened and deps.log then deps.log("pokedex: START on the summary failed: %s", tostring(err)) end
        if opened and err then return end
      end
    end
    return original(self, ...)
  end)

  -- B on the entry opened from the summary goes back to it (the Gleaming
  -- entry's B, and Crystal's on its entry page; Crystal's Area goes back
  -- to its entry first, as always).
  Patch.wrap(deps.PokedexMenu, "update", Helpers.TAG, function(original, self, ...)
    if self.gleamingFromSummary and not self.closeFade then
      local input = self.game and self.game.input
      local view = self.view
      local own = on() and (view == "area" or Entry.OWN[view])
      if input and input:wasPressed("b") and (view == "entry" or own) then
        return self:close()
      end
    end
    return original(self, ...)
  end)

  -- The new species, noted when the evolution is written.
  Patch.wrap(deps.EvolutionAnim, "commit", Helpers.TAG, function(original, self, ...)
    local save = self.save
    local before = copy(save and save.pokedex and save.pokedex.caught)
    local result = original(self, ...)
    local evolved = self.evolved
    self.gleamingNewEntry = Helpers.newSpecies(evolved and evolved.species, before,
      Helpers.hasDex(save, deps.flagId))
    return result
  end)

  -- Its entry, between the last line of the evolution and what comes next.
  Patch.wrap(deps.EvolutionAnim, "setPhase", Helpers.TAG, function(original, self, phase, ...)
    local species = self.gleamingNewEntry
    if phase ~= "done" or not species or self.gleamingEntryShown then return original(self, phase, ...) end
    self.gleamingEntryShown = true
    local game = self.game
    local stack = game and game.stack
    local data = game and game.data or {}
    local entries = data.gen2Pokedex and data.gen2Pokedex.entries
    if not (stack and entries and entries[species]) then return original(self, phase, ...) end
    local rest = { ... }
    local dex
    local ok, err = pcall(function()
      dex = Screens.push(game, "Gen2PokedexMenu", {
        entrySpecies = species,
        newEntry = true,
        onClose = function()
          if stack:top() == dex then stack:pop() end
          original(self, phase, unpack(rest))
        end,
      })
    end)
    if not ok then
      if deps.log then deps.log("pokedex: the new entry after evolving failed: %s", tostring(err)) end
      return original(self, phase, ...)
    end
    if dex.view ~= "entry" then
      -- No order lists it (it should, it is caught now): no entry.
      if stack:top() == dex then stack:pop() end
      return original(self, phase, ...)
    end
    Helpers.afterEvolution = Helpers.afterEvolution + 1
  end)
end

return Helpers
