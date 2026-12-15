-- Gleaming Moveset: the two calls about the TMs on sale
-- (src/MartCalls.lua): when each is due, who says it, its lines.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local MartCalls = require("mods.gleaming_moveset.src.MartCalls")
local Places = require("mods.gleaming_moveset.src.Places")

local function badges(johto)
  local save = { player = { badges = {}, kantoBadges = {} } }
  for _, n in ipairs(johto or {}) do save.player.badges[n] = true end
  return Places.badges(save)
end
local EIGHT = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" }

T.eq(MartCalls.due(badges({}), {}), nil, "no badge: no call")
T.eq(MartCalls.due(badges({ "ZEPHYR" }), {}).id, "marts", "Falkner beaten: the marts' call")
T.eq(MartCalls.due(badges({ "ZEPHYR" }), { marts = true }), nil, "said once")
T.eq(MartCalls.due(badges(EIGHT), { marts = true }).id, "goldenrod", "eight badges: Goldenrod's")
T.eq(MartCalls.due(badges(EIGHT), {}).id, "marts", "both due: the marts' first")
T.eq(MartCalls.due(badges({ "ZEPHYR", "HIVE" }), { marts = true }), nil, "not before eight")

local contacts = { cap = 40, kris = 38 }
local function holding(set) return function(key) return set[key] == true end end
local marts, gold = MartCalls.CALLS[1], MartCalls.CALLS[2]
T.eq(MartCalls.who(marts, holding({ cap = true, elm = true }), contacts).contact, 40, "Cap when his number is held")
T.eq(MartCalls.who(marts, holding({ elm = true }), contacts).contact, MartCalls.ELM, "else Elm")
T.eq(MartCalls.who(marts, holding({ cap = true, elm = true }), {}).contact, MartCalls.ELM,
  "Elm without Gleaming Rivals")
T.eq(MartCalls.who(gold, holding({ kris = true, elm = true }), contacts).contact, 38, "Kris for Goldenrod")
T.eq(MartCalls.who(gold, holding({ elm = true }), contacts).key, "elm", "else Elm")
T.eq(MartCalls.who(gold, holding({}), contacts), nil, "nobody to call: no call")

-- Every line fits Crystal's 18 columns ({PLAYER} at its longest, 7).
local function width(s) return #s:gsub("{PLAYER}", "PLAYERX"):gsub("\195\169", "e") end
for _, call in ipairs(MartCalls.CALLS) do
  for who, text in pairs(call.lines) do
    for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
      T.check(width(line) <= 18, ("%s.%s fits: %q"):format(call.id, who, line))
    end
  end
end
local who = MartCalls.who(gold, holding({ elm = true }), contacts)
local rows, texts = MartCalls.script(gold, who)
T.eq(rows[1].op, "writetext", "the call says its lines")
T.eq(rows[#rows].op, "end", "and ends")
T.check(texts[rows[1].text]:find("ICE BEAM", 1, true) ~= nil, "with the text it prints")

T.finish("gleaming_moveset mart calls")
