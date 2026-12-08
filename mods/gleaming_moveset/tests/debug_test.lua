-- The moveset's rows in the debug menu (src/Debug.lua), against a small
-- fake of gleaming_debug's API (a mod's tests never use another mod's
-- folder): the new moves by letter, teaching one to a party slot, the new
-- TMs into the bag, and the mechanic tests' battles.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Moves = require("mods.gleaming_moveset.src.Moves")
local Machines = require("mods.gleaming_moveset.src.Machines")
local TmItems = require("mods.gleaming_moveset.src.TmItems")
local Debug = require("mods.gleaming_moveset.src.Debug")

-- ------------------------------------------------------------ pure

T.eq(Debug.pretty("WILL-O-WISP"), "Will-O-Wisp", "dashes keep their capitals")
T.eq(Debug.pretty("PSYCHIC_TYPE"), "Psychic", "type names")

local all = Debug.newMoves(Moves)
T.eq(#all, #Moves.ORDER, "every new move")
local seen = 0
for tab = 1, #Debug.TABS do
  local moves = Debug.tabMoves(all, tab)
  seen = seen + #moves
  for i = 2, #moves do T.check(moves[i - 1].name <= moves[i].name, "tab " .. tab .. " by name") end
end
T.eq(seen, #all, "the three tabs hold every new move once")
local byId = {}
for _, m in ipairs(all) do byId[m.id] = m end
T.eq(Debug.moveText(byId.MOONBLAST), "Fairy  Spec", "Moonblast's row")
T.eq(Debug.moveText(byId.CALM_MIND), "Psychic", "a status move shows its type alone")

-- Every test's moves are moves the game has once the mod runs (Crystal's
-- or this mod's), and every test names a species.
local crystal = { BLIZZARD = true, PSYCHIC_M = true }
for _, test in ipairs(Debug.TESTS) do
  T.check(type(test.species) == "string" and #test.moves >= 1, test.label .. ": species and moves")
  for _, id in ipairs(test.moves) do
    T.check(Moves.LIST[id] ~= nil or crystal[id], test.label .. ": a known move " .. id)
  end
end

-- Slots: every move, and one empty slot under fewer than four.
local mon = { species = "CYNDAQUIL", moves = { { id = "TACKLE", pp = 35, maxPp = 35 },
  { id = "LEER", pp = 30, maxPp = 30 } } }
local full = { species = "PIDGEY", moves = { { id = "A" }, { id = "B" }, { id = "C" }, { id = "D" } } }
local slots = Debug.slots({ party = { mon, full } })
T.eq(#slots, 3 + 4, "three slots for two moves, four for four")
T.eq(slots[3].move, nil, "the third slot is empty")

local moves = { MOONBLAST = { pp = 15 } }
T.check(Debug.teach(mon, 3, "MOONBLAST", moves), "teach into the empty slot")
T.eq(mon.moves[3].id, "MOONBLAST", "Moonblast third")
T.eq(mon.moves[3].pp, 15, "with full PP")
local ok, why = Debug.teach(mon, 1, "MOONBLAST", moves)
T.check(not ok and why == "already known", "a known move is refused in another slot")
T.check(Debug.teach(mon, 3, "MOONBLAST", moves), "the same slot again is fine")
T.check(not Debug.teach(mon, 6, "TACKLE", moves), "no slot past the first empty one")

-- The new TMs.
local ids = Debug.tmIds(Machines, TmItems)
T.eq(#ids, 55, "55 new TMs")
T.eq(ids[1], "TM_" .. Machines.NEW[1], "TM51 first")
local added = {}
local Bag = { add = function(save, id, n) added[#added + 1] = id save.inventory[id] = n return true end }
local data = { items = {} }
for _, id in ipairs(ids) do data.items[id] = { name = id } end
local save = { inventory = { [ids[2]] = 1 } }
T.eq(Debug.giveTms(save, data, Bag, ids), 54, "one each, the one the bag has skipped")
T.eq(Debug.giveTms(save, data, Bag, ids), 0, "nothing twice")

T.eq(Debug.level({ party = { { level = 40 } } }), 40, "the lead's level")
T.eq(Debug.level({}), Debug.LEVEL, "no party: the default level")

-- ------------------------------------------------------------ the page

local api = { pages = {}, lists = {}, battles = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.battle(opts) api.battles[#api.battles + 1] = opts return true end

added = {}
Debug.register(api, { Moves = Moves, Machines = Machines, TmItems = TmItems, Bag = Bag })
local page = api.pages.gleaming_moveset
T.check(page ~= nil and page.title == "Moveset", "the Moveset tab")
local rows = page.rows
T.eq(rows[1].label, "Teach a new move", "first row")
T.eq(rows[1].value, #Moves.ORDER .. " moves", "how many")
T.eq(rows[2].value, "TM51-TM105", "the new TMs' numbers")
T.eq(rows[3].value, #Debug.TESTS .. " battles", "how many tests")

local said, touched
local game = { save = { party = { mon }, inventory = {} },
  data = { pokemon = { CYNDAQUIL = { name = "CYNDAQUIL" }, CLEFABLE = { name = "CLEFABLE" } },
    moves = moves, items = data.items } }
local function ctx() return { game = game, say = function(t) said = t end, touch = function() touched = true end } end

-- Teach: the list, then the slots, then the slot.
mon.moves[3] = { id = "EMBER", pp = 25, maxPp = 25 }
rows[1].action(ctx())
local list = api.lists[#api.lists]
T.eq(#list.tabs, 3, "three tabs")
local first = list.rows(1)
T.check(#first > 0 and first[1].move ~= nil, "the A-F tab")
local moon
for _, r in ipairs(list.rows(3)) do if r.move.id == "MOONBLAST" then moon = r end end
T.check(moon == nil, "Moonblast is not in Q-Z")
for _, r in ipairs(list.rows(2)) do if r.move.id == "MOONBLAST" then moon = r end end
T.check(moon ~= nil, "Moonblast is in G-P")
list.onPick(moon, ctx())
local slotList = api.lists[#api.lists]
local slotRows = slotList.rows()
T.eq(#slotRows, 4, "Cyndaquil's three moves and an empty slot")
T.eq(slotRows[1].label, "Cyndaquil  1", "slot label")
T.eq(slotRows[4].value, "-", "the empty slot")
touched = false
slotList.onPick(slotRows[4], ctx())
T.check(touched, "the save is backed up first")
T.eq(mon.moves[4] and mon.moves[4].id, "MOONBLAST", "taught in the fourth slot")
T.eq(said, "Moonblast taught", "and said so")
slotList.onPick(slotRows[1], ctx())
T.eq(said, "Cannot: already known", "a second slot is refused")

-- The new TMs.
rows[2].action(ctx())
T.eq(said, "55 TMs added", "all 55")
rows[2].action(ctx())
T.eq(said, "The bag has them all", "nothing more")

-- The tests: the lead's level, the moves.
rows[3].action(ctx())
local tests = api.lists[#api.lists]
local testRows = tests.rows()
T.eq(#testRows, #Debug.TESTS, "a row a test")
T.eq(testRows[1].value, "Clefable", "Fairy type against Clefable")
tests.onPick(testRows[1], ctx())
local b = api.battles[#api.battles]
T.check(b and b.wild and b.wild.species == "CLEFABLE", "a wild Clefable")
T.eq(b.wild.level, mon.level or Debug.LEVEL, "at the lead's level")
T.eq(b.wild.moves[1], "MOONBLAST", "knowing Moonblast")
api.battle = function() return nil, "no party" end
tests.onPick(testRows[2], ctx())
T.eq(said, "Cannot fight: no party", "a refused battle says why")

T.finish("gleaming_moveset debug")
