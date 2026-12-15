-- Gleaming Runs: Gleaming Crystal's run rules for Pokemon Gold, Silver and
-- Crystal (docs/dev/runs-plan.md): a Nuzlocke, five challenges, a
-- randomizer and ANY STARTER, picked once at NEW GAME and kept with that
-- save.
--
-- PR 1: the skeleton.  PR 4: the randomizer (src/Randomizer.lua, src/Lab.lua).
-- PR 5: ANY STARTER (src/Starter.lua; the pick on the screen's POKeMON row,
-- Elm's three balls through src/Lab.lua).
--   * NEW GAME opens the "Run rules" screen first (src/Screen.lua, the
--     engine's OPTION screen as a page): START GAME begins Crystal's own
--     new game, B goes back to the title menu.  CONTINUE never shows it.
--   * The rules go into this mod's save bucket (`rules`), so another save
--     has its own; a save from before the mod has none: every rule off.
--   * OPTIONS (this mod's Mods page, and Gleaming Menus' Challenge page) shows
--     them read-only, "Set at New Game".
--   * With Stone696's Nuzlocke installed the Nuzlocke, Challenge and
--     Randomizer rows stay Off; with inmento's Starter Picker, Starter stays
--     Classic (src/Rules.lua, OTHERS).
--
-- PR 3: the challenges Monotype, Solo, No Items and Inverse
-- (src/Challenges.lua).
--
-- PR 6: HARDCORE (below): the Nuzlocke and No Items held on, BATTLE STYLE
-- held at SET (the `battle.style` hook, and the OPTIONS row locked), LEVEL
-- CAP held on with Gleaming Exp until the Nuzlocke ends; one line at the
-- Hall of Fame.  Gleaming Records' RECORDS 2 marks, Gleaming Card's Seed
-- line and Gleaming Debug's Runs tab (src/Debug.lua), each with that mod.
--
-- PR 2: the Nuzlocke (src/Nuzlocke.lua): one catch per map, the dupes and
-- shiny clauses, a nickname for everyone, the fainted released at the end
-- of the battle, the run's end and its completion at the Hall of Fame.
-- Its record is the bucket's `nuzlocke`; once the run has ended, on
-- ("nuzlocke") answers false and the game goes on as a normal game.
--
-- exports: rules() (a copy of this save's, nil before New Game or on an
-- older save), on(kind), seed(), completed(), fallen(), locks(), Rules,
-- Screen, open(game, opts) (the screen, for the driver and the debug tab),
-- randomized(species), mapping(), Randomizer, Lab, Starter.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Rules = require(src .. "Rules")
  local Screen = require(src .. "Screen")
  local Patch = require(src .. "Patch")
  local Challenges = require(src .. "Challenges")
  local Randomizer = require(src .. "Randomizer")
  local Starter = require(src .. "Starter")
  local Lab = require(src .. "Lab")
  local Nuzlocke = require(src .. "Nuzlocke")

  -- OPTIONS' read-only view of this save's rules: one locked choice each,
  -- relabelled whenever a save is loaded or started.
  local SHOWN = {
    { key = "nuzlocke", label = "NUZLOCKE" },
    { key = "challenge", label = "CHALLENGE" },
    { key = "randomizer", label = "RANDOMIZER" },
    { key = "starter", label = "STARTER" },
  }
  local NOTE = "Set at New Game."
  local HARDCORE_NOTE = "Hardcore holds it on."
  local defs = {}
  for _, s in ipairs(SHOWN) do
    defs[#defs + 1] = { key = s.key, type = "choice", label = s.label, default = "set",
      choices = { { "OFF: SET AT NEW GAME", "set" } }, lockedBy = "gleaming_runs", lockNote = NOTE }
  end
  local schema = mod.options:define(defs)

  local game
  local locks = {}

  local function current()
    local r = mod.save and mod.save:get("rules")
    if type(r) ~= "table" then return nil end
    return Rules.normalize(r, locks)
  end

  -- The Nuzlocke's record in this save's bucket (made when missing).
  local function nuzlockeRecord()
    if not mod.save then return Nuzlocke.record({}) end
    local rec = mod.save:get("nuzlocke")
    if type(rec) ~= "table" then
      rec = {}
      mod.save:set("nuzlocke", rec)
    end
    return Nuzlocke.record(rec)
  end
  local function nuzlockeOver()
    local rec = mod.save and mod.save:get("nuzlocke")
    return type(rec) == "table" and rec.ended ~= nil
  end
  local function nuzlockeOn()
    return Rules.on(current(), "nuzlocke") and not nuzlockeOver()
  end

  local function shownText(r, key)
    r = r or Rules.normalize(nil)
    if key == "nuzlocke" then
      if not r.nuzlocke then return "OFF" end
      local rec = mod.save and mod.save:get("nuzlocke")
      if type(rec) == "table" and rec.ended then return "ENDED" end
      if type(rec) == "table" and rec.completed then return "COMPLETE" end
      return "ON"
    end
    if key == "challenge" then
      local text = Rules.label(Rules.CHALLENGES, r.challenge)
      if r.challenge == "monotype" and r.type then text = r.type end
      return text
    end
    if key == "randomizer" then
      if r.randomizer == "off" then return "OFF" end
      return Rules.label(Rules.RANDOMIZERS, r.randomizer) .. " " .. Rules.seedText(r.seed)
    end
    if key == "starter" then
      if r.starter == "any" and r.species then return r.species end
      return Rules.label(Rules.STARTERS, r.starter)
    end
    return "OFF"
  end

  -- HARDCORE holds Gleaming Exp's LEVEL CAP on until its Nuzlocke ends.
  local function hardcoreOn() return Rules.on(current(), "hardcore") end
  local function holdCap()
    local exp = mod.find and mod.find("gleaming_exp")
    local hold = exp and exp.exports and exp.exports.holdCap
    if not hold then return end
    hold(function()
      if hardcoreOn() and not nuzlockeOver() then return HARDCORE_NOTE end
      return nil
    end)
  end

  local function relabel()
    local r = current()
    for _, row in ipairs(schema or defs) do
      local text = shownText(r, row.key)
      row.choices = { { text .. ": SET AT NEW GAME", "set" } }
    end
    holdCap()
  end

  local function firstInstalled(ids)
    for _, id in ipairs(ids) do
      if mod.find and mod.find(id) then return id end
    end
    return nil
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    locks = { nuzlocke = firstInstalled(Rules.OTHERS.nuzlocke), starter = firstInstalled(Rules.OTHERS.starter) }
    relabel()
  end)
  mod.events:on("save.loaded", relabel)
  mod.events:on("save.created", relabel)

  local function roll()
    local ok, n = pcall(function() return love.math.random(0, Rules.SEED_MAX) end)
    return ok and n or math.random(0, Rules.SEED_MAX)
  end

  local function hardcoreNote()
    if mod.find and mod.find("gleaming_exp") then return "Level cap too." end
    return nil
  end

  local OptionsMenu = require("src.ui.gen2.OptionsMenu")

  local function open(g, opts)
    opts = opts or {}
    return Screen.open(g, OptionsMenu, {
      rules = opts.rules, locks = locks, roll = roll, hardcoreNote = hardcoreNote(),
      pokemon = g and g.data and g.data.pokemon,
      onStart = opts.onStart, onBack = opts.onBack,
    })
  end

  -- ANY STARTER (PR 5): Elm's three balls hold this save's pick, and each
  -- sets the event of the Johto starter the rival's counter implies
  -- (src/Starter.lua).  A save without it gets the balls back as the import
  -- gave them, unless another rule (RANDOMIZER All, which never mixes with
  -- Any) wrote them: they are only put back here after this mod wrote them.
  -- Applied again on every call (three scripts' rows), so a randomizer's
  -- restore never leaves a save with Any on the ROM's balls.
  local starterApplied
  local function applyStarter()
    local d = game and game.data
    if not (d and d.pokemon) then return end
    local r = current()
    local pick = r and r.starter == "any" and r.species
    if pick and not Starter.offered(d.pokemon, pick) then pick = nil end
    if not pick and not starterApplied then return end
    local lab = Lab.collect(d)
    if not lab then return end
    if pick then
      local map = {}
      for _, id in ipairs(Starter.CLASSIC) do map[id] = pick end
      Lab.apply(lab, map, d, { event = Starter.taken(d.pokemon, pick) })
    else
      Lab.apply(lab, nil, d)
    end
    if mod.log and pick ~= starterApplied then mod.log:info("starter: %s", tostring(pick or "classic")) end
    starterApplied = pick
  end

  -- NEW GAME: the screen first; START GAME runs the engine's new game and
  -- writes the rules into the new save's bucket (adopted by then).
  local Game2 = require("src.core.Game2")
  Patch.wrap(Game2, "newGame", "gleaming_runs.newGame", function(newGame, self, ...)
    if self.stack and self.stack.push and not self.gleamingRunsSkip then
      open(self, {
        onStart = function(rules)
          newGame(self)  -- Game2:newGame takes no arguments
          if mod.save then mod.save:set("rules", rules) end
          relabel()
          applyStarter()
          if mod.log then mod.log:info("new game with rules: %s", table.concat(Rules.summary(rules), ", ")) end
        end,
        onBack = function()
          if self.stack:top() == nil and self.showMainMenu then self:showMainMenu() end
        end,
      })
      return
    end
    return newGame(self, ...)
  end)

  -- The Nuzlocke's rules.
  local nuzlocke = Nuzlocke.install(mod, {
    Patch = Patch,
    active = nuzlockeOn,
    record = nuzlockeRecord,
    game = function() return game end,
    completed = function()
      local c = mod.save:get("completed")
      if type(c) ~= "table" then c = {} mod.save:set("completed", c) end
      c.nuzlocke = true
      relabel()
    end,
    -- A HARDCORE run's line is HARDCORE's (src/Challenges.lua).
    quiet = hardcoreOn,
    log = function(fmt, ...) if mod.log then mod.log:info("nuzlocke: " .. fmt, ...) end end,
  })
  mod.events:on("battle.ended", function() if nuzlockeOver() then relabel() end end)

  -- RANDOMIZER (PR 4): the wild tables, Elm's balls and the trainers' teams
  -- of this save's seed (src/Randomizer.lua).
  local randomizer = Randomizer.install(mod, {
    rules = current, Lab = Lab, Mon = require("src.battle.gen2.Mon"),
  })

  -- After the randomizer's handlers, so a save with Any always ends on the
  -- pick, whatever the randomizer put back before.
  mod.events:on("game.ready", function() starterApplied = nil applyStarter() end)
  mod.events:on("save.loaded", applyStarter)
  mod.events:on("save.created", applyStarter)
  mod.events:on("map.entered", applyStarter)

  -- PR 3: Monotype, Solo, No Items and Inverse (src/Challenges.lua).
  local challenges = Challenges.install({ mod = mod, Rules = Rules, Patch = Patch, rules = current,
    nuzlockeEnded = nuzlockeOver })

  -- HARDCORE's BATTLE STYLE: SET in every battle, whatever OPTIONS holds
  -- (the options are the machine's, not the save's, so they are not
  -- written), and the OPTIONS row shown locked at SET.
  mod.hooks:wrap("battle.style", function(nextFn, ...)
    if hardcoreOn() then return "set" end
    return nextFn(...)
  end)
  mod.hooks:wrap("ui.options.rows", function(nextFn, g, rows)
    local out = nextFn(g, rows)
    if type(out) ~= "table" or not hardcoreOn() then return out end
    for _, row in ipairs(out) do
      if type(row) == "table" and (row.key == "battleStyle" or row.id == "battleStyle") then
        row.values = nil
        row.value = function() return "SET" end
        row.step = function() end
        row.gleamingLocked = "Set"
        row.desc = "Hardcore holds it at SET."
      end
    end
    return out
  end)

  -- Gleaming Records' RECORDS 2: a mark for each run completed (Gleaming
  -- Crystal's six), and Gleaming Debug's Runs tab, each with that mod.
  -- Once, at game.ready, when every mod has run.
  local MARKS = {
    { "nuzlocke", "Nuzlocke" }, { "monotype", "Monotype" }, { "solo", "Solo" },
    { "noItems", "No Items" }, { "hardcore", "Hardcore" }, { "inverse", "Inverse" },
  }
  local marksAdded, debugAdded = false, false
  mod.events:on("game.ready", function()
    local records = mod.find and mod.find("gleaming_records")
    local addMark = records and records.exports and records.exports.addMark
    if addMark and not marksAdded then
      marksAdded = true
      for _, m in ipairs(MARKS) do
        addMark({ key = "runs." .. m[1], label = m[2], met = function()
          local c = mod.save and mod.save:get("completed")
          return type(c) == "table" and c[m[1]] == true
        end })
      end
    end
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage and not debugAdded then
      debugAdded = true
      require(src .. "Debug").register(debug.exports, {
        rules = current, summary = Rules.summary, save = function() return mod.save end,
        open = function(g, opts) return open(g or game, opts) end,
        relabel = relabel,
      })
    end
  end)

  local exports = mod.exports or {}
  exports.Rules, exports.Screen, exports.Nuzlocke = Rules, Screen, Nuzlocke
  exports.Randomizer, exports.Lab = Randomizer, Lab
  exports.Challenges, exports.challenges = Challenges, challenges
  -- The species a randomized save puts in place of `species` (the species
  -- itself with the randomizer off), and the whole mapping (a copy, nil off).
  exports.randomized = function(species)
    randomizer.refresh()
    return Randomizer.mapped(randomizer.map, species)
  end
  exports.mapping = function()
    randomizer.refresh()
    if not randomizer.map then return nil end
    local copy = {}
    for k, v in pairs(randomizer.map) do copy[k] = v end
    return copy
  end
  exports.Starter = Starter
  exports.rules = function()
    local r = current()
    if not r then return nil end
    local copy = {}
    for k, v in pairs(r) do copy[k] = v end
    return copy
  end
  exports.on = function(kind)
    if kind == "nuzlocke" then return nuzlockeOn() end
    return Rules.on(current(), kind)
  end
  exports.seed = function()
    local r = current()
    return r and Rules.on(r, "randomizer") and r.seed or nil
  end
  exports.completed = function()
    local c = mod.save and mod.save:get("completed")
    return type(c) == "table" and c or {}
  end
  exports.fallen = function()
    local n = mod.save and mod.save:get("nuzlocke")
    return type(n) == "table" and type(n.fallen) == "table" and n.fallen or {}
  end
  exports.locks = function() return locks end
  exports.nuzlockePending = nuzlocke.pending
  exports.open = function(g, opts) return open(g or game, opts) end
  exports.relabel = relabel
  mod.exports = exports
end
