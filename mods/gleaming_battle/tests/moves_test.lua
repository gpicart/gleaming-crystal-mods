-- Gleaming Battle PR 2 (docs/dev/ui-plan.md): the move box as a card with
-- its tab, the weather chip, their places in the voxel mod's frame, and the
-- voxel mod's own bottom hidden while the move box is open.
--
-- gleaming_ui's kit is a small fake here (tests/FakeKit.lua); so is
-- gleaming_split's exports.  The real ones are the driver's
-- (tests/drivers/cards.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_battle.tests.FakeKit")
local Cards = require("mods.gleaming_battle.src.Cards")
local Moves = require("mods.gleaming_battle.src.Moves")
local Weather = require("mods.gleaming_battle.src.Weather")
local Hud3d = require("mods.gleaming_battle.src.Hud3d")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end

-- ---------------------------------------------------------- the move box

do
  T.eq(Moves.power(40), "40", "a move's power")
  T.eq(Moves.power(0), "--", "no power: --")
  T.eq(Moves.power(1), "--", "a power the effect sets (Crystal's 1): --")
  T.eq(Moves.accuracy(95), "95", "a move's accuracy")
  T.eq(Moves.accuracy(nil), "--", "never misses: --")
end

do
  local rows = {
    { name = "TACKLE", type = "NORMAL", pp = 35, maxPp = 35 },
    { name = "EMBER", type = "FIRE", pp = 0, maxPp = 25, grey = true },
    { name = "LEER", type = "NORMAL", pp = 30, maxPp = 30 },
  }
  local mark = { rows = { "##", "##" }, inks = {} }
  local info = { type = "FIRE", category = "special", mark = mark, power = 40, accuracy = 100 }
  local list = Moves.list(kit, rows, 2, 3, info, 10, 30)
  local card = find(list, function(d) return d.card end)
  T.eq(card and (card.x .. "," .. card.y .. "," .. card.w .. "," .. card.h), "10,30,150,44", "the card is 150x44")
  local tab = find(list, function(d) return d.tab end)
  T.eq(tab and (tab.x .. "," .. tab.y), "14,19", "the tab rides 11 over the card, 4 in")
  T.check(list[1] == tab, "the tab drawn before the card, which covers its bottom")
  local glyph = find(list, function(d) return d.category end)
  T.eq(glyph and glyph.category, "special", "the category's mark on the tab")
  T.eq(glyph and glyph.x, 18, "first on the tab")
  local pill = find(list, function(d) return d.pill end)
  T.eq(pill and pill.pill, "FIRE", "the type as a pill")
  T.eq(pill and pill.x, 18 + 2 + 3, "after the mark")
  T.eq(find(list, function(d) return d.power end).power, "40", "the power")
  T.eq(find(list, function(d) return d.accuracy end).accuracy, "100", "the accuracy")
  T.eq(count(list, function(d) return d.stripe end), 3, "a type stripe on each row")
  T.eq(find(list, function(d) return d.stripe == 2 end).rect.t, "FIRE", "in the type's colour")
  local row = find(list, function(d) return d.row end)
  T.eq(row and row.row, 2, "the picked row lit")
  T.eq(row and row.y, 30 + 2 + 10, "at its own place")
  T.eq(find(list, function(d) return d.cursor end).cursor, 2, "the cursor on the picked row")
  T.eq(find(list, function(d) return d.held end).held, 3, "the held move's hollow cursor")
  local ember = find(list, function(d) return d.call == "text" and d.text == "EMBER" end)
  T.eq(ember and ember.grey, true, "a move with no PP greyed")
  T.eq(ember and ember.paper, kit.Palette.COL.picked, "on the lit row's paper")
  local pp = find(list, function(d) return d.pp == "35/35" end)
  T.eq(pp and pp.x, 10 + 150 - 5 - 5 * 4, "the PP right-aligned")

  local plain = Moves.list(kit, rows, 1, nil, { type = "NORMAL", power = 0, accuracy = nil }, 0, 20)
  T.eq(find(plain, function(d) return d.category end), nil, "no gleaming_split: no mark")
  T.eq(find(plain, function(d) return d.pill end).x, 8, "the pill first on the tab")
  T.eq(find(plain, function(d) return d.power end).power, "--", "a status move's power: --")
  T.eq(find(plain, function(d) return d.accuracy end).accuracy, "--", "never misses: --")

  local off = Moves.list(kit, rows, 1, nil, { type = "NORMAL", disabled = true }, 0, 20)
  T.check(find(off, function(d) return d.disabled end) ~= nil, "a disabled move: Disabled! on the tab")
  T.eq(find(off, function(d) return d.pill end), nil, "with no type nor power")
  T.eq(find(Moves.list(kit, rows, 1, nil, nil, 0, 20), function(d) return d.tab end), nil, "no move: no tab")
end

-- ---------------------------------------------------------- the weather chip

do
  for _, w in ipairs({ "rain", "sun", "sandstorm", "hail", "mist" }) do
    T.check(Weather.known(w), w .. " has a drawing")
    local icon = Weather.ICONS[w]
    T.eq(#icon, Weather.ICON, w .. "'s drawing is 14 rows")
    local wide = true
    for _, line in ipairs(icon) do
      if #line ~= Weather.ICON then wide = false end
      for c in line:gmatch("[^%.]") do
        if not Weather.INKS[c] then wide = false end
      end
    end
    T.check(wide, w .. "'s rows are 14 wide, every letter an ink")
  end
  T.eq(Weather.chip(kit, "fog", 0, 0), nil, "a weather with no drawing: no chip")
  local chip = Weather.chip(kit, "rain", 50, 4)
  local icon = find(chip, function(d) return d.weather end)
  T.eq(icon and (icon.x .. "," .. icon.y), "53,7", "the drawing centred in the 20 px chip")
end

-- ---------------------------------------------------------- the layout

do
  local L = Cards.layout(160, 136)
  T.eq(L.moves.x .. "," .. L.moves.y, (160 - 4 - 150) .. "," .. (136 - 44), "the move box at the bottom right")
  T.check(L.playerMoves.y + Cards.PLAYER_H + Cards.GAP <= L.moves.y - Moves.TAB_LIFT,
    "the player's card over the tab while the box is open")
  T.eq(L.weather.x, L.enemy.x + Cards.W - Cards.WEATHER_TUCK, "the weather square on the enemy card's right side")
  T.eq(L.weather.y, L.enemy.y, "level with its top")
end

-- ---------------------------------------------------------- in the voxel mod's draw

local G = { draws = {} }
for _, f in ipairs({ "push", "pop", "scale", "setShader", "setColor", "setBlendMode", "translate" }) do
  G[f] = function() end
end
function G.draw(canvas, x, y) G.draws[#G.draws + 1] = { canvas = canvas, x = x, y = y } end
love.graphics = G

package.loaded["src.battle.gen2.Mon"] = { maxPpOf = function() return 99 end }

local function screen(over)
  local s = {
    phase = "moves", showEnemyHud = true, showPlayerHud = true, ballRows = {}, moveIndex = 2,
    shownLevel = 7, shownExp = 0,
    battle = { player = {}, moveDisabled = function(_, _, id) return id == "LEER" end },
    game = { data = {
      moves = {
        TACKLE = { name = "TACKLE", type = "NORMAL", power = 35, accuracy = 95, effect = "EFFECT_NORMAL_HIT" },
        EMBER = { name = "EMBER", type = "FIRE", power = 40, accuracy = 100, effect = "EFFECT_BURN_HIT" },
        SWIFT = { name = "SWIFT", type = "NORMAL", power = 60, accuracy = 100, effect = "EFFECT_ALWAYS_HIT" },
        LEER = { name = "LEER", type = "NORMAL", power = 0, accuracy = 100 },
      },
      type_chart = { types = { "NORMAL", "FIRE" } },
    } },
    moves = { { id = "TACKLE", pp = 35, maxPp = 35 }, { id = "EMBER", pp = 25 }, { id = "SWIFT", pp = 0, maxPp = 20 },
      { id = "LEER", pp = 30, maxPp = 30 } },
    enemyMon = { species = "PIDGEY", level = 5, hp = 20, maxHp = 20 },
    playerMon = { species = "CYNDAQUIL", level = 7, hp = 12, maxHp = 25 },
  }
  local Class = {}
  Class.__index = Class
  function Class.statusHUDVisible() return true end
  function Class.bottomUIVisible() return true end
  function Class.menuLabels() return { "FIGHT", "PKMN", "PACK", "RUN" } end
  function Class:activeMon(side) return side == "enemy" and self.enemyMon or self.playerMon end
  function Class.hudHp(_, mon) return mon.hp end
  function Class.hudHpPixels(_, mon) return math.floor(48 * mon.hp / mon.maxHp) end
  function Class.hudStatus(_, mon) return mon.status end
  function Class.statusTag() return nil end
  function Class.hudCleared() return false end
  function Class.caughtMarkerVisible() return false end
  function Class.name(_, mon) return mon.species end
  function Class:playerMoves() return self.moves end
  function Class.bgMode() return "voxel" end
  for k, v in pairs(over or {}) do s[k] = v end
  return setmetatable(s, Class)
end

local split = {
  enabled = function() return true end,
  categoryOf = function(_, t) return t == "FIRE" and "special" or "physical" end,
  mark = function(c) return { c }, { c = { 1, 2, 3 } } end,
}

local comforts
local function run(s, sp)
  G.draws = {}
  local lists, seen = {}, {}
  local r = { x = 0, y = 0, w = 160, h = 136, scale = 1 }
  local function modDraw(state)
    seen.status, seen.bottom = state:statusHUDVisible(), state:bottomUIVisible()
    return r
  end
  local function capture(_, key, fn) kit.drawn = {}; fn(); lists[key] = kit.drawn[1]; return { key = key } end
  Hud3d.draw(kit, modDraw, s, {}, {}, 160, 144, capture, { split = sp, comforts = comforts })
  return lists, seen
end

do
  local s = screen()
  local lists, seen = run(s, split)
  T.eq(seen.bottom, false, "the move box open: the voxel mod's draw sees the bottom hidden")
  T.eq(s:bottomUIVisible(), true, "and the screen's own answer is back after it")
  T.eq(rawget(s, "bottomUIVisible"), nil, "with nothing left on the screen")
  local list = lists["gleamingBattle.moves"]
  T.check(list ~= nil, "the move box drawn")
  T.eq(count(list, function(d) return d.call == "text" end), 4, "four moves")
  T.eq(find(list, function(d) return d.category end).category, "special", "EMBER's category from gleaming_split")
  T.eq(find(list, function(d) return d.pill end).pill, "FIRE", "its type")
  T.eq(find(list, function(d) return d.power end).power, "40", "its power")
  T.eq(find(list, function(d) return d.pp == "25/99" end) ~= nil, true, "a move's max PP from the engine")
  T.eq(find(list, function(d) return d.call == "text" and d.text == "Swift" end).grey, true, "no PP left: grey")
  T.eq(find(list, function(d) return d.call == "text" and d.text == "Leer" end).grey, true, "disabled: grey")
  local L = Cards.layout(160, 136)
  local cx, cy = Cards.CAPTURE_X, Cards.CAPTURE_Y
  local where = {}
  for _, d in ipairs(G.draws) do where[d.canvas.key] = d end
  local box = where["gleamingBattle.moves"]
  T.eq(box.x .. "," .. box.y, (L.moves.x - cx) .. "," .. (L.moves.y - cy - Moves.TAB_LIFT), "at its place")
  local player = where["gleamingBattle.player"]
  T.eq(player.y, L.playerMoves.y - cy, "the player's card risen over the box")

  s.moveIndex = 3
  lists = run(s, split)
  T.eq(find(lists["gleamingBattle.moves"], function(d) return d.accuracy end).accuracy, "--",
    "SWIFT never misses: --")
  s.moveIndex = 4
  lists = run(s, split)
  T.check(find(lists["gleamingBattle.moves"], function(d) return d.disabled end) ~= nil, "LEER disabled: Disabled!")

  s.moveIndex = 2
  lists = run(s, nil)
  T.eq(find(lists["gleamingBattle.moves"], function(d) return d.category end), nil, "no gleaming_split: no mark")
  local off = { enabled = function() return false end, categoryOf = split.categoryOf, mark = split.mark }
  lists = run(s, off)
  T.eq(find(lists["gleamingBattle.moves"], function(d) return d.category end), nil, "SPLIT off: no mark")
end

do
  local s = screen({ phase = "menu" })
  local lists, seen = run(s, split)
  T.eq(seen.bottom, false, "at the menu the voxel mod's bottom is hidden: the coloured buttons stand in")
  T.check(lists["gleamingBattle.buttons"] ~= nil, "the buttons drawn")
  T.eq(lists["gleamingBattle.moves"], nil, "and no move box")
  s.message = "What will CYNDAQUIL do?"
  local _, withText = run(s, split)
  T.eq(withText.bottom, true, "a message at the menu: the voxel mod draws its own bottom")
  s.message = nil
  T.eq(lists["gleamingBattle.weather"], nil, "no weather: no chip")
  s.battle.weather = "rain"
  lists = run(s, split)
  local chip = lists["gleamingBattle.weather"]
  T.eq(chip and find(chip, function(d) return d.weather end).weather, "rain", "rain: the chip")
  s.battle.weather = "hail"
  lists = run(s, split)
  T.check(lists["gleamingBattle.weather"] ~= nil, "hail (Gleaming Moveset's) too")
  s.phase = "moves"
  lists = run(s, split)
  T.eq(lists["gleamingBattle.weather"], nil, "the chip only at the menu")
  local hidden = screen({ phase = "moves" })
  hidden.bottomUIVisible = function() return false end
  local _, seen2 = run(hidden, split)
  T.eq(seen2.bottom, false, "the bottom hidden by the battle itself: no move box")
end

do
  -- EFFECTIVENESS from Gleaming Comforts' exports.
  local s = screen()
  local on = true
  comforts = {
    effectivenessOn = function() return on end,
    BattleMarks = { moveRows = function() return { [1] = 20, [2] = 5, [4] = 0 } end },
    Effectiveness = {
      label = function(m) return "x" .. m end,
      mark = function(m) return m == 0 and "none" or m > 10 and "up" or m < 10 and "down" or nil end,
    },
  }
  local lists = run(s, split)
  local list = lists["gleamingBattle.moves"]
  local function effect(row)
    for _, d in ipairs(list) do
      if d.effect and d.y >= 12 + Moves.TAB_LIFT + 2 + (row - 1) * Moves.ROW_H
          and d.y < 12 + Moves.TAB_LIFT + 2 + row * Moves.ROW_H then return d.effect end
    end
    return nil
  end
  T.eq(effect(1), "up", "super effective: up")
  T.eq(effect(2), "down", "not very: down")
  T.eq(effect(3), nil, "neutral: no mark")
  T.eq(effect(4), "none", "no effect: x")
  T.eq(find(list, function(d) return d.label end).label, "x5", "the picked move's multiplier on the tab")
  on = false
  list = run(s, split)["gleamingBattle.moves"]
  T.eq(find(list, function(d) return d.effect end), nil, "EFFECTIVENESS off: no marks")
  comforts = nil
end

do
  -- The flat screen's card: the tab's line as a band across its top.
  local mark = { rows = { "####" }, inks = {} }
  local list = Moves.list(kit, { { name = "Ember", type = "FIRE", pp = 1, maxPp = 25 } }, 1, nil,
    { type = "FIRE", category = "special", mark = mark, power = 40, accuracy = 100 }, 5, 88, true)
  local card = find(list, function(d) return d.card end)
  T.eq(card.h, Moves.compactHeight(4), "the card holds the band and four 9 px rows")
  T.check(list[1] == card, "the card first, the band on it")
  local band = find(list, function(d) return d.tab end)
  T.eq(band.x .. "," .. band.y .. "," .. band.w, "5,88,150", "the band across the card's top")
  local pill = find(list, function(d) return d.pill end)
  T.eq(pill.y, 90, "the type on the band")
  T.eq(find(list, function(d) return d.power end).y, 92, "power on the band")
  T.eq(find(list, function(d) return d.row end).y, 88 + Moves.HEAD_H + 1, "the rows under the band")
  T.eq(Moves.compactHeight(4), 48, "no taller than Crystal's six-row box")
  local Flat = require("mods.gleaming_battle.src.Flat")
  local x, y = Flat.at(0)
  T.eq(x .. "," .. y, "5," .. (144 - Moves.compactHeight(4)), "the card at the bottom of the 160x144 screen")
  T.eq(Flat.at(4), 5 + 32, "and at the right of a wider bottom")
  local flat = screen()
  flat.bgMode = function() return "classic" end
  T.eq(Flat.wants(flat), true, "the flat screen's move list: the card")
  T.eq(Flat.wants(screen()), false, "the 3D battle: the voxel mod's draw")
  flat.phase = "menu"
  T.eq(Flat.wants(flat), false, "the menu: Crystal's")
end

do
  local Flat = require("mods.gleaming_battle.src.Flat")
  local flat = screen()
  flat.bgMode = function() return "classic" end
  Flat.installed, Flat.failed = true, false
  T.eq(Hud3d.drawsMoveBox(flat, function() return true end), true, "the flat screen with the box in place")
  T.eq(Hud3d.drawsMoveBox(flat, function() return false end), false, "with CRYSTAL: Crystal's")
  Flat.failed = true
  T.eq(Hud3d.drawsMoveBox(flat, function() return true end), false, "after an error: Crystal's")
  Flat.installed, Flat.failed = nil, nil
  T.eq(Hud3d.drawsMoveBox(screen(), function() return true end), false, "3D before the cards are installed")
  Hud3d.installed, Hud3d.failed = true, false
  T.eq(Hud3d.drawsMoveBox(screen(), function() return true end), true, "in 3D with GLEAMING: this mod's box")
  T.eq(Hud3d.drawsMoveBox(screen(), function() return false end), false, "with CRYSTAL: Crystal's")
  Hud3d.failed = true
  T.eq(Hud3d.drawsMoveBox(screen(), function() return true end), false, "after an error: the voxel mod's")
  Hud3d.installed, Hud3d.failed = nil, nil
end

do
  local Names = require("mods.gleaming_battle.src.Names")
  T.eq(Names.mixedCase("QUICK ATTACK"), "Quick Attack", "move names in mixed case")
  T.eq(Names.mixedCase("DOUBLE-EDGE"), "Double-Edge", "both halves of a hyphen")
  T.eq(Names.mixedCase("Already"), "Already", "a mixed-case name kept")
  local list = run(screen(), split)["gleamingBattle.moves"]
  T.check(find(list, function(d) return d.call == "text" and d.text == "Tackle" end) ~= nil, "Tackle on the card")
end

T.finish("gleaming_battle moves")
