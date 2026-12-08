-- Gleaming EVs' rows in the debug menu (src/Debug.lua), against a small fake
-- of gleaming_debug's API (a mod's tests never use another mod's folder):
-- the EVs tab, a Pokemon's six EVs, the spreads, Clear, the party editor's
-- "Stat exp" row given as "EVs", and the yield battles.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Evs = require("mods.gleaming_evs.src.Evs")
local Yields = require("mods.gleaming_evs.src.Yields")
local Debug = require("mods.gleaming_evs.src.Debug")

-- ------------------------------------------------------------ pure

T.eq(Debug.totalText(Evs, { hp = 252, attack = 60 }), "312/510", "the total")
do
  local s = Debug.setOne(Evs, { hp = 252, attack = 252 }, "speed", 252)
  T.eq(s.speed, 252, "the stat changed is kept first")
  T.eq(Evs.total(s), 510, "and the rest cut to 510")
  T.eq(s.hp, 252, "HP before Attack in the order")
  T.eq(s.attack, 6, "Attack gives way")
  T.eq(Debug.setOne(Evs, nil, "defense", 300).defense, 252, "252 a stat")
end
do
  local s = Debug.spread(Evs, Debug.SPREADS[2])
  T.eq(s.specialAttack .. "/" .. s.speed .. "/" .. s.hp, "252/252/6", "Sp. Atk + Speed and 6 HP")
  T.eq(Evs.total(s), 510, "a spread is 510")
  for _, entry in ipairs(Debug.SPREADS) do
    T.eq(Evs.total(Debug.spread(Evs, entry)), 510, entry.label .. " is 510")
  end
end
T.eq(Debug.yieldText({ attack = 2, speed = 1 }), "2 Atk 1 Spe", "a yield as text")
T.eq(Debug.yieldText({}), "", "no yield")

local data = { pokemon = {
  GEODUDE = { name = "GEODUDE", dex = 74 }, GOLEM = { name = "GOLEM", dex = 76 },
  ONIX = { name = "ONIX", dex = 95 }, PIKACHU = { name = "PIKACHU", dex = 25 },
  growthRates = {},
} }
do
  local g = Debug.givers(Yields, data, "defense")
  local names = {}
  for i, e in ipairs(g) do names[i] = e.name end
  T.eq(table.concat(names, ","), "Golem,Geodude,Onix", "Defense: the most first (Golem 3), then the Pokedex's order")
  T.eq(g[1].text, "3 Def", "with the whole yield")
  T.eq(#Debug.givers(Yields, data, "speed"), 1, "Speed: Pikachu alone")
end

-- ------------------------------------------------------------ the pages

local api = { pages = {}, lists = {}, numbers = {}, battles = {}, monRows = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.number(opts) api.numbers[#api.numbers + 1] = opts return opts end
function api.battle(opts) api.battles[#api.battles + 1] = opts return true end
function api.monRow(row) api.monRows[row.replaces] = row return row end

local sets, touched, said = 0, 0, nil
local function get(mon) return Evs.copy(mon.statExp) end
local function set(mon, evs, first)
  sets = sets + 1
  mon.statExp = Evs.legal(evs, first)
  return Evs.copy(mon.statExp)
end
local mon = { species = "GEODUDE", level = 20, statExp = { hp = 4, attack = 0, defense = 10, speed = 0,
  specialAttack = 0, specialDefense = 0 } }
local egg = { species = "PIKACHU", level = 5, isEgg = true, statExp = Evs.zero() }
local game = { data = data, save = { party = { mon, egg } } }
local function ctx()
  return { game = game, touch = function() touched = touched + 1 end, say = function(t) said = t end }
end

Debug.register(api, { Evs = Evs, Yields = Yields, get = get, set = set })
local page = api.pages.gleaming_evs
T.eq(page and page.title, "EVs", "the EVs tab")
local rows = page.rows(ctx())
T.eq(rows[1].label .. "|" .. rows[2].label, "Party EVs|Fight a yield", "two rows")

-- The party editor's row.
local given = api.monRows["Stat exp"]
T.eq(given and given.label, "EVs", "Stat exp becomes EVs")
T.eq(given.value(mon, ctx()), "14/510", "with the total")

rows[1].action(ctx())
local party = api.lists[#api.lists]
local prows = party.rows()
T.eq(#prows, 1, "the egg is left out")
T.eq(prows[1].label .. "|" .. prows[1].value, "Geodude  20|14/510", "a Pokemon and its total")

prows[1].action(ctx())
local page2 = api.lists[#api.lists]
T.eq(page2.title, "Geodude EVs", "its page")
local mrows = page2.rows()
local labels = {}
for i, r in ipairs(mrows) do labels[i] = r.label end
T.eq(table.concat(labels, ","),
  "HP,Attack,Defense,Sp. Atk,Sp. Def,Speed,Total,Attack + Speed,Sp. Atk + Speed,HP + Defense,HP + Sp. Def,Clear",
  "six EVs, the total, four spreads, Clear")
T.eq(mrows[3].value, "10", "Defense 10")

mrows[4].action(ctx())
local num = api.numbers[#api.numbers]
T.eq(num.max, 252, "a stat goes to 252")
num.onSet(200, ctx())
T.eq(mon.statExp.specialAttack, 200, "Sp. Atk set")
T.eq(touched, 1, "the save is backed up first")
T.eq(said, "Sp. Atk 200, total 214/510", "and the note says the total")

page2.rows()[8].action(ctx())
T.eq(mon.statExp.attack .. "/" .. mon.statExp.speed .. "/" .. mon.statExp.hp, "252/252/6", "Attack + Speed maxed")
T.eq(mon.statExp.specialAttack, 0, "the rest cleared")

page2.rows()[12].action(ctx())
T.eq(Evs.total(mon.statExp), 0, "Clear")
T.eq(said, "EVs 0", "says so")

given.action(mon, ctx())
T.eq(api.lists[#api.lists].title, "Geodude EVs", "the editor's row opens the same page")

-- Fight a yield.
rows[2].action(ctx())
local fight = api.lists[#api.lists]
T.eq(#fight.tabs, 6, "a tab a stat")
local def = fight.rows(3)
T.eq(def[1].label .. "|" .. def[1].value, "Golem|3 Def", "the Defense tab")
fight.onPick(def[2], ctx())
local b = api.battles[#api.battles]
T.eq(b.wild.species .. "/" .. b.wild.level, "GEODUDE/2", "a level 2 Geodude")
T.eq(b.keepParty, true, "the party keeps its EVs")
api.battle = function() return nil, "no party" end
fight.onPick(def[1], ctx())
T.eq(said, "Cannot fight: no party", "a refused battle says why")

-- Without monRow (an older debug menu) the tab is still there.
local old = { pages = {} }
function old.addPage(p) old.pages[p.id] = p return p end
Debug.register(old, { Evs = Evs, Yields = Yields, get = get, set = set })
T.eq(old.pages.gleaming_evs ~= nil, true, "the tab without monRow")

T.finish("gleaming_evs debug")
