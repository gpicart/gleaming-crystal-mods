-- Cap's and Laser's story battles (docs/dev/cap-laser-plan.md, pull
-- request 2): Gleaming Crystal's rival engine (cart/runtime/Rivals.lua) on
-- Crystal's script engine.  The places and lines are src/CapLaserPlaces.lua.
--
-- The battle that is active (its object stands on its map): not fought,
-- its `when` holds, its `lapse` does not, no later battle fought, and no
-- earlier one still to be fought.  No story battle is skipped:
--   * the trigger cells close the way on foot;
--   * a battle whose `lapse` came before it was fought is owed: on the next
--     town or route, a few steps in, he comes in from a cell off screen,
--     says his `late` line, and the battle is fought there with his team
--     raised (the highest level equal to the player's highest, never
--     lowered).  Then he walks back the way he came and vanishes;
--   * a trigger cell he cannot walk to from his cell brings him in the
--     same way, from a cell he can walk from.
--
-- The scene, when the player steps on a trigger cell (or talks to him, the
-- same without the "!"): the encounter song, the "!" over the player, his
-- walk to the free cell next to the player, both face, his line, the battle
-- (his class's song for that battle), the flag, the song again, his line
-- after, the walk off and the vanish, the map's song back.  The first battle
-- of each can be lost (BATTLETYPE_CANLOSE): win or lose the story goes on
-- and the party is healed.  The others are a normal trainer's.
--
-- The scripts are fixed rows; what depends on where the player stands (the
-- walks, who faces where, where he comes in from) is worked out by four mod
-- commands while the script runs (Encounters.run*), which write the walks
-- into the script engine's movement table before the rows that play them.
--
--   Encounters.holds(cond, env) / pending / active / owed / anyOwed
--   Encounters.activeOn(map, env) / triggerAt(map, x, y, env)
--   Encounters.path(from, goals, free) / dropCell(player, free)
--   Encounters.apply(data, opts)       objects, scripts and texts
--   Encounters.sync(events, env)       the objects' flags for the story
--   Encounters.placeLate(data, mapId, env, opts)
--                                      the catch-up's object on a map
local Lab = require(tostring((...) or ""):gsub("Encounters$", "Lab"))
local CapLaserPlaces = require(tostring((...) or ""):gsub("Encounters$", "CapLaserPlaces"))

local Encounters = {}

Encounters.KEY = "gleaming_rivals:rival"
Encounters.TAG = "gleaming_rivals:rival"
Encounters.PREP = Encounters.KEY .. ":prep"
Encounters.FACE = Encounters.KEY .. ":face"
Encounters.BATTLE = Encounters.KEY .. ":battle"
Encounters.WON = Encounters.KEY .. ":won"
Encounters.DONE = Encounters.KEY .. ":done"
Encounters.APPROACH = Encounters.KEY .. ":approach"
Encounters.LEAVE = Encounters.KEY .. ":leave"

-- The mod's event flags, past Kris's (4600 to 4628): won, and each
-- object's own (set = hidden).
Encounters.FLAGS = {
  cap = { won = 4640, object = 4660, also = 4680 },
  laser = { won = 4650, object = 4670, also = 4685 },
}
Encounters.LATE_FLAG = 4690

-- How the script was started: talking to him, a trigger cell, a catch-up.
Encounters.TALK, Encounters.SEEN, Encounters.LATE = 0, 1, 2

-- Crystal's VAR_BATTLETYPE and BATTLETYPE_CANLOSE (Cherrygrove's loadvar).
Encounters.VAR_BATTLETYPE, Encounters.BATTLETYPE_CANLOSE = 3, 1
-- SPRITEMOVEDATA_STANDING_*.
Encounters.STANDING = { down = 6, up = 7, left = 8, right = 9 }
Encounters.DELTA = { down = { 0, 1 }, up = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 } }
Encounters.OPPOSITE = { down = "up", up = "down", left = "right", right = "left" }
local ORDER = { "up", "down", "left", "right" }

-- The catch-up: after this many steps on the map; from a cell LATE_MIN to
-- LATE_MAX steps away, off screen if one is (SCREEN cells either side).
Encounters.LATE_STEPS = 3
Encounters.LATE_MIN, Encounters.LATE_MAX = 5, 8
Encounters.SCREEN = { 5, 4 }

-- Running state: the scene playing ({ key, n, place }) and the catch-up on
-- the loaded map ({ map, key, n, obj, shown, from, inScene, none }).
Encounters.state = {}

function Encounters.list() return CapLaserPlaces.LIST end
function Encounters.byKey(key) return CapLaserPlaces.byKey(key) end

function Encounters.wonFlag(key, n) return Encounters.FLAGS[key].won + n end
function Encounters.objectFlag(key, n, place)
  local f = Encounters.FLAGS[key]
  return (place == 2 and f.also or f.object) + n
end

-- ------------------------------------------------------------ the story

-- env: event(name), badge(name), won(key, n).  { won = key }: his last
-- story battle won; { all = { cond... } }: every one holds.
function Encounters.holds(cond, env)
  if cond == nil then return false end
  if cond.always then return true end
  if cond.event then return env.event(cond.event) and true or false end
  if cond.badge then return env.badge(cond.badge) and true or false end
  if cond.won then
    local rival = Encounters.byKey(cond.won)
    return rival and env.won(rival.key, #rival.battles) and true or false
  end
  if cond.finale then return env.finale ~= nil and env.finale(cond.finale) and true or false end
  if cond.all then
    for _, c in ipairs(cond.all) do
      if not Encounters.holds(c, env) then return false end
    end
    return true
  end
  return false
end

-- Still to be fought: not won, its `when` holds, no later battle won.
function Encounters.pending(rival, n, env)
  local b = rival.battles[n]
  if not b or env.won(rival.key, n) then return false end
  for m = n + 1, #rival.battles do
    if env.won(rival.key, m) then return false end
  end
  return Encounters.holds(b.when, env)
end

function Encounters.active(rival, n, env)
  if not Encounters.pending(rival, n, env) then return false end
  local b = rival.battles[n]
  if b.lapse and Encounters.holds(b.lapse, env) then return false end
  for m = 1, n - 1 do
    if Encounters.pending(rival, m, env) then return false end
  end
  return true
end

-- The battle he owes: the latest still to be fought whose `lapse` holds.
function Encounters.owed(rival, env)
  for n = #rival.battles, 1, -1 do
    local b = rival.battles[n]
    if b.lapse and Encounters.pending(rival, n, env) and Encounters.holds(b.lapse, env) then return n end
  end
  return nil
end

function Encounters.anyOwed(env)
  for _, rival in ipairs(Encounters.list()) do
    local n = Encounters.owed(rival, env)
    if n then return rival, n end
  end
  return nil
end

-- A battle's places: the battle itself, then its `also`.
function Encounters.places(rival, n)
  local b = rival.battles[n]
  if not b then return {} end
  local out = { b }
  if b.also then out[2] = b.also end
  return out
end

-- The battle's place on a map and its number (1, or 2 for `also`).
function Encounters.placeOn(rival, n, mapId)
  for i, p in ipairs(Encounters.places(rival, n)) do
    if p.map == mapId then return p, i end
  end
  return nil
end

function Encounters.activeOn(mapId, env)
  for _, rival in ipairs(Encounters.list()) do
    for n in ipairs(rival.battles) do
      if Encounters.placeOn(rival, n, mapId) and Encounters.active(rival, n, env) then return rival, n end
    end
  end
  return nil
end

-- The rival, battle and place whose trigger is (x, y) on the map, if active.
function Encounters.triggerAt(mapId, x, y, env)
  for _, rival in ipairs(Encounters.list()) do
    for n in ipairs(rival.battles) do
      local p, i = Encounters.placeOn(rival, n, mapId)
      for _, cell in ipairs(p and p.triggers or {}) do
        if cell[1] == x and cell[2] == y and Encounters.active(rival, n, env) then return rival, n, i end
      end
    end
  end
  return nil
end

-- ------------------------------------------------------------ the walks

-- The shortest walk from `from` to any of `goals` over `free(x, y)`:
-- the directions and the cell reached, or nil.
function Encounters.path(from, goals, free, limit)
  limit = limit or 600
  local function key(x, y) return x .. "," .. y end
  local goal = {}
  for _, g in ipairs(goals) do goal[key(g[1], g[2])] = true end
  if goal[key(from[1], from[2])] then return {}, { from[1], from[2] } end
  local seen = { [key(from[1], from[2])] = true }
  local queue, head = { { x = from[1], y = from[2], dirs = {} } }, 1
  while queue[head] and head <= limit do
    local cur = queue[head]
    head = head + 1
    for _, dir in ipairs(ORDER) do
      local d = Encounters.DELTA[dir]
      local nx, ny = cur.x + d[1], cur.y + d[2]
      local k = key(nx, ny)
      if not seen[k] and free(nx, ny) then
        seen[k] = true
        local dirs = {}
        for i, v in ipairs(cur.dirs) do dirs[i] = v end
        dirs[#dirs + 1] = dir
        if goal[k] then return dirs, { nx, ny } end
        queue[#queue + 1] = { x = nx, y = ny, dirs = dirs }
      end
    end
  end
  return nil
end

-- Where he comes in from when he is not on the map's path: the farthest
-- cell LATE_MIN to LATE_MAX steps from the player, off screen first, ties
-- by row then column.
function Encounters.dropCell(player, free)
  local function key(x, y) return x .. "," .. y end
  local dist = { [key(player[1], player[2])] = 0 }
  local queue, head = { { player[1], player[2], 0 } }, 1
  local best, bestScore
  while queue[head] do
    local c = queue[head]
    head = head + 1
    if c[3] < Encounters.LATE_MAX then
      for _, dir in ipairs(ORDER) do
        local d = Encounters.DELTA[dir]
        local x, y = c[1] + d[1], c[2] + d[2]
        local k = key(x, y)
        if not dist[k] and free(x, y) then
          dist[k] = c[3] + 1
          queue[#queue + 1] = { x, y, c[3] + 1 }
          if c[3] + 1 >= Encounters.LATE_MIN then
            local off = math.abs(x - player[1]) > Encounters.SCREEN[1]
              or math.abs(y - player[2]) > Encounters.SCREEN[2]
            local score = (off and 100 or 0) + c[3] + 1
            if not bestScore or score > bestScore
                or (score == bestScore and (y < best[2] or (y == best[2] and x < best[1]))) then
              best, bestScore = { x, y }, score
            end
          end
        end
      end
    end
  end
  return best
end

-- The four cells next to the player, the one toward the rival first.
function Encounters.neighbours(player, rival)
  local dx, dy = rival[1] - player[1], rival[2] - player[2]
  local first
  if math.abs(dx) >= math.abs(dy) then first = dx < 0 and "left" or "right"
  else first = dy < 0 and "up" or "down" end
  local d = Encounters.DELTA[first]
  local out = { { player[1] + d[1], player[2] + d[2] } }
  for _, dir in ipairs(ORDER) do
    if dir ~= first then
      d = Encounters.DELTA[dir]
      out[#out + 1] = { player[1] + d[1], player[2] + d[2] }
    end
  end
  return out
end

-- The facing from cell a toward cell b.
function Encounters.facing(a, b)
  local dx, dy = b[1] - a[1], b[2] - a[2]
  if math.abs(dx) >= math.abs(dy) then return dx < 0 and "left" or "right" end
  return dy < 0 and "up" or "down"
end

-- Movement bytes for a list of directions (step_end when empty).
function Encounters.bytes(dirs)
  local list = {}
  for i, dir in ipairs(dirs or {}) do list[i] = { "step", dir } end
  return Lab.moves(list)
end

-- ------------------------------------------------------------ the data

local function scriptKey(rival, n, place, how)
  return ("%s:%s:%d:%d:%s"):format(Encounters.KEY, rival.key, n, place, how)
end
Encounters.scriptKey = scriptKey
local function textKey(rival, n, which)
  return ("%s:%s:%d:%s"):format(Encounters.KEY, rival.key, n, which)
end
Encounters.textKey = textKey

-- The rows of one scene for object `obj`: `mode` TALK, SEEN or LATE,
-- `place` the place number (0 for the catch-up).  opts: music (the
-- encounter song's id), heal (HealParty's special id), number(key) (the row
-- that gives his number after the first battle).  Answers the rows
-- and the two tails' rows by key.
function Encounters.scene(rival, n, place, obj, mode, opts)
  opts = opts or {}
  local b = rival.battles[n]
  local how = mode == Encounters.TALK and "talk" or mode == Encounters.SEEN and "seen" or "late"
  local music = opts.music and { op = "playmusic", id = opts.music } or { op = "waitsfx" }
  local rows = {
    { op = "modcommand", verb = Encounters.PREP, args = { rival.key, n, place, obj, mode } },
    music,
  }
  if mode == Encounters.SEEN then
    rows[#rows + 1] = { op = "showemote", emote = 0, object = Lab.PLAYER, frames = 15 }
  end
  local opening = (mode == Encounters.LATE and rival.late) and "late" or "before"
  for _, row in ipairs({
    { op = "applymovement", object = obj, movement = Encounters.APPROACH },
    { op = "modcommand", verb = Encounters.FACE, args = { obj } },
    { op = "opentext" },
    { op = "writetext", text = textKey(rival, n, opening) },
    { op = "waitbutton" },
    { op = "closetext" },
    { op = "winlosstext", winText = textKey(rival, n, "win"),
      lossText = b.canLose and textKey(rival, n, "loss") or nil },
    { op = "modcommand", verb = Encounters.BATTLE, args = { rival.key, n, mode } },
  }) do rows[#rows + 1] = row end
  if b.canLose then
    rows[#rows + 1] = { op = "loadvar", args = { Encounters.VAR_BATTLETYPE, Encounters.BATTLETYPE_CANLOSE } }
  end
  rows[#rows + 1] = { op = "startbattle" }
  if b.canLose then
    rows[#rows + 1] = { op = "dontrestartmapmusic" }
    rows[#rows + 1] = { op = "reloadmap" }
  else
    rows[#rows + 1] = { op = "reloadmapafterbattle" }
  end
  rows[#rows + 1] = { op = "modcommand", verb = Encounters.WON, args = { rival.key, n, obj } }
  local tails = {}
  local function tail(which)
    local key = scriptKey(rival, n, place, how .. ":" .. which)
    local t = {
      music,
      { op = "opentext" },
      { op = "writetext", text = textKey(rival, n, which) },
      { op = "waitbutton" },
      { op = "closetext" },
    }
    -- After the first battle, won or lost: his number (opts.number).
    if n == 1 and opts.number then t[#t + 1] = opts.number(rival.key) end
    for _, row in ipairs({
      { op = "applymovement", object = obj, movement = Encounters.LEAVE },
      { op = "disappear", object = obj, args = { obj } },
    }) do t[#t + 1] = row end
    if b.canLose and opts.heal then t[#t + 1] = { op = "special", id = opts.heal } end
    t[#t + 1] = { op = "modcommand", verb = Encounters.DONE }
    t[#t + 1] = { op = "playmapmusic" }
    t[#t + 1] = { op = "end" }
    tails[key] = t
    return key
  end
  if b.canLose and rival.lines[n].afterLoss then
    rows[#rows + 1] = { op = "iftrue", script = tail("afterLoss") }
  end
  rows[#rows + 1] = { op = "sjump", script = tail("after") }
  return rows, tails
end

-- The texts of a rival's battles; %KRIS% is `kris` (Kris or Chris).
function Encounters.texts(rival, kris)
  local out = {}
  local function put(key, body)
    if body then out[key] = (body:gsub("%%KRIS%%", kris or "KRIS")) end
  end
  for n, lines in ipairs(rival.lines) do
    for _, which in ipairs({ "before", "win", "loss", "after", "afterLoss" }) do
      put(textKey(rival, n, which), lines[which])
    end
    put(textKey(rival, n, "late"), rival.late)
  end
  return out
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

local function tagOf(rival, n, place) return ("%s:%s:%d:%d"):format(Encounters.TAG, rival.key, n, place) end

-- Every place's object (its own flag hides it), scripts and texts.
-- opts: kris (the name), music[key] (encounter song id), heal, sprites
-- [key] = { sprite, palette }.  Answers { [tag] = object number }.
function Encounters.apply(data, opts)
  opts = opts or {}
  local maps = mapsOf(data)
  if not maps then return {} end
  data.gen2Scripts = data.gen2Scripts or {}
  data.gen2Scripts.movements = data.gen2Scripts.movements or {}
  data.gen2Text = data.gen2Text or {}
  local numbers = {}
  for _, rival in ipairs(Encounters.list()) do
    local look = (opts.sprites or {})[rival.key] or {}
    local sceneOpts = { music = (opts.music or {})[rival.key], heal = opts.heal, number = opts.number }
    for n in ipairs(rival.battles) do
      for place, p in ipairs(Encounters.places(rival, n)) do
        local def = maps[p.map]
        if type(def) == "table" then
          def.objects = def.objects or {}
          local tag = tagOf(rival, n, place)
          local object
          for _, o in ipairs(def.objects) do
            if o.gleamingRivals == tag then object = o end
          end
          if not object then
            object = {
              type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, sight = 0,
              index = topIndex(def) + 1, gleamingRivals = tag,
            }
            table.insert(def.objects, object)
          end
          object.x, object.y = p.at[1], p.at[2]
          object.movement = Encounters.STANDING[p.facing or "down"]
          object.eventFlag = Encounters.objectFlag(rival.key, n, place)
          object.sprite = look.sprite or object.sprite
          object.palette = look.palette or 0
          object.gleamingRivalsWho = rival.key
          local obj = object.index + 1
          numbers[tag] = obj
          object.scriptKey = scriptKey(rival, n, place, "talk")
          for _, mode in ipairs({ Encounters.TALK, Encounters.SEEN }) do
            local rows, tails = Encounters.scene(rival, n, place, obj, mode, sceneOpts)
            data.gen2Scripts[scriptKey(rival, n, place, mode == Encounters.TALK and "talk" or "seen")] = rows
            for key, t in pairs(tails) do data.gen2Scripts[key] = t end
          end
        end
      end
    end
    for key, body in pairs(Encounters.texts(rival, opts.kris)) do data.gen2Text[key] = body end
  end
  return numbers
end

-- The objects' flags: an object stands while its battle is active and its
-- place is not a hidden wait; the one in a scene is left alone.
function Encounters.sync(events, env)
  if not events then return end
  local scene = Encounters.state.scene
  for _, rival in ipairs(Encounters.list()) do
    for n in ipairs(rival.battles) do
      local active = Encounters.active(rival, n, env)
      for place, p in ipairs(Encounters.places(rival, n)) do
        local inScene = scene and scene.key == rival.key and scene.n == n and scene.place == place
        if not inScene then
          events:set(Encounters.objectFlag(rival.key, n, place), not (active and not p.hidden))
        end
      end
    end
  end
  local late = Encounters.state.late
  if not (late and late.inScene) then events:set(Encounters.LATE_FLAG, true) end
end

-- The map takes a catch-up: a town or a route with no battle or scene of
-- theirs on it (env.sceneOn(mapId)).
function Encounters.lateMap(def, mapId, env)
  local e = type(def) == "table" and def.environment
  if e ~= "TOWN" and e ~= "ROUTE" then return false end
  if env.sceneOn and env.sceneOn(mapId) then return false end
  return Encounters.activeOn(mapId, env) == nil
end

-- Before map `mapId` is built: while he owes a battle, his hidden object
-- on it (kept through the battle's reload).  Answers the object number.
function Encounters.placeLate(data, mapId, env, opts)
  opts = opts or {}
  local late = Encounters.state.late
  if late and late.inScene and late.map == mapId then return late.obj end
  Encounters.state.late = nil
  local maps = mapsOf(data)
  local def = maps and maps[mapId]
  if not Encounters.lateMap(def, mapId, env) then return nil end
  local rival, n = Encounters.anyOwed(env)
  if not rival then return nil end
  def.objects = def.objects or {}
  local object
  for _, o in ipairs(def.objects) do
    if o.gleamingRivals == Encounters.TAG .. ":late" then object = o end
  end
  if not object then
    local spot = def.objects[1] or { x = 0, y = 0 }
    object = {
      type = 0, radius = { x = 0, y = 0 }, hours = { -1, -1 }, sight = 0, movement = Encounters.STANDING.down,
      x = spot.x or 0, y = spot.y or 0, index = topIndex(def) + 1, gleamingRivals = Encounters.TAG .. ":late",
    }
    table.insert(def.objects, object)
  end
  local look = (opts.sprites or {})[rival.key] or {}
  object.sprite = look.sprite or object.sprite
  object.palette = look.palette or 0
  object.gleamingRivalsWho = rival.key
  object.eventFlag = Encounters.LATE_FLAG
  local obj = object.index + 1
  local key = scriptKey(rival, n, 0, "late")
  object.scriptKey = key
  data.gen2Scripts = data.gen2Scripts or {}
  local rows, tails = Encounters.scene(rival, n, 0, obj, Encounters.LATE,
    { music = (opts.music or {})[rival.key], heal = opts.heal, number = opts.number })
  data.gen2Scripts[key] = rows
  for k, t in pairs(tails) do data.gen2Scripts[k] = t end
  Encounters.state.late = { map = mapId, key = rival.key, n = n, obj = obj, script = key }
  return obj
end

-- ------------------------------------------------------------ running

-- The cells he may walk on: floor, not water, nobody there.
function Encounters.freeFn(world, selfNpc, noWarps)
  local map = world.map
  return function(x, y)
    if not map or not map:inBounds(x, y) then return false end
    if not map:isWalkableCell(x, y) then return false end
    if map.isWaterCell and map:isWaterCell(x, y) then return false end
    if noWarps and map.isWarpTileCell and map:isWarpTileCell(x, y) then return false end
    local p = world.player
    if p and p.cellX == x and p.cellY == y then return false end
    for _, npc in ipairs(world.npcs or {}) do
      if npc ~= selfNpc and npc.cellX == x and npc.cellY == y then return false end
    end
    return true
  end
end

-- PREP: he shows up if he waits hidden, comes in from a drop cell when he
-- cannot walk to the player, and his walk up goes in the movement table.
function Encounters.runPrep(world, vm, key, n, place, obj, mode)
  local rival = Encounters.byKey(key)
  if not (rival and world and world.player) then return end
  local p = place and place > 0 and Encounters.places(rival, n)[place] or nil
  local mapId = world.map and (world.map.def and world.map.def.id or world.map.id)
  Encounters.state.scene = { key = key, n = n, place = place, obj = obj, map = mapId }
  if mode == Encounters.LATE and Encounters.state.late then Encounters.state.late.inScene = true end
  if p and p.hidden then world:appearObject(obj) end
  local npc = world:objectEntity(obj)
  local me = { world.player.cellX, world.player.cellY }
  local here = npc and { npc.cellX, npc.cellY } or me
  local free = Encounters.freeFn(world, npc)
  local dirs, stop = nil, nil
  if npc then dirs, stop = Encounters.path(here, Encounters.neighbours(me, here), free) end
  local leave = p and p.leave or (Encounters.state.late and Encounters.state.late.from)
  if not dirs then
    local cell = Encounters.dropCell(me, Encounters.freeFn(world, npc, true))
    if cell then
      world:moveObject(obj, cell[1], cell[2])
      world:appearObject(obj)
      npc = world:objectEntity(obj) or npc
      here = cell
      leave = { cell[1], cell[2] }
      dirs, stop = Encounters.path(here, Encounters.neighbours(me, here), Encounters.freeFn(world, npc))
    end
  end
  Encounters.state.scene.leave = leave
  Encounters.state.scene.stop = stop or here
  vm.movements[Encounters.APPROACH] = Encounters.bytes(dirs or {})
end

-- FACE: the two face each other.
function Encounters.runFace(world, obj)
  local npc = world:objectEntity(obj)
  local p = world.player
  if not (npc and p) then return end
  local toPlayer = Encounters.facing({ npc.cellX, npc.cellY }, { p.cellX, p.cellY })
  world:turnObject(obj, toPlayer)
  world:turnObject(0, Encounters.OPPOSITE[toPlayer])
end

-- WON: the flag, and his walk off (back where he came from).
function Encounters.runWon(world, vm, events, key, n, obj)
  if events then events:set(Encounters.wonFlag(key, n), true) end
  Encounters.state.raise = nil
  local npc = world and world:objectEntity(obj)
  local scene = Encounters.state.scene
  local leave = scene and scene.leave
  local dirs
  if npc and leave then
    dirs = Encounters.path({ npc.cellX, npc.cellY }, { leave }, Encounters.freeFn(world, npc))
  end
  vm.movements[Encounters.LEAVE] = Encounters.bytes(dirs or {})
end

-- Map `mapId` is being built: a scene left on another map (the player
-- whited out) is over, and so is its raise.
function Encounters.leftScene(mapId)
  local scene = Encounters.state.scene
  if scene and scene.map ~= mapId then
    Encounters.state.scene, Encounters.state.raise = nil, nil
  end
end

-- DONE: the scene is over.
function Encounters.runDone()
  Encounters.state.scene = nil
  local late = Encounters.state.late
  if late then late.inScene, late.done = false, true end
end

-- A step on the map: once he owes a battle and the player has walked a few
-- steps, he comes in.  Answers the script to start, or nil.
function Encounters.lateStep(world, steps)
  local late = Encounters.state.late
  if not late or late.shown or late.none or late.done then return nil end
  if late.map ~= (world.map and (world.map.def and world.map.def.id or world.map.id)) then return nil end
  if steps < Encounters.LATE_STEPS then return nil end
  local p = world.player
  local cell = Encounters.dropCell({ p.cellX, p.cellY }, Encounters.freeFn(world, nil, true))
  if not cell then
    late.none = true
    return nil
  end
  late.shown, late.from = true, cell
  world:moveObject(late.obj, cell[1], cell[2])
  world:appearObject(late.obj)
  return late.script
end

-- A Pokemon team raised for a catch-up: the highest level equal to `top`
-- (the player's highest), never lowered.  `rebuild(mon, level)`.
function Encounters.raise(party, top, rebuild)
  if type(party) ~= "table" or not top then return end
  local high = 0
  for _, mon in ipairs(party) do high = math.max(high, mon.level or 0) end
  local up = top - high
  if up <= 0 then return end
  for _, mon in ipairs(party) do
    rebuild(mon, math.min(100, (mon.level or 1) + up))
  end
end

return Encounters
