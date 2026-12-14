-- Gleaming Natures' rows in the debug menu (src/Debug.lua), against a small
-- fake of gleaming_debug's API (a mod's tests never use another mod's
-- folder): the party editor's Nature row, the picker (one tab per stat
-- raised, the nature it has in green, None), the Natures tab, clearing the
-- party and the lead's trade.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Natures = require("mods.gleaming_natures.src.Natures")
local Debug = require("mods.gleaming_natures.src.Debug")

-- ------------------------------------------------------------ pure

T.eq(Debug.effectText(Natures, "Adamant"), "+Atk -SpA", "a nature's effect, short")
T.eq(Debug.effectText(Natures, "Serious"), "neutral", "a neutral one")
T.eq(table.concat(Debug.tabs(Natures), ","), "+Atk,+Def,+Spe,+SpA,+SpD", "one tab per stat raised")
do
  local rows = Debug.pickRows(Natures, 3, "Jolly")
  T.eq(#rows, 6, "a tab: the five natures of its row, then None")
  T.eq(rows[1].label .. "," .. rows[4].label .. "," .. rows[6].label, "Timid,Jolly,None", "in the grid's order")
  T.check(rows[4].colour == Debug.GREEN and rows[1].colour == nil, "the one it has in green")
  T.check(Debug.pickRows(Natures, 1, nil)[6].colour == Debug.GREEN, "None in green when it has none")
  local dvs = Natures.write({ attack = 3 }, 0, 3)
  T.check(Debug.clear(Natures, { dvs = dvs }) and not Natures.has(dvs) and dvs.attack == 3,
    "clear takes the keys off, the DVs stay")
  T.check(not Debug.clear(Natures, { dvs = dvs }), "clearing one with none says so")
end

-- ------------------------------------------------------------ the fakes

local api = { pages = {}, lists = {}, monAdds = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.monRow(row) api.monAdds[#api.monAdds + 1] = row return row end

local said, touched, refreshed = nil, 0, 0
local game = { data = { pokemon = { PIKACHU = { name = "PIKACHU" }, EEVEE = { name = "EEVEE" } } },
  save = { party = {} } }
local function ctx()
  return { game = game, say = function(t) said = t end, touch = function() touched = touched + 1 end }
end

local exports = {
  set = function(mon, name)
    local up, down = Natures.indexes(name)
    Natures.write(mon.dvs, up, down)
    refreshed = refreshed + 1
    return name
  end,
}
local traded = {}
local deps = { Natures = Natures, exports = exports,
  refresh = function() refreshed = refreshed + 1 end,
  trade = function(mon, _, keep)
    traded[#traded + 1] = keep
    local back = { species = mon.species, level = mon.level, dvs = { attack = 1 } }
    Natures.write(back.dvs, keep and Natures.read(mon.dvs) or 2, keep and select(2, Natures.read(mon.dvs)) or 2)
    return back
  end }

local pika = { species = "PIKACHU", level = 25, dvs = Natures.write({ attack = 9 }, Natures.indexes("Timid")) }
local eevee = { species = "EEVEE", level = 5, dvs = { attack = 2 } }
game.save.party = { pika, eevee }

Debug.register(api, deps)

-- ------------------------------------------------------------ the party editor's row

local row = api.monAdds[1]
T.check(row and row.after == "Held item" and row.label == "Nature", "a Nature row after Held item")
T.eq(row.value(pika), "Timid", "its value is the nature")
T.eq(row.value(eevee), "-", "a Pokemon with none shows a dash")
T.check(not Natures.has(eevee.dvs), "showing it writes none")

row.action(pika, ctx())
local picker = api.lists[#api.lists]
T.eq(picker.title, "Pikachu nature", "A opens the picker")
T.eq(picker.tab, 3, "on the tab of the stat it raises (Speed)")
local rows = picker.rows(1)
T.eq(rows[4].label, "Adamant", "a tab's rows")
rows[4].action(ctx())
T.eq(Natures.name(pika.dvs), "Adamant", "A sets it")
T.eq(said, "Nature Adamant", "and says so")
T.check(touched >= 1, "the save is guarded before the change")
picker.rows(1)[6].action(ctx())
T.check(not Natures.has(pika.dvs), "None takes it off")
T.check(said:find("sum") ~= nil, "and says the next save gives the sum's")

-- ------------------------------------------------------------ the Natures tab

local page = api.pages.gleaming_natures
T.check(page and page.title == "Natures", "a Natures tab on the Mods page")
local tabRows = page.rows(ctx())
T.eq(tabRows[1].label .. "|" .. tabRows[1].value, "Party natures|2 Pok\xc3\xa9mon", "party natures")
tabRows[1].action(ctx())
local partyRows = api.lists[#api.lists].rows()
T.eq(#partyRows, 2, "one row per Pokemon")
exports.set(pika, "Bold")
T.eq(api.lists[#api.lists].rows()[1].value, "Bold +Def -Atk", "with its nature and effect")

exports.set(eevee, "Quiet")
tabRows[2].action(ctx())
T.check(not Natures.has(pika.dvs) and not Natures.has(eevee.dvs), "Clear the party takes every nature off")
T.eq(said, "2 cleared: the next save gives the sum's", "and counts them")

exports.set(pika, "Rash")
tabRows[3].action(ctx())
T.check(traded[1] == true, "Trade the lead goes with the mod")
T.eq(Natures.name(game.save.party[1].dvs), "Rash", "the lead is the Pokemon that came back")
T.eq(said, "Sent Rash, came back Rash", "and says both")
tabRows[4].action(ctx())
T.check(traded[2] == false, "the second one goes without it")
T.eq(said, "Sent Rash, came back Serious", "and says what came back")

game.save.party = {}
page.rows(ctx())[3].action(ctx())
T.eq(said, "No party", "no party, nothing to trade")

T.finish("gleaming_natures debug")
