-- Gleaming UI: the base of Gleaming Crystal's look for Pokemon Crystal
-- (docs/dev/ui-plan.md).
--
-- This file only puts the pieces in place:
--   * FRAME GLEAMING (the default) or CRYSTAL, on the mod's own page under
--     START > MODS: with GLEAMING every bordered box Crystal draws is a card
--     (src/Card.lua) and a YES/NO box's picked row is highlighted
--     (src/Speaker.lua), read on every box, so a change shows at once;
--   * SPEAKER TAB (on by default): who speaks on a tab over the dialogue
--     box, the "NAME: " of Crystal's texts and a trainer's class and name
--     (src/Speaker.lua);
--   * the debug menu's UI tab, with gleaming_debug installed (src/Debug.lua);
--   * the kit the other Gleaming UI mods and the marks of the other mods
--     draw with, as exports: the small font, the palette, the card and the
--     draw list with its pieces (src/Draw.lua).
--
--   local ui = mod.find("gleaming_ui")
--   local kit = ui and ui.exports  -- kit.SmallFont, kit.Palette, kit.Card,
--                                  -- kit.Draw, kit.frameOn()
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local SmallFont = require(src .. "SmallFont")
  local Palette = require(src .. "Palette")
  local Card = require(src .. "Card")
  local Draw = require(src .. "Draw")
  local Patch = require(src .. "Patch")
  local Speaker = require(src .. "Speaker")

  mod.options:define({
    { key = "frame", type = "choice", label = "FRAME", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
    { key = "speaker", type = "toggle", label = "SPEAKER TAB", default = true },
  })
  local function frameOn() return mod.options:get("frame") ~= "crystal" end
  local function tabOn() return mod.options:get("speaker") ~= false end

  SmallFont.log = function(fmt, ...) mod.log:info(fmt, ...) end
  Speaker.log = SmallFont.log

  Card.install(Patch, {
    Font = require("src.render.Font"),
    Chrome = require("src.ui.gen2.Chrome"),
    TextBox = require("src.render.TextBox"),
    GbcPalette = require("src.render.GbcPalette"),
    UIVisibility = require("src.battle.UIVisibility"),
  }, frameOn)
  -- After the card: the highlight's wrap of Font.drawBox draws over it.
  local TextBox = require("src.render.TextBox")
  Speaker.install(Patch, {
    TextBox = TextBox,
    ChoiceBox = require("src.ui.ChoiceBox"),
    Font = require("src.render.Font"),
    UIVisibility = require("src.battle.UIVisibility"),
  }, tabOn, frameOn)
  local game = nil
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    -- With Gmarc's Gen 2 Voxel Mod, the engine's screen overlays (the
    -- pokepic window, the map's name sign, the poison flash, a fade) over
    -- its 3D frame (src/Voxel3d.lua).  Here, after every mod has run, so
    -- the wrap is outside the voxel mod's.
    local okWorld, World = pcall(require, "src.world.gen2.World")
    if okWorld then
      local okIn, put = pcall(require(src .. "Voxel3d").install, Patch, {
        World = World,
        MapNameSign = require("src.world.gen2.MapNameSign"),
        Font = require("src.render.Font"),
        GbcPalette = require("src.render.GbcPalette"),
        Playfield = require("src.render.Playfield"),
      }, SmallFont.log)
      if okIn and put then mod.log:info("3D overlays over the voxel mod's frame") end
    end
    -- The debug menu's rows, only when gleaming_debug, a development tool,
    -- is installed.  Asked when the game is ready, when every mod has run.
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports, { TextBox = TextBox, Speaker = Speaker, KIT = mod.exports.KIT })
    end
  end)
  Speaker.hook(mod, TextBox, function() return game end)

  local exports = mod.exports or {}
  mod.exports = exports
  -- Bumped when an export changes in a way a caller must know about.
  exports.KIT = 1
  exports.SmallFont = SmallFont
  exports.Palette = Palette
  exports.Card = Card
  exports.Draw = Draw
  exports.frameOn = frameOn
  exports.tabOn = tabOn
  -- Speaker.as(name, fn, ...): fn(...) with the tab armed with `name` for
  -- the box it opens, for another mod's own lines.
  exports.Speaker = Speaker
end
