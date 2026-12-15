-- The mod's event flags kept across a save and a reload (src/SavedFlags.lua),
-- against the engine's own save scrub (Save.validate drops bytes past 256).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local SavedFlags = require("mods.gleaming_rivals.src.SavedFlags")
local Meetings = require("mods.gleaming_rivals.src.Meetings")
local Encounters = require("mods.gleaming_rivals.src.Encounters")
local Lab = require("mods.gleaming_rivals.src.Lab")
local Finale = require("mods.gleaming_rivals.src.Finale")
local Events = require("src.world.gen2.Events")
local Save = require("src.core.gen2.Save")

-- Every flag the mod uses is in its range.
do
  local all = { Lab.FLAG_HIDDEN, Lab.FLAG_DONE, Meetings.doneFlag(8), Meetings.hiddenFlag(2),
    Encounters.wonFlag("cap", 6), Encounters.objectFlag("laser", 5, 2), Encounters.LATE_FLAG,
    Finale.OBJECT_FLAG.cap, Finale.OBJECT_FLAG.laser }
  for _, id in ipairs(all) do
    T.check(id >= SavedFlags.FIRST and id <= SavedFlags.LAST, "flag " .. id .. " in the range")
  end
  T.check(SavedFlags.LAST < 4800, "below Gleaming Frontier's 4800")
end

-- Without the fix the load drops them; with it they come back.
do
  local e = Events.new()
  e:set(100, true)
  e:set(Meetings.doneFlag(3), true)
  e:set(Encounters.wonFlag("cap", 1), true)
  e:set(4950, true) -- another mod's (Gleaming Celebi): not ours to keep
  local file = { events = e:serialize() }
  local kept = SavedFlags.capture(file.events)
  T.eq(#kept, 2, "two bytes of ours")
  Save.validate(file)
  local lost = Events.new():restore(file.events)
  T.eq(lost:get(Meetings.doneFlag(3)), false, "the engine's load drops meeting 3's flag")
  T.eq(lost:get(100), true, "and keeps Crystal's")
  T.eq(SavedFlags.restore(file.events, kept), 2, "two bytes back")
  local back = Events.new():restore(file.events)
  T.eq(back:get(Meetings.doneFlag(3)), true, "meeting 3 done after the load")
  T.eq(back:get(Encounters.wonFlag("cap", 1)), true, "Cap 1 won after the load")
  T.eq(back:get(Encounters.wonFlag("cap", 2)), false, "Cap 2 not")
  T.eq(back:get(100), true, "Crystal's flag untouched")
  T.eq(back:get(4950), false, "another mod's flag not invented")
end

-- Bad rows are ignored.
do
  local ev = {}
  T.eq(SavedFlags.restore(ev, { { 10, 1 }, { 580, 0 }, { 580, 300 }, "x", { "581", "4" } }), 1, "only a byte of ours")
  T.eq(ev[581], 4, "string keys read as numbers")
  T.eq(SavedFlags.restore(ev, nil), 0, "no list: nothing")
end

-- A save from before: the number is held, the first battle counts as fought.
do
  local held = { cap = true }
  local won, given = {}, {}
  local fixed = SavedFlags.repair({
    keys = { "cap", "laser" },
    hasNumber = function(k) return held[k] == true end,
    wonAny = function(k) return won[k] ~= nil end,
    setWon = function(k, n) won[k] = n end,
    setGiven = function(k) given[k] = true end,
  })
  T.eq(#fixed, 1, "one rival repaired")
  T.eq(won.cap, 1, "Cap's first battle won")
  T.eq(given.cap, true, "and his number given")
  T.eq(won.laser, nil, "Laser without a number: nothing")
  won.laser, held.laser = 3, true
  fixed = SavedFlags.repair({
    keys = { "laser" },
    hasNumber = function(k) return held[k] == true end,
    wonAny = function(k) return won[k] ~= nil end,
    setWon = function(k, n) won[k] = n end,
    setGiven = function() end,
  })
  T.eq(#fixed, 0, "a won flag already there: left alone")
end

T.finish("gleaming_rivals saved flags")
