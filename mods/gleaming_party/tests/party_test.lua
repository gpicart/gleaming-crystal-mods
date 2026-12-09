-- Gleaming Party PR 1 (docs/dev/ui-plan.md): the party menu's view read off
-- the engine's PartyMenu, its draw list, the submenu's box, and the patches
-- (the screen drawn by the mod, no CANCEL row, Crystal's own screen back
-- with PARTY MENU CRYSTAL).
--
-- gleaming_ui's kit is a small fake here (tests/FakeKit.lua): a mod's tests
-- use only its own folder and the engine.  The real kit and the real
-- screen are the driver's (tests/drivers/party.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_party.tests.FakeKit")
local Party = require("mods.gleaming_party.src.Party")
local PartyView = require("mods.gleaming_party.src.PartyView")
local Screen = require("mods.gleaming_party.src.Screen")
local Patch = require("mods.gleaming_party.src.Patch")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end

-- ------------------------------------------------------------ names

T.eq(Party.mixedCase("THUNDERSHOCK"), "Thundershock", "a move in mixed case")
T.eq(Party.mixedCase("DOUBLE-EDGE"), "Double-Edge", "each part of a hyphenated name")
T.eq(Party.mixedCase("KING'S ROCK"), "King's Rock", "an apostrophe stays inside the word")
T.eq(Party.mixedCase("HP UP"), "HP Up", "HP stays in capitals")
T.eq(Party.mixedCase("POKé BALL"), "Poké Ball", "Poké keeps its accent")
T.eq(Party.mixedCase("Already Mixed"), "Already Mixed", "a name with lower case is left alone")

T.eq(PartyView.prompt("Choose a #MON."), "Choose a Pokémon", "#MON spelled out, no final period")
T.eq(PartyView.prompt("Use on which <PK><MN>?"), "Use on which Pokémon?", "<PK><MN> spelled out")
T.eq(PartyView.prompt("Choose a POKéMON."), "Choose a Pokémon", "POKéMON in mixed case")

-- ------------------------------------------------------------ the view

local function mon(species, extra)
  local m = { species = species, nickname = species, level = 20, hp = 40, maxHp = 50, gender = "male",
    moves = { { id = "TACKLE" }, { id = "THUNDERSHOCK" } } }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end

local ROM = {
  ChooseAMonString = "Choose a #MON.", MoveToWhereString = "Move to where?",
  UseOnWhichPKMNString = "Use on which <PK><MN>?", YouHaveNoPKMNString = "You have no #MON!",
  ["PlacePartyMonTMHMCompatibility.string_able"] = "ABLE",
  ["PlacePartyMonTMHMCompatibility.string_not_able"] = "NOT ABLE",
  EggSoonString = "It's making sounds inside. It's going to hatch soon!",
}
local function menu(party, extra)
  local m = {
    party = party, index = 1, PROMPTS = require("src.ui.gen2.PartyMenu").PROMPTS,
    prompt = "ChooseAMonString", promptIsBuiltin = true,
    pokemon = { PIKACHU = { types = { "ELECTRIC", "ELECTRIC" }, tmhm = { "THUNDERBOLT" } },
      GYARADOS = { types = { "WATER", "FLYING" }, tmhm = {} } },
    moves = { TACKLE = { name = "TACKLE" }, THUNDERSHOCK = { name = "THUNDERSHOCK" },
      THUNDERBOLT = { name = "THUNDERBOLT" } },
    items = { BERRY = { name = "BERRY" } },
  }
  m.rom = function(_, label) return ROM[label] or label end
  m.shownHpFor = function(_, _, x) return x.hp end
  m.itemResultClimbing = function() return false end
  function m:tmhmAble(x)
    if x.isEgg then return nil end
    for _, id in ipairs((self.pokemon[x.species] or {}).tmhm or {}) do
      if id == self.tmhm.move then return self:rom(Party.ABLE) end
    end
    return "NOT ABLE"
  end
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end

do
  local party = { mon("PIKACHU", { item = "BERRY", status = "psn" }),
    mon("GYARADOS", { shiny = true, gender = "female" }),
    mon("PIKACHU", { hp = 0 }), mon("TOGEPI", { isEgg = true, eggSteps = 3 }) }
  local view = Party.view(menu(party), kit)
  T.eq(#view.rows, 4, "a row per Pokemon, no CANCEL")
  T.eq(view.prompt, "Choose a #MON.", "the builtin prompt from the ROM")
  T.eq(view.rows[1].status, "PSN", "a status as its badge's key")
  T.eq(view.rows[3].status, "FNT", "no HP: FNT")
  T.check(view.rows[3].fainted, "no HP: fainted (grey)")
  T.check(view.rows[4].egg and view.rows[4].name == "Egg", "an egg's row is its name alone")
  T.eq(view.card.types[1] .. "/" .. #view.card.types, "ELECTRIC/1", "a single type listed once")
  T.eq(view.card.itemName, "Berry", "the held item in mixed case")
  T.eq(table.concat(view.card.moves, ","), "Tackle,Thundershock", "the moves in mixed case")

  local second = Party.view(menu(party, { index = 2 }), kit)
  T.check(second.card.shiny, "the shiny's card")
  T.eq(#second.card.types, 2, "two types")
  local egg = Party.view(menu(party, { index = 4 }), kit)
  T.check(egg.card.egg and egg.card.eggText[1]:find("hatch"), "the egg's card: its hatch line")

  local switching = Party.view(menu(party, { switchFrom = 2, index = 3 }), kit)
  T.eq(switching.prompt, "Move to where?", "SWITCH's prompt")
  T.eq(switching.held, 2, "SWITCH's held row")
  T.eq(Party.view(menu({}), kit).prompt, "You have no #MON!", "an empty party's prompt")
  local own = Party.view(menu(party, { prompt = "Pick one", promptIsBuiltin = false }), kit)
  T.eq(own.prompt, "Pick one", "a caller's own prompt")

  local teach = Party.view(menu({ mon("PIKACHU"), mon("GYARADOS"),
    mon("PIKACHU", { moves = { { id = "THUNDERBOLT" } } }), mon("TOGEPI", { isEgg = true }) },
    { tmhm = { move = "THUNDERBOLT" } }), kit)
  T.eq(teach.rows[1].label, "Able", "a TM: Able")
  T.eq(teach.rows[2].label, "Not able", "a TM: Not able")
  T.eq(teach.rows[3].label, "Learned", "a TM it knows: Learned")
  T.eq(teach.rows[4].label, nil, "an egg: no label")

  local result = Party.view(menu(party, { itemResult = { text = "PIKACHU's HP\nrose by 20!" } }), kit)
  T.eq(result.result and #result.result, 2, "an item's message, line by line")
  local sub = Party.view(menu(party, { submenu = { items = { { id = "STATS", label = "STATS" } }, index = 1 } }), kit)
  T.eq(sub.submenu and sub.submenu.items[1].label, "STATS", "the submenu keeps the engine's labels")
end

-- ------------------------------------------------------------ the draw list

do
  local view = {
    prompt = "Choose a #MON.", cursor = 2, held = 3,
    rows = {
      { name = "PIKACHU", hp = 40, maxHp = 50, gender = "male", status = "PSN" },
      { name = "GYARADOS", hp = 50, maxHp = 50, gender = "female" },
      { name = "AVERYLONGNICKNAME", hp = 0, maxHp = 50, status = "FNT", fainted = true },
      { name = "Egg", egg = true },
      { name = "EEVEE", hp = 50, maxHp = 50, label = "Not able" },
      { name = "SIX", hp = 1, maxHp = 50 },
      { name = "SEVEN", hp = 1, maxHp = 50 },
    },
    card = { level = 20, shiny = true, types = { "WATER", "FLYING" }, itemName = "Berry",
      moves = { "Tackle", "Bite", "Surf", "Hydro Pump", "Fifth" } },
  }
  local list, places = PartyView.layout(kit, view)
  local bar = find(list, function(d) return d.bar end)
  T.eq(bar and bar.note, "Choose a Pokémon", "the bar: the prompt at the right")
  T.eq(count(list, function(d) return d.call == "icon" end), 6, "six rows at most")
  local picked = find(list, function(d) return d.rect == kit.Palette.COL.picked end)
  T.eq(picked and picked.y, PartyView.rowY(2), "the picked row lit")
  local held = find(list, function(d) return d.outline end)
  T.eq(held and held.y, PartyView.rowY(3), "the held row outlined")
  local long = find(list, function(d) return d.small and d.small:find("^AVERY") end)
  T.check(long and long.small:find("%.%.$") and long.colour == kit.Palette.COL.grey,
    "a long name cut before the badge, a fainted one grey")
  T.eq(count(list, function(d) return d.hp end), 5, "an HP bar on every row but the egg's")
  local label = find(list, function(d) return d.badge == "Not able" end)
  T.eq(label and label.y, PartyView.rowY(5) + 10, "a TM's label in place of the HP numbers")
  T.check(find(list, function(d) return d.small == "50/50" and d.y == PartyView.rowY(5) + 11 end) == nil,
    "and no numbers there")
  T.check(places[1] and places[1].x > PartyView.NAME_X and places[1].room > 0, "the free place after a name")
  T.eq(places[4], nil, "an egg's row has no free place")
  T.check(places[1].x + places[1].room < PartyView.RIGHT - 12, "the room ends before the status badge")
  T.eq(count(list, function(d) return d.pill end), 2, "the card's two type pills")
  local water = find(list, function(d) return d.pill == "WATER" end)
  local flying = find(list, function(d) return d.pill == "FLYING" end)
  T.eq(flying.y - water.y, kit.Draw.PILL_H + PartyView.TYPE_GAP, "a second line of types 2 px under the first")
  local item = find(list, function(d) return d.small == "Berry" end)
  T.eq(item and item.y, PartyView.BAR_H + PartyView.CARD.item2, "and the held item under it")
  T.check(find(list, function(d) return d.glyph == PartyView.STAR end), "the shiny star")
  T.check(find(list, function(d) return d.small == "Lv20" end), "the level")
  T.check(find(list, function(d) return d.small == "Berry" end), "the held item")
  T.check(find(list, function(d) return d.small == "Hydro Pump" end)
    and not find(list, function(d) return d.small == "Fifth" end), "four moves at most")
  T.check(find(list, function(d) return d.call == "pic" end), "the picture")

  local eggList = PartyView.layout(kit, { rows = {}, card = { egg = true, eggText = { "It moves", "around." } } })
  T.check(find(eggList, function(d) return d.small == "around." end)
    and not find(eggList, function(d) return d.pill end), "an egg's card: its lines, no types")
  T.eq(table.concat(PartyView.wrap(kit, "It moves around inside sometimes.", 40), "|"),
    "It moves|around|inside|sometimes.", "the egg's line wrapped to the card")
end

-- ------------------------------------------------------------ the submenu's box

do
  local b = PartyView.submenuBox({ items = { { label = "STATS" }, { label = "SWITCH" }, { label = "ITEM" },
    { label = "CANCEL" } } })
  T.eq(("%d,%d,%d,%d"):format(b.left, b.top, b.w, b.h), "11,8,9,10", "the field's: right-aligned, bottom at row 17")
  local wide = PartyView.submenuBox({ items = { { label = "SWEET SCENT" }, { label = "STATS" } } })
  T.eq(wide.left, 6, "as wide as the longest label")
  local fight = PartyView.submenuBox({ battle = true, items = {} })
  T.eq(("%d,%d"):format(fight.left, fight.top), "11,11", "the battle's where Crystal puts it")
end

-- ------------------------------------------------------------ the patches

do
  local PartyMenu = setmetatable({}, { __index = require("src.ui.gen2.PartyMenu") })
  for _, k in ipairs({ "drawPanel", "count", "isCancel" }) do PartyMenu[k] = PartyMenu[k] end
  local drawnByEngine = 0
  PartyMenu.drawPanel = function() drawnByEngine = drawnByEngine + 1 end
  local on = true
  local drew = 0
  local draw = Screen.draw
  Screen.draw = function() drew = drew + 1 end
  Screen.install(Patch, PartyMenu, kit, function() return on end)
  local m = setmetatable({ party = { {}, {}, {} }, index = 4 }, { __index = PartyMenu })
  T.eq(m:count(), 3, "GLEAMING: the party alone, no CANCEL row")
  T.eq(m:isCancel(), false, "GLEAMING: no row is CANCEL")
  m:drawPanel()
  T.eq(drew .. "/" .. drawnByEngine, "1/0", "GLEAMING: the mod draws the screen")
  T.eq(m.index, 3, "the cursor left on CANCEL comes back to the last Pokemon")
  local empty = setmetatable({ party = {}, index = 1 }, { __index = PartyMenu })
  T.eq(empty:count() .. "/" .. tostring(empty:isCancel()), "1/true", "an empty party: A leaves")
  on = false
  T.eq(m:count(), 4, "CRYSTAL: the CANCEL row is back")
  m:drawPanel()
  T.eq(drew .. "/" .. drawnByEngine, "1/1", "CRYSTAL: Crystal's screen")
  on = true
  Screen.draw = function() error("boom") end
  m:drawPanel()
  T.eq(drawnByEngine, 2, "an error falls back to Crystal's screen")
  T.eq(Screen.install(Patch, PartyMenu, kit, function() return on end), nil, "installing twice stacks nothing")
  Screen.draw = draw
end

do

  local rows = Screen.mixedItems({ { id = "STATS", label = "STATS" }, { id = "CUT", label = "CUT", fieldMove = true } })
  T.eq(rows[1].label .. "/" .. rows[2].label .. "/" .. tostring(rows[2].fieldMove), "Stats/Cut/true",
    "the submenu in mixed case")
end

T.finish("gleaming_party")
