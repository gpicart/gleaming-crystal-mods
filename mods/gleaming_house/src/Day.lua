-- The day's rule, as Gleaming Daily's (mods/gleaming_daily/src/Today.lua,
-- copied: the house does not need that mod).
--
-- "Today" is a whole number of days that only grows:
--   * with gleaming_clock installed, its day counter (exports.day());
--   * without it, the computer's local date, as days since 1970-01-01.
-- gleaming_clock seeds a save that has none from the same computer date, so
-- installing it never takes the day backwards.
--
-- Everything daily follows from the day and the trainer ID through a small
-- hash, so a reload never changes it and two players see different things.
-- Each event mixes in its own name (`salt`), so two events of one day do not
-- move together.
local Day = {}

-- Days since 1970-01-01 of a calendar date (Howard Hinnant's
-- days_from_civil): no os.time, so no time zone or daylight saving moves it.
function Day.civilDays(year, month, day)
  year = month <= 2 and year - 1 or year
  local era = math.floor(year / 400)
  local yoe = year - era * 400
  local mp = (month + 9) % 12
  local doy = math.floor((153 * mp + 2) / 5) + day - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

-- The computer's local date as days since the epoch.  `stamp` (optional) is
-- an os.time value, for tests.
function Day.pcDay(stamp)
  local t = os.date("*t", stamp)
  return Day.civilDays(t.year, t.month, t.day)
end

-- The day now.  `clock` is gleaming_clock's exports or nil; `stamp` as above.
function Day.day(clock, stamp)
  if type(clock) == "table" and type(clock.day) == "function" then
    local ok, day = pcall(clock.day)
    if ok and type(day) == "number" then return math.floor(day) end
  end
  return Day.pcDay(stamp)
end

local P = 2147483647  -- 2^31 - 1, a prime

-- A string as a number for the hash (a name mixed in as a salt).
local function number(v)
  if type(v) == "string" then
    local h = 0
    for i = 1, #v do h = (h * 131 + v:byte(i)) % P end
    return h
  end
  return math.floor(tonumber(v) or 0) % P
end

-- a * b mod P without leaving the doubles' exact range (2^53): `a` is split
-- in 16-bit halves.
local function mulmod(a, b)
  local hi, lo = math.floor(a / 65536), a % 65536
  return ((hi * b) % P * 65536 + lo * b) % P
end

-- A small integer hash, stable across Lua versions: each input is added,
-- then a MINSTD step and a squaring mix it (the squaring keeps nearby days
-- and nearby trainer IDs from moving together, as a linear hash would).
-- The answer is the high bits, 0 to 32767.
function Day.hash(...)
  local h = 2166136261 % P
  for i = 1, select("#", ...) do
    local v = number((select(i, ...)))
    h = (h * 31 + v + 1) % P
    h = mulmod(h, 48271)
    h = mulmod(h, h + 12345)
  end
  h = mulmod(h, 48271)
  return math.floor(h / 65536)
end

-- A number 0 .. n-1 for this day, this trainer and this salt (extra values
-- after the salt are mixed in too).
function Day.roll(n, day, trainerId, salt, ...)
  n = math.floor(tonumber(n) or 0)
  if n <= 0 then return 0 end
  return Day.hash(day, trainerId, salt, ...) % n
end

-- One entry of `list` for this day, this trainer and this salt, or nil for
-- an empty list.
function Day.pick(list, day, trainerId, salt, ...)
  if type(list) ~= "table" or #list == 0 then return nil end
  return list[Day.roll(#list, day, trainerId, salt, ...) + 1]
end

return Day
