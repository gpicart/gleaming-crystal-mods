-- The TM balls' and gifts' flags kept across a save and a reload
-- (src/SavedFlags.lua; a load drops every flag past Crystal's 2048).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local SavedFlags = require("mods.gleaming_moveset.src.SavedFlags")
local Places = require("mods.gleaming_moveset.src.Places")
local Events = require("src.world.gen2.Events")
local Save = require("src.core.gen2.Save")

local RANGE = { Places.FIRST_EVENT, Places.FIRST_EVENT + 103 }
for i in ipairs(Places.BALLS) do
  T.check(Places.ballFlag(i) <= RANGE[2], "ball " .. i .. "'s flag in the range")
end
for i in ipairs(Places.GIFTS) do
  T.check(Places.giftFlag(i) <= RANGE[2], "gift " .. i .. "'s flag in the range")
end
T.check(RANGE[2] < 4200, "below Gleaming Rockets' 4200")

local e = Events.new()
e:set(Places.ballFlag(1), true)
e:set(Places.giftFlag(1), true)
e:set(4641, true) -- Gleaming Rivals': not ours
local file = { events = e:serialize() }
local kept = SavedFlags.capture(file.events, RANGE)
Save.validate(file)
T.eq(Events.new():restore(file.events):get(Places.ballFlag(1)), false, "the engine's load drops the ball's flag")
SavedFlags.restore(file.events, kept, RANGE)
local back = Events.new():restore(file.events)
T.eq(back:get(Places.ballFlag(1)), true, "the ball stays picked up")
T.eq(back:get(Places.giftFlag(1)), true, "the gift stays given")
T.eq(back:get(4641), false, "another mod's flag left alone")

-- The install wires the two save events.
local on = {}
local store = {}
local mod = { id = "gleaming_moveset", events = { on = function(_, name, fn) on[name] = fn end },
  save = { set = function(_, k, v) store[k] = v end } }
T.eq(SavedFlags.install(mod, RANGE), true, "installed")
local live = Events.new()
live:set(Places.ballFlag(2), true)
on["save.writing"]({ save = { events = live:serialize() } })
T.eq(#store[SavedFlags.KEY], 1, "one byte kept on save")
local raw = { events = {}, modData = { gleaming_moveset = { [SavedFlags.KEY] = store[SavedFlags.KEY] } } }
on["save.loading"]({ raw = raw })
T.eq(Events.new():restore(raw.events):get(Places.ballFlag(2)), true, "back on load")

T.finish("gleaming_moveset saved flags")
