-- Gleaming Rockets PR 5 (docs/dev/events-plan.md): the entries in Gleaming
-- Agenda's registry and the Gleaming Debug tab, with small stand-ins for
-- both mods' exports.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Agenda = require("mods.gleaming_rockets.src.Agenda")
local Debug = require("mods.gleaming_rockets.src.Debug")
local Places = require("mods.gleaming_rockets.src.Places")

local tower = Places.BY_ID.radio_tower
local function heist(left, done, beaten)
  return { place = tower, daysLeft = left, done = done, period = 7,
    record = { beaten = beaten or { false, false, false, false } } }
end

-- ---------------------------------------------------------- Agenda

T.eq(Agenda.days(3), "3 days left", "three days")
T.eq(Agenda.days(1), "Last day", "the last day")
T.eq(Agenda.row(nil), nil, "no heist: no row")
do
  local r = Agenda.row(heist(2))
  T.eq(r.title .. "/" .. r.icon, "Team Rocket/rocket", "the row's title and icon")
  T.eq(r.detail, "Radio Tower - 2 days left", "the place and the days")
  T.eq(r.map, "RADIO_TOWER_1F", "A opens the map at the place")
  T.check(not r.done, "not done")
  r = Agenda.row(heist(2, true))
  T.check(r.done and r.detail == "Driven out of Radio Tower", "driven out: a tick")
end
T.eq(Agenda.marks(heist(3))[1].map, "RADIO_TOWER_1F", "the mark at the place")
T.eq(Agenda.marks(heist(3, true)), nil, "no mark once driven out")
T.check(Agenda.news(heist(3)):find("Radio Tower") ~= nil, "the news names the place")
T.eq(Agenda.news(heist(3, true)), nil, "no news once driven out")
T.check(Agenda.news(heist(3), "ARCHER"):find("^Team Rocket's Archer") ~= nil, "EXECUTIVES NAMES: the news names him")
for i, page in ipairs(Agenda.GUIDE) do T.check(#page <= 160, "GUIDE page " .. i .. " is short") end

do
  local added = {}
  local a = { API = 1, add = function(spec) added[spec.id] = spec return true end }
  local now
  T.eq(Agenda.register(a, { today = function() return now end }), 5, "five entries")
  T.eq(Agenda.register({ API = 2, add = a.add }, {}), 0, "another API: nothing")
  local call = added["gleaming_rockets.call"]
  T.check(not call.when(), "no call before Team Rocket comes back")
  T.eq(added["gleaming_rockets.heist"].rows(), nil, "no row then")
  now = heist(3)
  T.check(call.when(), "the call once they are back")
  T.eq(added["gleaming_rockets.heist"].page, "today", "the row is on Today")
  T.eq(added["gleaming_rockets.mark"].marks()[1].icon, "rocket", "the mark")
  T.eq(added["gleaming_rockets.guide"].title, "Team Rocket", "the GUIDE entry")
end

-- ---------------------------------------------------------- Debug

T.eq(Debug.heistText(false, true, heist(3)), "Off", "ROCKET HEISTS OFF")
T.eq(Debug.heistText(true, false, nil), "None yet", "before the Radio Tower is free")
T.eq(Debug.heistText(true, true, heist(2)), "Radio Tower 2d", "the place and the days")
T.eq(Debug.heistText(true, true, heist(2, true)), "Radio Tower out", "driven out")
T.eq(Debug.squadText(heist(2, false, { true, false, true, false })), "G g G e", "the squad's slots")

do
  local page, picked, battles, said
  local api = {
    addPage = function(p) page = p end,
    list = function(l) picked = l end,
    battle = function(spec) battles = spec return true end,
  }
  local now = heist(3)
  local forced
  Debug.register(api, {
    on = function() return true end,
    started = function() return true end,
    today = function() return now end,
    places = Places.LIST,
    force = function(id) forced = id return true end,
    prize = function() return { "RARE_CANDY", 3 } end,
    member = function(slot) return { class = slot == 4 and "EXECUTIVEM" or "GRUNTM", member = 40 + slot } end,
    gleamingTeams = function() return true end,
  })
  T.eq(page.id, "gleaming_rockets", "the tab's id")
  local rows = {}
  for _, r in ipairs(page.rows) do rows[r.label] = r end
  T.eq(rows.Prize.value(), "RARE_CANDY x3", "the prize")
  T.eq(rows["Story teams"].value(), "Gleaming", "ROCKET TEAMS")
  local c = { say = function(t) said = t end, touch = function() end }
  rows["Move heist"].action(c)
  T.eq(#picked.rows(), #Places.LIST, "every place in the list")
  picked.onPick({ id = "mt_moon", label = "Mt. Moon" }, c)
  T.eq(forced, "mt_moon", "a place picked: the heist moves there")
  rows["Fresh squad"].action(c)
  T.eq(forced, "radio_tower", "fresh squad: the same place again")
  rows["Fight a member"].action(c)
  picked.onPick(picked.rows()[4], c)
  T.eq(battles.trainer.class .. " " .. battles.trainer.member, "EXECUTIVEM 44", "the executive as a test battle")
  now = nil
  rows["Fresh squad"].action(c)
  T.eq(said, "No heist now", "no heist: nothing to refresh")
end

T.finish("gleaming_rockets closing")
