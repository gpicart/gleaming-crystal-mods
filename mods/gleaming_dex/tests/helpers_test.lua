-- Gleaming Dex's helpers (docs/dev/helpers-plan.md, part 1): START on the
-- summary and the new entry after an evolution (src/Helpers.lua), their
-- rules and their wraps on stand-in engine classes.  The real summary,
-- Pokedex and evolution are the driver's (tests/drivers/helpers.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Helpers = require("mods.gleaming_dex.src.Helpers")
local Patch = require("mods.gleaming_dex.src.Patch")

-- ------------------------------------------------------------ the rules

do
  T.eq(Helpers.hasDex(nil, 7), false, "no save, no Pokedex")
  T.eq(Helpers.hasDex({ engineFlags = { [7] = true } }, 7), true, "ENGINE_POKEDEX set")
  T.eq(Helpers.hasDex({ engineFlags = {} }, 7), false, "ENGINE_POKEDEX not set")
  T.eq(Helpers.hasDex({ pokedexReceived = true }, nil), true, "the drivers' override")

  local battle = {}
  local function isBattle(s) return s == battle end
  T.eq(Helpers.inBattle({ {}, battle, {} }, isBattle), true, "a battle under the summary")
  T.eq(Helpers.inBattle({ {}, {} }, isBattle), false, "no battle")

  local ctx = { hasDex = true, inBattle = false }
  T.eq(Helpers.canOpen({ mon = { species = "QUILAVA" } }, ctx), true, "a Pokemon: START opens")
  T.eq(Helpers.canOpen({ mon = { species = "TOGEPI", isEgg = true } }, ctx), false, "an Egg: no")
  T.eq(Helpers.canOpen({ mon = { species = "QUILAVA" }, moveDetail = true }, ctx), false, "the move cursor: no")
  T.eq(Helpers.canOpen({ mon = { species = "QUILAVA" } }, { hasDex = false }), false, "before the Pokedex: no")
  T.eq(Helpers.canOpen({ mon = { species = "QUILAVA" } }, { hasDex = true, inBattle = true }), false,
    "in a battle: no")
  T.eq(Helpers.canOpen(nil, ctx), false, "no summary: no")

  T.eq(Helpers.newSpecies("BAYLEEF", {}, true), "BAYLEEF", "a species not caught: its entry")
  T.eq(Helpers.newSpecies("BAYLEEF", { BAYLEEF = true }, true), nil, "caught before: none")
  T.eq(Helpers.newSpecies("BAYLEEF", {}, false), nil, "no Pokedex yet: none")
  T.eq(Helpers.newSpecies(nil, {}, true), nil, "no evolution: none")

  T.eq(Helpers.openView(true, true), "gleaming_moves", "caught, GLEAMING: Moves")
  T.eq(Helpers.openView(false, true), "entry", "not caught: Info")
  T.eq(Helpers.openView(true, false), "entry", "CRYSTAL: Crystal's entry")
end

-- ------------------------------------------------------------ the row

do
  local ORDERS = { { "CHIKORITA" }, { "CHIKORITA", "SNORLAX" }, { "SNORLAX" } }
  local menu = { modeIndex = 1 }
  function menu:rebuild()
    self.rows = {}
    for _, sp in ipairs(ORDERS[self.modeIndex]) do self.rows[#self.rows + 1] = { species = sp } end
  end
  menu:rebuild()
  T.eq(Helpers.findRow(menu, "CHIKORITA"), true, "in the saved order")
  T.eq(menu.modeIndex .. "/" .. menu.index, "1/1", "the cursor on it")
  T.eq(Helpers.findRow(menu, "SNORLAX"), true, "not in the saved order: the next one that lists it")
  T.eq(menu.modeIndex .. "/" .. menu.index, "2/2", "the order and the row")
  menu.modeIndex = 1
  menu:rebuild()
  T.eq(Helpers.findRow(menu, "MEW"), false, "no order lists it")
  T.eq(menu.modeIndex, 1, "the saved order back")
end

-- ------------------------------------------------------------ the wraps

local function input(pressed)
  return { wasPressed = function(_, b) return pressed[b] == true end }
end

local function stack()
  local s = { states = {} }
  function s:push(x) self.states[#self.states + 1] = x end
  function s:pop() self.states[#self.states] = nil end
  function s:top() return self.states[#self.states] end
  return s
end

do
  local SummaryMenu = { update = function(self) self.engineUpdated = true end }
  local PokedexMenu = {}
  PokedexMenu.__index = PokedexMenu
  function PokedexMenu:update() self.engineUpdated = true end
  function PokedexMenu:close() self.closed = true; if self.onClose then self.onClose() end end
  local EvolutionAnim = {
    commit = function(self)
      self.evolved = { species = self.into }
      self.save.pokedex.caught[self.into] = true
    end,
    setPhase = function(self, phase) self.phase = phase end,
  }
  local game = { save = { pokedexReceived = true, pokedex = { caught = { CHIKORITA = true } } },
    data = { gen2Pokedex = { entries = { BAYLEEF = {}, QUILAVA = {} } } } }
  game.stack = stack()
  local pushed = {}
  local Screens = {
    push = function(g, id, opts)
      local dex = setmetatable({ game = g, onClose = opts.onClose, view = "list", modeIndex = 1,
        rows = { { species = "QUILAVA", caught = true }, { species = "BAYLEEF", caught = true } } }, PokedexMenu)
      function dex.rebuild() end
      if opts.entrySpecies then
        for i, r in ipairs(dex.rows) do if r.species == opts.entrySpecies then dex.index, dex.view = i, "entry" end end
        dex.newEntry = opts.newEntry
      end
      pushed[#pushed + 1] = { id = id, opts = opts, dex = dex }
      g.stack:push(dex)
      return dex
    end,
  }
  local on = true
  Helpers.install({ Patch = Patch, Screens = Screens, SummaryMenu = SummaryMenu, PokedexMenu = PokedexMenu,
    EvolutionAnim = EvolutionAnim, on = function() return on end, flagId = nil,
    isBattle = function(s) return s.battle == true end })

  -- START on a summary.
  local summary = { game = game, mon = { species = "QUILAVA" } }
  game.stack:push(summary)
  game.input = input({ start = true })
  SummaryMenu.update(summary)
  local dex = game.stack:top()
  T.eq(#pushed .. "/" .. pushed[1].id, "1/Gen2PokedexMenu", "START pushed the Pokedex")
  T.eq(dex.view .. "/" .. dex.rows[dex.index].species, "gleaming_moves/QUILAVA", "on Quilava's Moves")
  T.check(not summary.engineUpdated, "the summary's own update skipped that frame")
  game.input = input({ b = true })
  PokedexMenu.update(dex)
  T.check(dex.closed and game.stack:top() == summary, "B: back to the summary")
  -- B on the list of an ordinary Pokedex stays the engine's.
  local plain = setmetatable({ game = game, view = "entry" }, PokedexMenu)
  PokedexMenu.update(plain)
  T.check(plain.engineUpdated and not plain.closed, "an ordinary Pokedex: the engine's B")
  -- CRYSTAL: B on Area is the engine's (back to its entry).
  on = false
  game.input = input({ start = true })
  SummaryMenu.update(summary)
  dex = game.stack:top()
  T.eq(dex.view, "entry", "CRYSTAL: Crystal's entry")
  dex.view = "area"
  game.input = input({ b = true })
  PokedexMenu.update(dex)
  T.check(dex.engineUpdated and not dex.closed, "CRYSTAL: B on Area is Crystal's")
  dex.view = "entry"
  PokedexMenu.update(dex)
  T.check(dex.closed and game.stack:top() == summary, "CRYSTAL: B on the entry comes back")
  on = true
  -- In a battle: the engine's update.
  game.stack.states = { { battle = true }, summary }
  game.input = input({ start = true })
  summary.engineUpdated = nil
  SummaryMenu.update(summary)
  T.check(summary.engineUpdated and game.stack:top() == summary, "in a battle START is the engine's")
  game.stack.states = {}

  -- An evolution into a species not caught.
  local base = {}
  game.stack:push(base)
  local anim = { game = game, save = game.save, into = "BAYLEEF" }
  game.stack:push(anim)
  EvolutionAnim.commit(anim)
  T.eq(anim.gleamingNewEntry, "BAYLEEF", "Bayleef noted as new")
  EvolutionAnim.setPhase(anim, "done")
  dex = game.stack:top()
  T.check(dex ~= anim and dex.newEntry == true and dex.rows[dex.index].species == "BAYLEEF", "its new entry")
  T.eq(anim.phase, nil, "the evolution waits")
  dex:close()
  T.eq(anim.phase, "done", "closing the entry ends the evolution")
  T.eq(game.stack:top(), anim, "the entry left the stack")
  -- Into one caught already: nothing.
  local again = { game = game, save = game.save, into = "BAYLEEF" }
  EvolutionAnim.commit(again)
  T.eq(again.gleamingNewEntry, nil, "caught already: nothing noted")
  local count = Helpers.afterEvolution
  EvolutionAnim.setPhase(again, "done")
  T.eq(again.phase .. "/" .. Helpers.afterEvolution, "done/" .. count, "and no entry")
end

T.finish("gleaming_dex helpers")
