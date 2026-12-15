-- Gleaming Battle: Gleaming Crystal's battle HUD for Pokemon Crystal
-- (docs/dev/ui-plan.md, gleaming_battle).
--
-- PR 1: the two cards (the enemy's and the player's) in the 3D battle of
-- Gmarc's Gen 2 Voxel Mod, in place of that mod's HP boxes
-- (src/Hud3d.lua).  BATTLE HUD GLEAMING (the default) or CRYSTAL, on the
-- mod's own page under START > MODS.
--
-- PR 2: the move box as a card with a tab (the picked move's type, power,
-- accuracy and, with gleaming_split, its category; src/Moves.lua) and the
-- weather square (src/Weather.lua), in the same 3D battle; the move box
-- also on the flat screen (src/Flat.lua), and (gpicart, 2026-12-09) the HP
-- cards there too.
--
-- PR 3 (gpicart, 2026-12-09): START on the battle menu opens an INFO
-- panel with each side's stat changes and effects and the weather
-- (src/Info.lua); a green or red arrow by a card's name says a stat is up
-- or down.
--
-- With gleaming_abilities (docs/dev/abilities-plan.md, pull request 10): the
-- ability's tab on a card while its line is read, and each side's ability
-- on INFO's cards (src/Ability.lua).
--
-- Needs gleaming_ui: the cards are drawn with its kit (the card, the small
-- font, the HP bar, the badges, the palette).
return function(mod)
  -- The choice that keeps the game's own screen reads CRYSTAL on Crystal
  -- and ORIGINAL on Gold and Silver (its value stays "crystal").
  local okVersion, GameVersion = pcall(require, "src.core.GameVersion")
  local version = okVersion and GameVersion.get and GameVersion.get() or "crystal"
  local ORIGINAL = (version == "gold" or version == "silver") and "ORIGINAL" or "CRYSTAL"
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Hud3d = require(src .. "Hud3d")
  local Flat = require(src .. "Flat")
  local Info = require(src .. "Info")
  local LevelUp = require(src .. "LevelUp")
  local Patch = require(src .. "Patch")
  local WeatherAnim = require(src .. "WeatherAnim")

  mod.options:define({
    { key = "hud", type = "choice", label = "BATTLE HUD", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { ORIGINAL, "crystal" } } },
  })
  local function on() return mod.options:get("hud") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  -- How many cards have been drawn (the driver's count: a mod's
  -- love.graphics is its own copy).
  exports.drawn = function() return Hud3d.drawn or 0 end
  exports.movesDrawn = function() return (Hud3d.movesDrawn or 0) + (Flat.drawn or 0) end
  exports.weatherDrawn = function() return (Hud3d.weatherDrawn or 0) + (Flat.weatherDrawn or 0) end
  -- The weather's animation: lines tagged, animations started, cut.
  exports.weatherAnims = function()
    return { tagged = WeatherAnim.tagged or 0, played = WeatherAnim.played or 0, cut = WeatherAnim.cut or 0 }
  end
  exports.installed = false
  exports.flatInstalled = false
  -- Whether this mod draws the battle screen `state`'s move box now (BATTLE
  -- HUD GLEAMING, in 3D or on the flat screen): gleaming_split and Gleaming
  -- Comforts leave their marks out of Crystal's box then, since the card
  -- shows them.
  exports.drawsMoveBox = function(state) return Hud3d.drawsMoveBox(state, on) end
  -- Whether this mod draws `state`'s HP boxes as cards now (3D or flat):
  -- Gleaming Comforts then leaves its STAT TAGS off the cards (gpicart
  -- 2026-12-09: they covered the Pokemon; an INFO panel on START is next).
  exports.drawsHud = function(state) return Hud3d.drawsHud(state, on) end
  exports.hudDrawn = function() return Flat.hudDrawn or 0 end
  -- The INFO panel (PR 3): opened, drawn (flat and 3D), the chip drawn.
  exports.infoOpened = function() return Info.opened or 0 end
  exports.infoDrawn = function() return (Flat.infoDrawn or 0) + (Hud3d.infoDrawn or 0) end
  exports.chipDrawn = function() return (Flat.chipDrawn or 0) + (Hud3d.chipDrawn or 0) end
  exports.infoOpen = function(state) return Info.isOpen(state) end
  -- The coloured buttons and SELECT's chip in 3D (drawn counts).
  exports.buttonsDrawn = function() return (Hud3d.buttonsDrawn or 0) + (Flat.buttonsDrawn or 0) end
  exports.levelUpDrawn = function() return (LevelUp.drawn or 0) + (Hud3d.levelUpDrawn or 0) end
  exports.levelUpBox = function(state) return rawget(state, "gleamingLevelBox") end
  -- The ability's tab (pull request 10 of docs/dev/abilities-plan.md).
  -- What INFO shows for the battle screen `state` (the drivers read it).
  exports.infoModel = function(state) return Info.model(state) end
  exports.tabDrawn = function() return require(src .. "Hud3d").tabDrawn or 0 end
  exports.quickDrawn = function() return (Hud3d.quickDrawn or 0) + (Flat.quickDrawn or 0) end

  -- gleaming_split and Gleaming Comforts (both optional): the category on
  -- the move box's tab, the EFFECTIVENESS marks on its rows.
  local function others()
    local function of(id)
      local m = mod.find and mod.find(id)
      return m and type(m.exports) == "table" and m.exports or nil
    end
    return { split = of("gleaming_split"), comforts = of("gleaming_comforts") }
  end

  -- At game.ready every mod has loaded: gleaming_ui (a dependency) and the
  -- voxel mod (optional) are there if they are installed.
  mod.events:on("game.ready", function()
    if exports.installed or exports.flatInstalled then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then
      log("gleaming_ui's kit is missing: nothing to draw with")
      return
    end
    exports.flatInstalled = Flat.install(kit, on, log, others, Hud3d.context)
    Info.install(mod.hooks, Patch, on, log)
    -- The weather's animation on its lines, cut to a second (gpicart
    -- 2026-12-15), in 3D and on the flat screen alike.
    exports.weatherAnimInstalled = WeatherAnim.install(Patch, on, log)
    Flat.installHud(kit, on, log, others, Hud3d.context)
    -- PR 4: the level-up box as a card, where Crystal's box was.
    exports.levelUpInstalled = LevelUp.install(Patch, on, function(state, box, ox)
      -- In 3D the voxel battle's own draw is running: the card comes
      -- after it, as a layer over the 3D (Hud3d.drawLevelUp).
      if Hud3d.inVoxel then return end
      local list = Hud3d.levelUpList(kit, state, box, (20 + ox) * 8 - 4 - LevelUp.W, 4)
      local Font = require("src.render.Font")
      local wasBattle = Font.useBattleExtra(true)
      local ok, err = pcall(kit.Draw.list, list, Hud3d.context(kit, state))
      Font.useBattleExtra(wasBattle)
      if not ok then error(err, 0) end
    end, log)
    -- The debug menu's Battle HUD tab, only when gleaming_debug, a
    -- development tool, is installed (no manifest entry names it).
    -- Gleaming Abilities (optional): the ability's tab on the cards and its
    -- name on INFO's cards.
    local abilities = mod.find and mod.find("gleaming_abilities")
    if abilities and type(abilities.exports) == "table" then
      exports.abilities = require(src .. "Ability").install(abilities.exports, Patch)
    end
    local debug = mod.find and mod.find("gleaming_debug")
    if debug and debug.exports and debug.exports.addPage then
      require(src .. "Debug").register(debug.exports)
      exports.debugTab = true
    end
    local voxel = mod.find and mod.find(Hud3d.VOXEL_ID)
    if not voxel then
      log("no voxel mod: the 3D battle's cards stay off")
      return
    end
    local ok, why = Hud3d.install(type(voxel.exports) == "table" and voxel.exports.lib, kit, on, log, others)
    exports.installed = ok
    log(ok and "battle cards in the voxel mod's 3D battle" or ("battle cards off: %s"):format(tostring(why)))
  end)
end
