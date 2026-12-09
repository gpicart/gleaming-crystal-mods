-- Which place Team Rocket holds, which days, and what ends it
-- (docs/dev/events-plan.md, decision 10).
--
--   * the days go in periods of three: the period is the day (src/Day.lua)
--     divided by three;
--   * the period's place comes from the period and the trainer ID, so a
--     reload never changes it and two players see different ones.  The
--     eligible places are shuffled once per block of as many periods as
--     there are places; the draw never gives the place the period before
--     held (the record keeps it), so the same place never comes twice in a
--     row, even on the day a new place opens;
--   * the squad: three grunts, then the executive (slots 1 to 4).  Beating
--     the executive ends the heist for the rest of the period;
--   * at the end of its three days a squad does not leave while the player
--     is on one of its maps: it goes when the player goes out (one more
--     period at most), and the next heist starts then.
--
-- The record (the mod's save data): { period, place (a Places id), beaten
-- (four booleans, by slot), done }.  A new period starts a new one.
local Places = require(((...) or ""):gsub("Rotation$", "Places"))

local Rotation = {}

Rotation.DAYS = 3
Rotation.SQUAD = 4 -- three grunts, then the executive
Rotation.SALT = 71

-- A small integer hash of whole numbers, the same on every machine: a
-- linear congruential step per value, kept under 2^32 so a double never
-- rounds.  Answers 0 .. 65535.
function Rotation.hash(...)
  local h = 2166136
  for i = 1, select("#", ...) do
    local v = math.floor(tonumber((select(i, ...))) or 0) % 4294967296
    h = (h * 69069 + v + 1) % 4294967296
    h = (h * 69069 + 12345) % 4294967296
  end
  return math.floor(h / 65536)
end

function Rotation.period(day) return math.floor((tonumber(day) or 0) / Rotation.DAYS) end

-- The days the period still has, today included (3, 2 or 1).
function Rotation.daysLeft(day) return Rotation.DAYS - (math.floor(tonumber(day) or 0) % Rotation.DAYS) end

-- Block `b`'s order of 1..n (a hash sort).
function Rotation.order(b, trainerId, n)
  local keyed = {}
  for i = 1, n do keyed[i] = { i = i, k = Rotation.hash(b, trainerId or 0, i, Rotation.SALT) } end
  table.sort(keyed, function(x, y) if x.k ~= y.k then return x.k < y.k end return x.i < y.i end)
  local out = {}
  for i, e in ipairs(keyed) do out[i] = e.i end
  return out
end

-- The index (1..n) of the period's place among `n` places, before the
-- "not twice in a row" rule (Rotation.draw).
function Rotation.index(period, trainerId, n)
  if n <= 0 then return nil end
  if n == 1 then return 1 end
  local b, i = math.floor(period / n), period % n
  local perm = Rotation.order(b, trainerId, n)
  if b > 0 and i == 0 then
    local before = Rotation.order(b - 1, trainerId, n)
    if perm[1] == before[n] then perm[1], perm[2] = perm[2], perm[1] end
  end
  return perm[i + 1]
end

-- The period's place among `places` (Places rows), never `avoid` (a
-- Places id) when another can be drawn.
function Rotation.draw(period, trainerId, places, avoid)
  local n = #places
  local i = Rotation.index(period, trainerId, n)
  if not i then return nil end
  if n > 1 and places[i].id == avoid then i = i % n + 1 end
  return places[i]
end

-- `beaten` is a list of four booleans (the save data is JSON).
local function fresh(period, place)
  return { period = period, place = place.id, beaten = { false, false, false, false }, done = false }
end

local function beatenList(rec)
  local b = type(rec.beaten) == "table" and rec.beaten or {}
  for s = 1, Rotation.SQUAD do b[s] = b[s] == true or b[tostring(s)] == true end
  for k in pairs(b) do if type(k) ~= "number" then b[k] = nil end end
  rec.beaten = b
  return b
end

-- The heist now.  `ctx` = {
--   day,        today (src/Day.lua)
--   trainerId,  the player's trainer ID
--   started,    the Radio Tower is free (Places.START_EVENT)
--   kanto,      the Hall of Fame is entered
--   event,      function(name) -> whether that story event is set
--   mapId,      the map the player is on, or nil
-- }, `rec` the stored record (or nil).
-- Returns heist, record: heist = { period, place (a Places row), daysLeft,
-- record, carried, done } or nil for none; record is what the save should
-- hold now (the same table when nothing changed).
function Rotation.today(ctx, rec)
  if type(ctx) ~= "table" or not ctx.started then return nil, rec end
  local day = math.floor(tonumber(ctx.day) or 0)
  local period = Rotation.period(day)
  if type(rec) == "table" then beatenList(rec) end
  local old = type(rec) == "table" and type(rec.period) == "number" and Places.BY_ID[rec.place] and rec or nil

  -- The squad of the period before stays while the player is in its place.
  if old and old.period == period - 1 and not old.done and Places.on(Places.BY_ID[old.place], ctx.mapId) then
    return { period = old.period, place = Places.BY_ID[old.place], daysLeft = Rotation.daysLeft(day),
      record = old, carried = true, done = false }, old
  end

  local now = old and old.period == period and old or nil
  if not now then
    local places = Places.eligible({ kanto = ctx.kanto, event = ctx.event })
    local avoid = old and old.period == period - 1 and old.place or nil
    local place = Rotation.draw(period, ctx.trainerId, places, avoid)
    if not place then return nil, rec end
    now = fresh(period, place)
  end
  return { period = period, place = Places.BY_ID[now.place], daysLeft = Rotation.daysLeft(day),
    record = now, carried = false, done = now.done == true }, now
end

-- Slot `slot` (1..4) of the record's squad beaten.  The executive (slot 4)
-- ends the heist; the executive cannot be beaten before the three grunts.
-- Returns true when the slot counted.
function Rotation.beat(rec, slot)
  if type(rec) ~= "table" or rec.done then return false end
  slot = math.floor(tonumber(slot) or 0)
  if slot < 1 or slot > Rotation.SQUAD then return false end
  local beaten = beatenList(rec)
  if slot == Rotation.SQUAD then
    for s = 1, Rotation.SQUAD - 1 do if not beaten[s] then return false end end
    rec.done = true
  end
  beaten[slot] = true
  return true
end

-- The slots still standing, in order.
function Rotation.standing(rec)
  local out = {}
  if type(rec) ~= "table" or rec.done then return out end
  local beaten = beatenList(rec)
  for s = 1, Rotation.SQUAD do if not beaten[s] then out[#out + 1] = s end end
  return out
end

return Rotation
