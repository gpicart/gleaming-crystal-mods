-- The battle screen's wave-2 comforts, drawn in Crystal's own tiles and font
-- where Crystal leaves the screen empty:
--
--   * EFFECTIVENESS: a mark in the move list's last column (col 18) beside
--     each move (▲ super effective, ▼ not very, × no effect), and the
--     multiplier of the move under the cursor in MoveInfoBox's free corner
--     (1,11), beside its PP.
--   * STAT TAGS: the foe's changes under its HUD (rows 4-5, two a row), the
--     player's in the FIGHT menu's left box (rows 13-16, one a row), which
--     Crystal leaves blank.  The move list covers that box, so the player's
--     tags show on the FIGHT menu only.
--
-- Crystal's font has ▼ but no ▲: the up mark is its ▼ drawn upside down, so
-- both are the same tile.
--
-- Each is drawn by wrapping the screen's own draw step (BattleState's
-- drawEnemyHud, drawBottom, drawMoveInfoBox), so the tiles land where the
-- screen puts its own in every layout, the wide one included.
local Chrome = require("src.ui.gen2.Chrome")
local Effectiveness = require((...):gsub("BattleMarks$", "Effectiveness"))
local StatTags = require((...):gsub("BattleMarks$", "StatTags"))

local BattleMarks = {}

local DOWN = "\u{25BC}"
local CROSS = "\xc3\x97"

-- One mark tile at (tx, ty): "up", "down" or "none".
function BattleMarks.drawMark(kind, tx, ty, palette)
  if kind == "down" then
    Chrome.printThrough(DOWN, tx, ty, palette)
  elseif kind == "none" then
    Chrome.printThrough(CROSS, tx, ty, palette)
  elseif kind == "up" then
    local G = love.graphics
    G.push()
    G.translate(0, (2 * ty + 1) * 8)
    G.scale(1, -1)
    Chrome.printThrough(DOWN, tx, ty, palette)
    G.pop()
  end
end

-- "ATK▲2" from (tx, ty): five tiles.
function BattleMarks.drawTag(tag, tx, ty, palette)
  local label, kind, size = StatTags.parts(tag)
  Chrome.printThrough(label, tx, ty, palette)
  BattleMarks.drawMark(kind, tx + #label, ty, palette)
  Chrome.printThrough(size, tx + #label + 1, ty, palette)
end

local function fighters(screen)
  local battle = screen.battle
  if not (battle and battle.stages and battle.matchupsAgainst) then return nil end
  local user = screen:activeMon("player")
  local foe = screen:activeMon("enemy")
  if not (user and foe) or screen.tutorial then return nil end
  return battle, user, foe
end

-- What the move list shows: { [row] = multiplier or nil }.
function BattleMarks.moveRows(screen)
  local battle, user, foe = fighters(screen)
  if not battle then return {} end
  local rows = {}
  for i, move in ipairs(screen:playerMoves() or {}) do
    rows[i] = Effectiveness.of(battle, user, foe, move)
  end
  return rows
end

-- `on(key)` reads a row of the mod's options at draw time;
-- `elsewhere(screen)`, when given, says another mod draws the move box now
-- (Gleaming Battle's card, with the marks on it): no marks in Crystal's;
-- `cards(screen)` says it draws the HP boxes as cards with the stat tags
-- on them: no tags of Crystal's.
function BattleMarks.install(Patch, on, elsewhere, cards)
  local function mine(screen) return not (elsewhere and elsewhere(screen)) end
  local function tags(screen) return on("statTags") and not (cards and cards(screen)) end
  local BattleState = require("src.ui.gen2.BattleState")
  local TAG = "gleaming_comforts.battle"

  -- The foe's tags, under its HUD, while its HUD is up.
  Patch.wrap(BattleState, "drawEnemyHud", TAG, function(original, self, ...)
    local result = original(self, ...)
    if tags(self) and not self.captureScreen and self:statusHUDVisible() and self.showEnemyHud
        and not self:hudCleared("enemy") then
      local battle = fighters(self)
      if battle then
        local ink = self:bgAttrColors(1, 0)
        for i, tag in ipairs(StatTags.list(battle.stages.enemy, 4)) do
          BattleMarks.drawTag(tag, 1 + ((i - 1) % 2) * 6, 4 + math.floor((i - 1) / 2), ink)
        end
      end
    end
    return result
  end)

  -- The move list's marks, and the player's tags on the FIGHT menu.
  Patch.wrap(BattleState, "drawBottom", TAG, function(original, self, ox, ...)
    local result = original(self, ox, ...)
    if not self:bottomUIVisible() or self.captureScreen then return result end
    local palette = Chrome.DEFAULT_BOX_PALETTE
    if self.phase == "moves" and on("effectiveness") and mine(self) then
      for i, multiplier in pairs(BattleMarks.moveRows(self)) do
        BattleMarks.drawMark(Effectiveness.mark(multiplier), 18, 13 + (i - 1), palette)
      end
    elseif self.phase == "menu" and tags(self) and not self.contest
        and #(self:messageLines() or {}) == 0 then
      local battle = fighters(self)
      if battle then
        for i, tag in ipairs(StatTags.list(battle.stages.player, 4)) do
          BattleMarks.drawTag(tag, 1, 12 + i, palette)
        end
      end
    end
    return result
  end)

  -- The multiplier of the move under the cursor, beside its PP.
  Patch.wrap(BattleState, "drawMoveInfoBox", TAG, function(original, self, move, ...)
    local result = original(self, move, ...)
    if not (move and on("effectiveness") and mine(self)) then return result end
    local battle, user, foe = fighters(self)
    if not battle or battle:moveDisabled(battle.player, move.id) then return result end
    local label = Effectiveness.label(Effectiveness.of(battle, user, foe, move))
    if label then Chrome.printThrough(label, 1, 11, Chrome.DEFAULT_BOX_PALETTE) end
    return result
  end)
end

return BattleMarks
