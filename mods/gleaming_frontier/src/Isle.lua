-- Trial Isle (docs/dev/frontier-plan.md, pull request 3): the island, the
-- tower's lobby and the sailor who takes the player there from Olivine's
-- port, from the fourth badge on.
--
--   Isle.records()      the two maps, for mod.content.maps:register
--   Isle.addLandmark(l) the island's name (map sign, Pokegear), after
--                       Crystal's last landmark; returns its index
--   Isle.scripts()      the sailors', the nurse's and the sign's scripts
--   Isle.apply(data)    the lobby's room (a copy of Crystal's Battle Tower
--                       lobby), the people, the scripts and the texts;
--                       again on every call, it only adds what is missing
--   Isle.badges(has)    how many of the sixteen badges the player holds
--
-- A mod's map is a map like Crystal's: it has its own id, a (group, map)
-- pair the script command `warp` names, and the save keeps the id.  The
-- group is Olivine's, so the island takes Olivine's roof and palettes (they
-- are keyed by group); the numbers are far past Crystal's own (group 1 ends
-- at 14).  Gleaming mods number their maps from 100: this one 100 to 109.
--
-- The island is drawn by hand with Crystal's Johto (modern) tiles.  The
-- lobby is Crystal's Battle Tower lobby, copied from the player's own game
-- when it starts (nothing of it is written here), with the counter's
-- receptionist turned into a nurse and the Battle Tower's people left out.
--
-- Pure but for the game's data tables `apply` writes.
local Isle = {}

Isle.ID = "GLEAMING_TRIAL_ISLE"
Isle.LOBBY = "GLEAMING_TRIAL_ISLE_LOBBY"
Isle.GROUP, Isle.MAP, Isle.LOBBY_MAP = 1, 100, 101
Isle.PORT = "OLIVINE_PORT"
Isle.PORT_GROUP, Isle.PORT_MAP = 15, 1
-- The lobby's template, and the map whose nurse the lobby borrows.
Isle.TEMPLATE = "BATTLE_TOWER_1F"
Isle.NURSE_FROM = "OLIVINE_POKECENTER_1F"
-- The sailor sails from this many badges (Johto's and Kanto's together).
Isle.BADGES = 4

-- The blocks, 13 wide and 13 high (26 by 26 cells), TILESET_JOHTO_MODERN.
-- 35 sea, 01 sand, 02 grass, 04 flowers, 3f trees; the tower is 27/23/28
-- four times over 10/17/11 (17 the door), the annex 18/1f/19 over 10/17/11,
-- 45 the tower's sign.
Isle.W, Isle.H = 13, 13
Isle.BLOCKS = {
  0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35,
  0x35, 0x35, 0x35, 0x3f, 0x3f, 0x27, 0x23, 0x28, 0x3f, 0x3f, 0x35, 0x35, 0x35,
  0x35, 0x35, 0x3f, 0x02, 0x02, 0x27, 0x23, 0x28, 0x02, 0x02, 0x3f, 0x35, 0x35,
  0x35, 0x35, 0x3f, 0x04, 0x02, 0x27, 0x23, 0x28, 0x02, 0x04, 0x3f, 0x35, 0x35,
  0x35, 0x35, 0x3f, 0x02, 0x02, 0x27, 0x23, 0x28, 0x02, 0x02, 0x3f, 0x35, 0x35,
  0x35, 0x35, 0x3f, 0x02, 0x02, 0x10, 0x17, 0x11, 0x02, 0x02, 0x3f, 0x35, 0x35,
  0x35, 0x35, 0x3f, 0x02, 0x01, 0x01, 0x01, 0x01, 0x45, 0x02, 0x3f, 0x35, 0x35,
  0x35, 0x35, 0x3f, 0x18, 0x1f, 0x19, 0x01, 0x01, 0x01, 0x04, 0x3f, 0x35, 0x35,
  0x35, 0x35, 0x3f, 0x10, 0x17, 0x11, 0x01, 0x01, 0x01, 0x02, 0x3f, 0x35, 0x35,
  0x35, 0x35, 0x02, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x02, 0x35, 0x35,
  0x35, 0x35, 0x35, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x35, 0x35, 0x35,
  0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x01, 0x01, 0x35, 0x35, 0x35, 0x35, 0x35,
  0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35, 0x35,
}
-- Cells.  The boat leaves the player on the south tip, beside the island's
-- sailor; the tower's door, its sign, the annex's door (pull request 6).
Isle.ARRIVE = { x = 12, y = 22 }
Isle.SAILOR = { x = 13, y = 22 }
Isle.DOOR = { x = 12, y = 11 }
Isle.SIGN = { x = 16, y = 12 }
Isle.ANNEX_DOOR = { x = 8, y = 17 }
-- The port: the sailor stands at the east end of the pier, facing west.
Isle.PORT_SAILOR = { x = 15, y = 15 }
Isle.PORT_ARRIVE = { x = 14, y = 15 }
-- The lobby: its two door cells come from the template (its warps to the
-- outside); the nurse stands left of the counter's middle, where the run's
-- receptionist stands (src/Run.lua), the BP clerk right of it.
Isle.NURSE = { x = 3, y = 6 }

-- The island's name: a landmark of its own, south-west of Olivine on the
-- town map.  Its index is the next after the game's own (Crystal has 96);
-- the maps carry Olivine's until the game is up.
Isle.LANDMARK_ID = "LANDMARK_GLEAMING_TRIAL_ISLE"
Isle.LANDMARK_OLIVINE = 27
Isle.NAME = "TRIAL ISLE"

Isle.KEY = "gleaming_frontier:isle"
Isle.TAG = "gleaming_frontier:isle"
-- The mod command the port's sailor asks: 1 with enough badges, else 0.
Isle.CAN_SAIL = "gleaming_frontier:can_sail"
-- Crystal's object movements (constants/map_object_constants.asm).
local STANDING_LEFT = 8
-- warpfacing's directions: DOWN, UP, LEFT, RIGHT.
local UP, RIGHT = 1, 3
-- BGEVENT_UP: read facing up.
local BG_UP = 1

local function key(name) return Isle.KEY .. ":" .. name end

local function person(index, sprite, movement, x, y, script)
  return {
    index = index, type = 0, sprite = sprite, movement = movement, x = x, y = y,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
    eventFlag = 65535, scriptKey = script, gleamingFrontier = Isle.TAG,
  }
end

local function blank()
  return {
    generation = 2, palette = "PALETTE_AUTO", phoneService = true, source = "gleaming_frontier",
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {},
    sceneScripts = {}, objects = {},
  }
end

function Isle.island()
  local def = blank()
  def.id, def.group, def.map = Isle.ID, Isle.GROUP, Isle.MAP
  def.tileset, def.tilesetId = "TILESET_JOHTO_MODERN", 2
  def.width, def.height, def.borderBlock = Isle.W, Isle.H, 0x35
  def.blocks = {}
  for i, b in ipairs(Isle.BLOCKS) do def.blocks[i] = b end
  -- Olivine's song until the island has its own.
  def.environment, def.environmentId = "ROUTE", 2
  def.music, def.landmark, def.fishGroup = 45, Isle.LANDMARK_OLIVINE, "FISHGROUP_OCEAN"
  def.warps[1] = { x = Isle.DOOR.x, y = Isle.DOOR.y, destMap = Isle.LOBBY, destWarp = 1,
    destGroup = Isle.GROUP, destMapNum = Isle.LOBBY_MAP }
  def.bgEvents[1] = { kind = BG_UP, x = Isle.SIGN.x, y = Isle.SIGN.y, scriptKey = key("sign") }
  def.objects[1] = person(1, "SPRITE_SAILOR", STANDING_LEFT, Isle.SAILOR.x, Isle.SAILOR.y, key("back"))
  return def
end

-- The lobby as registered: the template's size and tileset, a plain floor.
-- apply() puts the template's own blocks, doors and counter in.
Isle.LOBBY_W, Isle.LOBBY_H = 8, 5
function Isle.lobby()
  local def = blank()
  def.id, def.group, def.map = Isle.LOBBY, Isle.GROUP, Isle.LOBBY_MAP
  def.tileset, def.tilesetId = "TILESET_BATTLE_TOWER_INSIDE", 22
  def.width, def.height, def.borderBlock = Isle.LOBBY_W, Isle.LOBBY_H, 0
  def.blocks = {}
  for i = 1, Isle.LOBBY_W * Isle.LOBBY_H do def.blocks[i] = 1 end
  def.environment, def.environmentId = "INDOOR", 4
  def.palette = "PALETTE_DAY"
  def.music, def.landmark = 101, Isle.LANDMARK_OLIVINE
  return def
end

function Isle.records()
  return { Isle.island(), Isle.lobby() }
end

-- The landmark, once: after the game's last, placed by Olivine's (a town
-- map cell south-west of it, in the sea).  Returns its index.
function Isle.addLandmark(lm)
  if type(lm) ~= "table" or type(lm.order) ~= "table" then return nil end
  lm.landmarks = lm.landmarks or {}
  for i, id in ipairs(lm.order) do
    if id == Isle.LANDMARK_ID then return i - 1 end
  end
  local olivine = lm.landmarks[lm.order[Isle.LANDMARK_OLIVINE + 1]] or {}
  local index = #lm.order
  lm.order[index + 1] = Isle.LANDMARK_ID
  lm.landmarks[Isle.LANDMARK_ID] = { id = Isle.LANDMARK_ID, index = index, name = Isle.NAME,
    x = (olivine.x or 36) - 8, y = (olivine.y or 60) + 12 }
  return index
end

Isle.TEXT = {
  ask = "Ahoy! I sail to\nTRIAL ISLE, where\vtrainers test\vthemselves.\fWant to go?",
  badges = "Ahoy! I sail to\nTRIAL ISLE.\fCome back with\nfour BADGES and\vI'll take you.",
  later = "Come back any\ntime!",
  back = "Ahoy! Shall we\nsail back to\vOLIVINE?",
  sign = "TRIAL ISLE TOWER\fTen floors, three\ndoors a floor.\vHow far can you\vgo?",
}

function Isle.scripts()
  local s = {}
  local function close(rows)
    rows[#rows + 1] = { op = "waitbutton" }
    rows[#rows + 1] = { op = "closetext" }
    rows[#rows + 1] = { op = "end" }
    return rows
  end
  s[key("later")] = close({ { op = "writetext", text = key("later") } })
  s[key("badges")] = close({ { op = "writetext", text = key("badges") } })
  s[key("sign")] = close({ { op = "opentext" }, { op = "writetext", text = key("sign") } })
  s[key("go")] = {
    { op = "faceplayer" }, { op = "opentext" },
    { op = "modcommand", verb = Isle.CAN_SAIL },
    { op = "iffalse", script = key("badges") },
    { op = "writetext", text = key("ask") }, { op = "yesorno" },
    { op = "iffalse", script = key("later") }, { op = "closetext" },
    { op = "warpfacing", facing = UP, group = Isle.GROUP, map = Isle.MAP,
      x = Isle.ARRIVE.x, y = Isle.ARRIVE.y },
    { op = "end" },
  }
  s[key("back")] = {
    { op = "faceplayer" }, { op = "opentext" },
    { op = "writetext", text = key("back") }, { op = "yesorno" },
    { op = "iffalse", script = key("later") }, { op = "closetext" },
    { op = "warpfacing", facing = RIGHT, group = Isle.PORT_GROUP, map = Isle.PORT_MAP,
      x = Isle.PORT_ARRIVE.x, y = Isle.PORT_ARRIVE.y },
    { op = "end" },
  }
  return s
end

-- Badges held, of the sixteen; `has(name)` answers one ("ZEPHYR"...).
Isle.BADGE_NAMES = {
  "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING",
  "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH",
}
function Isle.badges(has)
  local n = 0
  for _, name in ipairs(Isle.BADGE_NAMES) do
    if has(name) then n = n + 1 end
  end
  return n
end

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end

local function mine(def)
  for _, o in ipairs(def.objects or {}) do
    if o.gleamingFrontier == Isle.TAG then return true end
  end
  return false
end

local function nextIndex(def)
  local n = 0
  for _, o in ipairs(def.objects or {}) do
    if (o.index or 0) > n then n = o.index end
  end
  return n + 1
end

-- The lobby from the template: its blocks, and its doors to the outside
-- leading to the island's door.  The template's people stay home; the one
-- behind the counter (the receptionist, the object nearest the doors'
-- column above them) leaves the desk to the run's receptionist.
function Isle.fillLobby(maps)
  local lobby, tpl = maps[Isle.LOBBY], maps[Isle.TEMPLATE]
  if not (type(lobby) == "table" and type(tpl) == "table") then return false end
  if lobby.filled then return true end
  lobby.width, lobby.height = tpl.width, tpl.height
  lobby.blocks = copy(tpl.blocks)
  lobby.tileset, lobby.tilesetId = tpl.tileset, tpl.tilesetId
  lobby.borderBlock = tpl.borderBlock
  for _, k in ipairs({ "music", "palette", "environment", "environmentId" }) do
    if tpl[k] ~= nil then lobby[k] = tpl[k] end
  end
  lobby.warps = {}
  local doorX, doorY
  for _, w in ipairs(tpl.warps or {}) do
    -- The doors out (the template's warps to BATTLE_TOWER_OUTSIDE): to the
    -- island's door.  The elevator waits for the run (pull request 4).
    if w.destMap ~= "BATTLE_TOWER_ELEVATOR" and w.y >= tpl.height * 2 - 1 then
      lobby.warps[#lobby.warps + 1] = { x = w.x, y = w.y, destMap = Isle.ID, destWarp = 1,
        destGroup = Isle.GROUP, destMapNum = Isle.MAP }
      doorX, doorY = doorX or w.x, w.y
    end
  end
  local desk
  for _, o in ipairs(tpl.objects or {}) do
    if doorX and math.abs(o.x - doorX) <= 1 and o.y < doorY
        and (not desk or math.abs(o.x - doorX) < math.abs(desk.x - doorX)) then
      desk = o
    end
  end
  lobby.deskAt = desk and { x = desk.x, y = desk.y } or { x = 7, y = 6 }
  lobby.nurseAt = { x = Isle.NURSE.x, y = Isle.NURSE.y }
  lobby.filled = true
  return true
end

function Isle.apply(data)
  local maps = data and data.gen2Maps
  if type(maps) ~= "table" then return false end
  data.gen2Text = data.gen2Text or {}
  data.gen2Scripts = data.gen2Scripts or {}
  for name, body in pairs(Isle.TEXT) do data.gen2Text[key(name)] = body end
  for k, rows in pairs(Isle.scripts()) do data.gen2Scripts[k] = rows end
  local landmark = Isle.addLandmark(data.gen2Landmarks)
  for _, id in ipairs({ Isle.ID, Isle.LOBBY }) do
    if landmark and type(maps[id]) == "table" then maps[id].landmark = landmark end
  end
  -- The port's sailor.
  local port = maps[Isle.PORT]
  if type(port) == "table" and not mine(port) then
    port.objects = port.objects or {}
    table.insert(port.objects, person(nextIndex(port), "SPRITE_SAILOR", STANDING_LEFT,
      Isle.PORT_SAILOR.x, Isle.PORT_SAILOR.y, key("go")))
  end
  -- The lobby and its nurse (a Pokemon Center's, with her own script).
  local lobby = maps[Isle.LOBBY]
  if Isle.fillLobby(maps) and not mine(lobby) then
    local center = maps[Isle.NURSE_FROM]
    for _, o in ipairs(center and center.objects or {}) do
      if o.sprite == "SPRITE_NURSE" then
        local nurse = copy(o)
        nurse.index = nextIndex(lobby)
        nurse.x, nurse.y = lobby.nurseAt.x, lobby.nurseAt.y
        nurse.movement = 6
        nurse.eventFlag = 65535
        nurse.gleamingFrontier = Isle.TAG
        table.insert(lobby.objects, nurse)
        break
      end
    end
  end
  return true
end

return Isle
