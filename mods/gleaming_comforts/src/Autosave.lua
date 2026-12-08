-- AUTOSAVE: two autosaves of the mod's own, never over the player's save.
--
-- After a map change or a battle, on the first frame the world is settled
-- (the frame the START menu could open: World:acceptsMenuInput, nothing on
-- the screen stack but the overworld, no warp under way), the game as SAVE
-- would write it (Game2:snapshotSave) goes to the mod's storage
-- (mod.storage, under the playthrough's own folder), in two keys written in
-- turn, autosave-a and autosave-b: the older of the two is the one
-- replaced, so a write cut short leaves the other whole.  The slot's save
-- file is written only by SAVE.
--
-- At the title, when the newer of the two is newer than the save (its
-- stamp's time against the save's savedAt) and is the same game (the
-- player's name and ID), the menu gets an AUTOSAVE row under CONTINUE.  It
-- shows the autosave's panel and continues from it, as CONTINUE does from
-- the save.  With no newer autosave the menu is Crystal's.
--
-- Not taken: in the Battle Tower's rooms (the tower writes its own save
-- before a challenge), in the link rooms, during the Bug-Catching Contest.
--
-- What it costs: a snapshot is a serialization and a file write.  So a map
-- change within GAP frames of the last autosave waits until GAP has passed
-- (it stays armed); a battle's end does not wait.  A moment that waits more
-- than WAIT frames for a settled world is given up.  A snapshot equal to
-- the last one written, play time aside, is not written again.
local Autosave = {}

Autosave.KEYS = { "autosave-a", "autosave-b" }
Autosave.ROW = "gleaming_comforts.autosave"
Autosave.LABEL = "AUTOSAVE"
Autosave.WAIT = 300   -- frames a moment waits for a settled world
Autosave.GAP = 600    -- frames (60 a second) between two map-change autosaves

-- Maps where nothing is written (Crystal's map constants).
Autosave.EXCLUDED = {
  BATTLE_TOWER_1F = true, BATTLE_TOWER_BATTLE_ROOM = true, BATTLE_TOWER_ELEVATOR = true,
  BATTLE_TOWER_HALLWAY = true,
  TRADE_CENTER = true, COLOSSEUM = true, TIME_CAPSULE = true,
  MOBILE_TRADE_ROOM = true, MOBILE_BATTLE_ROOM = true,
}

function Autosave.excludedMap(mapId)
  if type(mapId) ~= "string" then return true end
  return Autosave.EXCLUDED[mapId] == true
end

-- One instance per loaded mod: deps = { storage (mod.storage), enabled
-- (function: the row), log (optional function) }.
function Autosave.new(deps)
  local self = setmetatable({}, { __index = Autosave })
  self.storage = deps.storage
  self.enabled = deps.enabled or function() return true end
  self.log = deps.log or function() end
  self:reset()
  self.writes, self.skipped = 0, 0
  return self
end

-- A new session (a save loaded): nothing armed, nothing known of the keys.
function Autosave:reset()
  self.armed = nil
  self.frame = 0
  self.lastFrame = nil
  self.lastText = nil
  self.stamps = nil  -- key -> the stamp of what that key holds (false: none)
end

-- ------------------------------------------------------------------ rules

-- The snapshot's text without what changes by itself (the play time, the
-- stamps), to tell an unchanged game from a changed one.
function Autosave.fingerprint(save)
  if type(save) ~= "table" then return nil end
  local copy = {}
  for k, v in pairs(save) do copy[k] = v end
  copy.playTime, copy.meta, copy.savedAt, copy.options = nil, nil, nil, nil
  local ok, text = pcall(function() return require("src.core.SaveSerializer").encode(copy) end)
  return ok and text or nil
end

-- When the slot was last written: Save.save stamps `savedAt` on every write,
-- the meta carries `savedAt` too; the later of the two.
function Autosave.savedAt(save)
  if type(save) ~= "table" then return 0 end
  local a = tonumber(save.savedAt) or 0
  local b = type(save.meta) == "table" and tonumber(save.meta.savedAt) or 0
  return math.max(a, b)
end

local function trainerId(player)
  return player.id or player.trainerId or player.playerId
end

-- The stamp an autosave carries: when, where, whose game.
function Autosave.stamp(save, mapId)
  local player = type(save) == "table" and type(save.player) == "table" and save.player or {}
  return { time = os.time(), map = mapId, player = player.name, id = trainerId(player) }
end

-- Same game: the stamp's player is the save's.
function Autosave.sameGame(stamp, save)
  local player = type(save) == "table" and save.player or nil
  if type(stamp) ~= "table" or type(player) ~= "table" then return false end
  return stamp.player == player.name and stamp.id == trainerId(player)
end

local function timeOf(entry)
  return type(entry) == "table" and type(entry.stamp) == "table" and tonumber(entry.stamp.time) or nil
end

-- Whether stamp `a` is later than stamp `b`: the time (seconds), then the
-- count (two autosaves in the same second).
function Autosave.later(a, b)
  local ta, tb = tonumber(a.time) or 0, tonumber(b.time) or 0
  if ta ~= tb then return ta > tb end
  return (tonumber(a.n) or 0) > (tonumber(b.n) or 0)
end

-- The newer of two stored autosaves (each { stamp, save } or nil).
function Autosave.newest(a, b)
  local ta, tb = timeOf(a), timeOf(b)
  if ta and tb then return Autosave.later(b.stamp, a.stamp) and b or a end
  if ta then return a end
  if tb then return b end
  return nil
end

-- Whether `entry` is to be offered over the slot's save `save`.
function Autosave.offer(entry, save)
  if type(entry) ~= "table" or type(entry.save) ~= "table" then return false end
  if not Autosave.sameGame(entry.stamp, save) then return false end
  return (timeOf(entry) or 0) > Autosave.savedAt(save)
end

-- ------------------------------------------------------------------ writing

-- Whether the world is settled: the frame SAVE could be chosen.
function Autosave.settled(game)
  if type(game) ~= "table" or game.phase ~= "play" then return false end
  local world = game.world
  if not (world and world.map and world.player) then return false end
  local stack = game.stack
  if stack and stack.top and game.overworld and stack:top() ~= game.overworld then return false end
  if world.battleActive or world.pendingWarp ~= nil then return false end
  if world.acceptsMenuInput then return world:acceptsMenuInput() == true end
  return not (world.busy and world:busy())
end

-- Whether this game may be autosaved at all: the row, the place, the
-- contest.
function Autosave:allowed(game)
  local save = game and game.save
  if not (type(save) == "table" and self.enabled()) then return false end
  local world = game.world
  if Autosave.excludedMap(world and world.map and world.map.id) then return false end
  local okC, BugContest = pcall(require, "src.core.gen2.BugContest")
  if okC and BugContest.isActive and BugContest.isActive(save) then return false end
  return true
end

-- The key to write next: the one holding the older autosave (or none).
function Autosave:nextKey(game)
  if not self.stamps then
    self.stamps = {}
    for _, key in ipairs(Autosave.KEYS) do
      local ok, value = pcall(self.storage.read, self.storage, game, key)
      self.stamps[key] = ok and timeOf(value) and value.stamp or false
    end
  end
  local pick, oldest
  for _, key in ipairs(Autosave.KEYS) do
    local stamp = self.stamps[key]
    if not stamp then return key end
    if oldest == nil or Autosave.later(oldest, stamp) then pick, oldest = key, stamp end
  end
  return pick
end

-- The count the next stamp carries: one more than the newest stored.
function Autosave:nextCount()
  local n = 0
  for _, stamp in pairs(self.stamps or {}) do
    if stamp then n = math.max(n, tonumber(stamp.n) or 0) end
  end
  return n + 1
end

-- Writes one autosave now.  Returns true when it was written.
function Autosave:write(game)
  if not (self.storage and game and game.snapshotSave) then return false end
  local okS, save = pcall(game.snapshotSave, game)
  if not (okS and type(save) == "table") then
    self.log("autosave: no snapshot (%s)", tostring(save))
    return false
  end
  local text = Autosave.fingerprint(save)
  self.lastFrame = self.frame
  if text and text == self.lastText then
    self.skipped = self.skipped + 1
    return false
  end
  local world = game.world
  local entry = { stamp = Autosave.stamp(save, world and world.map and world.map.id), save = save }
  local key = self:nextKey(game)
  entry.stamp.n = self:nextCount()
  local ok, code = self.storage:write(game, key, entry)
  if not ok then
    self.log("autosave: not written (%s)", tostring(code))
    return false
  end
  self.stamps[key] = entry.stamp
  self.writes = self.writes + 1
  self.last = { key = key, stamp = entry.stamp }
  self.lastText = text
  return true
end

-- A battle's end wins over a moment already armed for a map.
function Autosave:arm(reason)
  if self.armed and self.armed.reason == "battle" then return end
  self.armed = { frames = 0, reason = reason }
end

-- Whether the last autosave is younger than GAP frames.
function Autosave:waiting()
  return self.lastFrame ~= nil and self.frame - self.lastFrame < Autosave.GAP
end

-- Once a frame: an armed moment is written on its first settled frame.
function Autosave:tick(game)
  self.frame = self.frame + 1
  local armed = self.armed
  if not armed then return end
  if armed.reason ~= "battle" and self:waiting() then return end
  armed.frames = armed.frames + 1
  if armed.frames > Autosave.WAIT then
    self.armed = nil
    return
  end
  if not Autosave.settled(game) then return end
  self.armed = nil
  if self:allowed(game) then self:write(game) end
end

-- ------------------------------------------------------------------ the title

-- The stored autosaves of the save `save` read at the title (no game in
-- play): the storage is addressed by the save's own playthrough, or, for a
-- save written before its playthrough had an id, by the one the engine
-- keeps for the selected slot.
function Autosave:stored(save)
  if not (self.storage and type(save) == "table") then return nil end
  local id = type(save.meta) == "table" and save.meta.playthroughId or nil
  if type(id) ~= "string" or id == "" then
    local okS, SaveData = pcall(require, "src.core.SaveData")
    if okS and SaveData.selectedPlaythroughId then id = SaveData.selectedPlaythroughId(save) end
  end
  if type(id) ~= "string" or id == "" then return nil end
  local proxy = { save = { version = save.version, meta = { playthroughId = id } } }
  local found = {}
  for i, key in ipairs(Autosave.KEYS) do
    local ok, value = pcall(self.storage.read, self.storage, proxy, key)
    found[i] = ok and type(value) == "table" and value or nil
  end
  return Autosave.newest(found[1], found[2])
end

-- The autosave the title offers for `save`, or nil.
function Autosave:newerFor(save)
  if not self.enabled() then return nil end
  local ok, entry = pcall(self.stored, self, save)
  if ok and entry and Autosave.offer(entry, save) then return entry end
  return nil
end

-- The title's rows with AUTOSAVE under CONTINUE (a new list; `items` is left
-- as it came).
function Autosave.withRow(items)
  local out, placed = {}, false
  for _, item in ipairs(items) do
    out[#out + 1] = item
    if not placed and type(item) == "table" and item.value == "continue" then
      out[#out + 1] = { label = Autosave.LABEL, value = Autosave.ROW }
      placed = true
    end
  end
  return out, placed
end

-- A save read from storage goes through what a save read from disk does.
function Autosave.prepare(save, data)
  local Save = require("src.core.gen2.Save")
  Save.migrate(save)
  Save.normalize(save, data)
  return save
end

return Autosave
