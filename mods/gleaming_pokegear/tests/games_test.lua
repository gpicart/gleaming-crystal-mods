-- Gleaming Pokegear on Gold and Silver: gen1recomp's own loader loads it,
-- beside Gleaming UI, with Gold, Silver or Crystal as the running game.  No ROM: the
-- real games are the drivers' (tests/drivers/*.lua with VERSION=gold or
-- silver).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local ModTargets = require("src.mods.ModTargets")

local ID = "gleaming_pokegear"
local MOD = "mods/" .. ID

local function readJson(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return Json.decode(text)
end

local manifest = readJson(MOD .. "/manifest.json")
local listing = readJson("docs/dev/index-listing/" .. ID .. "/meta.json")
local games, unknown = ModTargets.normalize(manifest.games)
T.eq(table.concat(games, ","), "gold,silver,crystal", "the manifest names Gold, Silver and Crystal")
T.eq(#unknown, 0, "every game it names is one gen1recomp knows")
T.eq(table.concat(listing.games, ","), table.concat(manifest.games, ","), "the index listing names the same games")

local before = GameVersion.get()
for _, version in ipairs({ "gold", "silver", "crystal" }) do
  GameVersion.set(version)
  local run = T.sdk.loadMods({ "mods/gleaming_ui", MOD }, { data = T.fixtures.fresh(), generation = 2 })
  for _, id in ipairs({ "gleaming_ui", ID }) do
    local entry = run.mods[id]
    T.check(entry ~= nil and entry.state == "loaded",
      version .. ": " .. id .. " loaded (" .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
  end
  -- The choice that keeps the game's own screen: CRYSTAL on Crystal,
  -- ORIGINAL on Gold and Silver, its value "crystal" on all three.
  local want = version == "crystal" and "CRYSTAL" or "ORIGINAL"
  local labels, good = {}, true
  for _, row in ipairs(run.loader.optionSchemas[ID] or {}) do
    for _, c in ipairs(row.choices or {}) do
      if c[2] == "crystal" then
        labels[#labels + 1] = tostring(c[1])
        good = good and c[1] == want
      end
    end
  end
  T.check(good and #labels > 0, version .. ": the game's own screen reads " .. want
    .. " (" .. table.concat(labels, ", ") .. ")")
  run.release()
end
GameVersion.set(before)

T.finish(ID .. " games")
