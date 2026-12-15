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

-- ------------------------------------------------------------ the readers
--
-- What the Pokedex's Area, the DexNav, Gleaming Daily and Gleaming Runs'
-- randomizer read (docs/dev/wild-plan.md, PR 2).

Mix.GRASS_CHANCES = { 30, 30, 20, 10, 5, 4, 1 }
Mix.WATER_CHANCES = { 60, 30, 10 }

-- The three versions' rows of one map, one after the other, in one table
-- shaped like Crystal's: grass[map].slots[TIME] holds Crystal's seven slots
-- first, then Gold's, then Silver's (a version without a row for the map
-- adds nothing); water[map].slots likewise.  The rates are Crystal's (the
-- roll's gate).  Every other key is the encounters' own.  The slot tables
-- are the very ones the rolls read, so a mod that rewrites a slot in place
-- (Gleaming Runs' randomizer) rewrites what is rolled.  For readers that
-- ask "who lives here" and "how high": never rolled from.
function Mix.union(encounters, built)
  if type(encounters) ~= "table" then return encounters end
  local view = {}
  for key, value in pairs(encounters) do view[key] = value end
  local order = { encounters }
  for _, v in ipairs({ Mix.GOLD, Mix.SILVER }) do
    if built and built[v] then order[#order + 1] = built[v] end
  end
  for _, terrain in ipairs({ "grass", "water" }) do
    local rows = {}
    for _, source in ipairs(order) do
      for map, entry in pairs(source[terrain] or {}) do
        local row = rows[map]
        if not row then
          row = { map = map, rates = entry.rates, rate = entry.rate, slots = {} }
          rows[map] = row
        end
        if terrain == "grass" then
          for _, time in ipairs(Mix.TIMES) do
            local list = row.slots[time] or {}
            row.slots[time] = list
            for _, slot in ipairs(entry.slots and entry.slots[time] or {}) do list[#list + 1] = slot end
          end
        else
          for _, slot in ipairs(entry.slots or {}) do row.slots[#row.slots + 1] = slot end
        end
      end
    end
    view[terrain] = rows
  end
  return view
end

-- The mixed table of a map as the DexNav lists it: { species, level, share,
-- slot, list, version } per slot of each version's row (the one the roll
-- would read: a swarm or a missing row reads Crystal's), each slot's share
-- a third of its own; the chance of an encounter a step (Crystal's rate,
-- out of 1); Crystal's row's list.  nil when the map has no such table.
local function timeKey(daytime)
  if daytime == "DARK" or daytime == "NITE" then return "NITE" end
  return daytime == "MORN" and "MORN" or "DAY"
end

-- A row's slot list (grass: at `key`) and the chances its slots have.
local function rowList(row, terrain, key)
  if terrain == "grass" then return row.slots and (row.slots[key] or row.slots.DAY), Mix.GRASS_CHANCES end
  return row.slots, Mix.WATER_CHANCES
end

function Mix.entries(tables, crystal, built, mapId, terrain, daytime)
  local key = timeKey(daytime)
  local own = tables and tables[terrain] and tables[terrain][mapId]
  if not own then return nil end
  local out = {}
  local share = 1 / #Mix.VERSIONS
  for _, version in ipairs(Mix.VERSIONS) do
    local view = Mix.view(tables, crystal, built, version, mapId, terrain)
    local list, chances = rowList(view[terrain][mapId], terrain, key)
    for i, slot in ipairs(type(list) == "table" and list or {}) do
      if slot.species and chances[i] then
        out[#out + 1] = { species = slot.species, level = slot.level, share = share * chances[i] / 100, slot = i,
          list = list, version = version }
      end
    end
  end
  local rate = terrain == "grass" and own.rates and (own.rates[key] or own.rates.DAY) or own.rate
  return out, (tonumber(rate) or 0) / 256, (rowList(own, terrain, key))
end

return Mix
