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
local Info = require(here .. "Info")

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
-- Lugia).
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
  }
end

-- Draws `side`'s card on the flat screen; answers whether
-- anything was drawn.
function Flat.drawHud(kit, state, side, _, context)
  local Cards = require(here .. "Cards")
  local Hud3d = require(here .. "Hud3d")
  local L = Flat.hudLayout(state.hudOx or 0)
  local at = L[side]
  local list = Cards.withWidth(Flat.W2D, Hud3d.list, kit, state, side, at.x, at.y)
  if not list then return false end
  local Font = require("src.render.Font")
  local wasBattle = Font.useBattleExtra(true)
  local ok, err = pcall(kit.Draw.list, list, context(kit, state))
  Font.useBattleExtra(wasBattle)
  if not ok then error(err, 0) end
  Flat.hudDrawn = (Flat.hudDrawn or 0) + 1
  return true
end

-- ------------------------------------------------------------ INFO

-- The panel (src/Info.lua) over the battle's top, the weather in Crystal's
-- own message box under it.
function Flat.drawInfo(kit, state, ox, _, context)
  local Chrome = require("src.ui.gen2.Chrome")
  local Hud3d = require(here .. "Hud3d")
  local w = (20 + ox) * 8
  local model = Info.model(state, function(side)
    local m = Hud3d.mon(kit, state, side)
    return m and m.name
  end)
  local G = love.graphics
  G.setColor(1, 1, 1, 1)
  G.rectangle("fill", 0, 0, w, 96)
  local Font = require("src.render.Font")
  local wasBattle = Font.useBattleExtra(true)
  local ok, err = pcall(function()
    kit.Draw.list(Info.panel(kit, model, 4, 3, w - 8), context(kit, state))
    G.setColor(1, 1, 1, 1)
    Chrome.paletteBox(0, 12, 20 + ox, 6, state:textboxPalette())
    Chrome.box(0, 12, 20 + ox, 6)
    for i, line in ipairs(model.lines) do
      Chrome.printThrough(line, 1, 14 + (i - 1) * 2, Chrome.DEFAULT_BOX_PALETTE)
    end
    kit.Draw.list(Info.back(kit, {}, w - 10, 132))
  end)
  Font.useBattleExtra(wasBattle)
  if not ok then error(err, 0) end
  Flat.infoDrawn = (Flat.infoDrawn or 0) + 1
end

-- Whether the menu is up with no message on the flat screen (not a
-- Contest's): the coloured buttons stand in for Crystal's boxes.
function Flat.buttonsWanted(state)
  if state.phase ~= "menu" or state.contest or state.captureScreen or Info.isOpen(state) then return false end
  if state.message ~= nil and state.message ~= "" then return false end
  return state:bottomUIVisible() == true and Flat.hudWanted(state)
end

-- The four buttons across the bottom, 16 px high, under a row for the
-- chips (SELECT's item at the left, START's at the right) that keeps them
-- off the player's card.
Flat.BUTTON_H, Flat.BUTTON_GAP, Flat.CHIPS_Y = 16, 2, 97
function Flat.drawButtons(kit, state, ox, others, context)
  local Buttons = require(here .. "Buttons")
  local w = (20 + ox) * 8
  local bw = math.floor((w - 8 - Buttons.GAP) / 2)
  local G = love.graphics
  G.setColor(1, 1, 1, 1)
  G.rectangle("fill", 0, 96, w, 48)
  local Font = require("src.render.Font")
  local wasBattle = Font.useBattleExtra(true)
  local ok, err = pcall(function()
    local labels = Buttons.labels(state:menuLabels(), state.contest)
    local by = Flat.CHIPS_Y + Info.CHIP_H + 2
    kit.Draw.list(Buttons.list(kit, labels, state.menuIndex, 4, by, bw, Flat.BUTTON_H, Flat.BUTTON_GAP),
      context(kit, state))
    if Info.chipShown(state) then
      kit.Draw.list(Info.chip(kit, w - 6 - Info.chipWidth(kit), Flat.CHIPS_Y))
      Flat.chipDrawn = (Flat.chipDrawn or 0) + 1
    end
    local o = others and others() or {}
    local hint = Buttons.quickHint(o.comforts, state.game)
    if hint then
      kit.Draw.list((Buttons.quickLine(kit, hint, 6, Flat.CHIPS_Y)))
      Flat.quickDrawn = (Flat.quickDrawn or 0) + 1
    end
  end)
  Font.useBattleExtra(wasBattle)
  if not ok then error(err, 0) end
  Flat.buttonsDrawn = (Flat.buttonsDrawn or 0) + 1
end

-- The "START Info" chip on the menu box's top edge, at its right.
function Flat.drawChip(kit, _, ox)
  local w = (20 + ox) * 8
  kit.Draw.list(Info.chip(kit, w - 10 - Info.chipWidth(kit), 96 - 5))
  Flat.chipDrawn = (Flat.chipDrawn or 0) + 1
end

-- Whether the flat screen's cards stand in for Crystal's HP boxes now.
function Flat.hudWanted(state)
  local ok, mode = pcall(function() return state:bgMode() end)
  return not (ok and mode == "voxel")
end

-- The weather square on the flat screen (gpicart 2026-12-15: as in 3D),
-- hanging under the foe's card at its right end, at the battle menu only
-- (Hud3d.weather).  Between the two Pokemon's pictures: the foe's starts
-- at x 96, the player's ends at x 64.  Drawn before the card, which covers
-- its top edge.
function Flat.weatherAt(ox)
  local Cards = require(here .. "Cards")
  local Weather = require(here .. "Weather")
  local L = Flat.hudLayout(ox)
  return L.enemy.x + Flat.W2D - Weather.CHIP - 2, L.enemy.y + Cards.ENEMY_H - 1
end

function Flat.drawWeather(kit, state, context)
  local Hud3d = require(here .. "Hud3d")
  local weather = Hud3d.weather(state)
  if not weather then return false end
  local x, y = Flat.weatherAt(state.hudOx or 0)
  local list = require(here .. "Weather").chip(kit, weather, x, y)
  if not list then return false end
  kit.Draw.list(list, context(kit, state))
  Flat.weatherDrawn = (Flat.weatherDrawn or 0) + 1
  return true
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
      if side == "enemy" and not Flat.weatherFailed then
        local okW, err = pcall(Flat.drawWeather, kit, self, context)
        if not okW then
          Flat.weatherFailed = true
          if log then log("flat screen weather square off: %s", tostring(err)) end
        end
      end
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
    if Info.isOpen(self) and Flat.hudWanted(self) then
      local ok, err = pcall(Flat.drawInfo, kit, self, ox or 0, others, context)
      love.graphics.setColor(1, 1, 1, 1)
      if ok then return end
      Flat.failed = true
      if log then log("INFO panel off for this session: %s", tostring(err)) end
      return original(self, ox, ...)
    end
    if Flat.buttonsWanted(self) then
      local ok, err = pcall(Flat.drawButtons, kit, self, ox or 0, others, context)
      love.graphics.setColor(1, 1, 1, 1)
      if ok then return end
      Flat.failed = true
      if log then log("menu buttons off for this session, Crystal's menu instead: %s", tostring(err)) end
      return original(self, ox, ...)
    end
    if not Flat.wants(self) then
      local r = original(self, ox, ...)
      if Flat.hudWanted(self) and Info.chipShown(self) then
        local ok, err = pcall(Flat.drawChip, kit, self, ox or 0)
        love.graphics.setColor(1, 1, 1, 1)
        if not ok then
          Flat.failed = true
          if log then log("INFO chip off for this session: %s", tostring(err)) end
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
