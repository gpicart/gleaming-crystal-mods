-- Cap and Laser's scenes together (docs/dev/cap-laser-plan.md, pull
-- request 4): Gleaming Crystal's two-actor scenes (cart/runtime/Rivals.lua,
-- playScene and sceneWalkIn) on Crystal's script engine.  The places and
-- lines are src/CapLaserScenes.lua.
--
-- A scene stands while it has not been seen, its `when` holds and its
-- `lapse` does not: both objects wait at their cells.  It starts when the
-- player steps on a trigger cell (Gleaming's "!" at the notice line), talks
-- to either of them (they know the player is there from the start), or,
-- for a scene with `anywhere`, takes a first step anywhere on the map.  If
-- neither is on screen then, both are moved to a cell off screen near the
-- player and walk in, the first speaker first, to two cells from the player
-- and beside him; each leaves the way he came.
--
-- The lines, in order: each speaker faces the other while they argue, both
-- face the player once they have seen him, and each walks off and vanishes
-- after his own last line.  Their encounter song plays through.  Who speaks:
-- with Gleaming UI's SPEAKER TAB, the name goes on the tab of every box
-- ("CAP: " in front of each box, which the tab takes off); without it, in
-- front of the first box, as Crystal writes "ELM: ", the box's words laid
-- out again to fit.
--
-- The scripts are fixed rows; the walks and turns are worked out by four
-- mod commands while the script runs (Scenes.run*).
--
--   Scenes.active(scene, env) / activeOn(map, env) / triggerAt / anywhereOn
--   Scenes.apply(data, opts)        objects, scripts and texts
--   Scenes.sync(events, env)        the objects' flags
local here = tostring((...) or ""):gsub("Scenes$", "")
local Encounters = require(here .. "Encounters")
local CapLaserScenes = require(here .. "CapLaserScenes")

local Scenes = {}

Scenes.KEY = "gleaming_rivals:scene"
Scenes.PREP = Scenes.KEY .. ":prep"
Scenes.LINE = Scenes.KEY .. ":line"
Scenes.LEAVE = Scenes.KEY .. ":leave"
Scenes.DONE = Scenes.KEY .. ":done"
Scenes.TALK, Scenes.SEEN = 0, 1
-- Event flags past Crystal's 2048 and the battles' (Encounters.FLAGS):
-- seen 4700 + i, the objects 4710 + 2 (i - 1) + j.
Scenes.SEEN_FLAG = 4700
Scenes.OBJECT_FLAG = 4710
Scenes.WIDTH = 18

Scenes.state = {}

local ORDER = { "down", "up", "left", "right" }

function Scenes.list() return CapLaserScenes.PLACES end
function Scenes.byKey(key) return CapLaserScenes.BY_KEY[key] end
function Scenes.lines(scene) return CapLaserScenes.LINES[scene.key] or {} end

local function numberOf(scene)
  for i, s in ipairs(Scenes.list()) do if s == scene then return i end end
  return nil
end
function Scenes.seenFlag(scene) return Scenes.SEEN_FLAG + numberOf(scene) end
function Scenes.objectFlag(scene, j) return Scenes.OBJECT_FLAG + 2 * (numberOf(scene) - 1) + (j - 1) end

-- ------------------------------------------------------------ the story

-- env: Encounters' (event, badge, won) and seen(scene).
function Scenes.active(scene, env)
  if not scene or (env.seen and env.seen(scene)) then return false end
  if not Encounters.holds(scene.when, env) then return false end
  if scene.lapse and Encounters.holds(scene.lapse, env) then return false end
  return true
end

function Scenes.activeOn(mapId, env)
  for _, scene in ipairs(Scenes.list()) do
    if scene.map == mapId and Scenes.active(scene, env) then return scene end
  end
  return nil
end

function Scenes.triggerAt(mapId, x, y, env)
  for _, scene in ipairs(Scenes.list()) do
    if scene.map == mapId then
      for _, cell in ipairs(scene.triggers or {}) do
        if cell[1] == x and cell[2] == y and Scenes.active(scene, env) then return scene end
      end
    end
  end
  return nil
end

function Scenes.anywhereOn(mapId, env)
  for _, scene in ipairs(Scenes.list()) do
    if scene.map == mapId and scene.anywhere and Scenes.active(scene, env) then return scene end
  end
  return nil
end

-- ------------------------------------------------------------ the texts

-- A line's width in glyphs: {PLAYER} as 7, an accented e and the ellipsis as one.
function Scenes.width(line)
  return #(line:gsub("{PLAYER}", "ABCDEFG"):gsub("\195\169", "e"):gsub("\226\128\166", "."))
end

-- A box's words laid out again in lines of WIDTH, \n then \v.
function Scenes.reflow(box)
  local words = {}
  for w in box:gsub("[\n\v]", " "):gmatch("%S+") do words[#words + 1] = w end
  local lines, cur = {}, nil
  for _, w in ipairs(words) do
    if cur and Scenes.width(cur .. " " .. w) <= Scenes.WIDTH then cur = cur .. " " .. w
    else
      if cur then lines[#lines + 1] = cur end
      cur = w
    end
  end
  if cur then lines[#lines + 1] = cur end
  local out = lines[1] or ""
  for i = 2, #lines do out = out .. (i == 2 and "\n" or "\v") .. lines[i] end
  return out
end

-- A line's text with who says it: `tab` true, "NAME: " in front of every
-- box (the speaker tab takes it off); false, in front of the first box,
-- that box laid out again.
function Scenes.spoken(who, text, tab)
  local name = CapLaserScenes.NAMES[who] or who:upper()
  local boxes = {}
  for box in (text .. "\f"):gmatch("(.-)\f") do boxes[#boxes + 1] = box end
  if tab then
    for i, box in ipairs(boxes) do boxes[i] = name .. ": " .. box end
  else
    boxes[1] = Scenes.reflow(name .. ": " .. boxes[1])
  end
  return table.concat(boxes, "\f")
end

-- ------------------------------------------------------------ the data

function Scenes.scriptKey(scene, how) return ("%s:%s:%s"):format(Scenes.KEY, scene.key, how) end
function Scenes.textKey(scene, i) return ("%s:%s:%d"):format(Scenes.KEY, scene.key, i) end
function Scenes.inKey(who) return Scenes.KEY .. ":in:" .. who end
function Scenes.leaveKey(who) return Scenes.KEY .. ":leave:" .. who end

-- The rows of a scene: `objs` { [who] = object number }, `mode` TALK or
-- SEEN, opts.music the song's id.
function Scenes.rows(scene, objs, mode, opts)
  opts = opts or {}
  local rows = { { op = "modcommand", verb = Scenes.PREP, args = { scene.key, mode } } }
  if scene.music and opts.music then rows[#rows + 1] = { op = "playmusic", id = opts.music } end
  for _, actor in ipairs(scene.actors) do
    rows[#rows + 1] = { op = "applymovement", object = objs[actor.who], movement = Scenes.inKey(actor.who) }
  end
  local lines = Scenes.lines(scene)
  local last = {}
  for i, line in ipairs(lines) do last[line[1]] = i end
  for i, line in ipairs(lines) do
    local obj = objs[line[1]]
    if i == scene.notice and mode == Scenes.SEEN then
      rows[#rows + 1] = { op = "showemote", emote = 0, object = obj, frames = 15 }
    end
    for _, row in ipairs({
      { op = "modcommand", verb = Scenes.LINE, args = { scene.key, i } },
      { op = "opentext" },
      { op = "writetext", text = Scenes.textKey(scene, i) },
      { op = "waitbutton" },
      { op = "closetext" },
    }) do rows[#rows + 1] = row end
    if last[line[1]] == i then
      rows[#rows + 1] = { op = "modcommand", verb = Scenes.LEAVE, args = { scene.key, line[1] } }
      rows[#rows + 1] = { op = "applymovement", object = obj, movement = Scenes.leaveKey(line[1]) }
      rows[#rows + 1] = { op = "disappear", object = obj, args = { obj } }
    end
  end
  rows[#rows + 1] = { op = "modcommand", verb = Scenes.DONE, args = { scene.key } }
  if scene.music and opts.music then rows[#rows + 1] = { op = "playmapmusic" } end
  rows[#rows + 1] = { op = "end" }
  return rows
end

local function mapsOf(data)
  local maps = data and data.gen2Maps
  return maps and (maps.maps or maps)
end

local function topIndex(def)
  local top = 0
  for _, o in ipairs(def.objects or {}) do top = math.max(top, o.index or 0) end
  return math.max(top, #(def.objects or {}))
end

-- Every scene's two objects (their own flags hide them), scripts and
-- texts.  opts: music (the encounter song's id), sprites[who] = { sprite,
-- palette }, tab (the speaker tab is on).  Answers { [key] = { [who] = obj } }.
function Scenes.apply(data, opts)
  opts = opts or {}
  local maps = mapsOf(data)
  if not maps then return {} end
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Scripts.movements = data.gen2Scripts.movements or {}
  data.gen2Text = data.gen2Text or {}
  local out = {}
  for _, scene in ipairs(Scenes.list()) do
    local def = maps[scene.map]
    if type(def) == "table" then
      def.objects = def.objects or {}
      local objs = {}
      for j, actor in ipairs(scene.actors) do
        local tag = ("%s:%s:%s"):format(Scenes.KEY, scene.key, actor.who)
        local object
        for _, o in ipairs(def.objects) do if o.gleamingRivals == tag then object = o end end
        if not object then
          object = {
            type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, sight = 0,
            index = topIndex(def) + 1, gleamingRivals = tag,
          }
          table.insert(def.objects, object)
        end
        local look = (opts.sprites or {})[actor.who] or {}
        object.x, object.y = actor.at[1], actor.at[2]
        object.movement = Encounters.STANDING[actor.facing or "down"]
        object.eventFlag = Scenes.objectFlag(scene, j)
        object.sprite = look.sprite or object.sprite
        object.palette = look.palette or 0
        object.gleamingRivalsWho = actor.who
        object.scriptKey = Scenes.scriptKey(scene, "talk")
        objs[actor.who] = object.index + 1
      end
      out[scene.key] = objs
      data.gen2Scripts[Scenes.scriptKey(scene, "talk")] = Scenes.rows(scene, objs, Scenes.TALK, opts)
      data.gen2Scripts[Scenes.scriptKey(scene, "seen")] = Scenes.rows(scene, objs, Scenes.SEEN, opts)
      for i, line in ipairs(Scenes.lines(scene)) do
        data.gen2Text[Scenes.textKey(scene, i)] = Scenes.spoken(line[1], line[2], opts.tab)
      end
    end
  end
  Scenes.state.objs = out
  return out
end

-- The objects stand while their scene is active; the one playing is left
-- alone.
function Scenes.sync(events, env)
  if not events then return end
  local playing = Scenes.state.playing
  for _, scene in ipairs(Scenes.list()) do
    if not (playing and playing.key == scene.key) then
      local on = Scenes.active(scene, env)
      for j in ipairs(scene.actors) do events:set(Scenes.objectFlag(scene, j), not on) end
    end
  end
end

-- ------------------------------------------------------------ running

local function onScreen(cell, me)
  return math.abs(cell[1] - me[1]) <= Encounters.SCREEN[1] and math.abs(cell[2] - me[2]) <= Encounters.SCREEN[2]
end

local function mapIdOf(world)
  return world.map and (world.map.def and world.map.def.id or world.map.id)
end

-- PREP: the scene starts; when neither is on screen, both come in from a
-- cell off screen (their walks go in the movement table).
function Scenes.runPrep(world, vm, key, mode)
  local scene = Scenes.byKey(key)
  local objs = Scenes.state.objs and Scenes.state.objs[key]
  if not (scene and objs and world and world.player) then return end
  local play = {
    key = key, map = mapIdOf(world), noticed = mode == Scenes.TALK, facing = {}, gone = {}, leave = {},
  }
  Scenes.state.playing = play
  for _, actor in ipairs(scene.actors) do
    play.facing[actor.who] = actor.facing
    play.leave[actor.who] = actor.leave
    vm.movements[Scenes.inKey(actor.who)] = Encounters.bytes({})
  end
  if scene.anywhere then Scenes.walkIn(world, vm, scene, objs, play) end
end

-- Neither on screen: both moved to a cell off screen near the player and
-- walked in (Gleaming's sceneWalkIn), each to leave back that way.
function Scenes.walkIn(world, vm, scene, objs, play)
  local me = { world.player.cellX, world.player.cellY }
  for _, actor in ipairs(scene.actors) do
    local npc = world:objectEntity(objs[actor.who])
    if not npc or onScreen({ npc.cellX, npc.cellY }, me) then return end
  end
  local lines = Scenes.lines(scene)
  local order = {}
  for _, actor in ipairs(scene.actors) do
    if lines[1] and actor.who == lines[1][1] then table.insert(order, 1, actor) else order[#order + 1] = actor end
  end
  local first = world:objectEntity(objs[order[1].who])
  local drop = Encounters.dropCell(me, Encounters.freeFn(world, first, true))
  if not drop then return end
  local back = { drop }
  for _, dir in ipairs(ORDER) do
    local d = Encounters.DELTA[dir]
    back[#back + 1] = { drop[1] + d[1], drop[2] + d[2] }
  end
  local function far(c) return math.abs(c[1] - me[1]) + math.abs(c[2] - me[2]) >= 2 end
  local lead
  for _, actor in ipairs(order) do
    local obj = objs[actor.who]
    play.leave[actor.who] = back
    world:moveObject(obj, drop[1], drop[2])
    local npc = world:objectEntity(obj)
    local goals = {}
    if not lead then
      for _, dir in ipairs(ORDER) do
        local d = Encounters.DELTA[dir]
        goals[#goals + 1] = { me[1] + 2 * d[1], me[2] + 2 * d[2] }
      end
      for _, dx in ipairs({ -1, 1 }) do
        for _, dy in ipairs({ -1, 1 }) do goals[#goals + 1] = { me[1] + dx, me[2] + dy } end
      end
    else
      for _, dir in ipairs(ORDER) do
        local d = Encounters.DELTA[dir]
        local c = { lead[1] + d[1], lead[2] + d[2] }
        if far(c) then goals[#goals + 1] = c end
      end
    end
    -- The first one's walk is played before the second's: the second
    -- starts where the first stood (the drop) and goes round him.
    local free = Encounters.freeFn(world, npc, true)
    local walk = free
    if lead then
      walk = function(x, y) return not (x == lead[1] and y == lead[2]) and free(x, y) end
    end
    local dirs, stop = Encounters.path(drop, goals, walk)
    vm.movements[Scenes.inKey(actor.who)] = Encounters.bytes(dirs or {})
    lead = lead or stop or drop
  end
  play.walkedIn = true
end

-- LINE i: at the notice both see the player and he faces the speaker;
-- before it the speaker faces the other and the other looks down; after
-- it the other faces the speaker and the speaker the player.
function Scenes.runLine(world, key, i)
  local scene = Scenes.byKey(key)
  local play = Scenes.state.playing
  local objs = Scenes.state.objs and Scenes.state.objs[key]
  if not (scene and play and objs and world and world.player) then return end
  local line = Scenes.lines(scene)[i]
  if not line then return end
  local who = line[1]
  local function cell(w)
    local npc = not play.gone[w] and world:objectEntity(objs[w])
    return npc and { npc.cellX, npc.cellY }
  end
  local function face(w, dir)
    if dir and play.facing[w] ~= dir then
      play.facing[w] = dir
      world:turnObject(objs[w], dir)
    end
  end
  local me = { world.player.cellX, world.player.cellY }
  local at = cell(who)
  if i == scene.notice then
    play.noticed = true
    if at then world:turnObject(0, Encounters.facing(me, at)) end
  end
  if not at then return end
  for _, actor in ipairs(scene.actors) do
    local there = actor.who ~= who and cell(actor.who)
    if there then
      if play.noticed then
        face(actor.who, Encounters.facing(there, at))
      else
        face(who, Encounters.facing(at, there))
        face(actor.who, "down")
      end
    end
  end
  if play.noticed then face(who, Encounters.facing(at, me)) end
end

-- LEAVE who: his walk off to the first leave cell he can reach.
function Scenes.runLeave(world, vm, key, who)
  local play = Scenes.state.playing
  local objs = Scenes.state.objs and Scenes.state.objs[key]
  local dirs
  local npc = objs and world and world:objectEntity(objs[who])
  if play and npc then
    dirs = Encounters.path({ npc.cellX, npc.cellY }, play.leave[who] or {}, Encounters.freeFn(world, npc))
    play.gone[who] = true
  end
  vm.movements[Scenes.leaveKey(who)] = Encounters.bytes(dirs or {})
end

-- DONE: seen for good.
function Scenes.runDone(events, key)
  local scene = Scenes.byKey(key)
  if events and scene then events:set(Scenes.seenFlag(scene), true) end
  Scenes.state.playing = nil
end

-- Map `mapId` is being built: a scene left on another map is over.
function Scenes.leftScene(mapId)
  local play = Scenes.state.playing
  if play and play.map ~= mapId then Scenes.state.playing = nil end
end

return Scenes
