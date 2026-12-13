-- What an agenda entry is asked with (src/Registry.lua): the moment and the
-- save, read through the engine.
--
--   Context.build(env)   env = { game, clock (Gleaming Clock's exports or
--                        nil), visited (the mod's own map set), Clock,
--                        Palettes (engine modules, passed in for tests) }
--
-- The context:
--   game, save, data      the engine's
--   day                   today's number (src/Day.lua)
--   weekday               0 Sunday .. 6 Saturday, the game's
--   hour, minute, period  the game's clock; period "morn", "day", "nite"
--   event(name)           an EVENT_* flag of Crystal is set
--   flag(name)            an ENGINE_* flag of Crystal is set
--   item(name)            the bag holds the item
--   visited(map)          the player has been there (since the mod was
--                         installed, or a fly point says so)
--   place(map)            the map's place name, mixed case ("Route 40")
--   species(id)           a species' name, mixed case ("Dunsparce")
--   pokemon(id)           the same, for a Pokemon given by its id
local Day = require((...):gsub("Context$", "Day"))

local Context = {}

-- "NATIONAL PARK" -> "National Park"; "ROUTE_40" -> "Route 40";
-- "MT.MOON" -> "Mt.Moon"; a lone letter keeps its case ("B2F").
function Context.titleCase(text)
  text = tostring(text or ""):gsub("_", " ")
  return (text:gsub("([%a\128-\255])([%a\128-\255]*)", function(a, rest)
    return a:upper() .. rest:lower()
  end))
end

-- An id -> index map for a constants list (eventFlagOrder, engineFlagOrder),
-- built once per list.
local memo = setmetatable({}, { __mode = "k" })
local function ids(list)
  if type(list) ~= "table" then return {} end
  local m = memo[list]
  if m then return m end
  m = {}
  for i, name in ipairs(list) do m[name] = i - 1 end
  memo[list] = m
  return m
end
Context.ids = ids

-- An event flag from the save's bitfield (byte index -> byte), the shape
-- the save keeps while the world is not running.
local function bit(bytes, id)
  if type(bytes) ~= "table" then return false end
  local byte = bytes[math.floor(id / 8)] or 0
  return math.floor(byte / 2 ^ (id % 8)) % 2 == 1
end

-- A map's landmark name: the map's `landmark` is the index into the
-- landmarks' order (LANDMARK_SPECIAL is 0), whose record has the name.
local function landmarkName(data, map)
  local maps = data and data.gen2Maps
  maps = maps and (maps.maps or maps)
  local def = maps and maps[map]
  local lm = def and def.landmark
  local marks = data and data.gen2Landmarks
  if type(lm) ~= "number" or type(marks) ~= "table" then return nil end
  local id = type(marks.order) == "table" and marks.order[lm + 1]
  local row = id and type(marks.landmarks) == "table" and marks.landmarks[id]
  local name = type(row) == "table" and row.name
  if type(name) ~= "string" or name == "" then return nil end
  return (name:gsub("<BSP>", " "):gsub("%s+", " "))
end

function Context.build(env)
  env = env or {}
  local game = env.game or {}
  local save = game.save or {}
  local data = game.data or {}
  local world = game.world
  local constants = data.gen2Constants or {}
  local eventIds, engineIds = ids(constants.eventFlagOrder), ids(constants.engineFlagOrder)
  local hour, minute, weekday = 12, 0, 0
  local Clock = env.Clock
  if Clock then
    hour, minute, weekday = Clock.hour(save), Clock.minute(save), Clock.weekday(save)
  end
  local ctx = {
    game = game, save = save, data = data,
    day = Day.today(env.clock, env.now),
    weekday = weekday, hour = hour, minute = minute, period = Day.period(hour),
  }
  function ctx.event(name)
    local id = eventIds[name]
    if id == nil then return false end
    local live = world and world.events
    if type(live) == "table" and type(live.get) == "function" then return live:get(id) == true end
    return bit(save.events, id)
  end
  function ctx.flag(name)
    local id = engineIds[name]
    if id == nil then return false end
    -- The world's reader: badges live in save.player, not in the flag table.
    if type(world) == "table" and type(world.engineFlag) == "function" then
      return world:engineFlag(id) == true
    end
    return type(save.engineFlags) == "table" and save.engineFlags[id] == true
  end
  function ctx.item(name)
    return type(save.inventory) == "table" and (save.inventory[name] or 0) > 0
  end
  local visited = env.visited or {}
  function ctx.visited(map)
    if visited[map] then return true end
    local current = world and world.map and (world.map.id or world.mapId)
    return current == map
  end
  function ctx.place(map)
    if type(map) ~= "string" then return nil end
    local name = landmarkName(data, map)
    return Context.titleCase(name or map)
  end
  function ctx.species(id)
    local def = data.pokemon and data.pokemon[id]
    return Context.titleCase(def and def.name or id)
  end
  ctx.pokemon = ctx.species
  return ctx
end

return Context
