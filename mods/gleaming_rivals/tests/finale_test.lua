-- Gleaming Rivals: Cap and Laser's ending, part one (docs/dev/cap-laser-plan.md,
-- pull request 7a; src/Finale.lua).  Pure Lua, no ROM; the summit in the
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
  T.check(Finale.atSummit(rec, true), "at the summit")
  rec.phoned = 102
  T.eq(Finale.stage(rec, false), "invited", "or Cap's call")
  rec.wins = 1
  T.eq(Finale.stage(rec, true), "won", "won: the summit is empty")
  T.check(not Finale.atSummit(rec, true), "nobody waits (the weekly rematch is 7b)")
  T.eq(Finale.update(Finale.record({ start = 5 }), 5, true).beat, nil, "same day: not yet")
end

-- The order: Laser first, then in turn.
do
  local rec = Finale.record(nil)
  T.eq(table.concat(Finale.order(rec), ","), "laser,cap", "Laser first the first time")
  rec.runs = 1
  T.eq(table.concat(Finale.order(rec), ","), "cap,laser", "then Cap")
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

T.finish("gleaming_rivals finale")
