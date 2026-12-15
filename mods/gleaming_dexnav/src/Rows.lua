-- What lives on a map, by way of meeting it: the DexNav's data, with no
-- drawing and no state.  Everything comes in through `input` (see
-- Rows.forMap), so the tests hand it typed tables and the mod hands it the
-- game's own.
--
-- A "way" is one way of meeting Pokemon on the map:
--   land      the grass (or a cave's floor) at one time of day
--   surf      the water, surfing
--   old, good, super   a rod, at one time of day (the rods' last rows
--             change between day and night)
--   headbutt  the map's trees
--   rocksmash the map's rocks
-- and each way holds rows, one per species, with its share of that way's
-- Pokemon, its levels and whether it was seen or caught.
--
-- The shares are Crystal's own: the grass slots' 30/30/20/10/5/4/1, the
-- water's 60/30/10, the rods' cumulative chances out of 256, the trees'
-- and rocks' percents.  A Headbutt tree is one of three kinds by where it
-- stands and the player's ID (engine/events/treemons.asm GetTreeScore): one
-- tree in ten is "rare" and uses the rare list, so the trees' row mixes the
-- two lists by how many battles each gives over all the trees.
local Rows = {}

Rows.GRASS_CHANCES = { 30, 30, 20, 10, 5, 4, 1 }
Rows.WATER_CHANCES = { 60, 30, 10 }
Rows.TIMES = { "MORN", "DAY", "NITE" }
Rows.RODS = {
  { way = "old", item = "OLD_ROD" },
  { way = "good", item = "GOOD_ROD" },
  { way = "super", item = "SUPER_ROD" },
}
-- The order the ways are listed in.
Rows.ORDER = { "land", "surf", "old", "good", "super", "headbutt", "rocksmash" }

-- A Headbutt on a tree, over all the trees (treemons.asm GetTreeMon): half
-- the trees are "bad" (a battle one time in ten, common list), four in ten
-- "good" (five in ten, common list), one in ten "rare" (eight in ten, rare
-- list).
Rows.TREE_COMMON = 0.5 * 0.1 + 0.4 * 0.5
Rows.TREE_RARE = 0.1 * 0.8
-- A smashed rock gives a battle four times in ten (World:rockMonEncounter).
Rows.ROCK_CHANCE = 0.4

-- Crystal keeps three lists; DARK (a dark cave's palette) reads the night's.
function Rows.timeKey(daytime)
  if daytime == "DARK" or daytime == "NITE" then return "NITE" end
  if daytime == "MORN" then return "MORN" end
  return "DAY"
end

local function isNight(daytime) return Rows.timeKey(daytime) == "NITE" end

-- ------------------------------------------------------------ the entries
--
-- An entry is one row of a table as Crystal rolls it: { species, level,
-- share } with the share out of 1; the same species may have several.

-- The grass (or cave) at a time of day, and its chance a step.
function Rows.grassEntries(tables, mapId, daytime)
  local entry = tables and tables.grass and tables.grass[mapId]
  if not (entry and entry.slots) then return nil end
  local key = Rows.timeKey(daytime)
  local slots = entry.slots[key] or entry.slots.DAY
  if type(slots) ~= "table" then return nil end
  local rate = entry.rates and (entry.rates[key] or entry.rates.DAY) or 0
  local out = {}
  for i, slot in ipairs(slots) do
    local share = Rows.GRASS_CHANCES[i]
    if share and slot.species then
      out[#out + 1] = { species = slot.species, level = slot.level, share = share / 100, slot = i }
    end
  end
  return out, (tonumber(rate) or 0) / 256, slots
end

-- The water, and its chance a step.
function Rows.waterEntries(tables, mapId)
  local entry = tables and tables.water and tables.water[mapId]
  if not (entry and entry.slots) then return nil end
  local out = {}
  for i, slot in ipairs(entry.slots) do
    local share = Rows.WATER_CHANCES[i]
    if share and slot.species then
      out[#out + 1] = { species = slot.species, level = slot.level, share = share / 100, slot = i }
    end
  end
  return out, (tonumber(entry.rate) or 0) / 256, entry.slots
end

-- A rod's row at a time of day: its own species, or the day's or night's
-- of its time group (TimeFishGroups), as Encounter.fish resolves it.
local function fishSlot(encounters, row, daytime)
  local key = isNight(daytime) and "nite" or "day"
  local slot = row[key]
  if not slot and row.timeGroup ~= nil then
    local groups = encounters and encounters.timeFishGroups
    local group = groups and groups[row.timeGroup]
    slot = group and group[key]
  end
  return slot or row
end

-- A rod ("old", "good", "super") on a fish group at a time of day, and the
-- chance of a bite.  The rows' chances are cumulative out of 256; the
-- shares are of the bites, so they add up to the whole.
function Rows.fishEntries(encounters, groupId, rod, daytime)
  local group = encounters and encounters.fishGroups and encounters.fishGroups[groupId]
  local list = group and group[rod]
  if type(list) ~= "table" or #list == 0 then return nil end
  local last = tonumber(list[#list].chance) or 0
  if last <= 0 then return nil end
  local out, prev = {}, 0
  for _, row in ipairs(list) do
    local chance = tonumber(row.chance) or prev
    local slot = fishSlot(encounters, row, daytime)
    if chance > prev and slot.species and slot.species ~= 0 and slot.species ~= "NO_ITEM" then
      out[#out + 1] = { species = slot.species, level = slot.level, share = (chance - prev) / last }
    end
    prev = math.max(prev, chance)
  end
  return out, (tonumber(group.chance) or 0) / 256, list
end

-- A percent list (trees, rocks), each row's share times `weight`.
local function percentEntries(out, list, weight)
  local total = 0
  for _, row in ipairs(list or {}) do total = total + (tonumber(row.chance) or 0) end
  if total <= 0 then return end
  for _, row in ipairs(list) do
    local chance = tonumber(row.chance) or 0
    if chance > 0 and row.species then
      out[#out + 1] = { species = row.species, level = row.level, share = weight * chance / total }
    end
  end
end

-- The map's Headbutt trees, and the chance of a battle on a tree.
function Rows.treeEntries(encounters, mapId)
  local setName = encounters and encounters.trees and encounters.trees[mapId]
  if not setName or setName == "TREEMON_SET_NONE" then return nil end
  local set = encounters.treeSets and encounters.treeSets[setName]
  if type(set) ~= "table" then return nil end
  local common = (set.common and #set.common > 0) and Rows.TREE_COMMON or 0
  local rare = (set.rare and #set.rare > 0) and Rows.TREE_RARE or 0
  if common + rare <= 0 then return nil end
  local out = {}
  percentEntries(out, set.common, common / (common + rare))
  percentEntries(out, set.rare, rare / (common + rare))
  return out, common + rare, set
end

-- The map's Rock Smash rocks, and the chance of a battle on a rock.
function Rows.rockEntries(encounters, mapId)
  local setName = encounters and encounters.rocks and encounters.rocks[mapId]
  local set = setName and encounters.treeSets and encounters.treeSets[setName]
  if type(set) ~= "table" or not set.common or #set.common == 0 then return nil end
  local out = {}
  percentEntries(out, set.common, 1)
  return out, Rows.ROCK_CHANCE, set
end

-- ------------------------------------------------------- other mods' say

-- The engine's preview of a grass or water table (`encounter.table`, which
-- other mods may change) against the table's own entries.  The same
-- distribution leaves the entries as they are; another one wins: a
-- species it drops goes, a new one comes with no level, and the rest take
-- its shares.
function Rows.reweigh(entries, dist)
  if type(dist) ~= "table" then return entries end
  local total = 0
  for _, weight in pairs(dist) do total = total + math.max(0, tonumber(weight) or 0) end
  if total <= 0 then return entries end
  local own = {}
  for _, e in ipairs(entries) do own[e.species] = (own[e.species] or 0) + e.share end
  local same = true
  for species, share in pairs(own) do
    if math.abs(share - (tonumber(dist[species]) or 0) / total) > 1e-6 then same = false end
  end
  for species, weight in pairs(dist) do
    if (tonumber(weight) or 0) > 0 and not own[species] then same = false end
  end
  if same then return entries end
  local out = {}
  for _, e in ipairs(entries) do
    local want = (tonumber(dist[e.species]) or 0) / total
    if want > 0 then
      local copy = {}
      for k, v in pairs(e) do copy[k] = v end
      copy.share = want * e.share / own[e.species]
      out[#out + 1] = copy
    end
  end
  local extra = {}
  for species, weight in pairs(dist) do
    if (tonumber(weight) or 0) > 0 and not own[species] then extra[#extra + 1] = species end
  end
  table.sort(extra)
  for _, species in ipairs(extra) do
    out[#out + 1] = { species = species, share = dist[species] / total }
  end
  return out
end

-- ------------------------------------------------------------- the rows

-- Entries to rows: one per species (after `scale`, which may raise an
-- entry's level and evolve it), with the shares added up, the lowest and
-- highest level, the table species it came from (`bases`, in the table's
-- order) and the Pokedex's seen and caught.  Sorted by share, the largest
-- first, then by the table's order.
function Rows.group(entries, opts)
  opts = opts or {}
  local byId, rows = {}, {}
  for i, e in ipairs(entries) do
    local species, level = e.species, e.level
    if opts.scale and level then
      local scaled = opts.scale(e)
      if type(scaled) == "table" then species, level = scaled.species or species, scaled.level or level end
    end
    local row = byId[species]
    if not row then
      row = { species = species, share = 0, bases = {}, order = i }
      byId[species] = row
      rows[#rows + 1] = row
    end
    row.share = row.share + (e.share or 0)
    if level then
      row.min = math.min(row.min or level, level)
      row.max = math.max(row.max or level, level)
    end
    local known = false
    for _, b in ipairs(row.bases) do if b == e.species then known = true end end
    if not known then row.bases[#row.bases + 1] = e.species end
  end
  local dex = opts.dex
  for _, row in ipairs(rows) do
    row.seen = dex and dex.seen and dex.seen[row.species] == true or false
    row.caught = dex and dex.caught and dex.caught[row.species] == true or false
  end
  table.sort(rows, function(a, b)
    if math.abs(a.share - b.share) > 1e-9 then return a.share > b.share end
    return a.order < b.order
  end)
  for _, row in ipairs(rows) do row.order = nil end
  return rows
end

-- What lives on a map at a time of day, as a list of ways in Rows.ORDER,
-- each { way, chance, rows, daytime (land and rods), land and cave (land:
-- Rows.landKind) }.
--
-- input:
--   mapId       the map
--   map         its record (environment, fishGroup)
--   encounters  the game's wild tables (data.gen2Encounters)
--   tables      the same with a swarm in place (Roamers.Swarm.tables), or
--               nil for `encounters`
--   fishGroup   the map's fish group after a fishing swarm's swap, or nil
--               for the map's own
--   daytime     MORN, DAY, NITE or DARK (nil: DAY)
--   dex         the save's Pokedex ({ seen, caught })
--   rods        { OLD_ROD = true, ... }: only these rods (nil: all three)
--   preview     fn(terrain, daytime) -> the engine's distribution, or nil
--   scale       fn(entry, ctx) -> { species, level } or nil, where ctx is
--               { way, mapId, daytime, list } (WILD SCALING's preview)
--   mixed       fn(tables, mapId, terrain, daytime) -> entries, chance, list
--               or nil: the grass and water as Gleaming Wild mixes them
--               (each entry may carry its own `list`); it replaces the
--               table's own entries and the preview
function Rows.forMap(input)
  local mapId, enc = input.mapId, input.encounters
  local tables = input.tables or enc
  local daytime = input.daytime or "DAY"
  local out = {}
  local function add(way, entries, chance, list, extra)
    if not entries or #entries == 0 then return end
    local scale
    if input.scale then
      local ctx = { way = way, mapId = mapId, daytime = daytime, list = list }
      scale = function(e) return input.scale(e, ctx) end
    end
    local rows = Rows.group(entries, { dex = input.dex, scale = scale })
    if #rows == 0 then return end
    local w = { way = way, chance = chance, rows = rows }
    for k, v in pairs(extra or {}) do w[k] = v end
    out[#out + 1] = w
  end
  local function preview(terrain, entries)
    if not (entries and input.preview) then return entries end
    return Rows.reweigh(entries, input.preview(terrain, daytime))
  end

  local function entries(terrain, own)
    local e, chance, list
    if input.mixed then e, chance, list = input.mixed(tables, mapId, terrain, daytime) end
    if e then return e, chance, list end
    e, chance, list = own(tables, mapId, daytime)
    return preview(terrain, e), chance, list
  end
  local land, landChance, landList = entries("grass", Rows.grassEntries)
  local kind = Rows.landKind(input.map)
  add("land", land, landChance, landList,
    { daytime = Rows.timeKey(daytime), cave = kind == "cave", land = kind })
  local surf, surfChance, surfList = entries("water", function(t, m) return Rows.waterEntries(t, m) end)
  add("surf", surf, surfChance, surfList)
  -- The rods, where the map has water to surf on (Crystal gives a map with
  -- no water a fish group all the same).
  if surf then
    local group = input.fishGroup or (input.map and input.map.fishGroup)
    if group and group ~= 0 and group ~= "FISHGROUP_NONE" then
      for _, rod in ipairs(Rows.RODS) do
        if not input.rods or input.rods[rod.item] then
          local e, chance, list = Rows.fishEntries(enc, group, rod.way, daytime)
          add(rod.way, e, chance, list, { daytime = isNight(daytime) and "NITE" or "DAY", item = rod.item })
        end
      end
    end
  end
  local trees, treeChance, treeSet = Rows.treeEntries(enc, mapId)
  add("headbutt", trees, treeChance, treeSet)
  local rocks, rockChance, rockSet = Rows.rockEntries(enc, mapId)
  add("rocksmash", rocks, rockChance, rockSet)
  return out
end

-- What the land of a map is: "cave" (a cave's floor), "floor" (a
-- building's: the towers, the Ruins of Alph's chamber) or "grass".  By the
-- map's environment, but Crystal files Ilex Forest under CAVE: its forest
-- tileset makes it grass.
function Rows.landKind(map)
  local env = type(map) == "table" and map.environment
  if type(map) == "table" and map.tileset == "TILESET_FOREST" then return "grass" end
  if env == "CAVE" then return "cave" end
  if env == "DUNGEON" then return "floor" end
  return "grass"
end
function Rows.isCave(map) return Rows.landKind(map) == "cave" end

-- Every species of the map, over the three times of day and every way
-- (all rods): { [species] = true } and the count.  The area's count of
-- the DexNav reads it with `dex` to say how many are caught.
function Rows.areaSpecies(input)
  local all, n = {}, 0
  for _, time in ipairs(Rows.TIMES) do
    local copy = {}
    for k, v in pairs(input) do copy[k] = v end
    copy.daytime, copy.rods = time, nil
    for _, way in ipairs(Rows.forMap(copy)) do
      for _, row in ipairs(way.rows) do
        if not all[row.species] then all[row.species] = true; n = n + 1 end
      end
    end
  end
  return all, n
end

return Rows
