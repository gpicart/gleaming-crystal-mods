-- Gleaming Battle: the battle menu as coloured buttons in 3D, and SELECT's
-- item chip (Gleaming Comforts' LAST ITEM) left of them.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_battle.tests.FakeKit")
local Buttons = require("mods.gleaming_battle.src.Buttons")
local Cards = require("mods.gleaming_battle.src.Cards")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end

do
  local labels = Buttons.labels({ "FIGHT", "\239\188\176", "PACK", "RUN" }, false)
  T.eq(table.concat(labels, ","), "Fight,Pok\195\169mon,Pack,Run", "mixed case, PKMN written out")
  local contest = Buttons.labels({ "FIGHT", "PKMN", "PARKBALL\195\15120", "RUN" }, true)
  T.eq(contest[3], "Ball\195\15120", "the Contest's balls, short enough for a button")
end

do
  local list = Buttons.list(kit, { "Fight", "Pok\195\169mon", "Pack", "Run" }, 2, 64, 98)
  local b = {}
  for _, d in ipairs(list) do if d.button then b[d.button] = d end end
  T.eq(b[1].x .. "," .. b[1].y, "64,98", "Fight at the top left")
  T.eq(b[2].x .. "," .. b[2].y, (64 + Buttons.W + Buttons.GAP) .. ",98", "Pokemon to its right")
  T.eq(b[3].y, 98 + Buttons.H + Buttons.GAP, "Pack under Fight")
  T.eq(b[4].x .. "," .. b[4].y, b[2].x .. "," .. b[3].y, "Run at the bottom right")
  T.eq(b[1].rect[1], Buttons.COL[1][1], "each its own colour")
  local gold = find(list, function(d) return d.picked end)
  T.eq(gold and gold.picked, 2, "a gold outline round the picked one")
  local label = find(list, function(d) return d.label == "Fight" end)
  T.check(label.call == "text" and label.x > b[1].x and label.x + 40 <= b[1].x + Buttons.W,
    "the label in the game's font, centred on its button")
  T.eq(Buttons.ALL_W .. "x" .. Buttons.ALL_H, "124x42", "the four take 124x42")
  local L = Cards.layout(192, 144)
  T.eq(L.buttons.x + Buttons.ALL_W, 192 - Cards.MARGIN, "at the frame's right margin")
  T.eq(L.buttons.y + Buttons.ALL_H, 144 - Cards.MARGIN, "and its bottom one")
  T.check(L.player.y + Cards.PLAYER_H < L.buttons.y, "under the player's card")
end

do
  local game = { save = { inventory = { POTION = 3 } }, data = { items = { POTION = { name = "POTION" } } } }
  local on = true
  local comforts = { lastItemOn = function() return on end, lastBattleItem = function() return "POTION" end }
  local hint = Buttons.quickHint(comforts, game)
  T.eq(hint and (hint.name .. hint.count), "Potion3", "the item SELECT repeats, in mixed case, and how many")
  on = false
  T.eq(Buttons.quickHint(comforts, game), nil, "LAST ITEM off: no chip")
  on = true
  game.save.inventory.POTION = 0
  T.eq(Buttons.quickHint(comforts, game), nil, "none left: no chip")
  T.eq(Buttons.quickHint(nil, game), nil, "no Gleaming Comforts: no chip")
  T.eq(Buttons.quickHint({ lastItemOn = function() return true end, lastBattleItem = function() return nil end },
    game), nil, "nothing used yet: no chip")
  local list, w = Buttons.quickChip(kit, { name = "Potion", count = 3 }, 10, 20)
  T.check(find(list, function(d) return d.key end) ~= nil, "the navy key cap")
  T.eq(find(list, function(d) return d.small == "SELECT" end).y, 22, "SELECT on it")
  T.eq(find(list, function(d) return d.count end).count, 3, "the count")
  T.eq(find(list, function(d) return d.name end).y, 32, "the name under them")
  T.eq(w, Buttons.quickWidth(kit, { name = "Potion", count = 3 }), "its width")
  local _, wide = Buttons.quickChip(kit, { name = "Potion", count = 3 }, 10, 20, w + 12)
  T.eq(wide, w + 12, "widened to line up with START's chip")
  local _, narrow = Buttons.quickChip(kit, { name = "Potion", count = 3 }, 10, 20, 4)
  T.eq(narrow, w, "never narrower than its text")
end

-- The flat screen's: wider and lower, across the bottom under the chips.
do
  local list = Buttons.list(kit, { "Fight", "Pok\195\169mon", "Pack", "Run" }, 1, 4, 109, 74, 16, 2)
  local b = {}
  for _, d in ipairs(list) do if d.button then b[d.button] = d end end
  T.eq(b[2].x, 4 + 74 + 2, "74 wide, 2 apart")
  T.eq(b[4].y + 16, 109 + 16 + 2 + 16, "16 high")
  T.check(b[4].y + 16 <= 144, "on the 144 px screen")
  local Flat = require("mods.gleaming_battle.src.Flat")
  T.check(Flat.CHIPS_Y >= 96, "the chips' row under the player's card (it ends at 94)")
  local line, w = Buttons.quickLine(kit, { name = "Potion", count = 3 }, 6, 97)
  T.eq(find(line, function(d) return d.line end).w, w, "SELECT's chip on one line")
  T.check(find(line, function(d) return d.name == "Potion" end) ~= nil, "with the name")
  local _, lw = Buttons.quickLine(kit, { name = "Potion", count = 3 }, 6, 97, w + 10)
  T.eq(lw, w + 10, "widened to START's chip's width")
end

T.finish("gleaming_battle buttons")
