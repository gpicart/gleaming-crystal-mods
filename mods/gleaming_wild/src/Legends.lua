-- The legends no Gen 2 game has in the wild (docs/dev/wild-plan.md, 3 and 4):
-- Articuno, Zapdos and Moltres in Kanto once the sixteen badges are won,
-- Mewtwo and Mew once RED is beaten.  Each stands on its map as a one-time
-- encounter, drawn with Crystal's own party icon in a colour of its own; a
-- word to it, its cry and the battle (`loadwildmon` + `startbattle`, as
-- Crystal's Snorlax and Lugia).
--
-- Nothing here can be missed: only a catch takes a legend away for good.
-- Fainted or fled from, it is back the next time the map is entered.
--
--   Legends.install(mod, { game = fn() -> game })   the wiring (main.lua)
--
-- The rest is plain functions the unit tests read without a game.
local Legends = {}

-- key, species, level, map and cell (Crystal's own map numbers in cells, as
-- the maps' object_event rows), the palette row (PAL_NPC_*: RED 8, BLUE 9,
-- PINK 12, SILVER 13; Crystal has no yellow one, so Zapdos's sprite carries
-- an object palette of the mod's own, Legends.YELLOW) and when it opens.
Legends.LIST = {
  { key = "zapdos", species = "ZAPDOS", level = 50, map = "ROUTE_10_NORTH", x = 6, y = 11,
    palette = 0, yellow = true, gate = "badges", where = "by the POWER PLANT's door" },
  { key = "articuno", species = "ARTICUNO", level = 50, map = "ROUTE_20", x = 39, y = 3,
    palette = 9, gate = "badges", where = "on the SEAFOAM ISLANDS' islet" },
  { key = "moltres", species = "MOLTRES", level = 50, map = "VICTORY_ROAD", x = 1, y = 27,
    palette = 8, gate = "badges", where = "deep in VICTORY ROAD" },
  { key = "mewtwo", species = "MEWTWO", level = 70, map = "ROUTE_24", x = 2, y = 2,
    palette = 13, gate = "red", where = "in the grass west of the NUGGET BRIDGE" },
  { key = "mew", species = "MEW", level = 65, map = "ROUTE_21", x = 7, y = 14,
    palette = 12, gate = "red", where = "on a lone platform out at sea on ROUTE 21" },
}

Legends.BADGES = 16
-- Zapdos's yellow: object palette 14 (13 is Gleaming Exp's candy man), a copy
-- of the first of every time of day with its colour yellow.
Legends.YELLOW = { id = 14, name = "PAL_OW_GLEAMING_WILD_YELLOW", colour = { 248, 208, 0 } }
Legends.SAVE = "legends"              -- mod.save: { [key] = "caught" }
Legends.RED = "redBeaten"             -- mod.save: true once RED is beaten
Legends.TAG = "gleamingWildLegend"    -- on the map objects: the legend's key
Legends.START = "gleaming_wild:legend_start"
Legends.DONE = "gleaming_wild:legend_done"
-- Mods that keep their own "RED beaten" (a save that beat him before this
-- mod was installed): their exports.redBeaten().
Legends.RED_KEEPERS = { "gleaming_rivals", "gleaming_rematch", "gleaming_daily", "gleaming_exp" }

local BY_KEY = {}
for _, e in ipairs(Legends.LIST) do BY_KEY[e.key] = e end

function Legends.byKey(key) return BY_KEY[key] end

function Legends.scriptKey(e) return "gleaming_wild:legend_" .. e.key end
function Legends.textKey(e) return "gleaming_wild:legend_" .. e.key end
function Legends.spriteId(e) return "SPRITE_GLEAMING_WILD_" .. e.species end

-- The line before the battle: its name and its cry, as Crystal's Lugia.
function Legends.line(e, name)
  local cries = { mew = "Mew!", mewtwo = "Mrrraaah!" }
  return ("%s:\n%s"):format(name or e.species, cries[e.key] or "Gyaoo!")
end

-- Is legend `e` on its map?  env = { badges = count, redBeaten = bool,
-- caught = { [key] = "caught" } }.
function Legends.open(e, env)
  env = env or {}
  if type(env.caught) == "table" and env.caught[e.key] == "caught" then return false end
  if e.gate == "badges" then return (tonumber(env.badges) or 0) >= Legends.BADGES end
  if e.gate == "red" then return env.redBeaten == true end
  return false
end

-- The open legends on map `mapId`.
function Legends.onMap(mapId, env)
  local out = {}
  for _, e in ipairs(Legends.LIST) do
    if e.map == mapId and Legends.open(e, env) then out[#out + 1] = e end
  end
  return out
end

-- The script: the cry and the line, the battle, and only on a catch the
-- legend's object goes (DONE answers "end" otherwise, so `disappear` is
-- never reached).
function Legends.script(e, index)
  return {
    { op = "faceplayer" },
    { op = "opentext" },
    { op = "cry", id = index },
    { op = "writetext", text = Legends.textKey(e) },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "modcommand", verb = Legends.START, args = { e.key } },
    { op = "loadwildmon", species = index, level = e.level },
    { op = "startbattle" },
    { op = "reloadmapafterbattle" },
    { op = "modcommand", verb = Legends.DONE, args = { e.key } },
    { op = "disappear", object = 254 },
    { op = "end" },
  }
end

-- The map object (index set by Legends.place).
function Legends.object(e)
  return {
    type = 0, sprite = Legends.spriteId(e), movement = 2, x = e.x, y = e.y,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = e.palette, sight = 0,
    eventFlag = 0xFFFF, scriptKey = Legends.scriptKey(e), [Legends.TAG] = e.key,
  }
end

-- The sprite: Crystal's party icon of the species, standing still.
function Legends.sprite(e, data)
  local icons = data and data.gen2Icons
  local iconId = icons and icons.species and icons.species[e.species]
  local entry = iconId and icons.icons and icons.icons[iconId]
  if not (entry and entry.image) then return nil end
  local yellow = e.yellow and Legends.addYellow(data.gen2Palettes) > 0
  return {
    id = Legends.spriteId(e), image = entry.image, frames = 2, walker = false,
    spriteType = "POKEMON_SPRITE",
    palette = yellow and Legends.YELLOW.name or "PAL_OW_RED",
    paletteId = yellow and Legends.YELLOW.id or 0,
    species = e.species, icon = iconId,
  }
end

-- The yellow object palette in every time of day.  Answers how many got it.
function Legends.addYellow(palettes)
  local objects = palettes and palettes.objects
  if type(objects) ~= "table" then return 0 end
  local added = 0
  for _, set in pairs(objects) do
    local first = type(set) == "table" and set[1]
    if type(first) == "table" then
      local slot = {}
      for i, colour in ipairs(first) do
        slot[i] = type(colour) == "table" and { unpack(colour) } or colour
      end
      slot[3] = { unpack(Legends.YELLOW.colour) }
      set[Legends.YELLOW.id + 1] = slot
      added = added + 1
    end
  end
  return added
end

-- Every legend's object out of every map, then the open ones of `mapId` in,
-- last on the list (no other object's index moves).  Writes the scripts,
-- texts and sprites they use.  Returns the legends put in.
function Legends.place(data, mapId, env)
  local maps = data and data.gen2Maps
  if type(maps) ~= "table" then return {} end
  for _, def in pairs(maps) do
    local list = type(def) == "table" and def.objects
    if type(list) == "table" then
      for i = #list, 1, -1 do
        if type(list[i]) == "table" and list[i][Legends.TAG] then table.remove(list, i) end
      end
    end
  end
  local def = maps[mapId]
  if type(def) ~= "table" then return {} end
  local placed = {}
  for _, e in ipairs(Legends.onMap(mapId, env)) do
    local mon = data.pokemon and data.pokemon[e.species]
    local sprite = Legends.sprite(e, data)
    if mon and mon.index and sprite and data.gen2Sprites then
      data.gen2Sprites[sprite.id] = sprite
      data.gen2Scripts = data.gen2Scripts or {}
      data.gen2Scripts[Legends.scriptKey(e)] = Legends.script(e, mon.index)
      data.gen2Text = data.gen2Text or {}
      data.gen2Text[Legends.textKey(e)] = Legends.line(e, mon.name)
      def.objects = def.objects or {}
      local n = 0
      for _, other in ipairs(def.objects) do n = math.max(n, tonumber(other.index) or 0) end
      local obj = Legends.object(e)
      obj.index = n + 1
      def.objects[#def.objects + 1] = obj
      placed[#placed + 1] = e
    end
  end
  return placed
end

local JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }
local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }

-- Johto's and Kanto's badges through the world's engine flags.
function Legends.badges(world)
  if not (world and world.engineFlag) then return 0 end
  local ok, EngineFlags = pcall(require, "src.core.gen2.EngineFlags")
  if not ok then return 0 end
  local n = 0
  for _, list in ipairs({ JOHTO, KANTO }) do
    for _, b in ipairs(list) do
      local okId, id = pcall(EngineFlags.id, "ENGINE_" .. b .. "BADGE")
      if okId and id and world:engineFlag(id) == true then n = n + 1 end
    end
  end
  return n
end

-- The wiring.  o.game = fn() -> the game.  Returns the exports' part:
-- { env(), caught(key), open(key), setCaught(key, bool), setRedBeaten(bool) }.
function Legends.install(mod, o)
  o = o or {}
  local function game() return o.game and o.game() end
  local function store() return mod.save end
  local function caughtList()
    local s = store()
    local v = s and s:get(Legends.SAVE)
    return type(v) == "table" and v or {}
  end
  local function redBeaten()
    local s = store()
    if s and s:get(Legends.RED) == true then return true end
    for _, id in ipairs(Legends.RED_KEEPERS) do
      local found = mod.find and mod.find(id)
      local f = found and found.exports and found.exports.redBeaten
      if type(f) == "function" then
        local ok, v = pcall(f)
        if ok and v == true then return true end
      end
    end
    return false
  end
  local function env()
    local g = game()
    return { badges = Legends.badges(g and g.world), redBeaten = redBeaten(), caught = caughtList() }
  end

  local function placeOn(mapId)
    local g = game()
    if not (g and g.data) then return {} end
    return Legends.place(g.data, mapId, env())
  end

  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" and type(World.setMap) == "function" and not World.gleamingWildLegends then
    local original = World.setMap
    World.gleamingWildLegends = true
    World.setMap = function(self, mapId, ...)
      local g = game()
      if g and self == g.world then
        local ok, err = pcall(placeOn, mapId)
        if not ok and mod.log then mod.log:warn("legends: %s", tostring(err)) end
      end
      return original(self, mapId, ...)
    end
  end

  -- Put in (or taken out) on the map the player stands on now: a save
  -- loaded there, or a gate that just opened.
  local function refresh()
    local g = game()
    local world = g and g.world
    local map = world and world.map
    if not (map and world.rebuildPeople) then return end
    local before = 0
    for _, obj in ipairs(map.def and map.def.objects or {}) do
      if obj[Legends.TAG] then before = before + 1 end
    end
    local placed = placeOn(map.id)
    if #placed > 0 or before > 0 then pcall(world.rebuildPeople, world) end
  end

  if mod.events and mod.events.on then
    mod.events:on("game.ready", refresh)
    mod.events:on("save.loaded", refresh)
    -- RED beaten: Crystal writes no flag for it, so the mod keeps one.
    mod.events:on("battle.ended", function(payload)
      local b = type(payload) == "table" and payload.battle
      if type(b) == "table" and b.battle then b = b.battle end
      local trainer = type(b) == "table" and b.trainer
      if trainer and payload.result == "win" and (trainer.classId or trainer.class) == "RED" then
        local s = store()
        if s then s:set(Legends.RED, true) end
      end
    end)
  end

  local pending
  if mod.commands and mod.commands.register then
    mod.commands:register(Legends.START, function(_, key)
      pending = key
      return nil
    end)
    -- After the battle: a catch is kept and the object goes; anything else
    -- ends the script with the legend still there.
    mod.commands:register(Legends.DONE, function(ctx, key)
      key = key or pending
      pending = nil
      local vm = ctx and ctx.vm
      if not (vm and vm.battleOutcome == "caught" and BY_KEY[key]) then return "end" end
      local s = store()
      if s then
        local list = caughtList()
        list[key] = "caught"
        s:set(Legends.SAVE, list)
      end
      if mod.log then mod.log:info("legends: %s caught", key) end
      return nil
    end)
  end

  local api = {}
  function api.env() return env() end
  function api.caught(key) return caughtList()[key] == "caught" end
  function api.open(key)
    local e = BY_KEY[key]
    return e ~= nil and Legends.open(e, env())
  end
  -- Debug: a legend back (false) or taken (true); RED beaten or not.
  function api.setCaught(key, value)
    local s = store()
    if not (s and BY_KEY[key]) then return false end
    local list = caughtList()
    list[key] = value and "caught" or nil
    s:set(Legends.SAVE, list)
    refresh()
    return true
  end
  function api.setRedBeaten(value)
    local s = store()
    if not s then return false end
    s:set(Legends.RED, value == true)
    refresh()
    return true
  end
  api.refresh = refresh
  api.redBeaten = redBeaten
  return api
end

return Legends
