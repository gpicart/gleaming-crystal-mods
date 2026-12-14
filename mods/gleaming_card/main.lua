-- Gleaming Card: Gleaming Crystal's trainer card for Pokemon Crystal
-- (docs/dev/card-plan.md, gleaming_card).
--
-- PR 1: the screen (src/Screen.lua): the licence with the four rank stars
-- and the band in the rank's colour, and the row of buttons.  START's
-- trainer card opens it while TRAINER CARD is GLEAMING (the default;
-- CRYSTAL gives Crystal's own card back), on the mod's own page under
-- START > MODS, read each time the card opens.
--
-- PR 2: the Badges card (src/Badges.lua): Johto's badges in their own
-- colours, Kanto's drawn for the mod, a cursor and the leader's footer.
--
-- PR 3: the Records and Stats cards over Gleaming Records' exports
-- (marks, rows, tier, completion), and the fourth star.
--
-- PR 4: the debug menu's Card tab (src/Debug.lua), with gleaming_debug.
--
-- Needs gleaming_ui (its kit draws the card).  gleaming_records is
-- optional: its exports, when it has them, give the Records and Stats
-- buttons (PR 3) and the fourth star (COMPLETION at 100%).
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Screen = require(src .. "Screen")

  mod.options:define({
    { key = "card", type = "choice", label = "TRAINER CARD", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
  })
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local deps = nil
  local function on()
    return deps ~= nil and not Screen.broken and mod.options:get("card") ~= "crystal"
  end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  exports.installed = function() return deps ~= nil end
  -- How many times the card was drawn, and the last view and draw list
  -- (the driver's: a mod's love.graphics is its own copy).
  exports.drawn = function() return Screen.drawn end
  exports.last = function() return Screen.last end
  exports.Card = require(src .. "Card")
  exports.CardView = require(src .. "CardView")

  local TrainerCard = require("src.ui.gen2.TrainerCard")
  mod.content.screens:register("Gen2TrainerCard", {
    new = function(game, opts)
      if on() then return Screen.new(deps, game, opts) end
      return TrainerCard.new(game, opts)
    end,
  })

  mod.events:on("game.ready", function()
    if deps then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Draw.list and kit.SmallFont) then
      log("gleaming_ui's kit is missing: the trainer card stays Crystal's")
      return
    end
    -- Gleaming Records' exports (marks, rows, tier, completion), asked as
    -- the card draws, when that mod is installed.
    local function records()
      local found = mod.find and mod.find("gleaming_records")
      return found and found.exports or nil
    end
    -- Gleaming Frontier's Battle Points, when that mod is installed.
    local function bp()
      local found = mod.find and mod.find("gleaming_frontier")
      local e = found and found.exports
      return e and e.count and e.count() or nil
    end
    -- Gleaming Runs' randomizer seed for this save, when that mod is
    -- installed and the save's RANDOMIZER is on.
    local function seed()
      local found = mod.find and mod.find("gleaming_runs")
      local e = found and found.exports
      return e and e.seed and e.seed() or nil
    end
    deps = {
      TrainerCard = TrainerCard,
      Chrome = require("src.ui.gen2.Chrome"),
      GbcPalette = require("src.render.GbcPalette"),
      Sound = require("src.core.Sound"),
      Assets = require("src.render.Assets"),
      BattleState = require("src.ui.gen2.BattleState"),
      Badges = require(src .. "Badges"),
      kit = kit,
      records = records,
      bp = bp,
      seed = seed,
      onBroken = function(why)
        mod.log:error("the trainer card failed to draw, it is Crystal's for this session: %s", tostring(why))
      end,
    }
    -- Opens the card over `game`, as START does (the debug menu, drivers).
    exports.open = function(game)
      if not (game and game.stack) then return nil end
      local screen
      screen = require("src.ui.Screens").push(game, "Gen2TrainerCard", {
        onClose = function() if game.stack:top() == screen then game.stack:pop() end end })
      return screen
    end
    -- The debug menu's Card tab, only when gleaming_debug, a development
    -- tool, is installed.  No manifest entry names it, so a player's
    -- launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      local Debug = require(src .. "Debug")
      deps.debug = Debug
      Debug.register(debug.exports, exports.open)
    end
    log("trainer card: Gleaming's licence (TRAINER CARD CRYSTAL for Crystal's)")
  end)
end
