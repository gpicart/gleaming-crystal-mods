-- The split's rows in the debug menu (src/Debug.lua), against a small fake
-- of gleaming_debug's API (a mod's tests never use another mod's folder):
-- the Split tab is added only when the debug mod answers, its rows, the
-- category list's tabs and the test battles it asks for.
package.path = "./?.lua;" .. package.path
local FakeMod = dofile("mods/gleaming_split/tests/FakeMod.lua")
local Categories = require("mods.gleaming_split.src.Categories")
local Debug = require("mods.gleaming_split.src.Debug")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

-- ------------------------------------------------------------ the fake API

local function fakeApi()
  local api = { pages = {}, lists = {}, battles = {} }
  function api.addPage(page) api.pages[page.id] = page return page end
  function api.list(opts) api.lists[#api.lists + 1] = opts return opts end
  function api.battle(opts) api.battles[#api.battles + 1] = opts return true end
  return api
end

local data = {
  moves = {
    NO_MOVE = { name = "", type = "NORMAL", power = 0 },
    STRUGGLE = { name = "STRUGGLE", type = "NORMAL", power = 50 },
    TACKLE = { name = "TACKLE", type = "NORMAL", power = 35 },
    SHADOW_BALL = { name = "SHADOW BALL", type = "GHOST", power = 80 },
    FIRE_PUNCH = { name = "FIRE PUNCH", type = "FIRE", power = 75 },
    FLAMETHROWER = { name = "FLAMETHROWER", type = "FIRE", power = 95 },
    SPLASH = { name = "SPLASH", type = "NORMAL", power = 0 },
    PSYCHIC_M = { name = "PSYCHIC", type = "PSYCHIC_TYPE", power = 90 },
  },
  pokemon = {
    STEELIX = { name = "STEELIX" }, BLISSEY = { name = "BLISSEY" }, WOBBUFFET = { name = "WOBBUFFET" },
  },
}

-- ------------------------------------------------------------ pure

check(Debug.pretty("PSYCHIC_TYPE") == "Psychic", "type name: %s", Debug.pretty("PSYCHIC_TYPE"))
check(Debug.pretty("MIRROR COAT") == "Mirror Coat", "move name: %s", Debug.pretty("MIRROR COAT"))
check(Debug.pretty("HO-OH") == "Ho-Oh", "dash: %s", Debug.pretty("HO-OH"))

local all = Debug.moves(data, Categories)
local ids = {}
for _, m in ipairs(all) do ids[m.id] = m end
check(not ids.NO_MOVE and not ids.STRUGGLE, "no empty slot, no Struggle")
check(ids.SHADOW_BALL.category == "special" and ids.SHADOW_BALL.crystal == "physical", "Shadow Ball changed")
check(ids.SPLASH.category == "status", "Splash is status")

local changed = Debug.tabMoves(all, 1)
check(#changed == 2 and Debug.changedCount(all) == 2, "two changed moves, got %d", #changed)
check(changed[1].id == "FIRE_PUNCH" and changed[2].id == "SHADOW_BALL", "changed moves by name")
local physical = Debug.tabMoves(all, 2)
check(#physical == 2, "physical: Fire Punch and Tackle, got %d", #physical)
check(#Debug.tabMoves(all, 3) == 3, "special: Flamethrower, Psychic, Shadow Ball")
check(#Debug.tabMoves(all, 4) == 1, "status: Splash")
check(Debug.moveText(ids.SHADOW_BALL) == "Ghost  Spec", "row text: %s", Debug.moveText(ids.SHADOW_BALL))
check(Debug.moveText(ids.SPLASH) == "Normal", "status row text: %s", Debug.moveText(ids.SPLASH))

-- A move another mod registers counts with its own category.
Categories.register("NEW_PUNCH", "special")
data.moves.NEW_PUNCH = { name = "NEW PUNCH", type = "FIGHTING", power = 60 }
check(Debug.changedCount(Debug.moves(data, Categories)) == 3, "a registered move is counted")
data.moves.NEW_PUNCH = nil
Categories.unregister("NEW_PUNCH")

check(Debug.level({ party = { { level = 23 } } }) == 23, "the lead's level")
check(Debug.level({ party = {} }) == Debug.LEVEL, "no party: the default level")

-- ------------------------------------------------------------ main.lua

-- Without the debug mod, nothing is added and nothing fails.
local mod = FakeMod.new()
dofile("mods/gleaming_split/main.lua")(mod)
mod.emit("game.ready", { game = {} })
check(next(mod.others) == nil, "no debug mod, no page")

-- With it, the Split tab appears when the game is ready.
mod = FakeMod.new()
local api = fakeApi()
mod.others.gleaming_debug = api
dofile("mods/gleaming_split/main.lua")(mod)
check(api.pages.gleaming_split == nil, "nothing before the game is ready")
mod.emit("game.ready", { game = {} })
local page = api.pages.gleaming_split
check(page and page.title == "Split", "the Split tab")

local said
local game = { data = data, save = { party = { { level = 31 } } } }
local ctx = { game = game, say = function(t) said = t end }
local rows = page.rows(ctx)
check(#rows == 1 + #Debug.TESTS, "rows: categories and %d battles, got %d", #Debug.TESTS, #rows)
check(rows[1].label == "Move categories" and rows[1].value() == "2 changed", "categories row: %s",
  tostring(rows[1].value()))

-- The category list: four tabs, the changed moves first.
rows[1].action(ctx)
local list = api.lists[#api.lists]
check(list and #list.tabs == 4, "the list has four tabs")
local shown = list.rows(1)
check(#shown == 2 and shown[1].label == "Fire Punch" and shown[1].value == "Fire  Phys", "changed tab rows")
check(#list.rows(4) == 1, "status tab")

-- The battles: the lead's level, the one move.
for i, test in ipairs(Debug.TESTS) do
  local row = rows[i + 1]
  check(row.label == test.label, "row %d is %s", i + 1, test.label)
  check(row.value() == Debug.pretty(test.species), "row %d names %s", i + 1, test.species)
  row.action(ctx)
  local b = api.battles[#api.battles]
  check(b and b.wild and b.wild.species == test.species and b.wild.level == 31, "%s battle", test.label)
  check(b.wild.moves[1] == test.moves[1] and #b.wild.moves == 1, "%s knows one move", test.label)
end
check(api.battles[3].wild.moves[1] == "COUNTER" and api.battles[4].wild.moves[1] == "MIRROR_COAT",
  "Counter and Mirror Coat")

-- A battle the debug mod refuses says why.
api.battle = function() return nil, "no party" end
rows[2].action(ctx)
check(said == "Cannot fight: no party", "refused battle: %s", tostring(said))

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("debug_test: %d checks passed"):format(checks))
