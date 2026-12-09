-- The cards in the 3D battle of Gmarc's Gen 2 Voxel Mod
-- (gmarcs_gen2_voxel_mod; docs/dev/ui-plan.md, decision 1).
--
-- The voxel mod draws the battle's HUD in its lib/GoldBattleHud.lua: it
-- captures Crystal's enemy HUD, player HUD and bottom (the menu, the
-- messages, the move box) on canvases of their own and lays them on glass
-- panels over the 3D picture.  This mod replaces that module's `draw` with
-- one that
--   1. calls the mod's own draw while the battle screen says its status
--      HUD is hidden, so the mod draws its bottom and glass as always and
--      no HP box or panel of its own;
--   2. draws the two cards (src/Cards.lua) at the mod's own scale, on the
--      frame the mod's layout answered.
-- With BATTLE HUD CRYSTAL, before the battle screen has its HUD, or after
-- an error in this mod's drawing (logged once), the mod's own draw stands.
-- The flat screen is never touched: Crystal's HUD stays there.
local Cards = require((...):gsub("Hud3d$", "Cards"))

local Hud3d = {}

Hud3d.VOXEL_ID = "gmarcs_gen2_voxel_mod"

local function hidden() return false end

-- What a card shows of `side`'s Pokemon, read from the battle screen the
-- way its own HUD reads it (the HP and status one step behind the engine,
-- the level the experience bar has reached).
function Hud3d.mon(kit, state, side)
  local mon = state:activeMon(side)
  if not mon then return nil end
  local LevelDisplay = require("src.ui.LevelDisplay")
  local hp = state:hudHp(mon, side)
  local raw = state:hudStatus(mon, side)
  local okTag, label = pcall(state.statusTag, state, mon, side)
  local m = {
    name = (side == "enemy" and state.enemyHudName) and state:enemyHudName(mon) or state:name(mon),
    level = mon.level, gender = mon.gender, shiny = mon.shiny and true or false,
    status = Cards.statusKey(kit, raw, hp, okTag and label or nil),
    pixels = state:hudHpPixels(mon, side), hp = hp,
    maxHp = mon.maxHp or (mon.stats and mon.stats.hp) or 0,
    showLevel = LevelDisplay.visible(mon, "battle." .. side, state.game),
  }
  if side == "enemy" then
    m.caught = state:caughtMarkerVisible()
  else
    local BattleHud = require("src.ui.gen2.BattleHud")
    m.level = state.shownLevel or mon.level
    m.exp = (state.shownExp or 0) / BattleHud.EXP_LENGTH_PX
  end
  return m
end

-- The list for `side` with its card's top left at (x, y): the Pokemon's
-- card, the trainer's balls, or nothing.
function Hud3d.list(kit, state, side, x, y)
  if state.captureScreen or not state:statusHUDVisible() then return nil end
  local shown
  if side == "enemy" then shown = state.showEnemyHud else shown = state.showPlayerHud end
  if shown and not state:hudCleared(side) then
    local m = Hud3d.mon(kit, state, side)
    if m then return (side == "enemy" and Cards.enemy or Cards.player)(kit, m, x, y) end
  end
  if state.ballRows and state.ballRows[side] then
    -- The player's balls sit where the bottom of the card would.
    local by = side == "player" and y + Cards.PLAYER_H - Cards.BALLS_H or y
    return Cards.balls(kit, side, x, by)
  end
  return nil
end

-- The `call` entries of a card's list, drawn by the battle's own font and
-- ball tiles.
function Hud3d.context(kit, state)
  local Chrome = require("src.ui.gen2.Chrome")
  local navy = kit.Palette.COL.outline
  return {
    text = function(d)
      local G = love.graphics
      G.push()
      G.translate(d.x, d.y)
      Chrome.printThrough(d.text, 0, 0, { navy, navy, navy, d.ink }, false, true)
      G.pop()
    end,
    balls = function(d)
      local battle = state.battle
      local party = battle and (d.side == "enemy" and battle.enemyParty or battle.party)
      if state.hud and state.hud.drawBallRow then state.hud:drawBallRow(party, d.x / 8, d.y / 8, 1) end
    end,
  }
end

-- The frame's device pixels per GB pixel, as the voxel mod's draw has it.
local function dpiOf()
  local ok, field = pcall(require, "src.render.Playfield")
  if ok and type(field) == "table" and type(field.pixelScale) == "function" and type(field.ratio) == "function" then
    return field.ratio()
  end
  return 1
end

-- The cards over a frame the mod's layout answered (`r`: x, y, w, h in
-- device pixels and the whole `scale`).
function Hud3d.drawCards(kit, state, e, r, capture)
  local s = r.scale
  if not (s and s > 0) then return end
  local L = Cards.layout(math.floor(r.w / s), math.floor(r.h / s))
  local cx, cy = Cards.CAPTURE_X, Cards.CAPTURE_Y
  local Font = require("src.render.Font")
  local ctx = Hud3d.context(kit, state)
  local layers = {}
  for _, side in ipairs({ "enemy", "player" }) do
    local list = Hud3d.list(kit, state, side, cx, cy)
    if list then
      layers[side] = capture(e, "gleamingBattle." .. side, function()
        local wasBattle = Font.useBattleExtra(true)
        local ok, err = pcall(kit.Draw.list, list, ctx)
        Font.useBattleExtra(wasBattle)
        if not ok then error(err, 0) end
      end)
    end
  end
  Hud3d.drawn = (Hud3d.drawn or 0) + ((layers.enemy and 1 or 0) + (layers.player and 1 or 0))
  local dpi = dpiOf()
  local G = love.graphics
  G.push("all")
  G.scale(1 / dpi, 1 / dpi)
  G.setShader()
  G.setColor(1, 1, 1, 1)
  G.setBlendMode("alpha", "premultiplied")
  for _, side in ipairs({ "enemy", "player" }) do
    local canvas = layers[side]
    if canvas then
      local at = L[side]
      G.draw(canvas, r.x + (at.x - cx) * s, r.y + (at.y - cy) * s, 0, s, s)
    end
  end
  G.pop()
end

-- The replacement of GoldBattleHud.draw(state, e, shot, w, h, capture).
function Hud3d.draw(kit, modDraw, state, e, shot, w, h, capture)
  local own = rawget(state, "statusHUDVisible")
  state.statusHUDVisible = hidden
  local ok, r = pcall(modDraw, state, e, shot, w, h, capture)
  state.statusHUDVisible = own
  if not ok then error(r, 0) end
  if type(r) == "table" then Hud3d.drawCards(kit, state, e, r, capture) end
  return r
end

-- Replaces the voxel mod's HUD draw.  `V` is its library (exports.lib),
-- `on()` whether BATTLE HUD is GLEAMING, `log(fmt, ...)` the mod's log.
-- Returns whether it is in place.
function Hud3d.install(V, kit, on, log)
  if type(V) ~= "table" or type(V.require) ~= "function" then return false, "the voxel mod has no library" end
  local okH, H = pcall(V.require, "GoldBattleHud")
  if not (okH and type(H) == "table" and type(H.draw) == "function" and type(H.layout) == "function") then
    return false, "the voxel mod's HUD is not where it was (lib/GoldBattleHud.lua)"
  end
  if H.gleamingBattle then return true end
  H.gleamingBattle = true
  local modDraw = H.draw
  local failed = false
  H.draw = function(state, e, shot, w, h, capture)
    if failed or not on() then return modDraw(state, e, shot, w, h, capture) end
    local good, result = pcall(Hud3d.draw, kit, modDraw, state, e, shot, w, h, capture)
    if good then return result end
    failed = true
    state.statusHUDVisible = rawget(state, "statusHUDVisible") == hidden and nil or rawget(state, "statusHUDVisible")
    if log then log("battle cards off for this session, the voxel mod's HUD instead: %s", tostring(result)) end
    return modDraw(state, e, shot, w, h, capture)
  end
  return true
end

return Hud3d
