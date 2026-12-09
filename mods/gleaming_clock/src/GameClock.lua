-- The game's own clock (docs/dev/events-plan.md, gleaming_clock PR 1).
--
-- Not the computer's: the hour, the weekday and the day the game reads are
-- kept in the save and move on the real time a save is being played, one
-- game day every DAY LENGTH real minutes (72 by default: a game hour every
-- 3 minutes).
--
--   save.modData.gleaming_clock.clock = { day = D, seconds = S [, pc = {...}] }
--
-- (save.modData[id] is the mod's `mod.save` bucket; the clock is read
-- through the save it is handed, so the title's CONTINUE card reads the
-- file's own clock before it is loaded.)
--
-- D counts the game's days and never wraps, so it is also the "today" the
-- other Gleaming event mods read; the weekday is D % 7 (SUNDAY 0, as
-- Crystal's wCurDay counts).  S is the second of the game day, 0 .. 86400.
--
-- A save without the clock takes, once, what the computer's clock read
-- for it (GameClock.seed): the hour and minute, the weekday, and the
-- computer's day number (local days since 1970) moved forward to that
-- weekday.  So a mod that counted the computer's days before the clock was
-- installed never sees its day go back.
--
-- PC CLOCK keeps two offsets (`pc`) over the computer's clock, so the day
-- keeps counting up from where it was and the bed (PR 2) can still move the
-- hour.
local GameClock = {}

GameClock.ID = "gleaming_clock"
GameClock.DAY_SECONDS = 24 * 60 * 60
GameClock.DEFAULT_LENGTH = 72     -- real minutes a game day lasts
GameClock.MAX_STEP = 0.25         -- real seconds one frame may add
GameClock.DAY_WRAP = 140          -- Crystal's wCurDay range (BugContest.DAY_WRAP)

-- DAY LENGTH, shortest first; the value is the real minutes of a game day.
GameClock.CHOICES = {
  { "24 MIN", 24 },
  { "72 MIN", 72 },
  { "3 H", 180 },
  { "PC CLOCK", "pc" },
}

-- What the clock needs from outside, replaced by the tests:
--   length()       DAY LENGTH now (24, 72, 180 or "pc")
--   host()         the computer's day number and second of the day
--   engine         { minutes(save), weekday(save) } as the engine reads
--                  them without the mod (the seed)
--   emit(day, previous, reason)  clock.day_changed
GameClock.length = function() return GameClock.DEFAULT_LENGTH end

function GameClock.host()
  local t = os.date("*t")
  local midday = os.time({ year = t.year, month = t.month, day = t.day, hour = 12, min = 0, sec = 0 })
  return math.floor(midday / 86400), t.hour * 3600 + t.min * 60 + t.sec
end

GameClock.engine = {}
GameClock.emit = function() end

local function choice()
  local value = GameClock.length()
  if value == "pc" then return "pc" end
  value = tonumber(value)
  if not value or value <= 0 then return GameClock.DEFAULT_LENGTH end
  return value
end
GameClock.choice = choice

function GameClock.pcMode()
  return choice() == "pc"
end

-- The real seconds a game day lasts now.
function GameClock.realDay()
  local value = choice()
  if value == "pc" then return GameClock.DAY_SECONDS end
  return value * 60
end

-- Game seconds per real second.
function GameClock.rate()
  return GameClock.DAY_SECONDS / GameClock.realDay()
end

-- The mod's bucket in a save, made when `make`.
local function bucket(save, make)
  if type(save) ~= "table" then return nil end
  local modData = save.modData
  if type(modData) ~= "table" then
    if not make then return nil end
    modData = {}
    save.modData = modData
  end
  local b = modData[GameClock.ID]
  if type(b) ~= "table" then
    if not make then return nil end
    b = {}
    modData[GameClock.ID] = b
  end
  return b
end

-- PC CLOCK: the computer's clock plus the save's offsets.  Entering it takes
-- the computer's hour and keeps the day; leaving it keeps both as they are.
local function syncPc(st)
  if not GameClock.pcMode() then
    st.pc = nil
    return
  end
  local hostDay, hostSec = GameClock.host()
  if type(st.pc) ~= "table" then st.pc = { day = st.day - hostDay, sec = 0 } end
  local total = (hostDay + st.pc.day) * GameClock.DAY_SECONDS + hostSec + st.pc.sec
  st.day = math.floor(total / GameClock.DAY_SECONDS)
  st.seconds = total - st.day * GameClock.DAY_SECONDS
end

-- What the computer's clock said for a save that has no game clock yet.
function GameClock.seed(save)
  local e = GameClock.engine
  local minutes = e.minutes and e.minutes(save) or 10 * 60
  local weekday = e.weekday and e.weekday(save) or 1
  local day = math.floor(tonumber((GameClock.host())) or 0)
  day = day + (weekday - day) % 7
  return { day = day, seconds = (math.floor(minutes) % 1440) * 60 }
end

-- A save's clock, seeded the first time.
function GameClock.of(save)
  local b = bucket(save, true)
  if not b then return nil end
  local st = b.clock
  if type(st) ~= "table" or type(st.day) ~= "number" or type(st.seconds) ~= "number" then
    st = GameClock.seed(save)
    b.clock = st
  end
  if st.pc ~= nil or GameClock.pcMode() then syncPc(st) end
  return st
end

-- A new game's clock (PR 2): the first Monday from the computer's day, at
-- the minute the engine reads now (Oak's question sets it right after).
function GameClock.start(save, firstDay)
  local b = bucket(save, true)
  if not b then return nil end
  local e = GameClock.engine
  local minutes = e.minutes and e.minutes(save) or 10 * 60
  b.clock = { day = firstDay(GameClock.host()), seconds = (math.floor(minutes) % 1440) * 60 }
  if GameClock.pcMode() then syncPc(b.clock) end
  return b.clock
end

-- Whether a save already carries the mod's clock.
function GameClock.has(save)
  local b = bucket(save, false)
  return b ~= nil and type(b.clock) == "table"
end

-- `game` seconds of game time added; the midnights crossed.
function GameClock.advance(save, game)
  local st = GameClock.of(save)
  if not st or not game or game <= 0 then return 0 end
  if st.pc then
    local before = st.day
    st.pc.sec = st.pc.sec + game
    syncPc(st)
    return st.day - before
  end
  local s = st.seconds + game
  local days = math.floor(s / GameClock.DAY_SECONDS)
  st.seconds, st.day = s - days * GameClock.DAY_SECONDS, st.day + days
  return days
end

local function announce(save, before)
  local st = GameClock.of(save)
  if st and before and st.day ~= before then
    GameClock.emit(st.day % 7, before % 7, "rollover")
  end
end

-- A frame: `dt` real seconds, capped so a hitch or a window left in the
-- background cannot jump the hour.  The midnights crossed.
function GameClock.tick(save, dt)
  dt = tonumber(dt) or 0
  if dt <= 0 or type(save) ~= "table" then return 0 end
  if dt > GameClock.MAX_STEP then dt = GameClock.MAX_STEP end
  local st = GameClock.of(save)
  local before = st.day
  if not st.pc then GameClock.advance(save, dt * GameClock.rate()) end
  -- PC CLOCK moves by itself: of() has just read it.
  announce(save, before)
  return st.day - before
end

-- The readings.
function GameClock.minutes(save)
  local st = GameClock.of(save)
  return st and math.floor(st.seconds / 60) % 1440
end

function GameClock.hour(save)
  local m = GameClock.minutes(save)
  return m and math.floor(m / 60)
end

function GameClock.minute(save)
  local m = GameClock.minutes(save)
  return m and m % 60
end

function GameClock.weekday(save)
  local st = GameClock.of(save)
  return st and st.day % 7
end

-- The game's day, unwrapped: "today" for every Gleaming event mod.
function GameClock.day(save)
  local st = GameClock.of(save)
  return st and st.day
end

-- Crystal's wCurDay (0 .. 139), what the engine's daily timers compare.
-- DAY_WRAP is a multiple of 7, so the folded day keeps the weekday.
function GameClock.engineDay(save)
  local st = GameClock.of(save)
  return st and st.day % GameClock.DAY_WRAP
end

-- Crystal's BugContest.now shape on the game's clock.
function GameClock.now(save)
  local st = GameClock.of(save)
  if not st then return nil end
  local s = math.floor(st.seconds)
  return { day = st.day % GameClock.DAY_WRAP, hour = math.floor(s / 3600) % 24,
    minute = math.floor(s / 60) % 60, second = s % 60 }
end

-- The clock set to `hour`:`minute` of the same day (Oak's and Mom's
-- questions go through here).
function GameClock.setTime(save, hour, minute)
  local st = GameClock.of(save)
  if not st then return false end
  local target = ((math.floor(tonumber(hour) or 0) % 24) * 60 + math.floor(tonumber(minute) or 0) % 60) * 60
  if st.pc then
    st.pc.sec = st.pc.sec + target - st.seconds
    syncPc(st)
    return true
  end
  st.seconds = target
  return true
end

-- The weekday set to `day`: the day moves forward to the next one on that
-- weekday (0 .. 6 days), never back, so no stamp is ever in the future.
function GameClock.setWeekday(save, day)
  local st = GameClock.of(save)
  if not st then return false end
  local before = st.day
  local shift = (math.floor(tonumber(day) or 0) - st.day) % 7
  if st.pc then st.pc.day = st.pc.day + shift end
  st.day = st.day + shift
  if shift ~= 0 then GameClock.emit(st.day % 7, before % 7, "set") end
  return true
end

-- Time moved forward to the next `hour`:00: later today, or tomorrow when
-- that hour has passed (the bed, PR 2).  The midnights crossed (0 or 1).
function GameClock.advanceTo(save, hour)
  local st = GameClock.of(save)
  if not st then return 0 end
  local target = (math.floor(tonumber(hour) or 0) % 24) * 3600
  local delta = (target - st.seconds) % GameClock.DAY_SECONDS
  if delta == 0 then return 0 end
  local before = st.day
  GameClock.advance(save, delta)
  if not st.pc then st.seconds = target end
  announce(save, before)
  return st.day - before
end

return GameClock
