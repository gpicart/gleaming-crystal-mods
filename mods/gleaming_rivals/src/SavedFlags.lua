-- The mod's event flags kept across a save and a reload.
--
-- The engine's event bitfield is Crystal's wEventFlags: 256 bytes, flags 0
-- to 2047.  The mod's own flags (Kris's lab and meetings, Cap's and Laser's
-- battles, scenes, numbers and ending: 4600 to 4799) live past it.  They
-- work while the game runs and are written to the file, but loading a save
-- drops every byte past the 256th (Save.validate's scrubEvents), so after a
-- reload a won battle or a done meeting was not any more: Kris caught up
-- again on the same route, and Cap came in late for a battle already
-- fought.
--
-- So the mod keeps its own bytes in its save store when the game is saved
-- (save.writing) and puts them back into the save's flags while it is
-- loaded (save.loading, after the scrub and before the world is built).
-- The same file is in every mod with flags past 2047 (Gleaming Moveset's
-- 4096 on, Gleaming Rockets' 4200 on), each with its own range.
--
--   SavedFlags.capture(events, range) the range's bytes of a serialized
--                                     bitfield, as { {byte, value}... }
--   SavedFlags.restore(events, list, range)
--                                     them back into a serialized bitfield
--   SavedFlags.install(mod, range)    both, on the mod's save events
--   SavedFlags.repair(env)            a save written before the fix: the
--                                     first battles of rivals whose number
--                                     is held (Gleaming Rivals)
--
-- range = { first, last } (flag numbers); default Gleaming Rivals'.
-- Pure Lua but for `install`.
local SavedFlags = {}

SavedFlags.KEY = "flagBytes"
-- The mod's flags: Lab 4600 on, Finale 4731 the last; up to 4799 (Gleaming
-- Frontier's start at 4800, Gleaming Celebi's at 4950).
SavedFlags.FIRST, SavedFlags.LAST = 4600, 4799
SavedFlags.FIRST_BYTE = math.floor(SavedFlags.FIRST / 8)
SavedFlags.LAST_BYTE = math.floor(SavedFlags.LAST / 8)

local function bytesOf(range)
  if type(range) ~= "table" then return SavedFlags.FIRST_BYTE, SavedFlags.LAST_BYTE end
  return math.floor(range[1] / 8), math.floor(range[2] / 8)
end

local function inside(range)
  local lo, hi = bytesOf(range)
  return function(byte)
    return byte and byte == math.floor(byte) and byte >= lo and byte <= hi
  end
end

function SavedFlags.capture(events, range)
  local mine = inside(range)
  local out = {}
  if type(events) ~= "table" then return out end
  for key, value in pairs(events) do
    local byte, v = tonumber(key), tonumber(value)
    if mine(byte) and v and v > 0 and v <= 255 then out[#out + 1] = { byte, v } end
  end
  table.sort(out, function(a, b) return a[1] < b[1] end)
  return out
end

-- Answers how many bytes were put back.  Bytes in the mod's range that the
-- list does not name are cleared (the list is the whole range as saved).
function SavedFlags.restore(events, list, range)
  local mine = inside(range)
  if type(events) ~= "table" or type(list) ~= "table" then return 0 end
  for key in pairs(events) do
    if mine(tonumber(key)) then events[key] = nil end
  end
  local n = 0
  for _, pair in ipairs(list) do
    local byte, v = type(pair) == "table" and tonumber(pair[1]), type(pair) == "table" and tonumber(pair[2])
    if mine(byte) and v and v > 0 and v <= 255 then
      events[byte] = v
      n = n + 1
    end
  end
  return n
end

-- On save the range's bytes go to the mod's store; on load they come back
-- into the save's flags before the world reads them.
function SavedFlags.install(mod, range)
  if not (mod and mod.events and mod.events.on) then return false end
  local id = mod.id
  mod.events:on("save.writing", function(payload)
    local save = type(payload) == "table" and payload.save
    if type(save) == "table" and mod.save then
      mod.save:set(SavedFlags.KEY, SavedFlags.capture(save.events, range))
    end
  end)
  mod.events:on("save.loading", function(payload)
    local raw = type(payload) == "table" and payload.raw
    local bucket = id and type(raw) == "table" and type(raw.modData) == "table" and raw.modData[id]
    local list = type(bucket) == "table" and bucket[SavedFlags.KEY]
    if type(list) == "table" then
      if type(raw.events) ~= "table" then raw.events = {} end
      SavedFlags.restore(raw.events, list, range)
    end
  end)
  return true
end

-- A save from before the fix lost the flags already; what the save still
-- shows is the phone: Cap and Laser give their number after their first
-- battle (won or lost, the story goes on).  env: keys, hasNumber(key),
-- wonAny(key), setWon(key, n), setGiven(key).  Answers the keys repaired.
function SavedFlags.repair(env)
  local out = {}
  for _, key in ipairs(env.keys or {}) do
    if env.hasNumber(key) and not env.wonAny(key) then
      env.setWon(key, 1)
      env.setGiven(key)
      out[#out + 1] = key
    end
  end
  return out
end

return SavedFlags
