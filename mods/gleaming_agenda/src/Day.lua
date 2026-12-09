-- "Today" (docs/dev/events-plan.md, decision 1): with Gleaming Clock
-- installed, its day counter; without it, the computer's date.  Every Gleaming
-- events mod carries its own copy of this rule.
--
--   Day.today(clock, now)    the day number: clock.day() when the clock mod
--                            answers one, else the local date's days since
--                            1970-01-01 (`now` an os.date("*t") table, for
--                            tests)
--   Day.period(hour)         "morn" (4-9), "day" (10-17) or "nite", Crystal's
--   Day.PERIOD_NAME          "Morning", "Day", "Night"
--   Day.WEEKDAY_NAME         Sunday 0 .. Saturday 6
--
-- Pure Lua.
local Day = {}

Day.WEEKDAY_NAME = { [0] = "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
Day.WEEKDAY_SHORT = { [0] = "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
Day.PERIOD_NAME = { morn = "Morning", day = "Day", nite = "Night" }
-- Crystal's hours (constants/misc_constants.asm MORN_HOUR, DAY_HOUR, NITE_HOUR).
Day.MORN_HOUR, Day.DAY_HOUR, Day.NITE_HOUR = 4, 10, 18

-- Days from 1970-01-01 to a calendar date (proleptic Gregorian), with no
-- time zone: the date as the computer shows it.
function Day.civil(y, m, d)
  if m <= 2 then y = y - 1 end
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local mp = (m + 9) % 12
  local doy = math.floor((153 * mp + 2) / 5) + d - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

function Day.today(clock, now)
  if type(clock) == "table" and type(clock.day) == "function" then
    local ok, n = pcall(clock.day)
    if ok and type(n) == "number" then return math.floor(n) end
  end
  now = now or os.date("*t")
  return Day.civil(now.year, now.month, now.day)
end

function Day.period(hour)
  hour = tonumber(hour) or 12
  if hour >= Day.MORN_HOUR and hour < Day.DAY_HOUR then return "morn" end
  if hour >= Day.DAY_HOUR and hour < Day.NITE_HOUR then return "day" end
  return "nite"
end

return Day
