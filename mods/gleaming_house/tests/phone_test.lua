-- Gleaming House PR 11 (docs/dev/house-plan.md): Nora's number and her calls
-- (src/Phone.lua, the number in src/Agent.lua's talk).  Pure Lua, no ROM.
-- The contact, the ring and the AGENDA's rows in the game are the driver's
-- (tests/drivers/phone.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Phone = require("mods.gleaming_house.src.Phone")
local Upgrades = require("mods.gleaming_house.src.Upgrades")
local Agent = require("mods.gleaming_house.src.Agent")

local function store(t)
  t = t or {}
  return { get = function(_, k) return t[k] end, set = function(_, k, v) t[k] = v end, raw = t }
end
local function progress(badges, hof, installed)
  local set = {}
  for _, id in ipairs(installed or {}) do set[id] = true end
  return { badges = badges, hof = hof or false, installed = function(id) return set[id] == true end }
end

-- ------------------------------------------------------------ the record
local s = store({ owned = true })
T.eq(#Phone.due(s, progress(5)), 0, "no number: no call")
Phone.register(s, progress(4))
T.check(Phone.registered(s), "registered")
T.eq(#Phone.due(s, progress(4)), 0, "what was open when the number came is told")
local due = Phone.due(s, progress(5))
T.eq(table.concat(due, ","), "garden,gardener", "five badges: GARDEN and GARDENER")
Phone.markTold(s, due)
T.eq(#Phone.due(s, progress(5)), 0, "told once")
-- Six: the CATALOGUE; the BOUTIQUE waits on it, told silently.
due = Phone.due(s, progress(6))
T.eq(table.concat(due, ","), "shop", "six badges: the CATALOGUE alone")
T.check(Phone.record(s).told.boutique, "the BOUTIQUE, waiting on it, is told silently")
Phone.markTold(s, due)
-- One bought before the call: dropped.
Upgrades.mark(s, "trainer", true)
T.eq(#Phone.due(s, progress(8, true, { "gleaming_evs" })), 0, "the TRAINER bought before: no call")
-- The TRAINER needs its mods.
local s2 = store({ owned = true })
Phone.register(s2, progress(8))
T.eq(#Phone.due(s2, progress(8, true)), 0, "Hall of Fame without the EV or IV mods: nothing")
T.eq(table.concat(Phone.due(s2, progress(8, true, { "gleaming_ivs" })), ","), "trainer",
  "with Gleaming IVs: the TRAINER")
-- No house: no call.
local s3 = store({})
Phone.register(s3, progress(4))
T.eq(#Phone.due(s3, progress(5)), 0, "the house not owned: no call")

-- ------------------------------------------------------------ the words
local function lines(text)
  local out = {}
  for line in (text .. "\n"):gsub("[\v\f]", "\n"):gmatch("(.-)\n") do out[#out + 1] = line end
  return out
end
local function fits(text)
  for _, l in ipairs(lines(text)) do
    if #(l:gsub("{PLAYER}", "PLAYERNA")) > 18 then return false, l end
  end
  return true
end
for k, v in pairs(Phone.TEXT) do T.check(fits(v), "18 letters a line: " .. k) end
local call = Phone.callText({ "garden", "gardener" })
T.check(call:find("GARDEN\nand GARDENER", 1, true) ~= nil, "the call names both, \"and\" before the last")
T.check(fits(Phone.names({ "record", "tutor", "trainer" })), "names fit")
T.eq(Phone.names({ "pen2" }), "a finer PEN", "the pen's levels: one row")
T.check(Phone.answerText({}):find("Nothing new", 1, true) ~= nil, "nothing open: nothing new")
T.check(Phone.answerText({ "shop" }):find("CATALOGUE", 1, true) ~= nil, "open: she names it")
local c = Phone.contact("k", "MAP")
T.eq(c.index, 39, "contact 39")
T.eq(c.calleeTime, 7, "she answers at any hour")
T.eq(c.callerTime, 0, "no random calls of the engine's")

-- ------------------------------------------------------------ the number in her talk
local shown = {}
local vm = { showRaw = function(_, t) shown[#shown + 1] = t end }
local asked = {}
local env = {
  store = store({}), badges = function() return 4 end, progress = function() return progress(4) end,
  money = function() return 20000 end, spend = function() end, cheap = false,
  yesNo = function() return true end, menu = function() return 0 end,
  setOwned = function() end, number = function(again) asked[#asked + 1] = again end,
}
env.setOwned = function() env.store:set("owned", true) end
T.eq(Agent.nora(vm, env), "sold", "sold")
T.eq(asked[1], false, "her number after the sale")
Agent.nora(vm, env)
T.eq(asked[2], true, "and again at the next talk (a phone that was full)")

-- ------------------------------------------------------------ the house for sale
local SaleCall = require("mods.gleaming_house.src.SaleCall")
T.check(not SaleCall.due(false, false, false), "Nora not at her desk: no call")
T.check(SaleCall.due(true, false, false), "Nora at her desk, the house not owned: the call")
T.check(not SaleCall.due(true, false, true), "once in a save")
T.check(not SaleCall.due(true, true, false), "the house owned: no call")
T.check(SaleCall.moot(true, false), "owned before it rang: told silently")
local function holds(set) return function(k) return set[k] == true end end
local who = SaleCall.who(holds({ kris = true, elm = true }), { kris = 38 })
T.eq(who.key, "kris", "Kris first, with their number")
T.eq(who.contact, 38, "Kris's contact")
who = SaleCall.who(holds({ kris = true, elm = true }), {})
T.eq(who.key, "elm", "without Gleaming Rivals: Elm")
T.eq(who.contact, 4, "Elm's contact")
T.eq(SaleCall.who(holds({}), { kris = 38 }), nil, "nobody to call")
local rows, texts = SaleCall.script(who)
T.eq(rows[1].op, "writetext", "the call writes its text")
T.check(texts[rows[1].text]:find("CHERRYGROVE"), "it names Cherrygrove")
for key, text in pairs(SaleCall.LINES) do
  for line in (text:gsub("{PLAYER}", "PLAYERX")):gmatch("[^\n\v\f]+") do
    T.check(#line <= 18, key .. ": a line fits the box: " .. line)
  end
end

-- ------------------------------------------------------------ calls kept apart
local CallGap = require("mods.gleaming_house.src.CallGap")
local World = { receivePhoneCall = function() return true end }
T.check(CallGap.install(World), "the wrap goes on")
T.check(not CallGap.install(World), "once, whichever mod comes first")
local w = setmetatable({}, { __index = World })
local gap, other = CallGap.new(), CallGap.new()
T.check(gap.ready(w), "the first step: free to ring")
w:receivePhoneCall({})
T.eq(w.gleamingCallSerial, 1, "a call counts")
local steps = 0
while not other.ready(w) do steps = steps + 1 end
T.eq(steps, CallGap.GAP, "another mod waits 64 steps after it")

T.finish("gleaming_house phone")
