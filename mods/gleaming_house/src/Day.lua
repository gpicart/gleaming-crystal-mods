-- "Today" for the garden (docs/dev/events-plan.md, decision 1): with
-- Gleaming Clock installed, its day counter (exports.day(), a number that
-- only grows); without it, the computer's local date in days since
-- 1 January 1970.  Every Gleaming mod that counts days carries its own copy
-- of this rule: a mod's tests never read another mod's folder.
local Day = {}

-- The computer's local date as a day number; midday, so a change of
-- daylight saving time never moves the count.
function Day.pc(t)
  t = t or os.date("*t")
  local stamp = os.time({ year = t.year, month = t.month, day = t.day, hour = 12, min = 0, sec = 0 })
  return math.floor(stamp / 86400)
end

-- `clock` is gleaming_clock's exports, or nil.
function Day.today(clock, pc)
  if type(clock) == "table" and type(clock.day) == "function" then
    local ok, day = pcall(clock.day)
    if ok and type(day) == "number" then return math.floor(day) end
  end
  return (pc or Day.pc)()
end

return Day
