-- Gleaming Clock PR 2 (docs/dev/events-plan.md): the bed's script and its
-- choices, and Mom's script without the weekday and the daylight saving
-- questions.  Crystal's scripts are typed below in the shape gen1recomp
-- extracts them (no ROM); the real ones are the driver's
-- (tests/drivers/bed.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Bed = require("mods.gleaming_clock.src.Bed")
local NewGame = require("mods.gleaming_clock.src.NewGame")
local GameClock = require("mods.gleaming_clock.src.GameClock")

-- ---------------------------------------------------------- the bed

T.eq(table.concat(Bed.labels(), ","), "MORNING,DAY,NIGHT,CANCEL", "the menu's rows")
T.eq(Bed.CHOICES[1].hour .. "," .. Bed.CHOICES[2].hour .. "," .. Bed.CHOICES[3].hour, "6,10,20",
  "it wakes at 6:00, 10:00 and 20:00")
local function daytime(h) -- Crystal's: morning 4-9, day 10-17, night 18-3
  if h < 4 or h >= 18 then return "NITE" elseif h < 10 then return "MORN" end
  return "DAY"
end
T.check(Bed.already(1, 7, daytime) and not Bed.already(1, 12, daytime), "MORNING is already at 7:00, not at 12:00")
T.check(Bed.already(3, 2, daytime) and Bed.already(3, 19, daytime), "NIGHT is already at 2:00 and 19:00")
T.check(Bed.already(2, 15, daytime) and not Bed.already(2, 9, daytime), "DAY is already at 15:00, not at 9:00")

local ids = { FadeOutToBlack = 50, FadeInFromBlack = 51 }
local data = { gen2Maps = { PLAYERS_HOUSE_2F = { bgEvents = { { x = 2, y = 1, kind = 0, scriptKey = "pc" } } } } }
T.eq(Bed.install(data, function(n) return ids[n] end), 2, "two tiles on the bed")
T.eq(Bed.install(data, function(n) return ids[n] end), 0, "installing again adds nothing")
local bg = data.gen2Maps.PLAYERS_HOUSE_2F.bgEvents
T.eq(#bg, 3, "beside the room's own events")
T.check(bg[2].x == 0 and bg[2].y == 4 and bg[3].x == 0 and bg[3].y == 5 and bg[2].kind == 0
  and bg[2].scriptKey == Bed.KEY, "BGEVENT_READ at (0,4) and (0,5), the bed")
local main = data.gen2Scripts[Bed.KEY]
T.eq(main[2].op .. ":" .. main[2].verb, "modcommand:" .. Bed.MENU, "the question and the menu: the mod's verb")
T.check(main[3].op == "ifequal" and main[3].value == 1 and main[5].value == 3, "one branch a choice")
T.eq(main[#main].op, "end", "CANCEL closes")
local night = data.gen2Scripts[Bed.key("night")]
local ops = {}
for _, r in ipairs(night) do ops[#ops + 1] = r.op .. (r.id and ("#" .. r.id) or "") end
T.eq(table.concat(ops, " "),
  "modcommand iftrue closetext special#50 modcommand special#51 opentext writetext waitbutton closetext end",
  "NIGHT: already? fade out, sleep, fade in, the line")
T.eq(data.gen2Text[Bed.key("night", "woke")], "…Zzz…\nIt's night now.", "the waking line")
T.eq(data.gen2Text[Bed.key("day", "already")], "It's already\nday!", "the already line")
do -- no fade specials: still sleeps
  local d = { gen2Maps = { PLAYERS_HOUSE_2F = {} } }
  Bed.install(d, function() return nil end)
  local list = d.gen2Scripts[Bed.key("morning")]
  local hasSleep, hasSpecial = false, false
  for _, r in ipairs(list) do
    hasSleep = hasSleep or r.verb == Bed.SLEEP
    hasSpecial = hasSpecial or r.op == "special"
  end
  T.check(hasSleep and not hasSpecial, "without the fades the bed still sleeps")
end
T.eq(Bed.install({ gen2Maps = {} }, function() end), 0, "no room, nothing")

-- ---------------------------------------------------------- the new game

T.eq(NewGame.firstDay(20000) % 7, 1, "a Monday")
T.check(NewGame.firstDay(20000) >= 20000 and NewGame.firstDay(20000) - 20000 < 7, "from the computer's day on")
T.eq(NewGame.firstDay(20001), 20001 + (1 - 20001) % 7, "the first Monday")

local SET_DAY, DST_ON, DST_OFF = 37, 166, 167
local function mom(walk)
  local rows = {}
  if walk then rows[#rows + 1] = { op = "applymovement", object = 2, movement = "mv" } end
  for _, r in ipairs({
    { op = "opentext" }, { op = "writetext", text = "elm" }, { op = "promptbutton" },
    { op = "setflag", flag = 4 }, { op = "writetext", text = "gear" }, { op = "promptbutton" },
    { op = "special", id = SET_DAY }, { op = "writetext", text = "dst?" }, { op = "yesorno" },
    { op = "iffalse", script = "wrong" }, { op = "special", id = DST_ON }, { op = "yesorno" },
    { op = "iffalse", script = "ask" }, { op = "sjump", script = "done" },
  }) do rows[#rows + 1] = r end
  return rows
end
local scripts = {
  walk = mom(true), talk = mom(false),
  done = { { op = "writetext", text = "come home" }, { op = "yesorno" }, { op = "iffalse", script = "explain" },
    { op = "sjump", script = "knows" } },
  other = { { op = "special", id = SET_DAY }, { op = "end" } },
}
local texts = {}
T.eq(NewGame.install(scripts, texts, { setDay = SET_DAY, dstOn = DST_ON, dstOff = DST_OFF }), 2,
  "both of Mom's entries changed")
T.eq(NewGame.install(scripts, texts, { setDay = SET_DAY, dstOn = DST_ON, dstOff = DST_OFF }), 0, "once")
local t = scripts.talk
local o = {}
for _, r in ipairs(t) do o[#o + 1] = r.op end
T.eq(table.concat(o, " "),
  "opentext writetext promptbutton setflag writetext promptbutton writetext yesorno iffalse sjump",
  "the ladder is gone, the PHONE question takes its place")
T.eq(t[5].text, NewGame.GEAR_TEXT, "the POKEGEAR line without \"the day of the week isn't set\"")
T.eq(t[7].text, NewGame.PHONE_TEXT, "\"do you know how to use the PHONE?\"")
T.check(t[9].script == "explain" and t[10].script == "knows", "its answers go where Crystal's did")
T.eq(scripts.walk[1].op, "applymovement", "the walking entry keeps its walk")
T.eq(#scripts.other, 2, "another script with SetDayOfWeek is not Mom's: left alone")
T.check(texts[NewGame.GEAR_TEXT]:find("good trainer") and not texts[NewGame.GEAR_TEXT]:find("week"),
  "the POKEGEAR text keeps the first two pages")
T.eq(NewGame.install(scripts, texts, {}), 0, "no special ids, nothing")

-- The new game's clock: a Monday at the engine's minute.
GameClock.host = function() return 20000, 0 end
GameClock.length = function() return 72 end
GameClock.engine = { minutes = function() return 10 * 60 end, weekday = function() return 5 end }
local save = {}
GameClock.start(save, NewGame.firstDay)
T.eq(GameClock.weekday(save), 1, "a new game starts on a Monday")
T.eq(GameClock.hour(save), 10, "at the hour the engine reads (Oak's question sets it next)")

T.finish("gleaming_clock bed")
