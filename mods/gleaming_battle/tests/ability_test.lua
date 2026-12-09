-- Gleaming Battle with Gleaming Abilities (docs/dev/abilities-plan.md, pull
-- request 10): the ability's tab on the cards and the name on INFO's cards.
-- gleaming_abilities is faked here (its exports only): a mod's tests use
-- its own folder and the engine.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_battle.tests.FakeKit")
local Ability = require("mods.gleaming_battle.src.Ability")
local Info = require("mods.gleaming_battle.src.Info")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end

-- ------------------------------------------------------------ the tab

do
  local state = { phase = "message" }
  local names = { INTIMIDATE = "Intimidate", RUN_AWAY = "Run Away" }
  local function nameOf(id) return names[id] end
  Ability.onEvent(state, { kind = "message", text = "x", ability = "INTIMIDATE", abilitySide = "enemy" }, nameOf)
  local t = Ability.tab(state, "enemy")
  T.check(t ~= nil and t.name == "Intimidate", "an ability's line starts the tab, by its side")
  T.eq(Ability.tab(state, "player"), nil, "not on the other side")
  Ability.onEvent(state, { kind = "message", text = "ATTACK fell!" }, nameOf)
  Ability.onEvent(state, { kind = "status" }, nameOf)
  T.check(Ability.tab(state, "enemy") ~= nil, "it stays for the effect's line, and through events with no text")
  Ability.onEvent(state, { kind = "message", text = "b" }, nameOf)
  T.check(Ability.tab(state, "enemy") ~= nil, "two lines after it")
  Ability.onEvent(state, { kind = "message", text = "c" }, nameOf)
  T.eq(Ability.tab(state, "enemy"), nil, "gone after Ability.AFTER lines")

  Ability.onEvent(state, { kind = "message", text = "x", ability = "INTIMIDATE", abilitySide = "player" }, nameOf)
  Ability.onEvent(state, { kind = "move", text = "GYARADOS used BITE!" }, nameOf)
  T.eq(rawget(state, "gleamingAbilityTab"), nil, "a move's line ends it")

  Ability.onEvent(state, { kind = "message", text = "x", ability = "INTIMIDATE", abilitySide = "player" }, nameOf)
  Ability.onEvent(state, { kind = "message", text = "x", ability = "RUN_AWAY", abilitySide = "enemy" }, nameOf)
  T.eq(Ability.tab(state, "enemy").name, "Run Away", "a second ability's line takes over")
  T.eq(Ability.tab(state, "player"), nil, "and the first one's tab goes")
  state.phase = "menu"
  T.eq(Ability.tab(state, "enemy"), nil, "never at the menu")
  state.phase = "moves"
  T.eq(Ability.tab(state, "enemy"), nil, "nor in the move list")
  Ability.onEvent(state, nil, nameOf)
  Ability.onEvent(state, { kind = "message", ability = "INTIMIDATE" }, nameOf)
  T.check(true, "an event with no side or none at all is ignored")

  local list = Ability.tabList(kit, "Intimidate", 10, 30)
  local tab = find(list, function(d) return d.abilityTab end)
  T.check(tab and tab.w == Ability.tabWidth(kit, "Intimidate") and tab.h == Ability.TAB_H, "the tab's size")
  T.check(find(list, function(d) return d.small == "Intimidate" end) ~= nil, "the name in the small font")
  local ex, ey = Ability.tabAt("enemy", 4, 8, 24)
  T.check(ey > 8 + 24 - Ability.TAB_H, "the foe's hangs under its card")
  local px, py = Ability.tabAt("player", 4, 60, 32)
  T.check(py < 60 and py + Ability.TAB_H > 60, "the player's sits on its card's top edge")
  T.check(ex < 4 + 40 and px < 4 + 40, "both at the left, away from the status badge")
end

-- ------------------------------------------------------------ INFO

do
  local on = true
  local player, enemy = { species = "GYARADOS" }, { species = "SNUBBULL" }
  local ids = { [player] = "INTIMIDATE", [enemy] = "RUN_AWAY" }
  local A = {
    on = function() return on end,
    active = function(_, mon) return ids[mon] end,
    of = function(mon) return ids[mon], 1 end,
    name = function(id) return ({ INTIMIDATE = "Intimidate", RUN_AWAY = "Run Away" })[id] end,
  }
  Ability.mod = nil
  local battle = { player = player, enemy = enemy, stages = {}, screens = {} }
  T.eq(Ability.infoText(battle, "player"), nil, "no gleaming_abilities: nothing")
  Ability.mod = A
  T.eq(Ability.infoText(battle, "player"), "Intimidate", "the player's always")
  T.eq(Ability.infoText(battle, "enemy"), Ability.UNKNOWN, "the foe's unknown until shown")
  battle.gleamingAbilitySeen = setmetatable({ [enemy] = true }, { __mode = "k" })
  T.eq(Ability.infoText(battle, "enemy"), "Run Away", "the foe's once shown")
  ids[player] = nil
  T.eq(Ability.infoText(battle, "player"), nil, "a Pokemon the table lacks: nothing")
  ids[player] = "INTIMIDATE"
  on = false
  T.eq(Ability.infoText(battle, "player"), nil, "ABILITIES OFF: nothing")
  on = true

  local model = Info.model({ battle = battle }, function(side) return side end)
  T.eq(model.sides.player.ability, "Intimidate", "INFO's model has it")
  local card = Info.card(kit, model.sides.player, 4, 3, 152)
  local d = find(card, function(x) return x.ability end)
  T.check(d ~= nil and d.x + kit.SmallFont.width("Intimidate") == 4 + 152 - 6, "on the bar, at its right")
  T.check(d and d.y < 3 + 12, "inside the bar")
  battle.gleamingAbilitySeen = nil
  local unknown = Info.card(kit, Info.model({ battle = battle }).sides.enemy, 4, 3, 152)
  local u = find(unknown, function(x) return x.ability end)
  local dim = kit.Palette.COL.barNote or kit.Palette.COL.grey
  T.check(u and u.ability == Ability.UNKNOWN and u.colour == dim, "the unknown one in the dim ink")
  Ability.mod = nil
  local none = Info.card(kit, Info.model({ battle = battle }).sides.player, 4, 3, 152)
  T.eq(find(none, function(x) return x.ability end), nil, "without the mod the card is as before")
end

-- ------------------------------------------------------------ install

do
  local shownFn
  local A = { on = function() return true end, name = function(id) return id end,
    onShown = function(fn) shownFn = fn end }
  local fakeState = {}
  local advanced = 0
  function fakeState.advanceQueue(self) advanced = advanced + 1; table.remove(self.queue, 1) end
  package.loaded["src.ui.gen2.BattleState"] = fakeState
  local Patch = require("mods.gleaming_battle.src.Patch")
  T.check(Ability.install(A, Patch), "installed")
  T.check(type(shownFn) == "function", "it listens to the ability lines")
  local battle, mon = {}, {}
  shownFn(battle, mon, "INTIMIDATE")
  T.check(Ability.seen(battle, mon), "a shown ability is remembered for the battle")
  T.check(not Ability.seen({}, mon), "and only for that battle")
  local screen = setmetatable({ phase = "message",
    queue = { { kind = "message", text = "x", ability = "STATIC", abilitySide = "player" } } },
    { __index = fakeState })
  screen:advanceQueue()
  T.eq(advanced, 1, "the screen's own advance still runs")
  T.eq(Ability.tab(screen, "player").id, "STATIC", "the event read before the screen takes it")
  package.loaded["src.ui.gen2.BattleState"] = nil
  Ability.mod = nil
end

T.finish("gleaming_battle ability")
