-- Gleaming Battle: the battle's YES/NO questions as a card in 3D, over the
-- player card that hid Crystal's box.  Which questions, the labels, the
-- card's draw list and its place.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_battle.tests.FakeKit")
local YesNo = require("mods.gleaming_battle.src.YesNo")
local Cards = require("mods.gleaming_battle.src.Cards")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end

local function screen(fields)
  local s = { messageTimer = 0, bottomUIVisible = function() return true end,
    rom = function(_, key) return key:find("#1") and "YES" or "NO" end }
  for k, v in pairs(fields) do s[k] = v end
  return s
end

do
  T.eq(YesNo.asking(screen({ phase = "stop-learning", forgetChoice = 1 })).index, 1, "Stop learning: YES")
  T.eq(YesNo.asking(screen({ phase = "ask-forget", forgetChoice = 2 })).index, 2, "Delete an older move: NO")
  T.eq(YesNo.asking(screen({ phase = "ask-nickname", nicknameIndex = 1 })).index, 1, "a nickname: YES")
  T.eq(YesNo.asking(screen({ phase = "stop-learning", forgetChoice = 1, messageTimer = 48 })), nil,
    "not while the question's text holds")
  T.eq(YesNo.asking(screen({ phase = "ask-shift", shiftIndex = 1 })), nil,
    "Will you switch? stays Crystal's, at the left")
  T.eq(YesNo.asking(screen({ phase = "menu" })), nil, "nothing at the menu")
  T.eq(YesNo.asking(screen({ phase = "stop-learning", forgetChoice = 1,
    bottomUIVisible = function() return false end })), nil, "nothing with the bottom hidden")
  T.eq(YesNo.asking(screen({ phase = "stop-learning", forgetChoice = 1, captureScreen = true })), nil,
    "nothing on the catch screen")
end

do
  local labels = YesNo.labels(screen({}))
  T.eq(labels[1] .. "/" .. labels[2], "Yes/No", "the ROM's labels in mixed case")
  local list = YesNo.card(kit, labels, 2, 10, 20)
  T.check(find(list, function(d) return d.card end) ~= nil, "a card")
  local row = find(list, function(d) return d.row end)
  T.eq(row and row.row, 2, "the picked row highlighted")
  T.eq(row and row.y, 20 + 2 + YesNo.ROW_H, "on the second line")
  T.eq(find(list, function(d) return d.cursor end).cursor, 2, "the cursor on NO")
  T.eq(find(list, function(d) return d.label == 2 end).paper, kit.Palette.COL.picked, "NO on the highlight")
  T.eq(find(list, function(d) return d.label == 1 end).text, "Yes", "YES on top")
end

do
  local L = Cards.layout(160, 144)
  local at = YesNo.at(L, Cards.W, Cards.GAP)
  T.eq(at.x + YesNo.W, L.player.x + Cards.W, "right-aligned with the player card")
  T.check(at.y + YesNo.H <= L.player.y, "above it, not over it")
  T.check(at.y >= 0, "inside the frame")
end

T.finish("gleaming_battle yesno")
