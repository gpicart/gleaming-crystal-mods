-- Gleaming Rivals: Cap's and Laser's battles on the way
-- (docs/dev/cap-laser-plan.md, pull request 2; src/Encounters.lua and
-- src/CapLaserPlaces.lua).  Pure Lua, no ROM; the real battles are the
-- driver's (tests/drivers/encounter.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Encounters = require("mods.gleaming_rivals.src.Encounters")
local Places = require("mods.gleaming_rivals.src.CapLaserPlaces")
local Teams = require("mods.gleaming_rivals.src.CapLaserTeams")
local Lab = require("mods.gleaming_rivals.src.Lab")

local cap = Places.byKey("cap")

-- A story to read: events and badges by name, won battles.
local function story()
  local st = { events = {}, badges = {}, won = {} }
  st.env = {
    event = function(name) return st.events[name] == true end,
    badge = function(name) return st.badges[name] == true end,
    won = function(key, n) return st.won[key .. n] == true end,
  }
  return st
end

-- The data: every battle, a team, lines.
do
  T.eq(#cap.battles, 6, "Cap: six battles")
  T.eq(#cap.lines, 6, "six sets of lines")
  for n, b in ipairs(cap.battles) do
    T.check(Teams.party("cap", n) ~= nil, ("Cap %d has a team"):format(n))
    T.check(#b.triggers > 0 and b.at and b.leave and b.when, ("Cap %d has its cells"):format(n))
    T.check(cap.lines[n].before and cap.lines[n].win and cap.lines[n].after, ("Cap %d has its lines"):format(n))
  end
  T.check(cap.battles[1].canLose and cap.lines[1].loss and cap.lines[1].afterLoss, "the first can be lost")
  T.check(cap.battles[4].hidden, "Mahogany: he waits out of sight")
  T.eq(cap.battles[2].at[1] * 100 + cap.battles[2].at[2], 3106, "Route 36: up the path to Route 37")
  T.eq(cap.battles[6].at[1] * 100 + cap.battles[6].at[2], 2130, "Vermilion: beside the port's door")
end

-- Laser's five, his Route 42 for Gleaming's Cliff Cave, his Route 26 too.
do
  local laser = Places.byKey("laser")
  T.eq(#laser.battles, 5, "Laser: five battles")
  for n in ipairs(laser.battles) do
    T.check(Teams.party("laser", n) ~= nil, ("Laser %d has a team"):format(n))
  end
  T.eq(laser.battles[3].map, "ROUTE_42", "the third on Route 42")
  T.check(laser.battles[1].canLose and laser.lines[1].afterLoss, "his first can be lost")
  T.eq(laser.battles[4].also.map, "ROUTE_26", "Blackthorn's also waits on Route 26")
  local st = story()
  st.badges.RISING = true
  st.won.laser1, st.won.laser2, st.won.laser3 = true, true, true
  local r, rn, place = Encounters.triggerAt("ROUTE_26", 9, 51, st.env)
  T.check(r == laser and rn == 4 and place == 2, "Route 26's cells start the same battle")
  T.eq(Encounters.objectFlag("laser", 4, 2), 4689, "with its own object")
end

-- Active, one at a time; owed after its lapse.
do
  local st = story()
  local env = st.env
  T.check(Encounters.active(cap, 1, env), "the gate from the start")
  T.check(not Encounters.active(cap, 2, env), "not Route 36 yet")
  T.eq(Encounters.owed(cap, env), nil, "owes nothing")
  st.events.EVENT_BEAT_FALKNER = true
  T.check(not Encounters.active(cap, 1, env), "past Falkner: the gate is gone")
  T.eq(Encounters.owed(cap, env), 1, "and owed")
  local rival, n = Encounters.anyOwed(env)
  T.check(rival == cap and n == 1, "anyOwed: Cap's first")
  st.won.cap1 = true
  T.eq(Encounters.owed(cap, env), nil, "fought: nothing owed")
  st.events.EVENT_BEAT_WHITNEY = true
  T.check(Encounters.active(cap, 2, env), "Whitney: Route 36")
  T.check(not Encounters.active(cap, 3, env), "the Lighthouse waits for Route 36")
  T.eq(select(2, Encounters.activeOn("ROUTE_36", env)), 2, "active on Route 36")
  local r, rn, place = Encounters.triggerAt("ROUTE_36", 37, 9, env)
  T.check(r == cap and rn == 2 and place == 1, "a trigger cell")
  T.eq(Encounters.triggerAt("ROUTE_36", 31, 6, env), nil, "his own cell is no trigger")
  st.won.cap2 = true
  T.check(Encounters.active(cap, 3, env), "then the Lighthouse")
  st.won.cap5 = true
  T.check(not Encounters.pending(cap, 3, env), "a later battle won: no going back")
end

-- The walks.
do
  local open = {}
  for x = 0, 9 do for y = 0, 9 do open[x .. "," .. y] = true end end
  open["2,1"], open["2,2"], open["2,3"] = nil, nil, nil
  local function free(x, y) return open[x .. "," .. y] == true end
  local dirs, stop = Encounters.path({ 0, 2 }, Encounters.neighbours({ 4, 2 }, { 0, 2 }), free)
  T.eq(stop[1] * 10 + stop[2], 32, "round the wall to the cell beside the player")
  T.eq(#dirs, 7, "the shortest way round")
  T.eq(Encounters.path({ 0, 0 }, { { 20, 20 } }, free), nil, "no way: nil")
  T.eq(Encounters.facing({ 3, 2 }, { 4, 2 }), "right", "facing")
  local bytes = Encounters.bytes({ "down", "left" })
  T.eq(table.concat(bytes, ","), "12,14,71", "step down, step left, step_end")
  T.eq(table.concat(Encounters.bytes({}), ","), "71", "no walk: step_end")
  local cell = Encounters.dropCell({ 0, 0 }, free)
  local far = math.abs(cell[1]) + math.abs(cell[2])
  T.check(far >= Encounters.LATE_MIN and far <= Encounters.LATE_MAX, "the drop cell is a few steps away")
  T.check(cell[1] > 5 or cell[2] > 4, "off screen when it can be")
end

-- The scripts and the objects.
do
  local maps = {}
  for _, b in ipairs(cap.battles) do
    maps[b.map] = { objects = { { index = 1, x = 0, y = 0 } }, environment = "ROUTE" }
  end
  maps.TOWN_X = { objects = { { index = 1, x = 2, y = 3 }, { index = 2, x = 4, y = 4 } }, environment = "TOWN" }
  maps.CAVE_X = { objects = {}, environment = "CAVE" }
  local data = { gen2Maps = { maps = maps } }
  local opts = { kris = "CHRIS", music = { cap = 40 }, heal = 20,
    sprites = { cap = { sprite = "SPRITE_COOLTRAINER_M", palette = 9 } } }
  local numbers = Encounters.apply(data, opts)
  Encounters.apply(data, opts)
  T.eq(#maps.ROUTE_36.objects, 2, "one object a place, once")
  local o = maps.ROUTE_36.objects[2]
  T.eq(o.x * 100 + o.y, 3106, "at his cell")
  T.eq(o.movement, Encounters.STANDING.down, "facing down")
  T.eq(o.eventFlag, Encounters.objectFlag("cap", 2, 1), "his own flag")
  T.eq(o.sprite .. o.palette, "SPRITE_COOLTRAINER_M9", "the sprite, blue")
  local obj = numbers["gleaming_rivals:rival:cap:2:1"]
  T.eq(obj, 3, "object number = index + 1")
  local seen = data.gen2Scripts[Encounters.scriptKey(cap, 2, 1, "seen")]
  T.check(Lab.has(seen, { op = "modcommand", verb = Encounters.PREP }) ~= nil, "seen: PREP first")
  T.check(Lab.has(seen, { op = "showemote", object = Lab.PLAYER }) ~= nil, "seen: the '!' over the player")
  T.check(Lab.has(seen, { op = "applymovement", object = obj, movement = Encounters.APPROACH }) ~= nil, "the walk up")
  T.check(Lab.has(seen, { op = "playmusic", id = 40 }) ~= nil, "to the encounter song")
  T.check(Lab.has(seen, { op = "startbattle" }) ~= nil, "a battle")
  T.check(Lab.has(seen, { op = "reloadmapafterbattle" }) ~= nil, "a normal trainer's")
  T.eq(Lab.has(seen, { op = "loadvar" }), nil, "not a can-lose one")
  local talk = data.gen2Scripts[o.scriptKey]
  T.eq(Lab.has(talk, { op = "showemote" }), nil, "talking to him: no '!'")
  local tail = data.gen2Scripts[Encounters.scriptKey(cap, 2, 1, "seen:after")]
  T.check(Lab.has(tail, { op = "applymovement", object = obj, movement = Encounters.LEAVE }) ~= nil, "he walks off")
  T.check(Lab.has(tail, { op = "disappear", object = obj }) ~= nil, "and vanishes")
  local first = data.gen2Scripts[Encounters.scriptKey(cap, 1, 1, "seen")]
  T.check(Lab.has(first, { op = "loadvar" }) ~= nil, "the first can be lost")
  T.check(Lab.has(first, { op = "iftrue", script = Encounters.scriptKey(cap, 1, 1, "seen:afterLoss") }) ~= nil,
    "his line after a loss")
  local firstTail = data.gen2Scripts[Encounters.scriptKey(cap, 1, 1, "seen:after")]
  T.check(Lab.has(firstTail, { op = "special", id = 20 }) ~= nil, "and the party healed")
  T.check(data.gen2Text[Encounters.textKey(cap, 5, "before")]:find("CHRIS", 1, true) ~= nil, "Lyra is Kris here")

  -- The flags.
  local st = story()
  local set = {}
  local events = { set = function(_, id, v) set[id] = v end }
  Encounters.sync(events, st.env)
  T.eq(set[Encounters.objectFlag("cap", 1, 1)], false, "the gate's Cap stands")
  T.eq(set[Encounters.objectFlag("cap", 2, 1)], true, "Route 36's is hidden")
  st.events.EVENT_BEAT_PRYCE, st.won.cap1, st.won.cap2, st.won.cap3 = true, true, true, true
  st.events.EVENT_BEAT_WHITNEY = true
  Encounters.sync(events, st.env)
  T.eq(set[Encounters.objectFlag("cap", 4, 1)], true, "Mahogany: out of sight until a trigger")

  -- The catch-up.
  st = story()
  st.events.EVENT_BEAT_FALKNER = true
  T.eq(Encounters.placeLate(data, "CAVE_X", st.env, opts), nil, "not in a cave")
  local lateObj = Encounters.placeLate(data, "TOWN_X", st.env, opts)
  T.eq(lateObj, 4, "his hidden object on the next town")
  local late = maps.TOWN_X.objects[3]
  T.eq(late.eventFlag, Encounters.LATE_FLAG, "hidden by the catch-up's flag")
  local rows = data.gen2Scripts[late.scriptKey]
  T.check(Lab.has(rows, { op = "writetext", text = Encounters.textKey(cap, 1, "late") }) ~= nil, "his late line")
  local battle = rows[Lab.has(rows, { op = "modcommand", verb = Encounters.BATTLE }) or 0]
  T.check(battle and battle.args[3] == Encounters.LATE, "the battle, raised")
  Encounters.placeLate(data, "TOWN_X", st.env, opts)
  T.eq(#maps.TOWN_X.objects, 3, "one object, kept")
  st.won.cap1 = true
  T.eq(Encounters.placeLate(data, "TOWN_X", st.env, opts), nil, "fought: no catch-up")
  T.eq(Encounters.state.late, nil, "and none on the map")
end

-- A raised team: the highest at the player's highest, never lowered.
do
  local party = { { level = 7 }, { level = 8 } }
  local function rebuild(mon, level) mon.level = level end
  Encounters.raise(party, 20, rebuild)
  T.eq(party[1].level * 100 + party[2].level, 1920, "raised by twelve")
  Encounters.raise(party, 10, rebuild)
  T.eq(party[2].level, 20, "never lowered")
end

-- Every line fits (18 glyphs; the longest name and Chris).
do
  local long = {}
  for _, rival in ipairs(Places.LIST) do
    for key, body in pairs(Encounters.texts(rival, "CHRIS")) do
      for line in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
        local width = #(line:gsub("{PLAYER}", "ABCDEFG"):gsub("\195\169", "e"):gsub("\226\128\166", "."))
        if width > 18 then long[#long + 1] = key .. ": " .. line end
      end
    end
  end
  T.eq(#long, 0, "every line fits (" .. table.concat(long, "; ") .. ")")
end

T.finish("gleaming_rivals encounters")
