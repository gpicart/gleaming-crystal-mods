-- Gleaming Rivals: Cap and Laser's scenes together
-- (docs/dev/cap-laser-plan.md, pull request 4; src/Scenes.lua and
-- src/CapLaserScenes.lua).  Pure Lua, no ROM; the scenes in the game are
-- the driver's (tests/drivers/scene.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Scenes = require("mods.gleaming_rivals.src.Scenes")
local Encounters = require("mods.gleaming_rivals.src.Encounters")
local CapLaserScenes = require("mods.gleaming_rivals.src.CapLaserScenes")
local Lab = require("mods.gleaming_rivals.src.Lab")

local function story()
  local st = { events = {}, badges = {}, won = {}, seen = {} }
  st.env = {
    event = function(name) return st.events[name] == true end,
    badge = function(name) return st.badges[name] == true end,
    won = function(key, n) return st.won[key .. n] == true end,
    seen = function(scene) return st.seen[scene.key] == true end,
  }
  return st
end

-- The data.
do
  T.eq(#Scenes.list(), 5, "five scenes: Azalea, Ecruteak's gate, Saffron, the invitation, Lavender")
  for _, scene in ipairs(Scenes.list()) do
    T.eq(#scene.actors, 2, scene.key .. ": both of them")
    T.check(#Scenes.lines(scene) > 0 and scene.notice <= #Scenes.lines(scene), scene.key .. ": its lines")
    T.check(#scene.triggers > 0 or scene.anywhere, scene.key .. ": its cells, or any step")
  end
  T.eq(Scenes.byKey("ecruteak").map, "ROUTE_38_ECRUTEAK_GATE", "Ecruteak: in the west gate")
  T.check(Scenes.byKey("saffron").anywhere, "Saffron: any first step")
  local flags = {}
  for _, scene in ipairs(Scenes.list()) do
    flags[#flags + 1] = Scenes.seenFlag(scene)
    for j in ipairs(scene.actors) do flags[#flags + 1] = Scenes.objectFlag(scene, j) end
  end
  local uniq = {}
  for _, f in ipairs(flags) do
    T.check(f > Encounters.LATE_FLAG and f < 4800, "flag " .. f .. " is the mod's")
    T.check(not uniq[f], "flag " .. f .. " once")
    uniq[f] = true
  end
end

-- When.
do
  local st = story()
  local azalea, ecruteak, saffron = Scenes.byKey("azalea"), Scenes.byKey("ecruteak"), Scenes.byKey("saffron")
  T.check(not Scenes.active(azalea, st.env), "Azalea: not before Falkner")
  st.events.EVENT_BEAT_FALKNER = true
  T.check(Scenes.active(azalea, st.env), "Azalea: after Falkner")
  T.eq(Scenes.triggerAt("AZALEA_TOWN", 31, 11, st.env), azalea, "its cell starts it")
  T.eq(Scenes.triggerAt("AZALEA_TOWN", 30, 11, st.env), nil, "another does not")
  st.seen.azalea = true
  T.check(not Scenes.active(azalea, st.env), "seen once")
  st.seen.azalea = nil
  st.events.EVENT_BEAT_WHITNEY = true
  T.check(not Scenes.active(azalea, st.env), "gone with Whitney's badge")
  st.events.EVENT_BEAT_MORTY = true
  T.check(Scenes.active(ecruteak, st.env), "the gate: after Morty")
  st.events.EVENT_BEAT_CHUCK = true
  T.check(not Scenes.active(ecruteak, st.env), "gone with Chuck's")
  st.won.cap6 = true
  T.check(not Scenes.active(saffron, st.env), "Saffron: not with one last battle won")
  st.won.laser5 = true
  T.check(Scenes.active(saffron, st.env), "Saffron: both last battles won")
  T.eq(Scenes.anywhereOn("SAFFRON_CITY", st.env), saffron, "any step in the city")
  T.eq(Scenes.anywhereOn("AZALEA_TOWN", st.env), nil, "only Saffron's")
  local env = st.env
  env.sceneOn = function(mapId) return Scenes.activeOn(mapId, env) ~= nil end
  T.check(not Encounters.lateMap({ environment = "TOWN" }, "SAFFRON_CITY", env), "no catch-up on a scene's map")
end

-- Who speaks.
do
  local text = "Oh! {PLAYER}!\fTell him! You\nthink first,\vright?"
  T.eq(Scenes.spoken("cap", text, true), "CAP: Oh! {PLAYER}!\fCAP: Tell him! You\nthink first,\vright?",
    "the tab: the name in front of each box")
  T.eq(Scenes.spoken("cap", text, false), "CAP: Oh! {PLAYER}!\fTell him! You\nthink first,\vright?",
    "no tab: in front of the first")
  T.eq(Scenes.spoken("laser", "Or burn it. One\nstep.", false), "LASER: Or burn it.\nOne step.",
    "laid out again to fit")
  local long = {}
  for _, scene in ipairs(Scenes.list()) do
    for i, line in ipairs(Scenes.lines(scene)) do
      for _, tab in ipairs({ true, false }) do
        local body = Scenes.spoken(line[1], line[2], tab)
        if tab then body = body:gsub("%u+: ", "") end
        for l in (body .. "\n"):gmatch("(.-)[\n\v\f]") do
          if Scenes.width(l) > 18 then long[#long + 1] = ("%s %d: %s"):format(scene.key, i, l) end
        end
      end
    end
  end
  T.eq(#long, 0, "every line fits, with and without the tab (" .. table.concat(long, "; ") .. ")")
  T.eq(CapLaserScenes.NAMES.laser, "LASER", "names as Crystal writes them")
end

-- The objects, scripts and flags.
do
  local maps = {}
  for _, scene in ipairs(Scenes.list()) do maps[scene.map] = { objects = { { index = 1, x = 0, y = 0 } } } end
  local data = { gen2Maps = { maps = maps } }
  local opts = { music = 40, tab = false,
    sprites = { cap = { sprite = "SPRITE_COOLTRAINER_M", palette = 9 },
      laser = { sprite = "SPRITE_ROCKER", palette = 12 } } }
  local objs = Scenes.apply(data, opts)
  Scenes.apply(data, opts)
  T.eq(#maps.AZALEA_TOWN.objects, 3, "two objects, once")
  local cap, laser = maps.AZALEA_TOWN.objects[2], maps.AZALEA_TOWN.objects[3]
  T.eq(cap.x * 100 + cap.y, 2509, "Cap at his cell")
  T.eq(laser.movement, Encounters.STANDING.left, "Laser facing Cap")
  T.eq(laser.gleamingRivalsWho, "laser", "Laser purple")
  T.eq(objs.azalea.cap, 3, "object number = index + 1")
  local azalea = Scenes.byKey("azalea")
  local seen = data.gen2Scripts[Scenes.scriptKey(azalea, "seen")]
  T.check(Lab.has(seen, { op = "modcommand", verb = Scenes.PREP }) == 1, "PREP first")
  T.check(Lab.has(seen, { op = "playmusic", id = 40 }) ~= nil, "their song")
  T.check(Lab.has(seen, { op = "showemote", object = objs.azalea.cap }) ~= nil, "the '!' at the notice")
  local leaves = 0
  for _, row in ipairs(seen) do if row.op == "disappear" then leaves = leaves + 1 end end
  T.eq(leaves, 2, "both walk off")
  local talk = data.gen2Scripts[cap.scriptKey]
  T.eq(Lab.has(talk, { op = "showemote" }), nil, "talking to them: no '!'")
  T.check(data.gen2Text[Scenes.textKey(azalea, 1)]:find("^CAP: ") ~= nil, "who speaks")

  local st = story()
  local set = {}
  local events = { set = function(_, id, v) set[id] = v end }
  Scenes.sync(events, st.env)
  T.eq(set[Scenes.objectFlag(azalea, 1)], true, "hidden before Falkner")
  st.events.EVENT_BEAT_FALKNER = true
  Scenes.sync(events, st.env)
  T.eq(set[Scenes.objectFlag(azalea, 2)], false, "there after")
  Scenes.runDone(events, "azalea")
  T.eq(set[Scenes.seenFlag(azalea)], true, "seen for good")
end

-- The turns and walks, on a little world.
do
  local npcs = { [3] = { cellX = 25, cellY = 9 }, [4] = { cellX = 26, cellY = 9 } }
  local turns = {}
  local world = {
    player = { cellX = 31, cellY = 11 },
    map = { id = "AZALEA_TOWN", inBounds = function() return true end, isWalkableCell = function() return true end },
    npcs = {},
    objectEntity = function(_, obj) return npcs[obj] end,
    turnObject = function(_, obj, dir) turns[#turns + 1] = obj .. dir end,
    moveObject = function(_, obj, x, y) npcs[obj].cellX, npcs[obj].cellY = x, y end,
  }
  Scenes.state.objs = { azalea = { cap = 3, laser = 4 } }
  local vm = { movements = {} }
  Scenes.runPrep(world, vm, "azalea", Scenes.SEEN)
  T.eq(table.concat(vm.movements[Scenes.inKey("cap")], ","), "71", "Azalea: no walk in")
  Scenes.runLine(world, "azalea", 1)
  T.eq(table.concat(turns, " "), "4down", "before the notice: Cap (facing Laser already) speaks, Laser looks down")
  turns = {}
  Scenes.runLine(world, "azalea", 5)
  T.eq(turns[1], "0left", "the notice: the player faces them")
  T.eq(turns[2], "4left", "Laser faces the speaker again")
  Scenes.runLeave(world, vm, "azalea", "laser")
  T.check(#vm.movements[Scenes.leaveKey("laser")] > 1, "Laser walks off west")
  Scenes.runDone(nil, "azalea")
  T.eq(Scenes.state.playing, nil, "over")

  -- Saffron: both far off, they walk in.
  local saffron = Scenes.byKey("saffron")
  npcs = { [3] = { cellX = 28, cellY = 24 }, [4] = { cellX = 29, cellY = 24 } }
  world.player = { cellX = 1, cellY = 24 }
  world.map.id = "SAFFRON_CITY"
  Scenes.state.objs = { saffron = { cap = 3, laser = 4 } }
  vm = { movements = {} }
  Scenes.runPrep(world, vm, saffron.key, Scenes.SEEN)
  T.check(#vm.movements[Scenes.inKey("laser")] > 1, "Saffron: Laser walks in first")
  T.check(#vm.movements[Scenes.inKey("cap")] > 1, "and Cap")
  T.check(Scenes.state.playing.walkedIn, "walked in")
  T.check(math.abs(npcs[3].cellX - 1) + math.abs(npcs[3].cellY - 24) <= Encounters.LATE_MAX, "from near the player")
  Scenes.leftScene("ROUTE_7")
  T.eq(Scenes.state.playing, nil, "left on another map: over")
end

T.finish("gleaming_rivals scenes")
