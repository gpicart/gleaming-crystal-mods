-- Gleaming Battle PR 4 (docs/dev/ui-plan.md): the level-up box as a card.
-- The rows from the stats before and after, the two pages, and the card's
-- draw list.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_battle.tests.FakeKit")
local LevelUp = require("mods.gleaming_battle.src.LevelUp")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end

local mon = { maxHp = 40, stats = { hp = 40, attack = 23, defense = 19, specialAttack = 23, specialDefense = 20,
  speed = 24 } }
local old = { hp = 38, attack = 22, defense = 18, specialAttack = 22, specialDefense = 19, speed = 23 }

do
  local s = LevelUp.statsOf(mon)
  T.eq(s.hp, 40, "the HP is the max HP")
  local rows = LevelUp.rows(old, s)
  T.eq(#rows, 6, "six rows, the HP first")
  T.eq(rows[1].label, "HP", "HP")
  T.eq(rows[6].label, "Speed", "Speed last")
  T.eq(rows[1].gain, 2, "HP +2")
  T.eq(rows[2].old .. ">" .. rows[2].new, "22>23", "Attack was 22, now 23")
end

do
  local before = setmetatable({}, { __mode = "k" })
  before[mon] = old
  local box = LevelUp.boxFor(mon, before)
  T.eq(box.page, "diff", "stats from before the award: the gains first")
  T.eq(LevelUp.press(box), "totals", "A turns to the new stats")
  T.eq(box.page, "totals", "on the totals page")
  T.eq(LevelUp.press(box), "close", "A again closes it")
  T.eq(LevelUp.boxFor(mon, {}).page, "totals", "nothing from before: the new stats alone")
end

do
  local before = { [mon] = old }
  local box = LevelUp.boxFor(mon, before)
  local list = LevelUp.card(kit, box, "Cyndaquil", 72, 4)
  T.check(find(list, function(d) return d.name == "Cyndaquil" end) ~= nil, "the name on the bar")
  local gain = find(list, function(d) return d.gain == 2 end)
  T.check(gain ~= nil and gain.small == "+2", "the gain as +2")
  T.eq(gain.colour, LevelUp.GAIN, "in green")
  T.check(find(list, function(d) return d.old == 38 end) ~= nil, "beside the stat as it was")
  T.check(find(list, function(d) return d.new end) == nil, "no new stat on the first page")
  LevelUp.press(box)
  list = LevelUp.card(kit, box, "Cyndaquil", 72, 4)
  T.check(find(list, function(d) return d.new == 40 end) ~= nil, "the new HP on the second")
  T.check(find(list, function(d) return d.gain end) == nil, "and no gains")
  T.check(4 + LevelUp.height() <= 72, "it ends over the player's card (at 72)")
  local zero = LevelUp.card(kit, { rows = LevelUp.rows(mon.stats, LevelUp.statsOf(mon)), page = "diff" }, "X", 0, 0)
  T.eq(find(zero, function(d) return d.gain == 0 end).colour, kit.Palette.COL.grey, "+0 in grey")
end

T.finish("gleaming_battle levelup")
