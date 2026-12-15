-- The packs (docs/dev/packs-plan.md, PR 1): the rules every
-- mods/gleaming_pack_*/ folder keeps, read from the repository itself.
--
--   * every released mod but gleaming_unlocks is a member of exactly one
--     pack, the one the plan names;
--   * a pack's dependencies are its members and every hard dependency they
--     have, at any depth, flat: the launcher's Dependency Resolver only
--     offers the pack's own list;
--   * every dependency is a released mod of this repository, with this
--     repository as its source and a range its version meets;
--   * a pack runs on the games every one of its dependencies runs on, and
--     asks for each one on all of them: gen1recomp's loader counts a
--     dependency's games by generation (ModTargets.specApplies), so a
--     dependency on Crystal only would still be required on Gold;
--   * a pack has the repository's version, no options, no permissions, no
--     optional dependencies and an index listing tagged "pack";
--   * the pack and each member are tagged pack-<name> in the index, at most
--     the index's eight tags.
--
-- No ROM.  The launcher's side is tests/packs_launcher_test.lua.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Json = require("src.link.Json")
local Manifest = require("src.mods.Manifest")
local Semver = require("src.mods.Semver")

local REPO = "gpicart/gleaming-crystal-mods"
local DEV_ONLY = { gleaming_debug = true }        -- tools/release.sh DEV_ONLY
local NO_PACK = { gleaming_unlocks = true }       -- hides what the others show
local GAMES = { "gold", "silver", "crystal" }

-- The plan's table: the members of each pack.  A dependency a pack carries
-- only because a member needs it is not listed here.
local MEMBERS = {
  gleaming_pack_look = { "gleaming_ui", "gleaming_menus", "gleaming_party", "gleaming_box", "gleaming_dex",
    "gleaming_pokegear", "gleaming_battle", "gleaming_card", "gleaming_moments", "gleaming_voxel" },
  gleaming_pack_modern = { "gleaming_split", "gleaming_moveset", "gleaming_abilities", "gleaming_natures",
    "gleaming_evs", "gleaming_ivs", "gleaming_items" },
  gleaming_pack_challenge = { "gleaming_ai", "gleaming_difficulty", "gleaming_scaling", "gleaming_runs" },
  gleaming_pack_comforts = { "gleaming_comforts", "gleaming_exp" },
  gleaming_pack_world = { "gleaming_clock", "gleaming_agenda", "gleaming_daily", "gleaming_rockets",
    "gleaming_rivals", "gleaming_house" },
  gleaming_pack_postgame = { "gleaming_frontier", "gleaming_rematch", "gleaming_records" },
  gleaming_pack_collector = { "gleaming_dexnav", "gleaming_shiny", "gleaming_wild", "gleaming_celebi" },
}

local function readFile(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

local function readJson(path)
  local text = readFile(path)
  return text and Json.decode(text) or nil
end

local function set(list)
  local out = {}
  for _, v in ipairs(list or {}) do out[v] = true end
  return out
end

local function sorted(map)
  local out = {}
  for k in pairs(map) do out[#out + 1] = k end
  table.sort(out)
  return out
end

-- Every mod folder, by its manifest.
local ids = {}
local p = assert(io.popen("ls mods"))
for name in p:lines() do
  if readFile("mods/" .. name .. "/manifest.json") then ids[#ids + 1] = name end
end
p:close()
table.sort(ids)

local raw, parsed = {}, {}
for _, id in ipairs(ids) do
  raw[id] = readJson("mods/" .. id .. "/manifest.json")
  local ok, m = pcall(Manifest.validate, raw[id], "mods/" .. id)
  T.check(ok, id .. ": the engine reads the manifest (" .. tostring(not ok and m or "") .. ")")
  parsed[id] = ok and m or nil
end

local packs, released = {}, {}
for _, id in ipairs(ids) do
  if id:match("^gleaming_pack_") then packs[#packs + 1] = id
  elseif not DEV_ONLY[id] then released[id] = true end
end

T.eq(table.concat(packs, ","), table.concat(sorted(MEMBERS), ","), "the six packs of the plan, no other")

-- One version for the whole repository.
local version = raw.gleaming_ui and raw.gleaming_ui.version
for _, id in ipairs(ids) do
  T.eq(raw[id] and raw[id].version, version, id .. ": the repository's version")
end

-- Every released mod but unlocks is in exactly one pack.
local packOf = {}
for pack, members in pairs(MEMBERS) do
  for _, m in ipairs(members) do
    T.check(released[m] == true, pack .. ": member " .. m .. " is a released mod here")
    T.check(packOf[m] == nil, m .. ": in one pack only (" .. tostring(packOf[m]) .. ", " .. pack .. ")")
    packOf[m] = pack
  end
end
for id in pairs(released) do
  if NO_PACK[id] then
    T.check(packOf[id] == nil, id .. ": left out of every pack")
  else
    T.check(packOf[id] ~= nil, id .. ": a member of a pack")
  end
end

-- Each listing is tagged with its pack: pack-<name> on the pack and on each
-- member, so the index's search by tag lists them together; no other mod
-- carries a pack tag.
local listed = {}
for id in pairs(released) do listed[#listed + 1] = id end
for _, id in ipairs(packs) do listed[#listed + 1] = id end
for _, id in ipairs(listed) do
  local listing = readJson("docs/dev/index-listing/" .. id .. "/meta.json")
  local want = id:match("^gleaming_pack_") and id or packOf[id]
  local packTags = {}
  for _, tag in ipairs(listing and listing.tags or {}) do
    if tag:match("^pack%-") then packTags[#packTags + 1] = tag end
  end
  local expect = want and ("pack-" .. want:gsub("^gleaming_pack_", "")) or ""
  T.eq(table.concat(packTags, ","), expect, id .. ": the listing's pack tag")
  T.check(listing == nil or #listing.tags <= 8, id .. ": at most the index's 8 tags")
end

-- A mod's hard dependencies, at every depth.
local function closure(list)
  local out, order = {}, {}
  local function visit(id)
    if out[id] then return end
    out[id] = true
    for _, spec in ipairs(parsed[id] and parsed[id].dependencySpecs or {}) do visit(spec.id) end
    order[#order + 1] = id
  end
  for _, id in ipairs(list) do visit(id) end
  return out, order
end

for _, pack in ipairs(packs) do
  local m, r = parsed[pack], raw[pack]
  if m then
    local members = MEMBERS[pack]
    local want = closure(members)
    local have = {}
    for _, spec in ipairs(m.dependencySpecs) do
      T.check(have[spec.id] == nil, pack .. ": " .. spec.id .. " listed once")
      have[spec.id] = spec
    end
    T.eq(table.concat(sorted(have), ","), table.concat(sorted(want), ","),
      pack .. ": its dependencies are its members and their hard dependencies, flat")

    -- The pack runs where all of them run.
    local packGames = {}
    for _, g in ipairs(GAMES) do
      local all = true
      for id in pairs(want) do
        if not (raw[id] and set(raw[id].games)[g]) then all = false end
      end
      if all then packGames[#packGames + 1] = g end
    end
    T.eq(table.concat(r.games, ","), table.concat(packGames, ","), pack .. ": the games all its dependencies run on")
    for id, spec in pairs(have) do
      local dep = raw[id]
      T.check(released[id] == true and not id:match("^gleaming_pack_"), pack .. ": " .. id .. " is a released mod")
      T.eq(spec.github, REPO, pack .. ": " .. id .. " comes from this repository")
      T.check(spec.range ~= nil and dep ~= nil and Semver.satisfies(dep.version, spec.range),
        pack .. ": " .. id .. " " .. tostring(spec.range) .. " takes version " .. tostring(dep and dep.version))
      T.check(spec.games == nil, pack .. ": " .. id .. " is asked for on every game of the pack")
    end

    T.eq(#(r.optional_dependencies or {}), 0, pack .. ": no optional dependencies")
    T.eq(#(r.conflicts or {}), 0, pack .. ": no conflicts")
    T.eq(#(r.permissions or {}), 0, pack .. ": no permissions")
    T.eq(r.github, REPO, pack .. ": this repository for updates")
    T.check(r.name:match("^Gleaming Pack: ") ~= nil, pack .. ": named Gleaming Pack: ...")

    -- The entry only logs: no options, no hooks, no save data.
    local main = readFile("mods/" .. pack .. "/main.lua") or ""
    local code = main:gsub("%-%-[^\n]*", "")
    T.check(not code:find("options") and not code:find("hooks") and not code:find("events")
      and not code:find("require") and not code:find("save"), pack .. ": main.lua only logs")
    T.check(readFile("mods/" .. pack .. "/README.md") ~= nil, pack .. ": has a README")

    local listing = readJson("docs/dev/index-listing/" .. pack .. "/meta.json")
    T.check(listing ~= nil, pack .. ": has an index listing")
    if listing then
      T.eq(listing.id, pack, pack .. ": the listing's id")
      T.eq(table.concat(listing.games, ","), table.concat(r.games, ","), pack .. ": the listing's games")
      local tags = set(listing.tags)
      T.check(tags.pack == true, pack .. ": the listing is tagged pack")
      for _, g in ipairs(r.games) do T.check(tags[g] == true, pack .. ": the listing is tagged " .. g) end
      T.check(#listing.summary <= 200, pack .. ": the listing's summary fits the index's 200")
    end
    T.check(readFile("docs/dev/index-listing/" .. pack .. "/description.md") ~= nil,
      pack .. ": has an index description")
  end
end

T.finish("packs")
