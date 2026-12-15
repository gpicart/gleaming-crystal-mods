-- Gleaming Voxel: fixes for Gmarc's Gen 2 Voxel Mod on Gold, Silver and
-- Crystal.  Without that mod it does nothing.
--
--   * the 3 key steps the 3D view's angles, as the voxel mod means it
--     (src/Hotkey.lua);
--   * the labs' bookcases stand two cells deep, as deep as the game blocks
--     them (src/Bookcases.lua);
--   * a move's effects in a 3D battle are drawn in front of the Pokemon's
--     cards, without their shadows (src/FxCard.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Bookcases = require(src .. "Bookcases")
  local FxCard = require(src .. "FxCard")
  local Hotkey = require(src .. "Hotkey")
  local Patch = require(src .. "Patch")
  local VOXEL_ID = "gmarcs_gen2_voxel_mod"

  local function say(fmt, ...) mod.log:info(fmt, ...) end

  local voxel = mod.find and mod.find(VOXEL_ID)
  local exports = voxel and voxel.exports
  if type(exports) ~= "table" then
    say("Gmarc's Gen 2 Voxel Mod is not on: nothing to do")
    return
  end

  -- The 3 key, from the start: it works on the title screen's options too.
  local lib = exports.lib
  local okState, VoxelState = false, nil
  if type(lib) == "table" and type(lib.require) == "function" then
    okState, VoxelState = pcall(lib.require, "VoxelState")
  end
  if okState and type(VoxelState) == "table" and Hotkey.install(require("src.core.Game2"), Patch,
      require("src.core.Input"), require("src.render.Pipelines"), VoxelState.nextHotkeyLevel) then
    say("the 3 key steps the 3D view")
  end

  -- Move effects in front of the battle cards.
  local okFx, whyFx = FxCard.install(lib, Patch)
  mod.exports = mod.exports or {}
  mod.exports.FxCard = FxCard   -- read by tests/drivers/fx3d.lua
  if okFx then
    say("move effects are drawn in front of the battle cards")
  else
    say("move effects stay where the voxel mod draws them (%s)", tostring(whyFx))
  end

  -- The bookcases, once the game's data is loaded and before a map is built.
  local done = false
  mod.events:on("game.ready", function(payload)
    local data = payload and payload.game and payload.game.data
    if done or not data then return end
    done = true
    local ok, why = Bookcases.install(exports.profileExtensions, data.gen2Tilesets)
    if ok then
      say("the labs' bookcases stand two cells deep")
    else
      say("the labs' bookcases keep the voxel mod's shape (%s)", tostring(why))
    end
  end)
end
