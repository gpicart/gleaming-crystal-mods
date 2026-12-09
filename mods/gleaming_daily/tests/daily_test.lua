-- Gleaming Daily PR 1 (docs/dev/events-plan.md): the day's rule, the
-- OPTIONS rows and the new day, with the mod loaded by gen1recomp's own
-- loader (tests/modkit).  gleaming_clock is stood in for by a fake entry in
-- the loader (a mod's tests never use another mod's folder).
--
-- No ROM.  The real game is the driver's (tests/drivers/daily.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Today = require("mods.gleaming_daily.src.Today")
local Rows = require("mods.gleaming_daily.src.Rows")

local MOD = "mods/gleaming_daily"

-- ---------------------------------------------------------- the calendar

T.eq(Today.civilDays(1970, 1, 1), 0, "1970-01-01 is day 0")
T.eq(Today.civilDays(1970, 1, 2), 1, "the next day is 1")
T.eq(Today.civilDays(2000, 3, 1), 11017, "2000-03-01 (a leap year's February behind it)")
T.eq(Today.civilDays(2026, 12, 9), 20796, "2026-12-09")
T.eq(Today.civilDays(2027, 1, 1) - Today.civilDays(2026, 12, 31), 1, "a year's turn is one day")
T.eq(Today.civilDays(2028, 3, 1) - Today.civilDays(2028, 2, 28), 2, "2028 has a February 29")
do
  local stamp = os.time({ year = 2026, month = 12, day = 9, hour = 23, min = 59 })
  T.eq(Today.pcDay(stamp), 20796, "the computer's local date, late at night, is still that day")
  T.eq(Today.pcDay(stamp + 120), 20797, "two minutes later it is the next")
end

-- ---------------------------------------------------------- the clock

T.eq(Today.day({ day = function() return 812 end }), 812, "gleaming_clock's counter wins when it answers")
T.eq(Today.day({ day = function() return nil end }, os.time({ year = 2026, month = 12, day = 9, hour = 12 })),
  20796, "no save loaded in the clock: the computer's date")
T.eq(Today.day({ day = function() error("broken") end }, os.time({ year = 2026, month = 12, day = 9, hour = 12 })),
  20796, "a clock that fails: the computer's date")
T.eq(Today.day(nil, os.time({ year = 2026, month = 12, day = 9, hour = 12 })), 20796, "no clock: the computer's date")

-- ---------------------------------------------------------- the hash

T.eq(Today.hash(1, 2, 3), Today.hash(1, 2, 3), "the same inputs, the same answer")
T.check(Today.hash(1, 2, 3) ~= Today.hash(1, 2, 4), "a different input, a different answer")
T.check(Today.hash(20796, 12345, "outbreak") ~= Today.hash(20796, 12345, "alpha"),
  "the salt separates two events of one day")
do
  local lo, hi = math.huge, -1
  for i = 1, 2000 do
    local h = Today.hash(i, 54321, "weather")
    lo, hi = math.min(lo, h), math.max(hi, h)
  end
  T.check(lo >= 0 and hi <= 32767, "the hash is 0 to 32767")
  -- Over a year of days the roll of 4 spreads evenly (each within 30% of a
  -- quarter), and different trainers see different days.
  local counts, differ = { 0, 0, 0, 0 }, 0
  for day = 20000, 20364 do
    local r = Today.roll(4, day, 12345, "outbreak")
    counts[r + 1] = counts[r + 1] + 1
    if r ~= Today.roll(4, day, 777, "outbreak") then differ = differ + 1 end
  end
  for i = 1, 4 do
    T.check(math.abs(counts[i] - 91.25) <= 91.25 * 0.3, ("roll 4 = %d on %d days of 365"):format(i - 1, counts[i]))
  end
  T.check(differ > 200, ("two trainers differ on %d days of 365"):format(differ))
  local next = 0
  for day = 20000, 20364 do
    if Today.roll(4, day, 12345, "outbreak") ~= Today.roll(4, day, 12346, "outbreak") then next = next + 1 end
  end
  T.check(next > 200, ("trainer IDs 12345 and 12346 differ on %d days of 365"):format(next))
end
T.eq(Today.roll(0, 1, 2, "x"), 0, "a roll of nothing is 0")
T.eq(Today.pick({}, 1, 2, "x"), nil, "picking from nothing is nil")
T.eq(Today.pick({ "only" }, 1, 2, "x"), "only", "one entry is always picked")

-- ---------------------------------------------------------- the rows

do
  local labels = {}
  for i, row in ipairs(Rows.schema()) do
    labels[i] = row.label
    T.eq(row.type, "toggle", row.label .. " is an ON/OFF row")
    T.eq(row.default, true, row.label .. " starts ON")
  end
  T.eq(table.concat(labels, ","), "OUTBREAK,DAILY WEATHER,ALPHA,WANDERER,CHALLENGER,MISSIONS,MARKET,DAILY GIFT",
    "eight rows, in the plan's order")
end

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_daily
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_daily
T.check(type(exports) == "table" and type(exports.today) == "function", "the exports are there")
T.eq(#(loader.optionSchemas.gleaming_daily or {}), 8, "the eight rows are the mod's OPTIONS")

for _, row in ipairs(Rows.LIST) do T.check(exports.on(row.key), row.label .. " is ON by default") end
T.check(not exports.on("nonsense"), "a name that is not a row is never ON")
loader.modOptions.gleaming_daily = { alpha = false }
T.check(not exports.on("alpha"), "ALPHA OFF reads OFF at once")
T.check(exports.on("outbreak"), "the other rows stay ON")
loader.modOptions.gleaming_daily = nil

-- No game yet: the computer's date, trainer ID 0.
T.eq(exports.today(), Today.pcDay(), "with no clock the day is the computer's date")
T.eq(exports.trainerId(), 0, "no save: trainer ID 0")

-- gleaming_clock, faked in the loader.
local clockDay = 500
loader.mods.gleaming_clock = { enabled = true, manifest = { version = "1.0.0" } }
loader.exports.gleaming_clock = { installed = true, day = function() return clockDay end }
T.eq(exports.today(), 500, "with gleaming_clock the day is its counter")

-- The new day, heard once per day.
local heard = {}
exports.onNewDay(function(day, previous, reason) heard[#heard + 1] = { day, previous, reason } end)
exports.onNewDay(function() error("a broken listener") end)
local save = { player = { id = 4242 }, party = {} }
loader.events:emit("game.ready", { game = { save = save } })
T.eq(exports.trainerId(), 4242, "the trainer ID is the save's")
T.eq(#heard, 1, "a save the mod has not seen: the day is new")
T.eq(heard[1] and heard[1][1], 500, "  it is day 500")
T.eq(heard[1] and heard[1][2], nil, "  with no day before it")
loader.events:emit("map.entered", {})
T.eq(#heard, 1, "a map entered the same day: nothing new")
clockDay = 501
loader.events:emit("map.entered", {})
T.eq(#heard, 2, "the next day, at the next map: new")
T.eq(heard[2] and heard[2][2], 500, "  the day before was 500")
T.eq(heard[2] and heard[2][3], "map", "  seen on entering a map")
loader.events:emit("clock.day_changed", { day = 3 })
T.eq(#heard, 2, "Crystal's clock turning the same day again: nothing")
clockDay = 499
loader.events:emit("map.entered", {})
T.eq(#heard, 2, "a day that goes back is never new")
clockDay = 503
loader.events:emit("clock.day_changed", { day = 5 })
T.eq(#heard, 3, "Crystal's clock turning a day: new")
T.eq(heard[3] and heard[3][3], "clock", "  seen from clock.day_changed")

-- The day's rolls are the player's: the same for one trainer and day, and a
-- reload does not change them.
local a = exports.roll(1000, "outbreak")
T.eq(exports.roll(1000, "outbreak"), a, "the same roll twice in a day")
T.eq(a, Today.roll(1000, 503, 4242, "outbreak"), "the roll is the day's, the trainer's and the salt's")
T.eq(exports.pick({ "A", "B", "C" }, "weather"), ({ "A", "B", "C" })[Today.roll(3, 503, 4242, "weather") + 1],
  "pick takes the entry that roll gives")

-- Without the clock again: the computer's date.
loader.mods.gleaming_clock.enabled = false
T.eq(exports.today(), Today.pcDay(), "gleaming_clock turned off: back to the computer's date")

T.finish("gleaming_daily")
