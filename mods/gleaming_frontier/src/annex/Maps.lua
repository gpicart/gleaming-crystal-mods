-- The annex's maps (docs/dev/frontier-plan.md, pull request 6): the
-- building south-west of Trial Isle's tower holds the Battle Hall and the
-- Battle Arcade.
--
--   Maps.records()     the two maps, for mod.content.maps:register
--   Maps.apply(data)   the rooms copied from Crystal's Battle Tower, the
--                      island's door, the people, the sign and the scripts;
--                      again on every call, it only adds what is missing
--
-- Both maps are Crystal's, copied from the player's own game when it
-- starts, as Trial Isle's lobby is (src/Isle.lua):
--   GLEAMING_FRONTIER_ANNEX      Battle Tower 1F: the Hall's receptionist
--                                where the Tower's stands, the Arcade's at
--                                the right of the PC (pull request 7), the
--                                blue machine reads the records
--   GLEAMING_FRONTIER_HALL_ROOM  the Battle Room: the Hall's battles
-- Group 1 (Olivine's, as the island), maps 106 and 107.
local Isle = require((...):gsub("annex%.Maps$", "Isle"))

local Maps = {}

Maps.LOBBY = "GLEAMING_FRONTIER_ANNEX"
Maps.HALL_ROOM = "GLEAMING_FRONTIER_HALL_ROOM"
Maps.ARCADE_ROOM = "GLEAMING_FRONTIER_ARCADE_ROOM"
Maps.GROUP, Maps.LOBBY_MAP, Maps.HALL_MAP, Maps.ARCADE_MAP = 1, 106, 107, 108
Maps.LOBBY_TEMPLATE, Maps.ROOM_TEMPLATE = "BATTLE_TOWER_1F", "BATTLE_TOWER_BATTLE_ROOM"
Maps.ISLE = "GLEAMING_TRIAL_ISLE"

Maps.TAG = "gleaming_frontier:annex"
Maps.KEY = "gleaming_frontier:annex"
function Maps.key(name) return Maps.KEY .. ":" .. name end

-- Cells.  The lobby's: the Hall's desk (the Tower's receptionist's place,
-- talked to from below), the Arcade's (right of the PC, pull request 7),
-- the blue machine left of the gap (the records).  The room's: the player
-- comes in by the bottom door and walks up to `player`; the opponent comes
-- in by the top (`door`) and walks down to `opponent`.
Maps.AT = {
  hallDesk = { x = 7, y = 6 }, arcadeDesk = { x = 12, y = 6 }, records = { x = 6, y = 6 },
  hallFront = { x = 7, y = 7 }, arcadeFront = { x = 12, y = 7 },
  roomEnter = { x = 4, y = 7 }, player = { x = 4, y = 4 },
  door = { x = 4, y = 0 }, opponent = { x = 4, y = 3 },
}
-- The room's opponent is its first object: `appear 2` / `disappear 2`.
Maps.OPPONENT = 2
Maps.RECEPTIONIST = "SPRITE_RECEPTIONIST"

-- Crystal's object movements and the steps of `applymovement`.
local STANDING_DOWN = 6
Maps.STEP = 0x0c
Maps.STEP_DOWN, Maps.STEP_UP = 0, 1
Maps.STEP_END = 0x47

local function blank(id, number, w, h)
  return {
    generation = 2, palette = "PALETTE_DAY", phoneService = true, source = "gleaming_frontier",
    id = id, group = Maps.GROUP, map = number,
    tileset = "TILESET_BATTLE_TOWER_INSIDE", tilesetId = 22,
    width = w, height = h, borderBlock = 0,
    blocks = (function() local b = {} for i = 1, w * h do b[i] = 1 end return b end)(),
    environment = "INDOOR", environmentId = 4, music = 101, landmark = 27,
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

-- The maps as registered: the templates' sizes, a plain floor; apply()
-- puts the templates' own blocks in.
function Maps.records()
  return { blank(Maps.LOBBY, Maps.LOBBY_MAP, 8, 5), blank(Maps.HALL_ROOM, Maps.HALL_MAP, 4, 4),
    blank(Maps.ARCADE_ROOM, Maps.ARCADE_MAP, 4, 4) }
end

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end

local function person(index, sprite, movement, at, script, extra)
  local o = {
    index = index, type = 0, sprite = sprite, movement = movement, x = at.x, y = at.y,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
    eventFlag = 65535, scriptKey = script, gleamingFrontier = Maps.TAG,
  }
  for k, v in pairs(extra or {}) do o[k] = v end
  return o
end

local function fromTemplate(def, tpl)
  def.width, def.height = tpl.width, tpl.height
  def.blocks = copy(tpl.blocks)
  def.tileset, def.tilesetId = tpl.tileset, tpl.tilesetId
  def.borderBlock = tpl.borderBlock
  for _, k in ipairs({ "music", "palette", "environment", "environmentId" }) do
    if tpl[k] ~= nil then def[k] = tpl[k] end
  end
end

-- The island's warp into the annex (its index among the island's warps),
-- added once.
function Maps.islandDoor(isle, door)
  isle.warps = isle.warps or {}
  for i, w in ipairs(isle.warps) do
    if w.x == door.x and w.y == door.y then return i end
  end
  isle.warps[#isle.warps + 1] = { x = door.x, y = door.y, destMap = Maps.LOBBY, destWarp = 1,
    destGroup = Maps.GROUP, destMapNum = Maps.LOBBY_MAP }
  return #isle.warps
end

-- The lobby from Battle Tower 1F: its blocks; its two doors out lead to
-- the island's annex door; the elevator's cell leads nowhere.
function Maps.fillLobby(maps, isleWarp)
  local def, tpl = maps[Maps.LOBBY], maps[Maps.LOBBY_TEMPLATE]
  if not (type(def) == "table" and type(tpl) == "table") then return false end
  if def.filled then return true end
  fromTemplate(def, tpl)
  def.warps = {}
  for _, w in ipairs(tpl.warps or {}) do
    if w.destMap ~= "BATTLE_TOWER_ELEVATOR" then
      def.warps[#def.warps + 1] = { x = w.x, y = w.y, destMap = Maps.ISLE, destWarp = isleWarp,
        destGroup = 1, destMapNum = 100 }
    end
  end
  def.filled = true
  return true
end

-- The room from the Battle Room: its blocks, its doors back to the lobby
-- (only a script ever leaves it), the opponent hidden when it loads.
function Maps.fillRoom(maps, id)
  local def, tpl = maps[id], maps[Maps.ROOM_TEMPLATE]
  if not (type(def) == "table" and type(tpl) == "table") then return false end
  if def.filled then return true end
  fromTemplate(def, tpl)
  def.warps = {}
  for _, w in ipairs(tpl.warps or {}) do
    def.warps[#def.warps + 1] = { x = w.x, y = w.y, destMap = Maps.LOBBY, destWarp = 1,
      destGroup = Maps.GROUP, destMapNum = Maps.LOBBY_MAP }
  end
  def.callbacks = { { callback = "MAPCALLBACK_OBJECTS", scriptKey = Maps.key("hide") } }
  def.filled = true
  return true
end

local function mine(def, what)
  for _, o in ipairs(def.objects or {}) do
    if o.gleamingFrontier == Maps.TAG and o.annex == what then return true end
  end
  return false
end

local function walk(dir, n)
  local out = {}
  for i = 1, n do out[i] = Maps.STEP + dir end
  out[#out + 1] = Maps.STEP_END
  return out
end

-- The scripts, the texts and the steps the room's people walk.
local function install(data, texts, scripts)
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(texts or {}) do data.gen2Text[Maps.key(name)] = body end
  for k, rows in pairs(scripts or {}) do data.gen2Scripts[k] = rows end
  data.gen2Scripts[Maps.key("hide")] = {
    { op = "disappear", object = Maps.OPPONENT }, { op = "endcallback" },
  }
  data.gen2Scripts.movements = data.gen2Scripts.movements or {}
  local mv, A = data.gen2Scripts.movements, Maps.AT
  mv[Maps.key("playerIn")] = walk(Maps.STEP_UP, A.roomEnter.y - A.player.y)
  mv[Maps.key("opponentIn")] = walk(Maps.STEP_DOWN, A.opponent.y - A.door.y)
  mv[Maps.key("opponentOut")] = walk(Maps.STEP_UP, A.opponent.y - A.door.y)
end

-- The lobby's two desks and the records' board, once.
local function people(lobby)
  if not (type(lobby) == "table" and lobby.filled) then return end
  local A = Maps.AT
  lobby.objects = lobby.objects or {}
  for _, what in ipairs({ "hallDesk", "arcadeDesk" }) do
    if not mine(lobby, what) then
      table.insert(lobby.objects, person(#lobby.objects + 1, Maps.RECEPTIONIST, STANDING_DOWN, A[what],
        Maps.key(what), { annex = what }))
    end
  end
  for _, b in ipairs(lobby.bgEvents or {}) do
    if b.x == A.records.x and b.y == A.records.y then return end
  end
  lobby.bgEvents = lobby.bgEvents or {}
  table.insert(lobby.bgEvents, { kind = 1, x = A.records.x, y = A.records.y, scriptKey = Maps.key("records") })
end

-- The room's opponent, first of its people (object 2 to the scripts).
local function opponent(room)
  if type(room) == "table" and room.filled and not mine(room, "opponent") then
    room.objects = room.objects or {}
    table.insert(room.objects, 1, person(1, "SPRITE_YOUNGSTER", STANDING_DOWN, Maps.AT.door, nil,
      { annex = "opponent" }))
  end
end

-- `texts` and `scripts` are the scenes' (src/annex/Scenes.lua).
function Maps.apply(data, texts, scripts)
  local maps = data and data.gen2Maps
  if type(maps) ~= "table" then return false end
  install(data, texts, scripts)
  local isle = maps[Maps.ISLE]
  local isleWarp = type(isle) == "table" and Maps.islandDoor(isle, Isle.ANNEX_DOOR)
  local landmark = isle and isle.landmark
  if isleWarp then Maps.fillLobby(maps, isleWarp) end
  Maps.fillRoom(maps, Maps.HALL_ROOM)
  Maps.fillRoom(maps, Maps.ARCADE_ROOM)
  for _, id in ipairs({ Maps.LOBBY, Maps.HALL_ROOM, Maps.ARCADE_ROOM }) do
    if landmark and type(maps[id]) == "table" then maps[id].landmark = landmark end
  end
  people(maps[Maps.LOBBY])
  opponent(maps[Maps.HALL_ROOM])
  opponent(maps[Maps.ARCADE_ROOM])
  return true
end

return Maps
