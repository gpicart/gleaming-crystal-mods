-- Gleaming IVs' rows in the debug menu (src/Debug.lua), against a small fake
-- of gleaming_debug's API and of the mod's exports (a mod's tests never use
-- another mod's folder): the IVs tab, a Pokemon's page, All 31 / All 0, the
-- shiny mark, the gender, and the party editor's rows given as the mod's.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Debug = require("mods.gleaming_ivs.src.Debug")

-- ------------------------------------------------------------ pure

T.eq(Debug.ivsText({ hp = 1, attack = 2, defense = 3, speed = 6, specialAttack = 4, specialDefense = 5 }),
  "1/2/3/4/5/6", "the IVs in the summary's order")
T.eq(Debug.ivsText(nil), "0/0/0/0/0/0", "none")
T.eq(Debug.setOne({ hp = 31 }, "speed", 7).speed, 7, "one IV changed")
T.eq(Debug.setOne({ hp = 31 }, "speed", 7).hp, 31, "the rest kept")
T.eq(Debug.genderText("female"), "Female", "a gender as text")
T.eq(Debug.genderText("unknown"), "None", "genderless")

-- ------------------------------------------------------------ the fakes

local api = { pages = {}, lists = {}, numbers = {}, monRows = {}, monAdds = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.number(opts) api.numbers[#api.numbers + 1] = opts return opts end
function api.monRow(row)
  if row.replaces then api.monRows[row.replaces] = row else api.monAdds[#api.monAdds + 1] = row end
  return row
end

local ORDER = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }
local function copy(ivs)
  local out = {}
  for _, k in ipairs(ORDER) do out[k] = ivs and ivs[k] or 0 end
  return out
end
local ONLY = { CHANSEY = "female", PIKACHU = nil }
local ivs = {
  MAX = 31,
  get = function(mon) return copy(mon.ivs) end,
  set = function(mon, v) mon.ivs = copy(v) return copy(v) end,
  perfect = function() return copy({ hp = 31, attack = 31, defense = 31, speed = 31, specialAttack = 31,
    specialDefense = 31 }) end,
  isShiny = function(mon) return mon.mark == true end,
  setShiny = function(mon, yes) mon.mark = yes and true or false return mon.mark end,
  gender = function(mon) return mon.g end,
  setGender = function(mon, g) mon.g = ONLY[mon.species] or g return mon.g end,
  hiddenPower = function(mon) return mon.ivs.hp == 31 and "DARK" or "FIGHTING", 60 end,
}

local touched, said = 0, nil
local mon = { species = "PIKACHU", level = 20, g = "male", mark = false,
  ivs = { hp = 10, attack = 20, defense = 5, speed = 31, specialAttack = 0, specialDefense = 1 } }
local chansey = { species = "CHANSEY", level = 30, g = "female", mark = false, ivs = {} }
local egg = { species = "PIKACHU", level = 5, isEgg = true, ivs = {} }
local data = { pokemon = { PIKACHU = { name = "PIKACHU" }, CHANSEY = { name = "CHANSEY" } } }
local game = { data = data, save = { party = { mon, egg, chansey } } }
local function ctx()
  return { game = game, touch = function() touched = touched + 1 end, say = function(t) said = t end }
end

Debug.register(api, ivs)
local page = api.pages.gleaming_ivs
T.eq(page and page.title, "IVs", "the IVs tab")
local rows = page.rows(ctx())
T.eq(rows[1].label .. "|" .. rows[1].value, "Party IVs|3 Pok\xc3\xa9mon", "one row")

-- The party editor's rows.
local dvRow = api.monRows["DVs"]
T.eq(dvRow and dvRow.label, "IVs", "DVs becomes IVs")
T.eq(dvRow.value(mon, ctx()), "10/20/5/0/1/31", "with the six IVs")
local shinyRow = api.monRows["Shiny"]
T.eq(shinyRow and shinyRow.value(mon, ctx()), "Off", "Shiny reads the mark")
shinyRow.action(mon, ctx())
T.eq(mon.mark, true, "and sets it")
T.eq(mon.ivs.attack, 20, "the IVs stay")
T.eq(said, "Shiny on: the IVs stay", "says so")
T.eq(touched, 1, "the save is backed up first")
T.eq(shinyRow.value(mon, ctx()), "On", "On now")
local genderRow = api.monAdds[1]
T.eq(genderRow and genderRow.after .. "|" .. genderRow.label, "Shiny|Gender", "a Gender row after Shiny")
T.eq(genderRow.value(mon, ctx()), "Male", "the gender")
genderRow.action(mon, ctx())
T.eq(mon.g .. "|" .. said, "female|Gender: Female", "A turns it round")
genderRow.action(chansey, ctx())
T.eq(chansey.g .. "|" .. said, "female|Its species is only female", "an all-female species says so")

-- The IVs tab.
rows[1].action(ctx())
local party = api.lists[#api.lists]
local prows = party.rows()
T.eq(#prows, 2, "the egg is left out")
T.eq(prows[1].label .. "|" .. prows[1].value, "Pikachu  20|10/20/5/0/1/31", "a Pokemon and its IVs")

prows[1].action(ctx())
local mpage = api.lists[#api.lists]
T.eq(mpage.title, "Pikachu IVs", "its page")
local mrows = mpage.rows()
local labels = {}
for i, r in ipairs(mrows) do labels[i] = r.label end
T.eq(table.concat(labels, ","),
  "HP,Attack,Defense,Sp. Atk,Sp. Def,Speed,Hidden Power,Shiny,Gender,All 31,All 0",
  "six IVs, Hidden Power, Shiny, Gender, All 31, All 0")
T.eq(mrows[7].value, "Fighting 60", "Hidden Power's type and power")

mrows[4].action(ctx())
local num = api.numbers[#api.numbers]
T.eq(num.max .. "/" .. num.value, "31/0", "an IV goes to 31")
num.onSet(25, ctx())
T.eq(mon.ivs.specialAttack, 25, "Sp. Atk set")
T.eq(mon.ivs.speed, 31, "the rest kept")
T.eq(said, "Sp. Atk IV 25", "the note")

mpage.rows()[10].action(ctx())
T.eq(Debug.ivsText(mon.ivs), "31/31/31/31/31/31", "All 31")
T.eq(mpage.rows()[7].value, "Dark 60", "Hidden Power follows")
mpage.rows()[11].action(ctx())
T.eq(Debug.ivsText(mon.ivs), "0/0/0/0/0/0", "All 0")
T.eq(said, "IVs all 0", "says so")
mpage.rows()[8].action(ctx())
T.eq(mon.mark, false, "Shiny on the page")

dvRow.action(mon, ctx())
T.eq(api.lists[#api.lists].title, "Pikachu IVs", "the editor's row opens the same page")

-- Without monRow (an older debug menu) the tab is still there.
local old = { pages = {} }
function old.addPage(p) old.pages[p.id] = p return p end
Debug.register(old, ivs)
T.eq(old.pages.gleaming_ivs ~= nil, true, "the tab without monRow")

T.finish("gleaming_ivs debug")
