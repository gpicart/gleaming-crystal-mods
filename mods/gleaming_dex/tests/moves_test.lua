-- Gleaming Dex PR 4 (docs/dev/dex-dexnav-box-plan.md): the Moves tab's
-- lists (src/Moves.lua), its view and draw list, its keys, and the option,
-- search and Unown screens (src/MenuView.lua) and their dispatch.
--
-- gleaming_ui's kit is a small fake here (tests/FakeKit.lua).  The real kit,
-- Crystal's data and the real screens are the driver's
-- (tests/drivers/moves.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_dex.tests.FakeKit")
local Moves = require("mods.gleaming_dex.src.Moves")
local Entry = require("mods.gleaming_dex.src.Entry")
local EntryView = require("mods.gleaming_dex.src.EntryView")
local MenuView = require("mods.gleaming_dex.src.MenuView")
local Screen = require("mods.gleaming_dex.src.Screen")
local Patch = require("mods.gleaming_dex.src.Patch")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function onScreen(list)
  return find(list, function(d) return d.x and (d.x < 0 or d.x >= 160 or d.y < 0 or d.y >= 144) end) == nil
end

-- ------------------------------------------------------------ the lists

local DATA = {
  moves = {
    TACKLE = { name = "TACKLE", type = "NORMAL", power = 35 },
    GROWL = { name = "GROWL", type = "NORMAL", power = 0 },
    VINE_WHIP = { name = "VINE WHIP", type = "GRASS", power = 45 },
    BITE = { name = "BITE", type = "DARK", power = 60 },
    CUT = { name = "CUT", type = "NORMAL", power = 50 },
    TOXIC = { name = "TOXIC", type = "POISON", power = 0 },
    SIGNAL_BEAM = { name = "SIGNAL BEAM", type = "BUG", power = 75 },
    DRAGON_CLAW = { name = "DRAGON CLAW", type = "DRAGON", power = 80 },
  },
  items = {
    TM_TOXIC = { name = "TM06", teaches = "TOXIC", tmNumber = 6 },
    HM_CUT = { name = "HM01", teaches = "CUT", tmNumber = 51 },
    TM_DRAGON_CLAW = { name = "TM51", teaches = "DRAGON_CLAW" },
    POTION = { name = "POTION" },
  },
}
local DEF = {
  levelMoves = {}, tmhm = { "CUT", "SIGNAL_BEAM", "DRAGON_CLAW", "TOXIC", "TOXIC" },
}
for i = 1, 13 do
  DEF.levelMoves[i] = { level = i * 3, move = ({ "TACKLE", "GROWL", "VINE_WHIP", "BITE" })[(i - 1) % 4 + 1] }
end

do
  local level = Moves.level(DEF, DATA, {})
  T.eq(#level .. " " .. level[1].label .. " " .. level[1].name, "13 Lv3 Tackle", "the level-up list, mixed case")
  T.eq(level[1].category .. "/" .. level[2].category .. "/" .. level[3].category .. "/" .. level[4].category,
    "physical/status/special/special", "Crystal's categories by type; Dark is special")
  local split = Moves.level(DEF, DATA, { categoryOf = function(id) return id == "BITE" and "physical" or nil end })
  T.eq(split[4].category, "physical", "Gleaming Split's category when it answers")
  local tm = Moves.machines(DEF, DATA, {})
  local labels = {}
  for _, m in ipairs(tm) do labels[#labels + 1] = m.label end
  T.eq(table.concat(labels, ","), "TM06,TM51,HM01,Tutor", "TMs by number, HMs after, tutor last, once each")
  local rows, first, pages, page = Moves.page(Moves.level(DEF, DATA, {}), 1)
  T.eq(#rows .. "/" .. first .. "/" .. pages .. "/" .. page, "2/12/2/1", "the second page")
  T.eq(select(4, Moves.page(Moves.level(DEF, DATA, {}), 2)), 0, "A past the last page wraps")
  T.eq(#Moves.machines({}, DATA, {}), 0, "no TMs")
end

-- ------------------------------------------------------------ the view and draw list

local POKEMON = { BULBASAUR = DEF }
DEF.name = "BULBASAUR"
local DEX = { newOrder = { "BULBASAUR" }, entries = { BULBASAUR = { dex = 1, kind = "SEED", height = 204,
  weight = 150 } } }
local function menuOf(extra)
  local m = { dex = DEX, pokemon = POKEMON, rows = { { species = "BULBASAUR", seen = true, caught = true } },
    index = 1, scroll = 0, view = "gleaming_moves", save = { pokedex = {} }, mode = function() return "NEW" end }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local opts = { width = kit.SmallFont.width, data = DATA }

do
  local v = Entry.view(menuOf(), opts)
  T.eq(v.page .. "/" .. v.moveList .. "/" .. #v.moves .. "/" .. v.moveCount .. "/" .. v.movePages,
    "moves/level/11/13/2", "Moves: the level-up list, eleven of thirteen")
  local tm = Entry.view(menuOf({ gleamingMoveList = "tm" }), opts)
  T.eq(tm.moveList .. "/" .. tm.moveCount, "tm/4", "SELECT: the TMs")
  local list = EntryView.moves(kit, v)
  T.check(find(list, function(d) return d.small == "Lv3" end) ~= nil, "a level")
  T.check(find(list, function(d) return d.small == "Tackle" end) ~= nil, "a name")
  T.check(find(list, function(d) return d.small == "Phys" end) ~= nil, "a category")
  T.check(find(list, function(d) return d.small == "Level 1-11/13" end) ~= nil, "which rows")
  T.check(find(list, function(d) return d.small == EntryView.LABELS.more .. "  " .. EntryView.LABELS.toTm end) ~= nil,
    "A More and SEL TMs")
  T.check(onScreen(list), "Moves: nothing off the screen")
  local tmList = EntryView.moves(kit, tm)
  T.check(find(tmList, function(d) return d.small == "HM01" end) ~= nil, "an HM's number")
  T.check(find(tmList, function(d) return d.small == EntryView.LABELS.toLevel end) ~= nil, "SEL Level")
  local none = EntryView.moves(kit, Entry.view(menuOf({ pokemon = { BULBASAUR = { name = "B" } } }), opts))
  T.check(find(none, function(d) return d.small == EntryView.LABELS.noLevel end) ~= nil, "no moves")
end

do
  local pressed = {}
  local input = { wasPressed = function(_, b) return pressed[b] == true end }
  local m = menuOf({ game = { input = input, save = {} }, view = "gleaming_bio" })
  local function press(b)
    pressed = { [b] = true }
    Screen.update(m)
    pressed = {}
  end
  press("right")
  T.eq(m.view, "gleaming_moves", "right from Bio: Moves")
  press("a")
  T.eq(m.gleamingMovePage, 1, "A: the next page")
  press("select")
  T.eq(m.gleamingMoveList .. "/" .. m.gleamingMovePage, "tm/0", "SELECT: the TMs from their first page")
  press("select")
  T.eq(m.gleamingMoveList, "level", "SELECT again: the level-up list")
  press("right")
  T.eq(m.view, "area", "right: Area")
end

-- ------------------------------------------------------------ the other screens

do
  local menu = {
    optionIndex = 2, mode = function() return "OLD" end,
    optionRows = function()
      return { { mode = "NEW" }, { mode = "OLD" }, { mode = "A-Z" }, { mode = "UNOWN", unown = true } }
    end,
  }
  local v = MenuView.optionView(menu)
  T.eq(#v.rows .. "/" .. v.rows[2].label .. "/" .. tostring(v.rows[2].current) .. "/" .. tostring(v.rows[4].current),
    "4/National order/true/false", "the options, National in use")
  local list = MenuView.option(kit, v)
  T.check(find(list, function(d) return d.pill == MenuView.LABELS.current end) ~= nil, "In use")
  T.check(find(list, function(d) return d.small and d.small:find("^Listed in the national") end) ~= nil,
    "the picked one's line")
  T.check(onScreen(list), "option: nothing off the screen")
  menu.optionRows = function() return { { mode = "NEW" }, { mode = "OLD" }, { mode = "A-Z" } } end
  T.eq(#MenuView.optionView(menu).rows, 3, "no Unown row before the Unown dex")
end

do
  local v = MenuView.searchView({ searchType = { 3, 0 }, searchIndex = 3, searchMessage = "x" },
    { "NORMAL", "FIRE", "WATER" })
  T.eq(tostring(v.types[1]) .. "/" .. tostring(v.types[2]) .. "/" .. v.index .. "/" .. tostring(v.message),
    "WATER/nil/3/true", "the search: Water, any, on Search, no match")
  local list = MenuView.search(kit, v)
  T.check(find(list, function(d) return d.pill == "WATER" end) ~= nil, "the type's pill")
  T.check(find(list, function(d) return d.small == MenuView.LABELS.any end) ~= nil, "Any")
  T.check(find(list, function(d) return d.small and d.small:find("^None of") end) ~= nil, "no match: the line")
  T.check(onScreen(list), "search: nothing off the screen")
end

do
  local words = { A = "ANGRY", G = "GIVE" }
  local v = MenuView.unownView({ unownIndex = 1 }, { "A", "G" }, function(l) return words[l] end)
  T.eq(v.letter .. "/" .. v.word .. "/" .. v.count .. "/" .. tostring(v.caught.A), "G/Give/2/true",
    "the Unown dex: G, Give")
  local list = MenuView.unown(kit, v)
  T.check(find(list, function(d) return d.call == "unown" and d.letter == "G" end) ~= nil, "the letter's picture")
  T.check(find(list, function(d) return d.small == "Z" end) ~= nil, "all 26 letters")
  T.check(onScreen(list), "Unown: nothing off the screen")
  local none = MenuView.unownView({ unownIndex = 0 }, {}, function() return nil end)
  T.eq(none.letter, nil, "none caught")
  T.check(find(MenuView.unown(kit, none), function(d) return d.small == MenuView.LABELS.noneCaught end) ~= nil,
    "none caught: the line")
end

-- ------------------------------------------------------------ the dispatch

do
  local PokedexMenu = setmetatable({}, { __index = require("src.ui.gen2.PokedexMenu") })
  local engine = 0
  PokedexMenu.drawPanel = function() engine = engine + 1 end
  PokedexMenu.update = function() end
  local saved = { Screen.drawOption, Screen.drawSearch, Screen.drawUnown, Screen.drawMoves }
  local drew = {}
  Screen.drawOption = function() drew[#drew + 1] = "option" end
  Screen.drawSearch = function() drew[#drew + 1] = "search" end
  Screen.drawUnown = function() drew[#drew + 1] = "unown" end
  Screen.drawMoves = function() drew[#drew + 1] = "moves" end
  local on = true
  Screen.install(Patch, PokedexMenu, kit, function() return on end)
  local m = setmetatable({}, { __index = PokedexMenu })
  for _, v in ipairs({ "option", "search", "unown", "gleaming_moves" }) do
    m.view = v
    m:drawPanel()
  end
  T.eq(table.concat(drew, ",") .. "/" .. engine, "option,search,unown,moves/0", "the four are the mod's")
  on = false
  m.view = "gleaming_moves"
  m:drawPanel()
  T.eq(engine .. "/" .. m.view, "1/entry", "CRYSTAL on Moves: the engine's entry")
  Screen.drawOption, Screen.drawSearch, Screen.drawUnown, Screen.drawMoves = saved[1], saved[2], saved[3], saved[4]
end

-- Gleaming Unlocks: without the MOVE CHIP the level-up list stops at the
-- party's highest level; with it (or without that mod) it is whole.
do
  local has = function(id) return id ~= "MOVE_CHIP" end
  local o = { width = kit.SmallFont.width, data = DATA, has = has, partyLevel = 10 }
  local v = Entry.view(menuOf(), o)
  T.eq(v.moveCount .. "/" .. tostring(v.moveCap), "3/10", "no MOVE CHIP: Lv3, Lv6 and Lv9 up to Lv10")
  local foot = find(EntryView.moves(kit, v), function(d) return d.small and d.small:find("to Lv10") end)
  T.check(foot ~= nil, "the foot says up to which level")
  local tm = Entry.view(menuOf({ gleamingMoveList = "tm" }), o)
  T.eq(tm.moveCount .. "/" .. tostring(tm.moveCap), "4/nil", "the TMs stay whole")
  o.has = function() return true end
  T.eq(Entry.view(menuOf(), o).moveCount, 13, "with the MOVE CHIP: the whole list")
end

-- Gleaming Moveset's lineMoves: the level list is the line's full list.
do
  local v = { species = "IVYSAUR" }
  local line = { { level = 1, move = "TACKLE" }, { level = 7, move = "VINE_WHIP" } }
  Entry.movesView(v, DEF, { gleamingMoveList = "level" }, { data = DATA,
    lineMoves = function(species) return species == "IVYSAUR" and line or nil end })
  T.eq(v.moveCount, 2, "lineMoves answers: its rows")
  T.eq(v.moves[2] and v.moves[2].label, "Lv7", "with the line's levels")
  Entry.movesView(v, DEF, { gleamingMoveList = "level" }, { data = DATA, lineMoves = function() return nil end })
  T.eq(v.moveCount, #DEF.levelMoves, "no answer: the species' own list")
  Entry.movesView(v, DEF, { gleamingMoveList = "tm" }, { data = DATA, lineMoves = function() return line end })
  T.eq(v.moveList, "tm", "the TM list does not read it")
end

T.finish("gleaming_dex moves")
