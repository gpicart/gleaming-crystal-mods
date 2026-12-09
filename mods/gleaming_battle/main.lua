-- Gleaming Battle: Gleaming Crystal's battle HUD for Pokemon Crystal
-- (docs/dev/ui-plan.md, gleaming_battle).
--
-- PR 1: the two cards (the enemy's and the player's) in the 3D battle of
-- Gmarc's Gen 2 Voxel Mod, in place of that mod's HP boxes
-- (src/Hud3d.lua).  BATTLE HUD GLEAMING (the default) or CRYSTAL, on the
-- mod's own page under START > MODS.  The flat screen keeps Crystal's HUD,
-- and with no voxel mod this mod does nothing.
--
-- Needs gleaming_ui: the cards are drawn with its kit (the card, the small
-- font, the HP bar, the badges, the palette).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Hud3d = require(src .. "Hud3d")

  mod.options:define({
    { key = "hud", type = "choice", label = "BATTLE HUD", default = "gleaming",
      choices = { { "GLEAMING", "gleaming" }, { "CRYSTAL", "crystal" } } },
  })
  local function on() return mod.options:get("hud") ~= "crystal" end
  local function log(fmt, ...) mod.log:info(fmt, ...) end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.on = on
  -- How many cards have been drawn (the driver's count: a mod's
  -- love.graphics is its own copy).
  exports.drawn = function() return Hud3d.drawn or 0 end
  exports.installed = false

  -- At game.ready every mod has loaded: gleaming_ui (a dependency) and the
  -- voxel mod (optional) are there if they are installed.
  mod.events:on("game.ready", function()
    if exports.installed then return end
    local ui = mod.find and mod.find("gleaming_ui")
    local kit = ui and ui.exports
    if not (kit and kit.Draw and kit.Palette and kit.SmallFont) then
      log("gleaming_ui's kit is missing: nothing to draw with")
      return
    end
    local voxel = mod.find and mod.find(Hud3d.VOXEL_ID)
    if not voxel then
      log("no voxel mod: the battle keeps Crystal's HUD")
      return
    end
    local ok, why = Hud3d.install(type(voxel.exports) == "table" and voxel.exports.lib, kit, on, log)
    exports.installed = ok
    log(ok and "battle cards in the voxel mod's 3D battle" or ("battle cards off: %s"):format(tostring(why)))
  end)
end
