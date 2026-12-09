-- The move box on the flat screen (docs/dev/ui-plan.md, gleaming_battle PR
-- 2; gpicart 2026-12-09: the box in 2D too, the HP boxes stay Crystal's).
--
-- BattleState:drawBottom is wrapped (permission engine_internals: no
-- public hook reaches it).  While the move list is open and BATTLE HUD is
-- GLEAMING, the card (src/Moves.lua) is drawn in place of Crystal's message
-- box, list and TYPE/ box, at the bottom right of the 160x144 screen (or
-- the wide one's), the tab's line as a band across its top.  Every other phase, BATTLE HUD CRYSTAL,
-- the 3D battle (the voxel mod's draw, src/Hud3d.lua) and a capture screen
-- go to Crystal's own draw.  An error is logged once and Crystal's box
-- comes back for the session.
local here = (...):gsub("Flat$", "")
local Moves = require(here .. "Moves")
local Patch = require(here .. "Patch")

local Flat = {}

Flat.MARGIN = 5
Flat.BOTTOM = 0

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
  return w - Flat.MARGIN - Moves.W, 144 - Flat.BOTTOM - Moves.compactHeight(4)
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

-- ------------------------------------------------------------ the HP cards

-- gpicart (2026-12-09): the HP boxes as cards on the flat screen too.  The
-- cards are narrower there (W2D), the enemy's at the top left over
-- Crystal's HUD rows 0-3, the player's at the right over rows 7-11, both
-- off the Pokemon's pictures (gpicart 2026-12-09, tried with Onix and
-- Lugia).  The enemy's stat tags go under its card; the player's in the
-- empty left of Crystal's menu box, while the menu is up (anywhere else
-- they would cover a picture).
Flat.W2D = 92
Flat.MARGIN_2D = 2

-- Where the cards and tags go on a screen `ox` columns wider than 160.
function Flat.hudLayout(ox)
  local Cards = require(here .. "Cards")
  local w = (20 + (ox or 0)) * 8
  local m = Flat.MARGIN_2D
  -- The player's card just over the move box (whose top is Flat.at's).
  local _, boxY = Flat.at(ox)
  local playerY = boxY - 2 - Cards.PLAYER_H
  return {
    enemy = { x = m, y = Cards.BADGE_RISE },
    player = { x = w - m - Flat.W2D, y = playerY },
    enemyTags = { x = m + 4, y = Cards.BADGE_RISE + Cards.ENEMY_H + 3 },
    -- Inside the message box left of the menu (Crystal's MENU_BOX_X 8).
    -- Room for three rows of one pill.
    playerTags = { x = 10, y = 101, maxW = 52, limit = 3 },
  }
end

-- Draws `side`'s card (and its tags) on the flat screen; answers whether
-- anything was drawn.
function Flat.drawHud(kit, state, side, others, context)
  local Cards = require(here .. "Cards")
  local Hud3d = require(here .. "Hud3d")
  local L = Flat.hudLayout(state.hudOx or 0)
  local o = others and others() or {}
  local at = L[side]
  local list = Cards.withWidth(Flat.W2D, Hud3d.list, kit, state, side, at.x, at.y)
  if not list then return false end
  local T = L[side .. "Tags"]
  -- The player's go with the menu box (Flat.drawPlayerTags), drawn after.
  local tags = side == "enemy" and Hud3d.tagList(kit, state, side, o.comforts, T.x, T.y, T.maxW) or nil
  local Font = require("src.render.Font")
  local wasBattle = Font.useBattleExtra(true)
  local ok, err = pcall(function()
    kit.Draw.list(list, context(kit, state))
    if tags then kit.Draw.list(tags) end
  end)
  Font.useBattleExtra(wasBattle)
  if not ok then error(err, 0) end
  Flat.hudDrawn = (Flat.hudDrawn or 0) + 1
  return true
end

-- Whether the player's tags have their room: the battle menu up (not a
-- Contest's, whose menu box is wider).
function Flat.playerTagsShown(state)
  return state.phase == "menu" and not state.contest and state:bottomUIVisible() == true
end

-- The player's tags in the menu box's empty left, after Crystal's bottom
-- is drawn; answers whether any were.
function Flat.drawPlayerTags(kit, state, others)
  if not Flat.playerTagsShown(state) then return false end
  local T = Flat.hudLayout(state.hudOx or 0).playerTags
  local o = others and others() or {}
  local tags = require(here .. "Hud3d").tagList(kit, state, "player", o.comforts, T.x, T.y, T.maxW, T.limit)
  if not tags then return false end
  kit.Draw.list(tags)
  Flat.tagsDrawn = (Flat.tagsDrawn or 0) + 1
  return true
end

-- Whether the flat screen's cards stand in for Crystal's HP boxes now.
function Flat.hudWanted(state)
  local ok, mode = pcall(function() return state:bgMode() end)
  return not (ok and mode == "voxel")
end

-- Wraps drawEnemyHud and drawPlayerHud.  Nothing of Crystal's box is drawn
-- while a card is; when there is no card (the HUD hidden, cleared) Crystal's
-- own draw runs, as it would.
function Flat.installHud(kit, on, log, others, context)
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if not (okB and type(BattleState) == "table" and type(BattleState.drawEnemyHud) == "function"
      and type(BattleState.drawPlayerHud) == "function") then
    return false
  end
  Flat.hudInstalled, Flat.hudFailed = true, false
  for _, side in ipairs({ "enemy", "player" }) do
    local name = side == "enemy" and "drawEnemyHud" or "drawPlayerHud"
    Patch.wrap(BattleState, name, "gleaming_battle.flatHud", function(original, self, ...)
      if Flat.hudFailed or not on() or not Flat.hudWanted(self) then return original(self, ...) end
      local ok, drawn = pcall(Flat.drawHud, kit, self, side, others, context)
      if ok then
        love.graphics.setColor(1, 1, 1, 1)
        if drawn then return end
        return original(self, ...)
      end
      Flat.hudFailed = true
      if log then log("flat screen cards off for this session, Crystal's HUD instead: %s", tostring(drawn)) end
      return original(self, ...)
    end)
  end
  return true
end

-- Wraps the battle screen's drawBottom.  Returns whether it is in place.
function Flat.install(kit, on, log, others, context)
  local okB, BattleState = pcall(require, "src.ui.gen2.BattleState")
  if not (okB and type(BattleState) == "table" and type(BattleState.drawBottom) == "function") then
    return false
  end
  Flat.installed, Flat.failed = true, false
  Patch.wrap(BattleState, "drawBottom", "gleaming_battle.flat", function(original, self, ox, ...)
    if Flat.failed or not on() then return original(self, ox, ...) end
    if not Flat.wants(self) then
      local r = original(self, ox, ...)
      if Flat.hudInstalled and not Flat.hudFailed and Flat.hudWanted(self) then
        local ok, err = pcall(Flat.drawPlayerTags, kit, self, others)
        love.graphics.setColor(1, 1, 1, 1)
        if not ok then
          Flat.hudFailed = true
          if log then log("flat screen cards off for this session, Crystal's HUD instead: %s", tostring(err)) end
        end
      end
      return r
    end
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
