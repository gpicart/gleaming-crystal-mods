-- The move box on the flat screen (docs/dev/ui-plan.md, gleaming_battle PR
-- 2; gpicart 2026-12-09: the box in 2D too, the HP boxes stay Crystal's).
--
-- BattleState:drawBottom is wrapped (permission engine_internals: no
-- public hook reaches it).  While the move list is open and BATTLE HUD is
-- GLEAMING, the card (src/Moves.lua) is drawn in place of Crystal's message
-- box, list and TYPE/ box, at the bottom right of the 160x144 screen (or
-- the wide one's), with the two-line tab over the player's back picture,
-- where Crystal's TYPE/ box sits.  Every other phase, BATTLE HUD CRYSTAL,
-- the 3D battle (the voxel mod's draw, src/Hud3d.lua) and a capture screen
-- go to Crystal's own draw.  An error is logged once and Crystal's box
-- comes back for the session.
local here = (...):gsub("Flat$", "")
local Moves = require(here .. "Moves")
local Patch = require(here .. "Patch")

local Flat = {}

Flat.MARGIN = 5
Flat.BOTTOM = 2

-- Whether the card replaces Crystal's box on `state` now.
function Flat.wants(state)
  if state.phase ~= "moves" or state.captureScreen then return false end
  if not state:bottomUIVisible() then return false end
  local ok, mode = pcall(function() return state:bgMode() end)
  return not (ok and mode == "voxel")
end

-- The card's top left on a bottom `ox` columns wider than Crystal's.
function Flat.at(ox)
  local w = (20 + (ox or 0)) * 8
  return w - Flat.MARGIN - Moves.W, 144 - Flat.BOTTOM - Moves.H
end

-- Draws the card for `state` (`others()` as Hud3d.install's).
function Flat.draw(kit, state, ox, others, context)
  local o = others and others() or {}
  local rows, info = require(here .. "Hud3d").moves(state, o.split, o.comforts)
  local x, y = Flat.at(ox)
  local list = Moves.list(kit, rows, state.moveIndex, state.moveSwapIndex, info, x, y, true)
  local Font = require("src.render.Font")
  local wasBattle = Font.useBattleExtra(true)
  local ok, err = pcall(kit.Draw.list, list, context(kit, state))
  Font.useBattleExtra(wasBattle)
  if not ok then error(err, 0) end
  Flat.drawn = (Flat.drawn or 0) + 1
end

-- Wraps the battle screen's drawBottom.  Returns whether it is in place.
function Flat.install(kit, on, log, others, context)
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if not (okB and type(BattleState) == "table" and type(BattleState.drawBottom) == "function") then
    return false
  end
  Flat.installed, Flat.failed = true, false
  Patch.wrap(BattleState, "drawBottom", "gleaming_battle.flat", function(original, self, ox, ...)
    if Flat.failed or not on() or not Flat.wants(self) then return original(self, ox, ...) end
    local ok, err = pcall(Flat.draw, kit, self, ox, others, context)
    if ok then
      love.graphics.setColor(1, 1, 1, 1)
      return
    end
    Flat.failed = true
    if log then log("move box off for this session, Crystal's instead: %s", tostring(err)) end
    return original(self, ox, ...)
  end)
  return true
end

return Flat
