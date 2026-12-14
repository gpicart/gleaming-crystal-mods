-- Gleaming Rivals: Cap and Laser's ending (docs/dev/cap-laser-plan.md,
-- pull requests 7a and 7b; src/Finale.lua).  Pure Lua, no ROM; the summit in the
-- game is the driver's (tests/drivers/finale.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Finale = require("mods.gleaming_rivals.src.Finale")
local Scenes = require("mods.gleaming_rivals.src.Scenes")
local Encounters = require("mods.gleaming_rivals.src.Encounters")
local Lab = require("mods.gleaming_rivals.src.Lab")

-- The calendar.
do
  local rec = Finale.update(nil, 100, false)
  T.eq(Finale.stage(rec), "none", "not ready: nothing")
  rec = Finale.update(rec, 100, true)
  T.eq(Finale.stage(rec), "climbing", "day 1: they climb")
  T.check(not Finale.is(rec, false, "climbed"), "not yet up")
  T.check(not Finale.callDue(rec, false, 100, false), "no call on day 1")
  rec = Finale.update(rec, 101, true)
  T.eq(rec.beat, 101, "day 2: they beat RED")
  T.eq(Finale.stage(rec), "beaten", "the invitation waits")
  T.check(Finale.is(rec, false, "climbed"), "Saffron lapses")
  T.check(Finale.callDue(rec, false, 101, false), "no house: Cap calls on day 2")
  T.check(not Finale.callDue(rec, false, 101, true), "a house: not that day")
  T.check(Finale.callDue(rec, false, 102, true), "a house, nobody home: the day after")
  T.eq(Finale.stage(rec, true), "invited", "the room's invitation seen: invited")
  T.check(not Finale.callDue(rec, true, 105, true), "then no call")
  T.check(Finale.atSummit(rec, true, 102), "at the summit")
  rec.phoned = 102
  T.eq(Finale.stage(rec, false), "invited", "or Cap's call")
  rec.wins, rec.lastWin = 1, 103
  T.eq(Finale.stage(rec, true), "won", "won")
  T.check(not Finale.atSummit(rec, true, 103), "the summit is empty")
  T.check(not Finale.atSummit(rec, true, 109), "six days on: still empty")
  T.check(Finale.atSummit(rec, true, 110), "a week on: the rematch")
  T.check(Finale.atSummit(rec, true, 130), "and until it is won")
  rec.wins, rec.lastWin = 2, 130
  T.check(not Finale.atSummit(rec, true, 131), "won again: a week more")
  T.eq(Finale.update(Finale.record({ start = 5 }), 5, true).beat, nil, "same day: not yet")
end

-- The order: Laser second the first time, then they swap with each win.
do
  local rec = Finale.record(nil)
  T.eq(table.concat(Finale.order(rec), ","), "cap,laser", "Laser second the first time")
  rec.runs = 3
  T.eq(table.concat(Finale.order(rec), ","), "cap,laser", "a lost run keeps the order")
  rec.wins = 1
  T.eq(table.concat(Finale.order(rec), ","), "laser,cap", "a win swaps them")
  rec.wins = 2
  T.eq(table.concat(Finale.order(rec), ","), "cap,laser", "and back")
  T.eq(Finale.top(60, 75), 75, "raised to the player's highest")
  T.eq(Finale.top(81, 50), 81, "or RED's")
end

-- The script and the texts.
do
  local s = Finale.scripts(20)
  local main = s[Finale.k("summit")]
  T.eq(main[1].verb, Finale.PREP, "PREP first")
  T.check(Lab.has(main, { op = "loadvar" }) ~= nil,
    "the first fight can be lost")
  T.check(Lab.has(main, { op = "yesorno" }) ~= nil, "the heal question")
  T.check(Lab.has(main, { op = "special", id = 20 }) ~= nil, "YES heals")
  T.eq(Lab.has(s[Finale.k("no")], { op = "special" }), nil, "NO does not")
  local two = s[Finale.k("fight2")]
  T.check(Lab.has(two, { op = "modcommand", verb = Finale.CLOSE }) ~= nil, "both won: the close")
  local closing = 0
  for _, r in ipairs(two) do if r.op == "writetext" then closing = closing + 1 end end
  T.eq(closing, #Finale.CLOSING, "every closing line")
  T.check(Lab.has(two, { op = "iffalse", script = Finale.k("week") }) ~= nil, "a weekly win skips them")
  local week = s[Finale.k("week")]
  T.eq(week[1].verb, Finale.PRIZES, "the weekly win: the BP only")
  T.check(Lab.has(two, { op = "modcommand", verb = Finale.PRIZES }) ~= nil, "the first: its prizes")
  T.eq(Finale.BP_FIRST * 100 + Finale.BP_WEEK, 1005, "10 BP the first time, 5 a week")
  T.check(Lab.has(s[Finale.k("lost")], { op = "special", id = 20 }) ~= nil, "a loss: healed")
  local spoken = function(who, text) return Scenes.spoken(who, text, false) end
  local t = Finale.texts({ "laser", "cap" }, spoken)
  T.check(t[Finale.k("first")]:find("^LASER: ") ~= nil, "Laser's first line, his name in front")
  T.check(t[Finale.k("second")]:find("^CAP: ") ~= nil, "Cap asks about healing")
  T.eq(t[Finale.k("win1")], Finale.LINES.laser.win, "in battle: no name")
  local lost = Finale.texts({ "laser", "cap" }, spoken, "cap")
  T.check(lost[Finale.k("lost")]:find("^CAP: ") ~= nil, "the one who won says the lost line")
  -- Every line fits.
  local function fits(text, what)
    for line in (text:gsub("[\v\f]", "\n") .. "\n"):gmatch("(.-)\n") do
      T.check(Scenes.width(line) <= Scenes.WIDTH, what .. ": '" .. line .. "'")
    end
  end
  for k, v in pairs(Finale.texts({ "cap", "laser" }, function(who, text) return Scenes.spoken(who, text, true) end)) do
    fits(v:gsub("[A-Z]+: ", ""), k)
  end
  for k, v in pairs(t) do fits(v, k) end
  for name, text in pairs(Finale.CALL) do fits(text, "call " .. name) end
  for name, text in pairs(Finale.ASK_AFTER) do fits(text, "ask after " .. name) end
end

-- The objects and the near test.
do
  local objs = Finale.objects("x", { cap = { sprite = "SPRITE_COOLTRAINER_M", palette = 9 } })
  T.eq(objs.cap.x * 100 + objs.cap.y, 712, "Cap at (7,12)")
  T.eq(objs.laser.x * 100 + objs.laser.y, 1112, "Laser at (11,12)")
  T.eq(objs.cap.eventFlag, 4730, "his own flag")
  T.eq(objs.laser.gleamingRivalsWho, "laser", "Laser in purple")
  T.check(Finale.near(9, 13), "at the top of the way: near")
  T.check(not Finale.near(9, 20), "far below: not")
  T.eq(Finale.civilDays(1970, 1, 1), 0, "the epoch")
  T.eq(Finale.today({ day = function() return 42 end }), 42, "Gleaming Clock's day")
end

-- The invitation scene and Saffron's lapse.
do
  local inv = Scenes.byKey("invitation")
  T.eq(inv.map, "GLEAMING_HOUSE_1F", "in the house's room")
  T.eq(#inv.triggers, 4, "the first step off the door starts it")
  local stage = "beaten"
  local env = { event = function() return false end, badge = function() return false end,
    won = function() return true end, seen = function() return false end,
    finale = function(name)
      if name == "climbed" then return stage ~= "climbing" end
      return name == stage
    end }
  T.check(Scenes.active(inv, env), "the day they beat RED")
  stage = "invited"
  T.check(not Scenes.active(inv, env), "not after Cap's call")
  T.check(not Scenes.active(Scenes.byKey("saffron"), env), "Saffron lapsed")
  stage = "climbing"
  T.check(Scenes.active(Scenes.byKey("saffron"), env), "Saffron while they climb")
  T.check(Encounters.holds({ finale = "climbing" }, env), "holds reads the stage")
end

-- The news, the AGENDA's row and the house's ask lines.
do
  local rec = Finale.record({ start = 100, beat = 101 })
  T.eq(Finale.news(rec, 100), nil, "no news before they beat RED")
  T.eq(Finale.news(rec, 101), Finale.TEXT.news, "the news that day")
  T.eq(Finale.news(rec, 103), Finale.TEXT.news, "for three days")
  T.eq(Finale.news(rec, 104), nil, "then not")
  T.eq(Finale.news(Finale.record(nil), 5), nil, "nothing on a new save")
  T.eq(Finale.agendaRow(rec, false, 101), nil, "no row before the invitation")
  local row = Finale.agendaRow(rec, true, 102)
  T.check(row ~= nil and row.title == "Mt. Silver" and row.map == Finale.MAP, "a row while they wait")
  T.eq(Finale.askLine(rec, "cap"), nil, "house: the old ask line before the win")
  rec.wins, rec.lastWin = 1, 102
  T.eq(Finale.agendaRow(rec, true, 103), nil, "no row the week after a win")
  T.check(Finale.agendaRow(rec, true, 109) ~= nil, "the row again with the rematch")
  T.eq(Finale.askLine(rec, "laser"), Finale.ASK_AFTER.laser, "then the new one")
  T.eq(Finale.askLine(rec, "kris"), nil, "only theirs")
end

-- Lavender, once the summit is won.
do
  local lav = Scenes.byKey("lavender")
  T.eq(lav.map, "LAVENDER_TOWN", "Lavender's scene")
  T.eq(lav.actors[1].at[1] * 100 + lav.actors[1].at[2], 1515, "Laser at (15,15)")
  T.eq(lav.actors[2].at[1] * 100 + lav.actors[2].at[2], 1615, "Cap at (16,15)")
  local stage = "invited"
  local env = { event = function() return false end, badge = function() return false end,
    won = function() return true end, seen = function() return false end,
    finale = function(name) return name == stage end }
  T.check(not Scenes.active(lav, env), "not before the summit is won")
  stage = "won"
  T.check(Scenes.active(lav, env), "after it")
  T.eq(Scenes.triggerAt("LAVENDER_TOWN", 10, 14, env), lav, "Laser's battle cells start it")
end

T.finish("gleaming_rivals finale")
