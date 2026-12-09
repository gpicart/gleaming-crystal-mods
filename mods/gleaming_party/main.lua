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
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Screen = require(src .. "Screen")
  local Patch = require(src .. "Patch")

  mod.options:define({
    { key = "party", type = "choice", label = "PARTY MENU", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { "CRYSTAL", "crystal" } } },
  })
  local installed = false
  local function on() return installed and mod.options:get("party") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  -- Bumped when an export changes in a way a caller must know about.
  exports.PLACES = 1
  exports.on = on
  exports.addRowMark = Screen.addRowMark
  -- How many times the screen was drawn, and the last view (the driver's).
  exports.drawn = function() return Screen.drawn end
  exports.last = function() return Screen.last end
  exports.installed = function() return installed end
  exports.marks = function() return #Screen.marks end

  -- At game.ready every mod has loaded, gleaming_ui (a dependency) with it.
  mod.events:on("game.ready", function()
    if installed then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then
      log("gleaming_ui's kit is missing: the party menu stays Crystal's")
      return
    end
    Screen.install(Patch, require("src.ui.gen2.PartyMenu"), kit, on, log)
    installed = true
    log("party menu: Gleaming's (the list and the card)")
  end)
end
