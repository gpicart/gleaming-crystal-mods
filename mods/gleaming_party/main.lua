-- Gleaming Party: Gleaming Crystal's party menu, summary and move screens
-- for Pokemon Crystal (docs/dev/ui-plan.md, gleaming_party).
--
-- PR 1: the party menu (src/Screen.lua): the list of six rows and the
-- picked Pokemon's card, drawn with gleaming_ui's kit.  PARTY MENU
-- GLEAMING (the default) or CRYSTAL, on the mod's own page under START >
-- MODS; it changes at once.
--
-- The other mods' marks on the rows (gleaming_comforts' CAN EVOLVE) are
-- theirs to draw: they register a drawer through the exports and get each
-- row's free place after the name.
--
--   local party = mod.find("gleaming_party")
--   if party and party.exports.on() then
--     party.exports.addRowMark(function(place) ... end)  -- { slot, mon,
--   end                                                  -- menu, x, y, room }
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Screen = require(src .. "Screen")
  local SummaryScreen = require(src .. "SummaryScreen")
  local MovesScreen = require(src .. "MovesScreen")
  local Patch = require(src .. "Patch")

  mod.options:define({
    { key = "party", type = "choice", label = "PARTY MENU", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "summary", type = "choice", label = "SUMMARY", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
  })
  local installed = false
  local function on() return installed and mod.options:get("party") ~= "crystal" end
  local function summaryOn() return installed and mod.options:get("summary") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  -- Bumped when an export changes in a way a caller must know about.
  exports.PLACES = 1
  exports.on = on
  exports.summaryOn = summaryOn
  exports.addRowMark = Screen.addRowMark
  -- How many times the screen was drawn, and the last view (the driver's).
  exports.drawn = function() return Screen.drawn end
  exports.last = function() return Screen.last end
  exports.summaryDrawn = function() return SummaryScreen.drawn end
  exports.summaryLast = function() return SummaryScreen.last end
  -- The move screens (learn, Move Deleter, PP, another mod's reminder list).
  exports.movesScreenOn = summaryOn
  exports.movesDrawn = function() return MovesScreen.drawn end
  exports.movesLast = function() return MovesScreen.last end
  exports.movesRows = 5
  exports.installed = function() return installed end
  exports.marks = function() return #Screen.marks end

  -- At game.ready every mod has loaded, gleaming_ui (a dependency) with it.
  local game
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    if installed then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then
      log("gleaming_ui's kit is missing: the party menu stays Crystal's")
      return
    end
    Screen.install(Patch, require("src.ui.gen2.PartyMenu"), kit, on, log)
    -- Gleaming EVs' six EVs on Stats, when it is installed.
    local function evs()
      local e = mod.find and mod.find("gleaming_evs")
      return e and e.exports and e.exports.get or nil
    end
    local function split()
      local e = mod.find and mod.find("gleaming_split")
      return e and e.exports or nil
    end
    -- Gleaming IVs' six IVs and Hidden Power on Stats, when it is installed.
    SummaryScreen.ivs = function()
      local e = mod.find and mod.find("gleaming_ivs")
      return e and e.exports or nil
    end
    -- Gleaming Dex's "START Dex" at the summary's foot, when it is installed.
    SummaryScreen.dex = function()
      local e = mod.find and mod.find("gleaming_dex")
      return e and e.exports or nil
    end
    -- Gleaming Unlocks' gates (STAT SCOPE, TYPE PRISM), when it is installed.
    SummaryScreen.unlocks = function()
      local e = mod.find and mod.find("gleaming_unlocks")
      return e and e.exports and e.exports.has or nil
    end
    -- Gleaming Abilities' ability on Stats, when it is installed.
    SummaryScreen.abilities = function()
      local e = mod.find and mod.find("gleaming_abilities")
      return e and e.exports or nil
    end
    -- Gleaming Natures' nature on Info and Stats, when it is installed.
    SummaryScreen.natures = function()
      local e = mod.find and mod.find("gleaming_natures")
      return e and e.exports or nil
    end
    SummaryScreen.install(Patch, require("src.ui.gen2.SummaryMenu"), kit, summaryOn, evs, split, log)
    MovesScreen.install(Patch, kit, summaryOn, split, log)
    -- For another mod's list (Gleaming Comforts' RELEARN): spec = { mode =
    -- "reminder", mon, moves = { ids }, cursor (1-based), offset (0-based) },
    -- drawn over the whole 160x144 screen.
    exports.drawMoveList = function(spec)
      spec = spec or {}
      MovesScreen.draw(kit, game and game.data, {
        mode = spec.mode or "reminder", mon = spec.mon, list = spec.moves or {}, cursor = spec.cursor,
        offset = spec.offset, newMove = spec.newMove,
      }, split)
    end
    installed = true
    log("party menu: Gleaming's (the list and the card)")
    -- The debug menu's Party tab, only when gleaming_debug, a development
    -- tool, is installed.  Asked here, when every mod has run: no manifest
    -- entry names it, so a player's launcher never lists it.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports)
    end
  end)
end
