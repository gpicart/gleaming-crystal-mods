-- The day's outbreak (docs/dev/events-plan.md, gleaming_daily PR 2,
-- decision 8).
--
-- Every day one route has an outbreak of one species that does not live
-- there.  Not Crystal's swarms (the phone's), which stay as they are.
--
--   * the route: a route of Johto with tall grass; Kanto's routes join once
--     the player has entered the Hall of Fame;
--   * the species: one met on land somewhere in Crystal (the grass and the
--     caves, the grass swarms, the Headbutt trees and the rocks; never one
--     met only in the water or on a rod), none of the "no eggs"
--     group (the legendaries, Unown and the babies), none the route already
--     has, none first met more than ten levels above the route's
--     (no Ursaring at level 3 on Route 29), and none that a Pokemon only
--     reaches by levelling past the route's level (no Arbok, which Ekans
--     becomes at 22, at level 3 on Route 29);
--   * both from the day and the trainer ID (src/Today.lua), so the outbreak
--     is the same all day and differs between players;
--   * it takes the route's third grass slot (Crystal's 20%) in the morning,
--     the day and the night, at that slot's level.  The next day the slot
--     is Crystal's again.
--
-- Oak's Pokemon Talk tells it: on a day it has not told it yet, the first
-- "OAK: <MON> / may be seen around / <PLACE>." of the show names the
-- outbreak in place of its own roll.
local Today = require((...):gsub("Outbreak$", "Today"))

local Outbreak = {}

Outbreak.SLOT = 3
Outbreak.SALT = "outbreak"
-- How far above the route's level a species may be first met in the wild.
Outbreak.LEVEL_SPAN = 10

local function sortedKeys(t)
  local out = {}
  for k in pairs(t) do out[#out + 1] = k end
  table.sort(out)
  return out
end

-- Kanto's routes: 1 to 25 and 28.  Johto's: 26, 27 and 29 to 46.
function Outbreak.region(map)
  local n = tonumber(tostring(map):match("^ROUTE_(%d+)$"))
  if not n then return nil end
  if n <= 25 or n == 28 then return "kanto" end
  return "johto"
end

-- Every { species, level } inside `t`, as fn(species, level).
local function walk(t, fn, seen)
  if type(t) ~= "table" or seen[t] then return end
  seen[t] = true
  if type(t.species) == "string" then fn(t.species, tonumber(t.level)) end
  for _, v in pairs(t) do
    if type(v) == "table" then walk(v, fn, seen) end
  end
end

local function noEggs(def)
  for _, g in ipairs(type(def) == "table" and def.eggGroups or {}) do
    if tostring(g):match("NONE") then return true end
  end
  return false
end

-- The third grass slot's highest and lowest level over the times of day.
local function thirdSlotLevels(slots)
  local top, floor
  for _, list in pairs(slots) do
    local slot = type(list) == "table" and list[Outbreak.SLOT]
    local level = slot and slot.level
    if level and (top == nil or level > top) then top = level end
    if level and (floor == nil or level < floor) then floor = level end
  end
  return top, floor
end

-- The pools, from the game's wild tables (data.gen2Encounters) and species
-- (data.pokemon): { johto = {maps}, kanto = {maps}, species = {ids},
-- minLevel = {id -> level}, reach = {id -> level}, onRoute = {map -> {id ->
-- true}}, level = {map -> the third slot's highest level}, floor = {map ->
-- its lowest} }, every list sorted.
function Outbreak.build(encounters, pokemon)
  encounters, pokemon = encounters or {}, pokemon or {}
  local pools = { johto = {}, kanto = {}, species = {}, minLevel = {}, reach = {}, onRoute = {}, level = {},
    floor = {} }
  local minLevel = pools.minLevel
  local seen = {}
  -- The land's species, and the lowest level each is met at anywhere.
  local land = {}
  for _, kind in ipairs({ "grass", "swarmGrass", "treeSets" }) do
    walk(encounters[kind], function(species) land[species] = true end, {})
  end
  for _, kind in ipairs({ "grass", "water", "fishGroups", "timeFishGroups", "treeSets", "swarmGrass",
      "swarmWater" }) do
    walk(encounters[kind], function(species, level)
      level = level or 100
      if minLevel[species] == nil or level < minLevel[species] then minLevel[species] = level end
    end, seen)
  end
  local grass = encounters.grass or {}
  for _, map in ipairs(sortedKeys(grass)) do
    local region = Outbreak.region(map)
    local row = grass[map]
    if region and type(row) == "table" and type(row.slots) == "table" then
      local here = {}
      walk(row, function(species) here[species] = true end, {})
      for _, kind in ipairs({ "water", "swarmGrass", "swarmWater" }) do
        walk(encounters[kind] and encounters[kind][map], function(species) here[species] = true end, {})
      end
      local top, floor = thirdSlotLevels(row.slots)
      if top then
        local list = pools[region]
        list[#list + 1] = map
        pools.onRoute[map] = here
        pools.level[map] = top
        pools.floor[map] = floor
      end
    end
  end
  for _, id in ipairs(sortedKeys(minLevel)) do
    local def = pokemon[id]
    if land[id] and type(def) == "table" and not noEggs(def) then
      pools.species[#pools.species + 1] = id
      pools.reach[id] = Outbreak.reachLevel(pokemon, id)
    end
  end
  return pools
end

-- The lowest level a Pokemon can have as `species` by levelling up from
-- its first stage: 0 for a first stage, the level of the row for a level
-- evolution (EVOLVE_LEVEL, or Tyrogue's EVOLVE_STAT), its pre-evolution's
-- for any other (a stone, a trade, friendship: Pikachu from Pichu).
function Outbreak.reachLevel(pokemon, species, depth)
  depth = depth or 0
  if type(pokemon) ~= "table" or depth > 4 then return 0 end
  local best
  for name, def in pairs(pokemon) do
    for _, row in ipairs(type(def) == "table" and def.evolutions or {}) do
      if row.into == species and name ~= species then
        local level = Outbreak.reachLevel(pokemon, name, depth + 1)
        if row.method == "EVOLVE_LEVEL" or row.method == "EVOLVE_STAT" then
          level = math.max(level, tonumber(row.level) or 0)
        end
        if best == nil or level < best then best = level end
      end
    end
  end
  return best or 0
end

-- The day's outbreak: { map, species, day, level }, or nil.  `kanto` adds
-- Kanto's routes.
function Outbreak.pick(pools, day, trainerId, kanto)
  if type(pools) ~= "table" then return nil end
  local routes = {}
  for _, m in ipairs(pools.johto or {}) do routes[#routes + 1] = m end
  if kanto then
    for _, m in ipairs(pools.kanto or {}) do routes[#routes + 1] = m end
  end
  local map = Today.pick(routes, day, trainerId, Outbreak.SALT, "route")
  if not map then return nil end
  local here, level = pools.onRoute[map] or {}, pools.level[map] or 0
  local choices = {}
  for _, s in ipairs(pools.species) do
    if not here[s] and (pools.minLevel[s] or 0) <= level + Outbreak.LEVEL_SPAN
        and (pools.reach[s] or 0) <= (pools.floor[map] or level) then
      choices[#choices + 1] = s
    end
  end
  local species = Today.pick(choices, day, trainerId, Outbreak.SALT, "species", map)
  if not species then return nil end
  return { map = map, species = species, day = day, level = level }
end

-- The engine's roll with the outbreak in: a wild roll in `o.map`'s grass
-- that landed on the third slot meets the outbreak's species at that slot's
-- level.  Returns the roll (changed in place) and whether it is the
-- outbreak's.
Outbreak.KINDS = { wild = true, sweet_scent = true, script = true }
function Outbreak.apply(enc, ctx, o)
  if type(enc) ~= "table" or type(ctx) ~= "table" or not o then return enc, false end
  if not Outbreak.KINDS[ctx.kind] or ctx.terrain ~= "grass" or ctx.mapId ~= o.map then return enc, false end
  if enc.slot ~= Outbreak.SLOT then return enc, false end
  enc.species = o.species
  enc.outbreak = true
  return enc, true
end

-- Oak's line: `text` is "OAK: <MON>" as the show rolled it, `R` the radio
-- (R.vars.species / R.vars.landmark are what the next lines read).  Returns
-- the new text, or nil to leave the line alone.  `name` is the outbreak's
-- species as the game writes it.
function Outbreak.oakLine(R, text, o, name)
  if not (R and o and name) then return nil end
  local landmark = R.data and R.data.mapLandmark and R.data.mapLandmark[o.map]
  if landmark == nil then return nil end
  R.vars = R.vars or {}
  local old = R.vars.species
  text = tostring(text or "")
  local s, e
  if old ~= nil and tostring(old) ~= "" then s, e = text:find(tostring(old), 1, true) end
  if not s then return nil end
  R.vars.species = name
  R.vars.landmark = landmark
  return text:sub(1, s - 1) .. name .. text:sub(e + 1)
end

return Outbreak
