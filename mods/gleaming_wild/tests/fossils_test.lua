-- Gleaming Wild PR 5 (docs/dev/wild-plan.md): the fossil scientist's rules,
-- his script and lines, and where he stands.  No ROM: the research center
-- below is a made-up map in the shape gen1recomp extracts; the real game is
-- the driver's (tests/drivers/fossils.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Fossils = require("mods.gleaming_wild.src.Fossils")

local function store(t)
  t = t or {}
  return { get = function(_, k) return t[k] end, set = function(_, k, v) t[k] = v end, t = t }
end
local function solvedSet(names)
  local set = {}
  for _, n in ipairs(names) do set["EVENT_SOLVED_" .. n .. "_PUZZLE"] = true end
  return function(flag) return set[flag] == true end
end

-- ---------------------------------------------------------- badges and level

local save = { player = { badges = { ZEPHYR = true, HIVE = true, PLAIN = false }, kantoBadges = { BOULDER = true } } }
T.eq(Fossils.badges(save), 3, "every true badge counts, Johto's and Kanto's")
T.eq(Fossils.level(save), 16, "3 badges: Lv 16, the pen's level")
T.eq(Fossils.level({ player = {} }), 5, "no badge: Lv 5")
local all = { player = { badges = {}, kantoBadges = {} } }
for i = 1, 8 do all.player.badges[i] = true all.player.kantoBadges[i] = true end
T.eq(Fossils.level(all), 57, "16 badges: Lv 57")

-- ---------------------------------------------------------- what he owes

local s = store()
T.eq(Fossils.state(s, solvedSet({}), true), Fossils.HINT, "no puzzle solved: his hint")
T.eq(Fossils.state(s, solvedSet({ "HO_OH" }), true), Fossils.HINT, "HO-OH's puzzle owes no fossil")
local answer, row = Fossils.state(s, solvedSet({ "OMANYTE" }), true)
T.eq(answer, Fossils.OWED + 2, "OMANYTE's puzzle: the HELIX FOSSIL")
T.eq(row.species, "OMANYTE", "its Pokemon")
T.eq(Fossils.state(s, solvedSet({ "OMANYTE" }), false), Fossils.NO_ROOM, "no room: he keeps it")
answer = Fossils.state(s, solvedSet({ "AERODACTYL", "KABUTO" }), true)
T.eq(answer, Fossils.OWED + 1, "two owed: KABUTO's first")
s:set(Fossils.saveKey("KABUTO"), true)
T.eq(Fossils.state(s, solvedSet({ "AERODACTYL", "KABUTO" }), true), Fossils.OWED + 3, "then AERODACTYL's")
T.eq(Fossils.state(s, solvedSet({ "KABUTO" }), true), Fossils.HINT, "given: the hint again")
s:set(Fossils.saveKey("OMANYTE"), true)
s:set(Fossils.saveKey("AERODACTYL"), true)
T.eq(Fossils.state(s, solvedSet({}), false), Fossils.DONE, "all three given: done, whatever the room")

-- ---------------------------------------------------------- room

local Boxes = { NUM_BOXES = 14, full = {} }
function Boxes.isFull(_, i) return Boxes.full[i] == true end
T.eq(Fossils.room({ party = { 1, 2, 3 } }, Boxes), "party", "room in the party")
local where, box = Fossils.room({ party = { 1, 2, 3, 4, 5, 6 }, currentBox = 3 }, Boxes)
T.check(where == "box" and box == 3, "full party: the current box")
Boxes.full[3] = true
T.eq(Fossils.room({ party = { 1, 2, 3, 4, 5, 6 }, currentBox = 3 }, Boxes), nil, "both full: nowhere")

-- ---------------------------------------------------------- the rumour

local yes, no = function() return true end, function() return false end
local OUT = "RUINS_OF_ALPH_OUTSIDE"
T.eq(Fossils.caller(OUT, false, store(), { kris = yes, elm = yes }), "kris", "KRIS rings outside the ruins")
T.eq(Fossils.caller(OUT, false, store(), { kris = no, elm = yes }), "elm", "PROF.ELM without her number")
T.eq(Fossils.caller(OUT, false, store(), { kris = no, elm = no }), nil, "nobody without numbers")
T.eq(Fossils.caller(OUT, true, store(), { kris = yes }), nil, "once")
T.eq(Fossils.caller("ROUTE_32", false, store(), { kris = yes }), nil, "only outside the ruins")
T.eq(Fossils.caller(OUT, false, store({ fossil_KABUTO = true }), { kris = yes }), nil,
  "not once a fossil was given")

-- ---------------------------------------------------------- lines

local function fits(text)
  for line in (text .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
    local plain = line:gsub("{PLAYER}", "AAAAAAA"):gsub("{STRBUF}", "AAAAAAAAAA"):gsub("%%s", "AAAAAAAAAA")
    if #plain > 18 then return false, line end
  end
  return true
end
for name, text in pairs(Fossils.TEXT) do T.check(fits(text), "his line '" .. name .. "' fits 18 columns") end
for name, text in pairs(Fossils.CALL) do T.check(fits(text), "the call '" .. name .. "' fits 18 columns") end

-- ---------------------------------------------------------- install

local data = {
  gen2Sprites = { SPRITE_SCIENTIST = {} },
  gen2Maps = { RUINS_OF_ALPH_RESEARCH_CENTER = { objects = { { index = 1 }, { index = 3 }, { index = 2 } } } },
}
T.check(Fossils.install(data), "he is placed")
T.check(Fossils.install(data), "a second run answers he is there")
local objects = data.gen2Maps.RUINS_OF_ALPH_RESEARCH_CENTER.objects
T.eq(#objects, 4, "one scientist, added once")
local o = objects[4]
T.check(o.x == 1 and o.y == 2 and o.movement == 6 and o.index == 4 and o.eventFlag == 0xFFFF,
  "at (1, 2) facing down, the next index, no event flag")
local main = data.gen2Scripts[Fossils.KEY]
T.eq(main[1].op .. "," .. main[2].op .. "," .. main[3].verb, "faceplayer,opentext," .. Fossils.STATE,
  "his script asks first")
T.eq(main[#main].op, "sjump", "anything else: the hint")
for i = 1, 3 do
  local found = data.gen2Text[Fossils.key("found" .. i)]
  T.check(found and found:find(Fossils.LIST[i].label, 1, true) ~= nil, "found line " .. i .. " names its fossil")
  local rows = data.gen2Scripts[Fossils.key("fossil" .. i)]
  local give
  for _, r in ipairs(rows) do if r.op == "modcommand" then give = r end end
  T.check(give and give.verb == Fossils.GIVE and give.args[1] == i, "fossil " .. i .. " gives its own")
end
T.check(data.gen2Scripts[Fossils.CALL_KEY] ~= nil, "the call's script")
T.eq(Fossils.install({ gen2Maps = {} }), false, "no research center: nothing")

-- ---------------------------------------------------------- debug tab

local Debug = require("mods.gleaming_wild.src.Debug")
local page
local api = { addPage = function(p) page = p return true end }
local flags, ds = {}, store({ fossil_KABUTO = true, fossils_told = true })
Debug.register(api, { Fossils = Fossils, store = function() return ds end, last = function() return "gold" end,
  solved = function(n) return flags[n] == true end, solve = function(n) flags[n] = true end,
  legends = function() return { { label = "Legend row" } } end })
local rows = page.rows()
local labels = {}
for i, r in ipairs(rows) do labels[i] = r.label end
T.eq(table.concat(labels, ","), "Last encounter,Puzzles solved,Fossils given,Go to scientist,Legend row",
  "the Wild tab's rows")
T.eq(rows[1].value(), "Gold", "the last version")
T.eq(rows[2].value(), "0/3", "no puzzle solved")
rows[2].action({ touch = function() end, say = function() end })
T.eq(rows[2].value(), "3/3", "A solves the three")
T.eq(rows[3].value(), "1/3", "one fossil given")
rows[3].action({ touch = function() end, say = function() end })
T.check(rows[3].value() == "0/3" and ds.t.fossils_told == nil, "A forgets the fossils and the call")

local caught = {}
local lrows = Debug.legendRows({ caught = function(k) return caught[k] == true end,
  setCaught = function(k, on) caught[k] = on end, setRedBeaten = function() end },
  { { species = "ZAPDOS" }, { species = "MEW", key = "mew" } })
T.eq(#lrows, 3, "a row per legend and Red's")
T.eq(lrows[1].label .. "=" .. lrows[1].value(), "Zapdos caught=NO", "Zapdos not caught")
lrows[1].action({})
T.eq(lrows[1].value(), "YES", "A flips it")

T.finish("gleaming_wild fossils")
