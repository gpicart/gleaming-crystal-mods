-- The packs through gen1recomp's own code (docs/dev/packs-plan.md, PR 1),
-- the way a player meets them, with a made-up Release in place of GitHub:
--
--   * the launcher's Dependency Resolver (LauncherMods.checkDependencies)
--     lists every dependency of a pack as missing and required, with this
--     repository as its source, on each game the pack runs on;
--   * "Pull All Available" fetches each one from the repository's latest
--     Release, and ModUpdate picks the zip tools/release.sh names
--     <id>-<version>.zip, never another mod's;
--   * with everything installed the resolver has nothing left to ask;
--   * the loader loads a pack with its members on each of its games, and
--     leaves it out when a member is missing.
--
-- Two things the launcher does today are checked as they are, so that a new
-- engine pin that changes them shows up here and the packs' READMEs get
-- revisited:
--   * after an install from the mod index (and after each pulled
--     dependency) the launcher checks a stub {id = ...}, which carries no
--     dependencies, so the resolver opens only for a zip dropped on the
--     launcher or from the mod's Check dependencies button;
--   * the loader counts a dependency's games by generation, so a dependency
--     limited to Crystal still counts on Gold: that is why every pack is for
--     the games all its members run on (Crystal, today).
--
-- No ROM, no network.  The real download is the owner's check after the
-- first public Release.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local GameVersion = require("src.core.GameVersion")
local Json = require("src.link.Json")
local LauncherMods = require("src.mods.LauncherMods")
local Manifest = require("src.mods.Manifest")
local ModTargets = require("src.mods.ModTargets")
local ModUpdate = require("src.mods.ModUpdate")

local REPO = "gpicart/gleaming-crystal-mods"
local DEV_ONLY = { gleaming_debug = true }

local function readFile(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

local ids = {}
local p = assert(io.popen("ls mods"))
for name in p:lines() do
  if readFile("mods/" .. name .. "/manifest.json") then ids[#ids + 1] = name end
end
p:close()
table.sort(ids)

local raw, parsed, packs = {}, {}, {}
for _, id in ipairs(ids) do
  raw[id] = Json.decode(readFile("mods/" .. id .. "/manifest.json"))
  parsed[id] = Manifest.validate(raw[id], "mods/" .. id)
  if id:match("^gleaming_pack_") then packs[#packs + 1] = id end
end
local version = raw.gleaming_ui.version
T.eq(#packs, 7, "seven packs")

-- The Release tools/release.sh makes: every released mod's zip and its
-- .sha256, packs included, plus the cartridges' files of PR 2 (named so
-- that none starts with a mod's id).
local assets = {}
local function asset(name)
  assets[#assets + 1] = { name = name, size = 1000,
    browser_download_url = "https://github.com/" .. REPO .. "/releases/download/v" .. version .. "/" .. name }
end
for _, id in ipairs(ids) do
  if not DEV_ONLY[id] then
    asset(id .. "-" .. version .. ".zip")
    asset(id .. "-" .. version .. ".zip.sha256")
  end
end
for _, cart in ipairs({ "gleaming_complete", "gleaming_hard" }) do
  asset(cart .. ".g1rcart")
  asset("cart-" .. cart .. ".zip")
end
-- GitHub lists assets by name; shuffle-proof: the longest ids first, so a
-- prefix pick (gleaming_dex for gleaming_dexnav) would show.
table.sort(assets, function(a, b) return a.name > b.name end)
local releaseDoc = { tag_name = "v" .. version, name = "v" .. version, assets = assets, body = "" }

local function specsFor(pack, game)
  local out = {}
  for _, spec in ipairs(parsed[pack].dependencySpecs) do
    if ModTargets.specApplies(spec, game) then out[#out + 1] = spec.id end
  end
  table.sort(out)
  return out
end

local installedAll = {}
for _, id in ipairs(ids) do installedAll[#installedAll + 1] = parsed[id] end

for _, pack in ipairs(packs) do
  local m = parsed[pack]
  for _, game in ipairs(raw[pack].games) do
    local res = LauncherMods.checkDependencies(m, nil, game, {})
    T.check(res.hasIssues, pack .. " on " .. game .. ": the resolver opens with missing dependencies")
    local listed = {}
    for _, dep in ipairs(res.deps) do
      listed[#listed + 1] = dep.id
      T.eq(dep.status, "missing", pack .. " on " .. game .. ": " .. dep.id .. " missing")
      T.eq(dep.optional, false, pack .. " on " .. game .. ": " .. dep.id .. " required, so Pull All takes it")
      T.eq(dep.github, REPO, pack .. " on " .. game .. ": " .. dep.id .. " pulled from this repository")
      -- Pull All: _startDepPull -> the latest Release -> parseRelease's zip.
      local rel = ModUpdate.parseRelease(releaseDoc, dep.id)
      T.eq(rel and rel.version, version, dep.id .. ": the Release's version")
      T.eq(rel and rel.zip and rel.zip.name, dep.id .. "-" .. version .. ".zip", dep.id .. ": its own zip")
    end
    table.sort(listed)
    T.eq(table.concat(listed, ","), table.concat(specsFor(pack, game), ","),
      pack .. " on " .. game .. ": every dependency for this game, no other")
    local done = LauncherMods.checkDependencies(m, nil, game, installedAll)
    T.check(not done.hasIssues, pack .. " on " .. game .. ": nothing left once everything is installed")
  end
  -- The pack's own zip.
  local own = ModUpdate.parseRelease(releaseDoc, pack)
  T.eq(own and own.zip and own.zip.name, pack .. "-" .. version .. ".zip", pack .. ": its own zip")

  -- Today's launcher: a stub after an index install carries no dependencies.
  local stub = LauncherMods.checkDependencies({ id = pack }, nil, nil, installedAll)
  T.eq(#stub.deps, 0, pack .. ": an index install does not open the resolver by itself (README says so)")
end

-- A dependency limited to Crystal still applies on Gold, by generation.
T.check(ModTargets.specApplies({ id = "x", games = { "crystal" } }, "gold", 2),
  "the loader takes a Crystal-only dependency on Gold too (packs stay on their members' common games)")

-- The loader: the pack's own files with stand-in members (each with its real
-- manifest, an entry that does nothing), on each game of the pack.
local function packFs(pack, without)
  local files = {}
  for _, f in ipairs({ "manifest.json", "main.lua" }) do
    files["mods/" .. pack .. "/" .. f] = readFile("mods/" .. pack .. "/" .. f)
  end
  for _, spec in ipairs(parsed[pack].dependencySpecs) do
    if spec.id ~= without then
      local stand = {}
      for k, v in pairs(raw[spec.id]) do stand[k] = v end
      stand.dependencies, stand.optional_dependencies, stand.permissions = {}, {}, {}
      files["mods/" .. spec.id .. "/manifest.json"] = Json.encode(stand)
      files["mods/" .. spec.id .. "/main.lua"] = "return function() end"
    end
  end
  return T.sdk.memfs(files)
end

local before = GameVersion.get()
for _, pack in ipairs(packs) do
  for _, game in ipairs(raw[pack].games) do
    GameVersion.set(game)
    local run = T.sdk.loadMods({ "mods/" .. pack }, { fs = packFs(pack), generation = 2 })
    local entry = run.loader.mods[pack]
    T.check(entry ~= nil and entry.state == "loaded", pack .. " on " .. game .. ": loads ("
      .. tostring(entry and (entry.error or entry.skipReason)) .. ")")
    for _, id in ipairs(specsFor(pack, game)) do
      local dep = run.loader.mods[id]
      T.check(dep ~= nil and dep.state == "loaded", pack .. " on " .. game .. ": " .. id .. " loads")
    end
    run.release()
  end
  GameVersion.set(raw[pack].games[#raw[pack].games])
  local first = parsed[pack].dependencySpecs[#parsed[pack].dependencySpecs].id
  local run = T.sdk.loadMods({ "mods/" .. pack }, { fs = packFs(pack, first), generation = 2 })
  local entry = run.loader.mods[pack]
  T.check(entry == nil or entry.state ~= "loaded", pack .. ": left out without " .. first)
  run.release()
end
GameVersion.set(before)

T.finish("packs launcher")
