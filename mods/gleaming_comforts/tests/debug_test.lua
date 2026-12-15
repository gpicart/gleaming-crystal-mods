-- Gleaming Comforts' rows in the debug menu (src/Debug.lua), against a
-- small fake of gleaming_debug's API (a mod's tests never use another mod's
-- folder): the Comforts tab, the Repel, the autosave, the bosses, the
-- party, the gift and the machines.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Debug = require("mods.gleaming_comforts.src.Debug")

-- ------------------------------------------------------------ pure

T.eq(Debug.bossName("LT_SURGE"), "Lt. Surge", "a boss's name, readable")
T.eq(Debug.bossName("CHAMPION"), "Lance", "the Champion is Lance")
T.eq(#Debug.bossList(nil), 24, "24 bosses")
T.eq(#Debug.bossList({ FALKNER = true, RED = true }), 2, "only RETRY BOSSES' own when it is given")
T.eq(Debug.bossList(nil)[3].value, "Johto 3", "Whitney is Johto's third")
T.eq(Debug.bossList(nil)[13].label, "Lance", "the League ends with Lance")
T.eq(Debug.repelText({ repelSteps = 12 }), "steps 12", "the Repel's steps")
T.eq(Debug.repelText({}), "steps 0", "no Repel: 0")
local clock = function(t) return "t" .. t end
T.eq(Debug.autosaveText({ ["autosave-a"] = { time = 5 }, ["autosave-b"] = { time = 9 } }, clock), "2 kept  t9",
  "two autosaves, the newest's time")
T.eq(Debug.autosaveText({ ["autosave-a"] = false }, clock), "none", "none kept")
T.eq(Debug.autosaveText(nil, clock), "none", "nothing known yet")
T.eq(Debug.machinesText({ inventory = { HM_CUT = 1, HM_SURF = 0 } }, Debug.MACHINES), "1 of 8", "the machines held")
T.eq(Debug.itemText({ items = { POTION = { name = "POTION" } } }, "POTION"), "Potion", "the last item")
T.eq(Debug.itemText({}, nil), "none", "no last item")

-- ------------------------------------------------------------ the page

local api = { pages = {}, lists = {}, battles = {} }
function api.addPage(page) api.pages[page.id] = page return page end
function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
function api.battle(opts) api.battles[#api.battles + 1] = opts return true end

local data = { pokemon = { EEVEE = { name = "EEVEE", index = 133 }, RATTATA = { name = "RATTATA", index = 19 } },
  items = { POTION = { name = "POTION" } } }
local save = { party = { {} }, inventory = {} }
local bag = {}
local Bag = { add = function(s, id, n) s.inventory[id] = (s.inventory[id] or 0) + n bag[#bag + 1] = id return true end,
  remove = function(s, id) s.inventory[id] = nil return true end }
local CriticalCatch = require("mods.gleaming_comforts.src.CriticalCatch")
local TreeMallet = require("mods.gleaming_comforts.src.TreeMallet")
local Mon = { new = function(_, species, level) return { species = species, level = level } end,
  stampOT = function(_, mon) mon.ot = true end }
local writes = 0
local auto = { stamps = { ["autosave-a"] = { time = 100 } }, last = nil,
  allowed = function() return true end }
local nextWrite = true
local giftsOn = false
local deps = {
  Mon = Mon, Bag = Bag, auto = auto,
  autosaveNow = function()
    if not nextWrite then return false end
    writes = writes + 1
    auto.last = { key = "autosave-b" }
    auto.stamps["autosave-b"] = { time = 200 }
    return true
  end,
  lastBattleItem = function() return "POTION" end,
  quickHealReady = function() return true end,
  giftsToPc = function() return giftsOn end,
  Retry = { BOSSES = { FALKNER = true, WHITNEY = true } },
  CriticalCatch = CriticalCatch, TreeMallet = TreeMallet,
  TradeEvos = require("mods.gleaming_comforts.src.TradeEvos"), tradeEvos = function() return true end,
  FreeHms = { ITEMS = { CUT = "HM_CUT", SURF = "HM_SURF" } },
}
Debug.register(api, deps)
local page = api.pages.gleaming_comforts
T.check(page ~= nil and page.title == "Comforts", "the Comforts tab")

local given = {}
local world = {}
function world.givePoke(_, index, level)
  local mon = { species = index, level = level }
  if #save.party < 6 then save.party[#save.party + 1] = mon end
  given[#given + 1] = index .. " " .. level
  return mon
end
local said, touched = nil, 0
local ctx = { game = { data = data, save = save, world = world },
  say = function(text) said = text end, touch = function() touched = touched + 1 end }

local rows = page.rows(ctx)
local labels, by = {}, {}
for i, r in ipairs(rows) do labels[i] = r.label by[r.label] = r end
T.eq(table.concat(labels, ","),
  "Repel: 1 step left,Autosave now,Fight a boss,Fill the party,Gift a Pokemon,Give the HMs,"
    .. "Next ball critical,Tree Mallet,Trade items,Kadabra a level short,"
    .. "Last item,Nurse list",
  "the twelve rows")

by["Repel: 1 step left"].action(ctx)
T.eq(save.repelSteps, 1, "Repel: 1 step left")
T.eq(save.inventory.REPEL, 1, "and a Repel in the bag when it holds none")
T.eq(by["Repel: 1 step left"].value(), "steps 1", "the row says so")
save.repelSteps = 0
by["Repel: 1 step left"].action(ctx)
T.eq(save.inventory.REPEL, 1, "a bag with a Repel gets no other")

by["Autosave now"].action(ctx)
T.eq(writes, 1, "Autosave now writes through AUTOSAVE's own write")
T.eq(said, "Autosave written (slot B)", "and says which slot")
T.eq(by["Autosave now"].value(), "2 kept  " .. os.date("%H:%M", 200), "two kept, the newest's time")
nextWrite = false
by["Autosave now"].action(ctx)
T.eq(said, "Nothing changed since the last", "an unchanged game is not written again")

T.eq(by["Fight a boss"].value, "2", "only RETRY BOSSES' bosses")
local list = by["Fight a boss"].action(ctx)
local bossRows = list.rows()
T.eq(bossRows[2].label, "Whitney", "in the gyms' order")
list.onPick(bossRows[2], ctx)
T.eq(api.battles[1].trainer.class, "WHITNEY", "a boss through the debug menu's trainer battle")
T.eq(api.battles[1].trainer.member, 1, "its first team")

by["Fill the party"].action(ctx)
T.eq(#save.party, 6, "Fill the party: six")
T.eq(save.party[6].species, "RATTATA", "with Rattata")
T.check(save.party[6].ot == true, "stamped as the player's")
T.eq(by["Fill the party"].value(), "party 6/6", "the row says so")
by["Fill the party"].action(ctx)
T.eq(said, "Party already full", "a full party gets none")

by["Gift a Pokemon"].action(ctx)
T.eq(#given, 0, "GIFTS TO PC off: a full party gets nothing")
T.eq(said, "Party full (GIFTS TO PC off)", "and says why")
giftsOn = true
by["Gift a Pokemon"].action(ctx)
T.eq(given[1], "133 5", "Gift a Pokemon goes through the world's givePoke, Eevee at 5")
T.eq(said, "Eevee Lv 5 sent to the PC", "a full party: sent to the PC")

by["Give the HMs"].action(ctx)
T.eq(save.inventory.HM_CUT, 1, "FREE HMS' machines in the bag")
T.eq(by["Give the HMs"].value(), "2 of 2", "the machines FREE HMS names")
T.eq(by["Last item"].value(), "Potion", "LAST ITEM's item")
T.eq(by["Nurse list"].value(), "ready", "QUICK HEAL's list")
T.eq(by["Next ball critical"].value(), "off 0 x0", "no ball forced, nothing caught")
by["Next ball critical"].action(ctx)
T.check(CriticalCatch.forceNext == true, "Next ball critical: the next ball is forced")
T.eq(by["Next ball critical"].value(), "ON 0 x0", "the row says so")
by["Next ball critical"].action(ctx)
T.check(CriticalCatch.forceNext == nil, "again: back to the roll")

T.eq(by["Tree Mallet"].value(), "none", "no mallet")
by["Tree Mallet"].action(ctx)
T.eq(save.inventory.TREE_MALLET, 1, "Tree Mallet: in the bag")
T.eq(by["Tree Mallet"].value(), "in bag", "the row says so")
by["Tree Mallet"].action(ctx)
T.eq(save.inventory.TREE_MALLET, nil, "again: taken out")

T.eq(by["Trade items"].value(), "ON", "TRADE EVOS on")
by["Trade items"].action(ctx)
T.eq(save.inventory.METAL_COAT, 1, "Trade items: a METAL COAT")
T.eq(save.inventory.UP_GRADE, 1, "an UP-GRADE")
T.eq(save.inventory.RARE_CANDY, 1, "and a RARE CANDY")
T.eq(by["Kadabra a level short"].value, "Lv 36", "a level short of 37")

T.check(touched >= 4, "the save is marked as changed by debug")

T.finish("gleaming_comforts debug")
