-- Gleaming Clock (docs/dev/events-plan.md, gleaming_clock PR 1): the clock
-- on its own (seed, ticking, DAY LENGTH, PC CLOCK, setting the hour and the
-- weekday, the day counter), then the mod loaded by gen1recomp's own loader
-- (tests/modkit) with the engine's real Clock, BugContest and Palettes
-- answering from it, and Game2.update's wrapper tried on stand-ins.
--
-- No ROM.  The real game is the driver's (tests/drivers/clock.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Runtime = require("src.mods.Runtime")
local GameClock = require("mods.gleaming_clock.src.GameClock")

-- ---------------------------------------------------------- the clock alone

local hostDay, hostSec = 20000, 15 * 3600   -- the computer: day 20000, 15:00
local realHost = GameClock.host
GameClock.host = function() return hostDay, hostSec end
local length = 72
GameClock.length = function() return length end
local emitted = {}
GameClock.emit = function(day, previous, reason) emitted[#emitted + 1] = { day, previous, reason } end
GameClock.engine = { minutes = function() return 9 * 60 + 30 end, weekday = function() return 3 end }

T.eq(GameClock.CHOICES[2][2], 72, "72 MIN is a choice")
T.eq(GameClock.DEFAULT_LENGTH, 72, "72 MIN by default")
T.eq(GameClock.choice(), 72, "DAY LENGTH reads the option")

do
  local save = {}
  T.check(not GameClock.has(save), "a save without the clock")
  local st = GameClock.of(save)
  T.check(GameClock.has(save) and save.modData.gleaming_clock.clock == st, "seeded once, in the mod's bucket")
  T.eq(GameClock.minutes(save), 9 * 60 + 30, "the seed keeps the hour the engine read")
  T.eq(GameClock.weekday(save), 3, "the seed keeps the weekday the engine read")
  T.check(st.day >= hostDay and st.day - hostDay < 7, "the day is the computer's day, moved forward to that weekday")
  local day = st.day
  GameClock.engine.minutes = function() return 0 end
  GameClock.of(save)
  T.eq(GameClock.minutes(save), 9 * 60 + 30, "never seeded twice")
  T.eq(GameClock.day(save), day, "the day stays")
end

do -- 72 MIN: a game hour every three real minutes.
  local save = {}
  GameClock.of(save)
  GameClock.setTime(save, 10, 0)
  for _ = 1, 180 * 60 do GameClock.tick(save, 1 / 60) end
  T.eq(GameClock.hour(save), 11, "three real minutes are a game hour")
  T.eq(GameClock.minute(save), 0, "to the minute")
  length = 24
  for _ = 1, 60 * 60 do GameClock.tick(save, 1 / 60) end
  T.eq(GameClock.hour(save), 12, "24 MIN: one real minute is a game hour")
  length = 180
  for _ = 1, 451 * 60 do GameClock.tick(save, 1 / 60) end
  T.eq(GameClock.hour(save), 13, "3 H: seven and a half real minutes are a game hour")
  length = 72
  local st = save.modData.gleaming_clock.clock
  local s = st.seconds
  GameClock.tick(save, 30)
  T.check(math.abs(st.seconds - s - 5) < 1e-6, "a long frame adds at most a quarter of a real second (5 game seconds)")
  s = st.seconds
  GameClock.tick(save, -1)
  GameClock.tick(save, 0)
  T.eq(st.seconds, s, "no time without a frame")
end

do -- midnight
  local save = {}
  GameClock.of(save)
  GameClock.setTime(save, 23, 59)
  local day, weekday = GameClock.day(save), GameClock.weekday(save)
  emitted = {}
  local crossed = 0
  for _ = 1, 60 * 60 do crossed = crossed + GameClock.tick(save, 1 / 60) end
  T.eq(crossed, 1, "one midnight crossed")
  T.eq(GameClock.day(save), day + 1, "the day counter goes up by one")
  T.eq(GameClock.weekday(save), (weekday + 1) % 7, "and the weekday with it")
  T.eq(#emitted, 1, "clock.day_changed once")
  T.check(emitted[1] and emitted[1][1] == (weekday + 1) % 7 and emitted[1][2] == weekday
    and emitted[1][3] == "rollover", "with the new weekday, the old one, rollover")
  T.eq(GameClock.engineDay(save), (day + 1) % 140, "the engine's day is folded to Crystal's 0 .. 139")
  T.eq(GameClock.engineDay(save) % 7, GameClock.weekday(save), "and keeps the weekday")
  local now = GameClock.now(save)
  T.check(now.day == GameClock.engineDay(save) and now.hour == 0, "BugContest.now's shape")
end

do -- setting the weekday never goes back
  local save = {}
  GameClock.of(save)
  local day = GameClock.day(save)
  emitted = {}
  GameClock.setWeekday(save, (GameClock.weekday(save) + 6) % 7)
  T.eq(GameClock.day(save), day + 6, "the weekday before today is six days on")
  T.check(#emitted == 1 and emitted[1][3] == "set", "clock.day_changed, set")
  GameClock.setWeekday(save, GameClock.weekday(save))
  T.eq(GameClock.day(save), day + 6, "the same weekday moves nothing")
end

do -- advanceTo (the bed)
  local save = {}
  GameClock.of(save)
  GameClock.setTime(save, 20, 15)
  local day = GameClock.day(save)
  T.eq(GameClock.advanceTo(save, 6), 1, "to 6:00 from 20:15 crosses midnight")
  T.check(GameClock.day(save) == day + 1 and GameClock.minutes(save) == 360, "tomorrow at 6:00")
  T.eq(GameClock.advanceTo(save, 10), 0, "to 10:00 from 6:00 is today")
  T.eq(GameClock.hour(save), 10, "10:00")
end

do -- PC CLOCK
  local save = {}
  GameClock.of(save)
  GameClock.setTime(save, 8, 0)
  local day = GameClock.day(save)
  length = "pc"
  T.eq(GameClock.realDay(), 86400, "PC CLOCK: a day is a day")
  T.eq(GameClock.hour(save), 15, "entering PC CLOCK takes the computer's hour")
  T.eq(GameClock.day(save), day, "and keeps the day")
  hostSec = hostSec + 3600
  T.eq(GameClock.hour(save), 16, "the computer's clock moves it")
  GameClock.tick(save, 10)
  T.eq(GameClock.hour(save), 16, "frames add nothing")
  GameClock.setTime(save, 7, 0)
  T.eq(GameClock.hour(save), 7, "the hour can still be set")
  hostDay = hostDay + 1
  T.eq(GameClock.day(save), day + 1, "the computer's next day is the next day")
  T.eq(GameClock.hour(save), 7, "at the same offset")
  length = 72
  GameClock.tick(save, 0.1)
  T.check(save.modData.gleaming_clock.clock.pc == nil and GameClock.hour(save) == 7, "leaving keeps the hour")
  T.eq(GameClock.day(save), day + 1, "and the day")
end

GameClock.host = realHost

-- ---------------------------------------------------------- the mod in the engine

local data = T.fixtures.fresh()
local run = T.sdk.loadMods({ "mods/gleaming_clock" }, { data = data, generation = 2 })
local entry = run.mods.gleaming_clock
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_clock
T.check(exports and exports.installed, "exports")
T.eq(exports.length(), 72, "DAY LENGTH is 72 MIN by default")
T.eq(exports.day(), nil, "no game, no day")

local function setLength(value)
  run.loader.modOptions = run.loader.modOptions or {}
  run.loader.modOptions.gleaming_clock = run.loader.modOptions.gleaming_clock or {}
  run.loader.modOptions.gleaming_clock.dayLength = value
end

local Clock = require("src.core.gen2.Clock")
local BugContest = require("src.core.gen2.BugContest")
local Palettes = require("src.world.gen2.Palettes")

local save = { modData = {} }
local game = { save = save, phase = "play", world = { map = {} }, data = data }
run.loader.events:emit("game.ready", { game = game })

Clock.setWeekday(save, 2)
Clock.setTime(save, 7, 45)
T.check(save.rtc and save.rtc.startMinute ~= nil, "the engine's own offset is still written")
T.eq(Clock.hour(save), 7, "Clock.hour reads the game's clock")
T.eq(Clock.minute(save), 45, "Clock.minute too")
T.eq(Clock.weekday(save), 2, "Clock.weekday too")
T.check(Clock.isSet(save), "Clock.isSet")
T.eq(exports.hour(), 7, "exports.hour")
T.eq(exports.weekday(), 2, "exports.weekday")
local today = exports.day()
T.check(type(today) == "number" and today % 7 == 2, "exports.day: the unwrapped day, on the weekday")
T.eq(BugContest.now().day, today % 140, "BugContest.now: the game's day, folded")
T.eq(BugContest.now().hour, 7, "BugContest.now: the game's hour")
T.check(BugContest.now(0).day ~= nil, "a pinned stamp still reads the computer")
T.eq(Palettes.clockDaytime(), "MORN", "Palettes.clockDaytime() with no hour: the game's (7:45 is morning)")
T.eq(Palettes.clockDaytime(22), "NITE", "with an hour, that hour")

-- A game midnight reaches the engine's listeners.
local changed = {}
Runtime.events:on("clock.day_changed", function(payload) changed[#changed + 1] = payload end)
Clock.setTime(save, 23, 57)
for _ = 1, 9 * 60 + 6 do GameClock.tick(save, 1 / 60) end
T.eq(Clock.hour(save), 0, "nine real seconds (three game minutes) later it is 0:00")
T.eq(exports.day(), today + 1, "the next day")
T.eq(Clock.weekday(save), 3, "Wednesday")
T.check(#changed >= 1 and changed[#changed].day == 3 and changed[#changed].previous == 2,
  "clock.day_changed reaches the engine's listeners")

local Engine = require("mods.gleaming_clock.src.Engine")
T.check(Engine.running(game), "a world standing runs the clock")
T.check(not Engine.running({ save = save, phase = "boot", world = { map = {} } }), "the title does not")
T.check(not Engine.running({ save = save, phase = "play" }), "no world, no clock")

setLength("pc")
T.eq(exports.length(), "pc", "PC CLOCK")
setLength(24)
T.eq(exports.length(), 24, "24 MIN")
setLength(72)

T.eq(exports.advanceTo(19), 0, "advanceTo 19:00 later today")
T.eq(Clock.hour(save), 19, "19:00")
T.eq(Palettes.clockDaytime(), "NITE", "the night palette")

-- Game2.update's wrapper, on stand-in engine tables: it ticks while a world
-- stands, on the frame's dt, and always runs the game's own update.
do
  local updates = 0
  local fakeEngine = {
    Clock = { minutes = function() return 0 end, hour = function() return 0 end, minute = function() return 0 end,
      weekday = function() return 0 end, setTime = function() end, setWeekday = function() end,
      isSet = function() return false end },
    BugContest = { now = function() return { day = 0 } end, start = function() end, tickTimer = function() end },
    Palettes = { clockDaytime = function(h) return h end },
    Game2 = { update = function() updates = updates + 1 end },
  }
  local saved = GameClock.engine
  T.check(Engine.install({ GameClock = GameClock, Patch = require("mods.gleaming_clock.src.Patch"),
    game = function() return game end }, fakeEngine), "installed on stand-ins")
  GameClock.engine = saved
  Clock.setTime(save, 12, 0)
  local g = { save = save, phase = "play", world = { map = {} } }
  for _ = 1, 180 * 60 do fakeEngine.Game2.update(g, 1 / 60) end
  T.eq(Clock.hour(save), 13, "Game2.update: three real minutes of frames are a game hour")
  g.phase = "boot"
  for _ = 1, 180 * 60 do fakeEngine.Game2.update(g, 1 / 60) end
  T.eq(Clock.hour(save), 13, "the title stops the clock")
  T.eq(updates, 2 * 180 * 60, "the game's own update runs every frame")
  T.check(not Engine.install({ GameClock = GameClock, Patch = require("mods.gleaming_clock.src.Patch"),
    game = function() return game end }, fakeEngine), "installing twice is refused")
end

T.finish("gleaming_clock")
