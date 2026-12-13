-- Gleaming Shiny's rows in the debug menu (src/Debug.lua), against a small
-- fake of gleaming_debug's API (a mod's tests never use another mod's
-- folder): the Shiny tab, the chance, a wild battle, a gift and a gift Egg
-- through the world's own givePoke and giveEgg.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Odds = require("mods.gleaming_shiny.src.Odds")
local Debug = require("mods.gleaming_shiny.src.Debug")

-- ------------------------------------------------------------ pure

T.eq(Debug.chanceText(Odds, 512), "1 in 482", "1/512 and Crystal's 1/8192: 1 in 482")
T.eq(Debug.chanceText(Odds, Odds.CRYSTAL), "1 in 8192", "CRYSTAL: 1 in 8192")
T.eq(Debug.chanceText(Odds, Odds.ALWAYS), "1 in 1", "ALWAYS: 1 in 1")
T.eq(Debug.giftLine("Eevee", "Lv 5", { shiny = true }), "Eevee Lv 5 given: SHINY", "a shiny gift's line")
T.eq(Debug.giftLine("Togepi", "Egg", {}), "Togepi Egg given: not shiny", "a plain Egg's line")
T.eq(Debug.giftLine("Togepi", "Egg", nil), "Togepi: not given", "nothing given")

local data = { pokemon = {
  EEVEE = { name = "EEVEE", dex = 133, index = 133 }, TOGEPI = { name = "TOGEPI", dex = 175, index = 175 },
  BULBASAUR = { name = "BULBASAUR", dex = 1, index = 1 }, growthRates = {},
} }
do
  local list = Debug.species(data)
  local names = {}
  for i, e in ipairs(list) do names[i] = e.name end
  T.eq(table.concat(names, ","), "Bulbasaur,Eevee,Togepi", "every species, in the Pokedex's order")
end

-- ------------------------------------------------------------ the pages

local api = { pages = {}, lists = {}, battles = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.battle(opts) api.battles[#api.battles + 1] = opts return true end

local odds = 512
local forced = false
Debug.register(api, { Odds = Odds, odds = function() return odds end,
  forceTrainer = function(on) forced = on end, forced = function() return forced end })
local page = api.pages.gleaming_shiny
T.check(page ~= nil and page.title == "Shiny", "the Shiny tab")

local given = {}
local save = { party = {} }
local world = {}
function world.givePoke(_, index, level)
  local mon = { species = index, level = level, shiny = index == 133 }
  save.party[#save.party + 1] = mon
  given[#given + 1] = "poke " .. index .. " " .. level
  return mon
end
function world.giveEgg(_, index)
  save.party[#save.party + 1] = { species = index, isEgg = true, shiny = false }
  given[#given + 1] = "egg " .. index
  return true
end
local said, touched = nil, 0
local ctx = { game = { data = data, save = save, world = world },
  say = function(text) said = text end, touch = function() touched = touched + 1 end }

local rows = page.rows(ctx)
local labels = {}
for i, r in ipairs(rows) do labels[i] = r.label end
T.eq(table.concat(labels, ","), "Chance now,Fight a wild,Gift a Pokemon,Gift an Egg,Shiny trainer here",
  "the five rows")
T.eq(rows[1].value(), "1 in 482", "the chance as the row is now")
odds = Odds.ALWAYS
T.eq(rows[1].value(), "1 in 1", "and as it changes")
T.eq(rows[3].value, "party 0/6", "the party's room")

local function pick(row, label)
  local list = row.action(ctx)
  for _, r in ipairs(list.rows()) do
    if r.label == label then return list.onPick(r, ctx) end
  end
  error("no row " .. label)
end

pick(rows[2], "Togepi")
T.eq(api.battles[1].wild.species .. " " .. api.battles[1].wild.level, "TOGEPI 5",
  "Fight a wild: the species at level 5, through the game's wild battle")
T.check(api.battles[1].wild.shiny == nil, "with no shiny forced (the mod rolls)")

pick(rows[3], "Eevee")
T.eq(given[1], "poke 133 5", "Gift a Pokemon goes through the world's givePoke at level 5")
T.eq(said, "Eevee Lv 5 given: SHINY", "and says how it came out")
T.eq(touched, 1, "the save is marked as changed by debug")

pick(rows[4], "Togepi")
T.eq(given[2], "egg 175", "Gift an Egg goes through the world's giveEgg")
T.eq(said, "Togepi Egg given: not shiny", "and says how it came out")

for _ = 1, 4 do save.party[#save.party + 1] = {} end
pick(rows[3], "Eevee")
T.eq(said, "Party full", "a full party gets nothing")
T.eq(#given, 2, "and nothing is given")

-- Shiny trainer here: a switch for the next trainer battle.
do
  local row = page.rows(ctx)[5]
  T.eq(row.value(), "OFF", "Shiny trainer here starts OFF")
  row.action(ctx)
  T.check(forced and row.value() == "ON", "A turns it ON for the next trainer")
  T.eq(said, "Next trainer: last Pokemon shiny", "and says so")
  row.action(ctx)
  T.check(not forced and row.value() == "OFF", "A again turns it OFF")
end

T.finish("gleaming_shiny debug")
