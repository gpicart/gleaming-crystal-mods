-- "Today" for the heists (docs/dev/events-plan.md, decision 1).
--
-- With Gleaming Clock installed the day is its day counter
-- (exports.day(), an integer that only grows).  Without it the day is the
-- computer's local date, counted in days since 1 January 1970.  Every
-- other mod of the events family carries its own copy of this rule: a
-- mod's tests never read another mod's folder.
local Day = {}

-- The computer's local date as a day number.  `t` is os.date("*t") (or a
-- table with year, month, day) and defaults to now.  Midday, so a change
-- of daylight saving time never moves the count.
function Day.pc(t)
  t = t or os.date("*t")
  local stamp = os.time({ year = t.year, month = t.month, day = t.day, hour = 12, min = 0, sec = 0 })
  return math.floor(stamp / 86400)
end

-- The day now.  `clock` is gleaming_clock's exports, or nil; `pc` the
-- fallback (Day.pc by default).
function Day.today(clock, pc)
  if type(clock) == "table" and type(clock.day) == "function" then
    local ok, day = pcall(clock.day)
    if ok and type(day) == "number" then return math.floor(day) end
  end
  return (pc or Day.pc)()
end

return Day
