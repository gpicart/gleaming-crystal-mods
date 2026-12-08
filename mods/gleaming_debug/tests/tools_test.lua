-- The menu's tools without the game: the warp's groups and landings, the
-- save's backup, the other mods' options.
package.path = "./?.lua;" .. package.path
local Warp = require("mods.gleaming_debug.src.Warp")
local Backup = require("mods.gleaming_debug.src.Backup")
local Options = require("mods.gleaming_debug.src.Options")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

-- ------------------------------------------------------------ the warp

check(Warp.mapName("GOLDENROD_DEPT_STORE_B1F") == "Goldenrod Dept Store B1F", "map names read as words")
check(Warp.mapName("ROUTE_29") == "Route 29", "route numbers stay")

-- A small world: three Johto landmarks, one in Kanto, one special map.
local landmarks = {
  order = { "SPECIAL_MAP", "NEW_BARK_TOWN", "ROUTE_29", "GOLDENROD_CITY", "PALLET_TOWN" },
  landmarks = { NEW_BARK_TOWN = { name = "NEW BARK\nTOWN" }, GOLDENROD_CITY = { name = "GOLDENROD\nCITY" } },
  spawns = { { map = "NEW_BARK_TOWN", x = 13, y = 6, index = 1 } },
}
local maps = {
  NEW_BARK_TOWN = { landmark = 1, environment = "TOWN" },
  PLAYERS_HOUSE_1F = { landmark = 1, environment = "INDOOR" },
  ROUTE_29 = { landmark = 2, environment = "ROUTE" },
  GOLDENROD_CITY = { landmark = 3, environment = "TOWN" },
  GOLDENROD_GYM = { landmark = 3, environment = "GYM" },
  PALLET_TOWN = { landmark = 4, environment = "TOWN" },
  BATTLE_TOWER_1F = { landmark = 0, environment = "INDOOR" },
}
local groups = Warp.groups(maps, landmarks)
check(#groups.johto == 3, "three Johto rows (%d)", #groups.johto)
check(groups.johto[1].name == "NEW BARK TOWN", "the sign's name, one line (%s)", groups.johto[1].name)
check(groups.johto[1].maps[1] == "NEW_BARK_TOWN", "the town before its houses")
check(groups.johto[3].name == "GOLDENROD CITY", "Town Map order")
check(#groups.kanto == 1 and groups.kanto[1].maps[1] == "PALLET_TOWN", "Pallet Town is Kanto")
check(#groups.other == 1 and groups.other[1].name == "Battle Tower 1F", "special maps go to Other")
local total = 0
for _ in pairs(maps) do total = total + 1 end
check(Warp.count(groups) == total, "every map is in one row (%d of %d)", Warp.count(groups), total)
check(#Warp.TABS == #Warp.REGIONS, "a tab per region")
check(Warp.spawnOf(landmarks, "NEW_BARK_TOWN").x == 13, "the fly spot")

-- The player's import names the landmarks LANDMARK_<NAME>, the first one
-- LANDMARK_SPECIAL.
local imported = { order = {}, landmarks = {} }
for i, n in ipairs(landmarks.order) do
  imported.order[i] = "LANDMARK_" .. (n == "SPECIAL_MAP" and "SPECIAL" or n)
end
imported.landmarks.LANDMARK_GOLDENROD_CITY = { name = "GOLDENROD\nCITY" }
local g2 = Warp.groups(maps, imported)
check(#g2.johto == 3 and #g2.kanto == 1 and #g2.other == 1, "the same regions with the import's names (%d %d %d)",
  #g2.johto, #g2.kanto, #g2.other)
check(g2.johto[1].name == "New Bark Town", "a landmark with no sign name reads as words (%s)", g2.johto[1].name)
check(g2.johto[3].name == "GOLDENROD CITY", "the sign's name by the import's key")

-- Landings on a 10x10 map: walls round the edge, a warp at (5, 0).
local function fakeMap(walls, warpsAt)
  return {
    inBounds = function(_, x, y) return x >= 0 and y >= 0 and x < 10 and y < 10 end,
    isWalkableCell = function(_, x, y) return not walls[y * 1024 + x] end,
    isWarpTileCell = function(_, x, y) return warpsAt[y * 1024 + x] == true end,
  }
end
local walls = {}
for k = 0, 9 do walls[k] = true walls[9 * 1024 + k] = true end
walls[5] = nil
local map = fakeMap(walls, { [5] = true })
local x, y, how = Warp.landing(map, { warps = { { x = 5, y = 0 } }, objects = {}, width = 5, height = 5 })
check(how == "warp" and x == 5 and y == 1, "lands beside the door, not in it (%s %s,%s)", tostring(how),
  tostring(x), tostring(y))
x, y, how = Warp.landing(map, { warps = { { x = 5, y = 0 } }, objects = { { x = 5, y = 1 } },
  width = 5, height = 5 })
check(how == "warp" and not (x == 5 and y == 1), "not on an NPC (%s,%s)", tostring(x), tostring(y))
x, y, how = Warp.landing(map, { warps = {}, width = 5, height = 5 }, { x = 3, y = 3 })
check(how == "spawn" and x == 3 and y == 3, "the fly spot first")
x, y, how = Warp.landing(map, { warps = {}, width = 5, height = 5 })
check(how == "middle" and x == 5 and y == 5, "the middle without warps (%s,%s)", tostring(x), tostring(y))

-- ------------------------------------------------------------ the backup

local files = {}
local fs = {
  getInfo = function(p) return files[p] and {} or nil end,
  read = function(p) return files[p] end,
  write = function(p, body) files[p] = body return true end,
}
check(Backup.copyOnce(fs, "saves/crystal/slot1.lua") == "none", "no save yet: nothing to copy")
files["saves/crystal/slot1.lua"] = "return { first = true }"
check(Backup.copyOnce(fs, "saves/crystal/slot1.lua") == "copied", "the first time copies")
check(files["saves/crystal/slot1.lua.pre-debug"] == "return { first = true }", "beside the slot, same bytes")
files["saves/crystal/slot1.lua"] = "return { later = true }"
check(Backup.copyOnce(fs, "saves/crystal/slot1.lua") == "kept", "never overwritten")
check(files["saves/crystal/slot1.lua.pre-debug"] == "return { first = true }", "the copy is the first one")
files = {}
files["s.lua"] = "x"
local state = {}
check(Backup.touch(state, {}, fs, "s.lua") == "copied", "touch copies once")
files["s.lua.pre-debug"] = nil
check(Backup.touch(state, {}, fs, "s.lua") == "done", "touch does nothing after the first")
check(files["s.lua.pre-debug"] == nil, "no second copy in a session")

-- ------------------------------------------------------------ the options

local emitted = {}
local loader = {
  optionSchemas = {
    gleaming_split = { { key = "split", type = "toggle", label = "SPLIT", default = true } },
    gleaming_moveset = {
      { key = "movesets", type = "choice", label = "MOVESETS", default = "gleaming",
        choices = { { "GLEAMING", "gleaming" }, { "CRYSTAL", "crystal" } } },
      { key = "speed", type = "number", label = "SPEED", default = 1 },
    },
  },
  modOptions = {},
  events = { emit = function(_, name, payload) emitted[#emitted + 1] = { name = name, payload = payload } end },
}
local wrote = 0
local game = { mods = loader, save = { options = {} }, writeOptions = function() wrote = wrote + 1 end }
local splitRows = Options.rows(loader, "gleaming_split")
check(#splitRows == 1, "a toggle is a row")
check(#Options.rows(loader, "gleaming_moveset") == 1, "a number row is left to the mod manager")
check(#Options.rows(loader, "nobody") == 0, "a mod with no options has no rows")
check(Options.text(loader, "gleaming_split", splitRows[1]) == "On", "the default shows (On)")
check(Options.set(game, "gleaming_split", "split", Options.next(loader, "gleaming_split", splitRows[1])),
  "set answers true")
check(loader.modOptions.gleaming_split.split == false, "the loader's value changed")
check(game.save.options.modOptions.gleaming_split.split == false, "the options file's value changed")
check(wrote == 1, "the options are written")
check(emitted[1] and emitted[1].name == "mod.options_changed" and emitted[1].payload.mod == "gleaming_split",
  "mod.options_changed is sent")
check(Options.text(loader, "gleaming_split", splitRows[1]) == "Off", "now Off")
local choice = Options.rows(loader, "gleaming_moveset")[1]
check(Options.text(loader, "gleaming_moveset", choice) == "GLEAMING", "the choice's label")
check(Options.next(loader, "gleaming_moveset", choice) == "crystal", "A steps to the next choice")
Options.set(game, "gleaming_moveset", "movesets", "crystal")
check(Options.next(loader, "gleaming_moveset", choice) == "gleaming", "and wraps")
check(Options.tabName("Gleaming Split", "gleaming_split") == "Split", "a tab is the name's last word")

if failures > 0 then
  io.stderr:write(("%d of %d checks failed\n"):format(failures, checks))
  os.exit(1)
end
print(("tools: %d checks passed"):format(checks))
