-- The move category table (src/Categories.lua) against gen1recomp's own
-- Crystal manifest: every id is a real Crystal move, no entry repeats what
-- the type already gives, and every move resolves.
--
-- With CRYSTAL_DATA (a folder holding the moves.lua and type_chart.lua that
-- gen1recomp writes when it imports the player's ROM) it also checks the
-- types written by hand against the player's own data.  Nothing from that
-- folder is ever written into the repository.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
local Json = dofile(ENGINE .. "/src/link/Json.lua")
local Categories = require("mods.gleaming_split.src.Categories")

local failures, checks = 0, 0
local function check(ok, fmt, ...)
  checks = checks + 1
  if not ok then
    failures = failures + 1
    io.stderr:write("FAIL: " .. fmt:format(...) .. "\n")
  end
end

local f = assert(io.open(ENGINE .. "/tools/rom_manifest_crystal.json", "rb"))
local manifest = Json.decode(f:read("*a"), 64 * 1024 * 1024)
f:close()
local consts = manifest.constants
local order = consts.moveOrder
check(#order == 251, "Crystal has 251 moves, the manifest lists %d", #order)
local known = {}
for _, id in ipairs(order) do known[id] = true end

-- The type rule, as the engine's extractor writes it: type ids below FIRE's
-- are physical (RomExtractorGen2.lua, extractMoves).
local boundary = consts.types.FIRE
for name, value in pairs(consts.types) do
  local want = value < boundary and "physical" or "special"
  check(Categories.TYPE[name] == want, "type %s is %s in Crystal, the table says %s",
    name, want, tostring(Categories.TYPE[name]))
end
for name in pairs(Categories.TYPE) do
  check(consts.types[name] ~= nil, "type %s is not one of Crystal's", name)
end

-- Every entry is a Crystal move; no entry agrees with its type; no move is
-- both status and damaging.
local different = 0
for id, entry in pairs(Categories.DIFFERENT) do
  different = different + 1
  check(known[id], "%s is not a Crystal move", id)
  check(entry[1] == "physical" or entry[1] == "special", "%s: bad category %s", id, tostring(entry[1]))
  check(Categories.TYPE[entry[2]] ~= nil, "%s: unknown type %s", id, tostring(entry[2]))
  check(Categories.TYPE[entry[2]] ~= entry[1],
    "%s is %s and its type %s already gives that: the entry is redundant", id, entry[1], entry[2])
  check(not Categories.STATUS[id], "%s is listed as status and as damaging", id)
end
check(different == 35, "35 moves change category, the table lists %d", different)
local status = 0
for id in pairs(Categories.STATUS) do
  status = status + 1
  check(known[id], "%s (status) is not a Crystal move", id)
end
check(status == 93, "93 status moves, the table lists %d", status)

-- Every move resolves, whatever its type, and the table's own entries win
-- over the type.
for _, id in ipairs(order) do
  for typeName in pairs(Categories.TYPE) do
    local c = Categories.of(id, typeName)
    check(c == "physical" or c == "special" or c == "status", "%s (%s) does not resolve", id, typeName)
  end
end
check(Categories.of("CRUNCH", "DARK") == "physical", "Crunch is physical")
check(Categories.of("SHADOW_BALL", "GHOST") == "special", "Shadow Ball is special")
check(Categories.of("TACKLE", "NORMAL") == "physical", "Tackle keeps its type's category")
check(Categories.of("SURF", "WATER") == "special", "Surf keeps its type's category")
check(Categories.of("CURSE", "CURSE_TYPE") == "status", "Curse is status")
check(Categories.of("NEW_MOVE", "NEW_TYPE") == nil, "an unknown type does not resolve")
check(Categories.byType("DARK") == "special", "Dark is special in Crystal")

-- The engine's type chart wins over the fallback list for a move the table
-- does not list (a mod's own type).
local types = { NEW_TYPE = { category = "special" }, NORMAL = { category = "physical" } }
check(Categories.of("NEW_MOVE", "NEW_TYPE", types) == "special", "the type chart's category is read")
check(Categories.of("HYPER_BEAM", "NORMAL", types) == "special", "the table wins over the type chart")

-- A mod can register its own move, and take it back.
Categories.register("NEW_MOVE", "physical")
check(Categories.of("NEW_MOVE", "NEW_TYPE", types) == "physical", "a registered move resolves")
Categories.unregister("NEW_MOVE")
check(Categories.of("NEW_MOVE", "NEW_TYPE", types) == "special", "unregister takes it back")
check(not pcall(Categories.register, "NEW_MOVE", "fast"), "a bad category is refused")

-- The entry gives other mods the table through its exports.
local FakeMod = dofile("mods/gleaming_split/tests/FakeMod.lua")
local fakeMod = FakeMod.new()
dofile("mods/gleaming_split/main.lua")(fakeMod)
check(fakeMod.exports.Categories == Categories, "main.lua exports the table")
check(fakeMod.exports.categoryOf("CRUNCH", "DARK") == "physical", "exports.categoryOf")
check(fakeMod.exports.enabled() == true, "SPLIT is on by default")

-- The manifest names this mod as the plan says.
local mf = assert(io.open("mods/gleaming_split/manifest.json", "rb"))
local modManifest = Json.decode(mf:read("*a"))
mf:close()
check(modManifest.id == "gleaming_split", "manifest id")
check(table.concat(modManifest.games, ",") == "gold,silver,crystal", "Gold, Silver and Crystal")
check(modManifest.conflicts[1] == "modern_johto", "conflicts with Modern Johto")

-- The player's own imported data, when given.
local data = os.getenv("CRYSTAL_DATA")
if data and data ~= "" then
  local moves = dofile(data .. "/moves.lua")
  for id, entry in pairs(Categories.DIFFERENT) do
    local move = moves[id]
    check(move and move.type == entry[2], "%s is %s in the imported data, the table says %s",
      id, move and tostring(move.type) or "missing", entry[2])
  end
  for id in pairs(Categories.STATUS) do
    local move = moves[id]
    check(move and move.power == 0, "%s (status) has power %s in the imported data",
      id, move and tostring(move.power) or "missing")
  end
  print("checked against " .. data)
else
  print("CRYSTAL_DATA not set: the check against imported data is skipped")
end

print(("%d checks, %d failed"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
