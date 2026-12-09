-- Gleaming UI: the base of Gleaming Crystal's look for Pokemon Crystal
-- (docs/dev/ui-plan.md).
--
-- This file only puts the pieces in place:
--   * FRAME GLEAMING (the default) or CRYSTAL, on the mod's own page under
--     START > MODS: with GLEAMING every bordered box Crystal draws is a card
--     (src/Card.lua), read on every box, so a change shows at once;
--   * the kit the other Gleaming UI mods and the marks of the other mods
--     draw with, as exports: the small font, the palette, the card and the
--     draw list with its pieces (src/Draw.lua).
--
--   local ui = mod.find("gleaming_ui")
--   local kit = ui and ui.exports  -- kit.SmallFont, kit.Palette, kit.Card,
--                                  -- kit.Draw, kit.frameOn()
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local SmallFont = require(src .. "SmallFont")
  local Palette = require(src .. "Palette")
  local Card = require(src .. "Card")
  local Draw = require(src .. "Draw")
  local Patch = require(src .. "Patch")

  mod.options:define({
    { key = "frame", type = "choice", label = "FRAME", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { "CRYSTAL", "crystal" } } },
  })
  local function frameOn() return mod.options:get("frame") ~= "crystal" end

  SmallFont.log = function(fmt, ...) mod.log:info(fmt, ...) end

  Card.install(Patch, {
    Font = require("src.render.Font"),
    Chrome = require("src.ui.gen2.Chrome"),
    TextBox = require("src.render.TextBox"),
    GbcPalette = require("src.render.GbcPalette"),
    UIVisibility = require("src.battle.UIVisibility"),
  }, frameOn)

  local exports = mod.exports or {}
  mod.exports = exports
  -- Bumped when an export changes in a way a caller must know about.
  exports.KIT = 1
  exports.SmallFont = SmallFont
  exports.Palette = Palette
  exports.Card = Card
  exports.Draw = Draw
  exports.frameOn = frameOn
end
