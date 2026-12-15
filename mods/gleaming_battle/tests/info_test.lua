-- Gleaming Battle PR 3 (docs/dev/ui-plan.md): the INFO panel on START at
-- the battle menu.  The model read from the engine's Gen 2 battle tables,
-- the panel's draw lists, the arrows by a card's name, and START opening
-- the panel through the public hook (the battle screen's update wrapped to
-- close it).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_battle.tests.FakeKit")
local Info = require("mods.gleaming_battle.src.Info")
local Cards = require("mods.gleaming_battle.src.Cards")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end

-- ------------------------------------------------------------ the model

do
  local tags = Info.tags({ attack = 2, defense = 0, speed = -1, evasion = 1 })
  T.eq(#tags, 3, "only the changed stats")
  T.eq(tags[1].label .. tags[1].stage, "Atk2", "in Crystal's order, Attack first")
  T.eq(tags[2].label .. tags[2].stage, "Spd-1", "then Speed")
  T.eq(tags[3].label, "Eva", "Evasion last")
  T.eq(#Info.tags(nil), 0, "no stages, no tags")
  local up, down = Info.marks({ attack = 2, speed = -1 })
  T.check(up and down, "both arrows for a stat up and one down")
  up, down = Info.marks({ defense = 1 })
  T.check(up and not down, "only the up arrow")
  up, down = Info.marks({})
  T.check(not up and not down, "none with no change")
end

do
  local battle = {
    enemy = { volatile = { confuseCount = 2, leechSeed = true, perish = 2, substitute = 0 } },
    player = { volatile = {} },
    screens = { enemy = {}, player = { reflect = 3, lightScreen = 0, safeguard = 5 } },
    spikes = { enemy = true, player = false },
  }
  local foe = Info.effects(battle, "enemy")
  local texts = {}
  for _, e in ipairs(foe) do texts[#texts + 1] = e.text end
  T.eq(table.concat(texts, ","), "Confused,Leech Seed,Perish 2,Spikes",
    "the foe's effects in order, Perish with its count, an empty Substitute left out, its side's Spikes")
  local mine = Info.effects(battle, "player")
  texts = {}
  for _, e in ipairs(mine) do texts[#texts + 1] = e.text end
  T.eq(table.concat(texts, ","), "Reflect 3,Safeguard 5", "the player's screens with their turns, a spent one left out")
  T.eq(#Info.effects({}, "enemy"), 0, "an empty battle: nothing")
end

do
  local lines = Info.weatherLines("rain", 3)
  T.eq(table.concat(lines, "|"), "Rain: 3 more|turns.", "rain, wrapped to Crystal's 18 columns")
  T.eq(table.concat(Info.weatherLines("sun", 1), "|"), "Sunlight: 1 more|turn.", "one turn: singular")
  T.eq(table.concat(Info.weatherLines("hail", 2, 20), "|"), "Hail: 2 more turns.", "on one line in a wider box")
  T.eq(table.concat(Info.weatherLines("mist", 3, 20), "|"), "MIST: 3 more turns.", "Gleaming Daily's MIST by name")
  T.eq(table.concat(Info.weatherLines(nil, 0), "|"), "No weather.", "no weather")
  for _, l in ipairs(Info.weatherLines("sandstorm", 5)) do
    T.check(#l <= 18, "every line fits the box (" .. l .. ")")
  end
  local state = { battle = {
    enemy = { species = "GEODUDE", gender = "female", volatile = {} },
    player = { species = "ONIX", volatile = {} },
    stages = { enemy = { attack = 1 }, player = {} },
    screens = { enemy = {}, player = {} }, weather = "rain", weatherTurns = 4,
  } }
  local model = Info.model(state, function(side) return side == "enemy" and "Geodude" or "Onix" end)
  T.eq(model.sides.enemy.name, "Geodude", "the names the cards use")
  T.eq(model.sides.enemy.gender, "female", "the gender")
  T.eq(#model.sides.enemy.tags, 1, "the foe's change")
  T.eq(#model.sides.player.tags, 0, "none on the player's side")
  T.eq(model.lines[1], "Rain: 4 more", "the weather's message")
end

-- ------------------------------------------------------------ draw lists

do
  local s = { name = "Lugia", gender = "male", tags = { { label = "Atk", stage = 2 } },
    effects = { { text = "Confused", colour = { 1, 2, 3 } }, { text = "Leech Seed", colour = { 1, 2, 3 } } } }
  local card = Info.card(kit, s, 4, 3, 152)
  T.check(find(card, function(d) return d.card end) ~= nil, "a card")
  local name = find(card, function(d) return d.name end)
  T.eq(name.text .. "@" .. name.x .. "," .. name.y, "Lugia@9,5", "the name on the bar, in the game's font")
  T.check(find(card, function(d) return d.gender == "male" end) ~= nil, "the gender after it")
  local tag = find(card, function(d) return d.tag == "Atk+2" end)
  T.check(tag ~= nil, "the stat change as a pill")
  local conf = find(card, function(d) return d.effect == "Confused" end)
  T.check(conf ~= nil and conf.y > tag.y, "the effects on the row under the stats")
  local none = Info.card(kit, { name = "Onix", tags = {}, effects = {} }, 4, 50, 152)
  T.check(find(none, function(d) return d.none end) ~= nil, "No stat changes when there are none")
  -- Effects past the card's width are left out rather than spilt.
  local many = {}
  for i = 1, 12 do many[i] = { text = "Effect" .. i, colour = { 1, 2, 3 } } end
  local full = Info.card(kit, { name = "X", tags = {}, effects = many }, 4, 3, 152)
  for _, d in ipairs(full) do
    if d.rect and d.y and d.y > 20 then T.check(d.x + (d.w or 0) <= 4 + 152, "every pill on the card") end
  end
  local onix = { name = "Onix", tags = {}, effects = {} }
  local panel = Info.panel(kit, { sides = { enemy = s, player = onix } }, 4, 3, 152)
  local cards = {}
  for _, d in ipairs(panel) do if d.card then cards[#cards + 1] = d end end
  T.eq(#cards, 2, "two cards")
  T.eq(cards[2].y - cards[1].y, Info.CARD_H + Info.GAP, "the player's under the foe's")
  T.eq(Info.H, 2 * Info.CARD_H + Info.GAP, "the panel's height")
  T.check(Info.H + 3 <= 96, "it fits over Crystal's message box")
end

do
  local msg = Info.message(kit, { "Rain: 3 more", "turns." }, 8, 100, 152)
  T.check(find(msg, function(d) return d.line == 2 end) ~= nil, "the message card with its lines")
  T.check(find(msg, function(d) return d.back end) ~= nil, "and START Back")
  local chip = Info.chip(kit, 90, 91)
  T.eq(find(chip, function(d) return d.chip end).w, Info.chipWidth(kit), "the chip's width")
  local wide = Info.chip(kit, 90, 91, Info.chipWidth(kit) + 9)
  T.eq(find(wide, function(d) return d.chip end).w, Info.chipWidth(kit) + 9, "widened to SELECT's chip")
  T.check(find(chip, function(d) return d.small == "START" end) ~= nil, "START on the key cap")
end

-- The arrows by a card's name.
do
  local list = Cards.enemy(kit, { name = "Lugia", level = 40, up = true, down = true }, 2, 8)
  local up = find(list, function(d) return d.arrow == "up" end)
  local down = find(list, function(d) return d.arrow == "down" end)
  T.check(up ~= nil and down ~= nil, "both arrows")
  T.check(down.x > up.x, "up first, then down")
  T.check(up.x >= 2 + 5 + Cards.measure("Lugia"), "after the name")
  T.eq(find(Cards.enemy(kit, { name = "Lugia", level = 40 }, 2, 8), function(d) return d.arrow end), nil,
    "none without a change")
end

-- ------------------------------------------------------------ START

do
  -- A stand-in for the engine's battle screen class: its update counts.
  local runs = 0
  local BattleState = { update = function() runs = runs + 1 end }
  function BattleState.menuAuxiliarySafe() return true end
  function BattleState.playSfx() end
  package.loaded["src.ui.gen2.BattleState"] = BattleState
  local Patch = require("mods.gleaming_battle.src.Patch")
  local wrapped
  local hooks = { wrap = function(_, name, fn) if name == "battle.menu_auxiliary" then wrapped = fn end end }
  local on = true
  T.check(Info.install(hooks, Patch, function() return on end), "installed")
  T.check(wrapped ~= nil, "on the public battle.menu_auxiliary hook")
  local pressed = {}
  local input = { wasPressed = function(_, k) return pressed[k] == true end }
  local screen = setmetatable({ battle = {}, phase = "menu", game = { input = input } }, { __index = BattleState })
  local game = { stack = { top = function() return screen end } }
  T.check(Info.chipShown(screen), "the chip at the menu")
  T.eq(wrapped(function() return "next" end, game, { kind = "wild" }), true, "START consumed")
  T.check(Info.isOpen(screen), "the panel open")
  T.eq(Info.chipShown(screen), false, "no chip while it is open")
  BattleState.update(screen, 0)
  T.eq(runs, 0, "the menu's own update does not run while it is open")
  T.check(Info.isOpen(screen), "still open with no key")
  pressed.b = true
  BattleState.update(screen, 0)
  T.check(not Info.isOpen(screen), "B closes it")
  BattleState.update(screen, 0)
  T.eq(runs, 1, "and the menu runs again")
  pressed = {}
  on = false
  T.eq(wrapped(function() return "next" end, game, { kind = "wild" }), "next", "BATTLE HUD CRYSTAL: START left alone")
  on = true
  screen.phase = "moves"
  T.eq(wrapped(function() return "next" end, game, { kind = "wild" }), "next", "not on the menu: left alone")
  screen.phase = "menu"
  screen.gleamingInfo = true
  screen.phase = "anim"
  BattleState.update(screen, 0)
  T.check(not Info.isOpen(screen), "the menu gone: the panel closes itself")
  package.loaded["src.ui.gen2.BattleState"] = nil
end

T.finish("gleaming_battle info")
