-- Where each TM comes from (docs/dev/helpers-plan.md, section 5,
-- gleaming_unlocks PR 2), read off the game's own data when the TM Radar
-- first opens, so the player's ROM and every installed mod's places count
-- (Gleaming Moveset's balls, gifts and mart rows are in the data by then):
--
--   Ball    an item ball on a map
--   Gift    a giveitem / verbosegiveitem in a script a map reaches
--   Leader  the same in a gym (and Clair's, in the Dragon's Den)
--   Prize   the same in a Game Corner (the TM vendors)
--   Shop    a mart's row, with its price
--
-- A script belongs to the first map whose events reach it (objects, signs,
-- coord events, scene scripts, callbacks, then every jump and call from
-- there).  `Sources.build(data)` answers machine id -> { source, ... },
-- best first: by kind in the order above, then by the map's place in the
-- story (Johto, the road to the League, then Kanto).
--
-- Pure: tested without LOVE (tests/sources_test.lua).
local Sources = {}

Sources.KINDS = { "Ball", "Gift", "Leader", "Prize", "Shop" }
Sources.RANK = {}
for i, k in ipairs(Sources.KINDS) do Sources.RANK[k] = i end

-- Maps whose TM gift is a leader's although the map is no gym.
Sources.LEADER_MAPS = { DRAGONS_DEN_B1F = true }

-- Crystal's landmark numbers (constants/landmark_constants.asm): Kanto from
-- PALLET_TOWN (47) to ROUTE_22 (87); Victory Road, Route 23 and the Indigo
-- Plateau (88-90) are Johto's road to the League, as are Routes 26-28 and
-- Tohjo Falls (91-94).  Gold and Silver have no Battle Tower landmark, so
-- theirs are one lower from Route 40 on: `Sources.bounds(maps)` reads the
-- ranges off the game's own maps, these numbers being the fallback.
Sources.KANTO = { first = 47, last = 87 }
Sources.ROAD = { first = 88, last = 94 }

local function landmarkOf(maps, id, default)
  local def = type(maps) == "table" and maps[id]
  return type(def) == "table" and tonumber(def.landmark) or default
end

-- The Kanto and road ranges of the running game: { kanto = {first, last},
-- road = {first, last} }.
function Sources.bounds(maps)
  return {
    kanto = { first = landmarkOf(maps, "PALLET_TOWN", Sources.KANTO.first),
              last = landmarkOf(maps, "ROUTE_22", Sources.KANTO.last) },
    road = { first = landmarkOf(maps, "VICTORY_ROAD", Sources.ROAD.first),
             last = landmarkOf(maps, "ROUTE_28", Sources.ROAD.last) },
  }
end

local CRYSTAL = { kanto = Sources.KANTO, road = Sources.ROAD }

function Sources.region(landmark, bounds)
  local kanto = (bounds or CRYSTAL).kanto
  landmark = tonumber(landmark)
  if landmark and landmark >= kanto.first and landmark <= kanto.last then return "kanto" end
  return "johto"
end

-- A number that sorts maps in story order: Johto, the road to the League,
-- Kanto.
function Sources.storyOrder(landmark, bounds)
  local kanto, road = (bounds or CRYSTAL).kanto, (bounds or CRYSTAL).road
  landmark = tonumber(landmark) or 255
  if landmark >= road.first and landmark <= road.last then
    return kanto.first - 1 + (landmark - road.first + 1) / 10
  end
  if landmark > road.last then return 200 + landmark end
  return landmark
end

local function kindOf(mapId, prize)
  if prize then return "Prize" end
  if Sources.LEADER_MAPS[mapId] or tostring(mapId):match("_GYM") then return "Leader" end
  return "Gift"
end

-- Script key -> the first map that reaches it.
function Sources.scriptMaps(maps, scripts)
  local owner = {}
  local ids = {}
  for id in pairs(maps or {}) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
  for _, mapId in ipairs(ids) do
    local def = maps[mapId]
    if type(def) == "table" then
      local queue, seen = {}, {}
      local function push(k)
        if type(k) == "string" and not seen[k] and type(scripts[k]) == "table" then
          seen[k] = true
          queue[#queue + 1] = k
        end
      end
      for _, field in ipairs({ "objects", "bgEvents", "coordEvents", "sceneScripts", "callbacks" }) do
        for _, e in pairs(def[field] or {}) do
          if type(e) == "table" then push(e.scriptKey or e.script) end
        end
      end
      local i = 1
      while queue[i] do
        local k = queue[i]
        if owner[k] == nil then owner[k] = mapId end
        for _, op in ipairs(scripts[k]) do
          if type(op) == "table" then push(op.script) end
        end
        i = i + 1
      end
    end
  end
  return owner
end

-- The table every scan adds to: `machine(value)` answers the TM's id for
-- an item id or index (HMs and other items nil), `add(id, row)` files a
-- source once per TM, kind and map.
local function collector(items, maps)
  local c = { out = {}, bounds = Sources.bounds(maps) }
  local byIndex, seen = {}, {}
  for id, def in pairs(items) do
    if type(def) == "table" and def.index then byIndex[def.index] = id end
  end
  function c.machine(value)
    local id = type(value) == "number" and byIndex[value] or value
    local def = type(id) == "string" and items[id]
    if def and def.pocket == "TM_HM" and not tostring(id):match("^HM_") then return id end
    return nil
  end
  function c.add(id, row)
    local key = id .. "|" .. row.kind .. "|" .. tostring(row.map)
    if seen[key] then return end
    seen[key] = true
    local def = maps[row.map]
    row.landmark = type(def) == "table" and def.landmark or nil
    row.region = Sources.region(row.landmark, c.bounds)
    c.out[id] = c.out[id] or {}
    table.insert(c.out[id], row)
  end
  return c
end

local function scanBalls(c, maps)
  for mapId, def in pairs(maps) do
    for _, o in ipairs(type(def) == "table" and def.objects or {}) do
      local id = type(o) == "table" and o.itemball and c.machine(o.itemball.item)
      if id then c.add(id, { kind = "Ball", map = mapId }) end
    end
  end
end

-- One script's gifts (leader / prize / gift by its map); also notes each
-- pokemart's list number against the map in `martMap`.
local function scanScript(c, list, mapId, martMap)
  local prize = tostring(mapId):match("GAME_CORNER") ~= nil
  for _, op in ipairs(list) do
    local kind = type(op) == "table" and op.op
    if kind == "verbosegiveitem" or op.op == "giveitem" then
      local id = c.machine(op.item)
      if id then c.add(id, { kind = kindOf(mapId, prize), map = mapId }) end
    elseif kind == "pokemart" and type(op.args) == "table" then
      local mart = tonumber(op.args[2])
      if mart and martMap[mart] == nil then martMap[mart] = mapId end
    end
  end
end

local function scanShops(c, items, marts, martMap)
  local lists = type(marts) == "table" and marts.lists or {}
  for i, list in ipairs(lists) do
    local mapId = martMap[i - 1]
    for _, entry in ipairs(mapId and type(list) == "table" and list or {}) do
      local id = c.machine(entry)
      if id then c.add(id, { kind = "Shop", map = mapId, price = items[id] and items[id].price }) end
    end
  end
end

local function better(bounds, a, b)
  local ra, rb = Sources.RANK[a.kind] or 9, Sources.RANK[b.kind] or 9
  if ra ~= rb then return ra < rb end
  local oa, ob = Sources.storyOrder(a.landmark, bounds), Sources.storyOrder(b.landmark, bounds)
  if oa ~= ob then return oa < ob end
  return tostring(a.map) < tostring(b.map)
end

-- data: { items, gen2Maps, gen2Scripts, gen2Marts }.  Answers machine id
-- -> sources { kind, map, landmark, region, price }.
function Sources.build(data)
  if type(data) ~= "table" then return {} end
  local items, maps, scripts = data.items or {}, data.gen2Maps or {}, data.gen2Scripts or {}
  local c = collector(items, maps)
  scanBalls(c, maps)
  local owner, martMap = Sources.scriptMaps(maps, scripts), {}
  for k, list in pairs(scripts) do
    if type(list) == "table" and owner[k] then scanScript(c, list, owner[k], martMap) end
  end
  scanShops(c, items, data.gen2Marts, martMap)
  for _, rows in pairs(c.out) do
    table.sort(rows, function(a, b) return better(c.bounds, a, b) end)
  end
  return c.out
end

-- A source's tail: "Ball", "Gift", "Leader", "Prize", or the shop's price.
function Sources.tail(source)
  if source.kind == "Shop" and tonumber(source.price) then
    local n = tostring(math.floor(source.price)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return "\194\165" .. n
  end
  return source.kind
end

return Sources
