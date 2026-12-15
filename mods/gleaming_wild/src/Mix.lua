-- Gold's, Silver's and Crystal's wild Pokemon, mixed at every encounter
-- (docs/dev/wild-plan.md, PR 1).  No drawing and no state: the tables come
-- in, a table to roll comes out, so the tests hand it stand-ins.
--
-- One map and time of day holds up to ten species across the three
-- versions, more than a table's seven slots, so the three tables are never
-- merged into one: an encounter first picks a version, one in three each,
-- and then rolls that version's own table the way Crystal rolls its own
-- (slot odds and levels as that version has them).  A map a version has no
-- table for rolls Crystal's.
local Mix = {}

Mix.CRYSTAL, Mix.GOLD, Mix.SILVER = "CRYSTAL", "GOLD", "SILVER"
Mix.VERSIONS = { Mix.CRYSTAL, Mix.GOLD, Mix.SILVER }
Mix.TIMES = { "MORN", "DAY", "NITE" }

-- The rolls that read the map's grass or water table.  The Bug-Catching
-- Contest has its own list, and fishing, Headbutt and Rock Smash their own
-- hooks: those stay Crystal's.
Mix.KINDS = { wild = true, sweet_scent = true, script = true }
Mix.TERRAINS = { grass = true, water = true }

-- "3 PIDGEY 4 SENTRET" -> { { species = "PIDGEY", level = 3 }, ... }; a
-- species this game's data does not know is dropped with its slot left
-- empty (Crystal's roll then gives nothing for it, as for any empty slot).
function Mix.slots(text, pokemon)
  local out, i = {}, 0
  for level, species in tostring(text or ""):gmatch("(%d+) ([%w_]+)") do
    i = i + 1
    if not pokemon or pokemon[species] then
      out[i] = { species = species, level = tonumber(level) }
    else
      out[i] = {}
    end
  end
  return out
end

-- The raw tables (src/Tables.lua) in the engine's own shape, the same as
-- data.gen2Encounters:
--   built[VERSION].grass[map] = { map, rates = { MORN, DAY, NITE }, slots = { MORN = {..}, ... } }
--   built[VERSION].water[map] = { map, rate, slots = {..} }
function Mix.build(raw, pokemon)
  local built = {}
  for version, rows in pairs(raw or {}) do
    local grass, water = {}, {}
    for map, row in pairs(rows.grass or {}) do
      local rates, slots = {}, {}
      for i, time in ipairs(Mix.TIMES) do
        rates[time] = row.rates and row.rates[i] or 0
        slots[time] = Mix.slots(row[time], pokemon)
      end
      grass[map] = { map = map, rates = rates, slots = slots }
    end
    for map, row in pairs(rows.water or {}) do
      water[map] = { map = map, rate = row[1] or 0, slots = Mix.slots(row[2], pokemon) }
    end
    built[version] = { grass = grass, water = water }
  end
  return built
end

-- One of the three versions, one in three each, by `rng(n)` (1..n, as
-- love.math.random and math.random answer).
function Mix.pick(rng)
  local n = #Mix.VERSIONS
  local r = rng and tonumber(rng(n)) or 1
  r = math.floor(r)
  if r < 1 or r > n then r = 1 end
  return Mix.VERSIONS[r]
end

-- Whether this roll takes part in the mix.
function Mix.mixes(ctx)
  return type(ctx) == "table" and Mix.KINDS[ctx.kind] and Mix.TERRAINS[ctx.terrain] and ctx.mapId ~= nil
    and true or false
end

-- The tables the roll should read when `version` was picked: `tables` (what
-- the engine was about to roll, swarms already in) with this map's row of
-- `terrain` swapped for the version's.  Unchanged (the same table) when the
-- version is Crystal, has no row for the map, or the map's row is not
-- Crystal's own (`crystal`, data.gen2Encounters): a swarm (Crystal's own
-- _SwarmWildmonCheck) keeps its table.  The swap is a copy of the rows like
-- the engine's own Swarm.tables, so the game's data is never written.
function Mix.view(tables, crystal, built, version, mapId, terrain)
  if type(tables) ~= "table" or version == Mix.CRYSTAL then return tables end
  local own = built and built[version] and built[version][terrain]
  local entry = own and own[mapId]
  if not entry then return tables end
  local rows = tables[terrain]
  local crystalRows = crystal and crystal[terrain]
  if rows and crystalRows and rows[mapId] ~= crystalRows[mapId] then return tables end
  local view = {}
  for key, value in pairs(tables) do view[key] = value end
  local copy = {}
  for key, value in pairs(rows or {}) do copy[key] = value end
  copy[mapId] = entry
  view[terrain] = copy
  return view
end

-- Every species a version's tables hold, as a set.
function Mix.species(built, version)
  local out = {}
  local own = built and built[version]
  if not own then return out end
  for _, entry in pairs(own.grass or {}) do
    for _, time in ipairs(Mix.TIMES) do
      for _, slot in ipairs(entry.slots and entry.slots[time] or {}) do
        if slot.species then out[slot.species] = true end
      end
    end
  end
  for _, entry in pairs(own.water or {}) do
    for _, slot in ipairs(entry.slots or {}) do
      if slot.species then out[slot.species] = true end
    end
  end
  return out
end

return Mix
