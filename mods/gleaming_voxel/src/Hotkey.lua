-- The 3 key walks the 3D view's angles on Gold, Silver and Crystal.
--
-- Gmarc's Gen 2 Voxel Mod means 3 to step its VOXEL ladder (OFF, 15, 35,
-- 50, 75, 1ST, 3RD) and wraps src.core.Game's keypressed for it: Gen 1's.
-- Gold, Silver and Crystal run on Game2, whose hotkey answers 3 with TILT
-- before any pipeline is asked, so with the mod on, 3 cycled the flat TILT
-- under the 3D view (which the mod holds at zero) and the view could only
-- be changed from OPTIONS.  This wraps Game2.hotkey so that 3, in free
-- roam, is the mod's step: the next rung (the mod's own
-- VoxelState.nextHotkeyLevel), TILT and GBC FX held off, the options
-- written.  Where the mod's own gate says no (a menu, a warp, no map), 3
-- stays what it was.
--
--   Hotkey.step(game, Pipelines, nextLevel)  one step; true when taken
--   Hotkey.install(Game2, Patch, Input, Pipelines, nextLevel)
local Hotkey = {}

Hotkey.KEY = "3"
Hotkey.PIPELINE = "voxel"

function Hotkey.step(game, Pipelines, nextLevel)
  if not (Pipelines.get and Pipelines.get(Hotkey.PIPELINE)) then return false end
  if type(game.pipelineGate) ~= "function" then return false end
  local top, world = game:pipelineGate()
  if not Pipelines.canToggle(Hotkey.PIPELINE, top, world) then return false end
  local options = game.options or {}
  game.options = options
  Pipelines.setLevel(Hotkey.PIPELINE, nextLevel(Pipelines.level(Hotkey.PIPELINE)))
  Pipelines.syncOptions(options)
  options.tilt, options.gbcfx = 0, 0
  local okTilt, Tilt = pcall(require, "src.render.Tilt")
  if okTilt and Tilt.setLevel then Tilt.setLevel(0) end
  if game.save then game.save.options = options end
  if game.persistOptions then game:persistOptions() end
  return true
end

function Hotkey.install(Game2, Patch, Input, Pipelines, nextLevel)
  if type(nextLevel) ~= "function" then return false end
  return Patch.wrap(Game2, "hotkey", "gleaming_voxel.hotkey", function(original, self, key, ...)
    local hk = Input and Input.hotkeyKey and Input.hotkeyKey(key) or key
    if hk == Hotkey.KEY and Hotkey.step(self, Pipelines, nextLevel) then return true end
    return original(self, key, ...)
  end)
end

return Hotkey
