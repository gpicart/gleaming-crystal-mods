-- Trial Isle's run (docs/dev/frontier-plan.md, pull request 4): the tower's
-- hallway and room, their people, and the scenes from the lobby's
-- receptionist to the tenth floor.  The rules are src/Rules.lua, the lines
-- src/Lines.lua.
--
-- * Two maps of the mod's own, numbered after the lobby (102, 103 in
--   Olivine's group), registered as plain floors and filled when the game
--   starts from Crystal's own Battle Tower hallway and battle room (nothing
--   of them is written here).  Neither has a warp: the doors are read (a sign
--   on each), never walked through, and a door tile with no warp is a wall.
-- * The run is one script from the receptionist or the door on: the door's
--   line, the room (the battle, the nurse, the three balls), the points, the
--   next floor's hallway; or, lost, the lobby.  Nothing is saved inside a
--   room; the hallway can be saved in and continued from.
-- * The battles start through the engine's own World:startBattle, all of
--   them BATTLETYPE_CANLOSE (no black-out) with no prize money.  The room's
--   trainers are Crystal's Battle Tower trainers with sets from its level
--   groups, rebuilt at the floor's level; the wild Pokemon come from
--   Crystal's grass and water tables.  The bosses (pull request 5) fight
--   with their own class and team (src/Bosses.lua, src/BossTeams.lua).
-- * A ??? door (pull request 5) holds a BP vendor, a tougher trainer, a
--   stronger wild Pokemon, a trainee nurse or nothing; the tenth floor
--   cleared, a prize Pokemon; the lobby's counter shows the records.
--
-- The scenes run on `vm` (showRaw and the yields), `run(op, row)` (one
-- script row through the engine) and `env` (the game), so the tests drive
-- them with stand-ins.
local MODULE = ...
local ROOT = (MODULE or "src.Run"):match("^(.-)[^%.]+$")
local R = require(ROOT .. "Rules")
local L = require(ROOT .. "Lines")
local Bosses = require(ROOT .. "Bosses")

local Run = {}
Run.R, Run.L, Run.Bosses = R, L, Bosses

Run.LOBBY = "GLEAMING_TRIAL_ISLE_LOBBY"
Run.HALL, Run.ROOM = "GLEAMING_TRIAL_ISLE_HALL", "GLEAMING_TRIAL_ISLE_ROOM"
Run.GROUP, Run.LOBBY_MAP, Run.HALL_MAP, Run.ROOM_MAP = 1, 101, 102, 103
Run.TEMPLATES = { [Run.HALL] = "BATTLE_TOWER_HALLWAY", [Run.ROOM] = "BATTLE_TOWER_BATTLE_ROOM" }
-- The templates' size in blocks (Crystal's), for the maps as registered.
Run.SIZE = { [Run.HALL] = { 11, 2 }, [Run.ROOM] = { 4, 4 } }

-- The verb every scene's script row names; its first argument says which.
Run.VERB = "gleaming_frontier:run"
Run.KEY = "gleaming_frontier:run"
Run.TAG = "gleaming_frontier:run"

-- Where people stand and the player lands (map cells).
Run.AT = {
  receptionist = { 7, 6 }, nurse = { 3, 6 }, clerk = { 12, 6 },
  lobbyLanding = { 7, 7 },
  hallClerk = { 12, 1 }, hallLanding = { 11, 2 },
  roomLanding = { 4, 6 }, opponent = { 4, 2 }, door = { 4, 0 },
  balls = { { 2, 3 }, { 4, 3 }, { 6, 3 } },
}
-- Every door of the hallway's top row (the block draws one every other
-- cell); R.DOOR_X are the ones that open.
Run.DOOR_CELLS = { 1, 3, 5, 7, 9, 13, 15, 17, 19, 21 }
-- The room's people: the opponent first, then the three balls, hidden by
-- the mod's event flags (past Crystal's 2048 and the other mods': Moveset
-- 4096 on, Rockets 4200 on, Rivals 4600 on).
Run.FIRST_FLAG = 4800
-- Script object numbers: the map's first object is 2 (0 is the player).
Run.OPPONENT = 2
Run.SPRITES = { nurse = "SPRITE_NURSE", ball = "SPRITE_POKE_BALL", receptionist = "SPRITE_RECEPTIONIST",
  fallback = "SPRITE_COOLTRAINER_M", vendor = "SPRITE_CLERK" }
-- The lobby's records sign: the counter left of the receptionist, where
-- Crystal's Battle Tower has its rules sign (read from any side).
Run.RECORDS_AT = { 6, 6 }
Run.BG_READ = 0
-- Crystal's numbers: object movements, warpfacing's directions, the walk's
-- movement bytes (step down 0x0c, up 0x0d; end 0x47), the battle type.
Run.STANDING_DOWN = 6
Run.DOWN, Run.UP = 0, 1
Run.STEP_DOWN, Run.STEP_UP, Run.STEP_END = 0x0c, 0x0d, 0x47
Run.BATTLETYPE_CANLOSE = 1
-- Frames: the room as it is before anyone walks in; the most the scene
-- waits for a warp's fade-in.
Run.BEAT, Run.ARRIVAL_MAX = 24, 240
Run.WALK_IN, Run.WALK_OUT = Run.KEY .. ":walkIn", Run.KEY .. ":walkOut"
-- The kinds whose room has someone in it, who walks in.
Run.PEOPLE = { trainer = true, boss = true, heal = true, vendor = true, hard = true, trainee = true }
-- The rooms with a battle, and the points' kind of each.
Run.BATTLES = { trainer = "trainer", wild = "wild", boss = "boss", hard = "hard", strong = "strong" }

local function key(what) return Run.KEY .. ":" .. what end
Run.key = key

function Run.fill(text, values)
  return (text:gsub("{(%u[%u%d]*)}", function(k)
    local v = values and values[k]
    if v == nil then return nil end
    return tostring(v)
  end))
end

function Run.isRun(mapId) return mapId == Run.HALL or mapId == Run.ROOM end
function Run.isInside(mapId) return mapId == Run.LOBBY or Run.isRun(mapId) end

-- ------------------------------------------------------------ the maps

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end

local function blank(id, number)
  local size = Run.SIZE[id]
  local def = {
    id = id, generation = 2, group = Run.GROUP, map = number, source = "gleaming_frontier",
    tileset = "TILESET_BATTLE_TOWER_INSIDE", tilesetId = 22, width = size[1], height = size[2],
    borderBlock = 0, blocks = {}, environment = "INDOOR", environmentId = 4, palette = "PALETTE_DAY",
    music = 99, landmark = 27, phoneService = true,
    warps = {}, coordEvents = {}, bgEvents = {}, callbacks = {}, connections = {}, sceneScripts = {},
    objects = {},
  }
  for i = 1, size[1] * size[2] do def.blocks[i] = 1 end
  return def
end

function Run.records()
  return { blank(Run.HALL, Run.HALL_MAP), blank(Run.ROOM, Run.ROOM_MAP) }
end

local function person(index, sprite, x, y, script, tag, flag)
  return {
    index = index, type = 0, sprite = sprite, movement = Run.STANDING_DOWN, x = x, y = y,
    radius = { x = 0, y = 0 }, hours = { -1, -1 }, palette = 0, sight = 0,
    eventFlag = flag or 65535, scriptKey = script, gleamingFrontier = tag,
  }
end
Run.person = person

local function nextIndex(def)
  local n = 0
  for _, o in ipairs(def.objects or {}) do
    if (o.index or 0) > n then n = o.index end
  end
  return n + 1
end
Run.nextIndex = nextIndex

-- An object of the mod's on `def`, once (by its tag).
local function ensure(def, tag, build)
  def.objects = def.objects or {}
  for _, o in ipairs(def.objects) do
    if o.gleamingFrontier == tag then return o end
  end
  local o = build(nextIndex(def))
  o.gleamingFrontier = tag
  table.insert(def.objects, o)
  return o
end
Run.ensure = ensure

-- The hallway and the room from Crystal's: their blocks, tileset and song.
function Run.fillMaps(maps)
  local done = 0
  for id, from in pairs(Run.TEMPLATES) do
    local def, tpl = maps[id], maps[from]
    if type(def) == "table" and type(tpl) == "table" and not def.filled then
      def.width, def.height = tpl.width, tpl.height
      def.blocks = copy(tpl.blocks)
      def.tileset, def.tilesetId, def.borderBlock = tpl.tileset, tpl.tilesetId, tpl.borderBlock
      for _, k in ipairs({ "music", "palette", "environment", "environmentId" }) do
        if tpl[k] ~= nil then def[k] = tpl[k] end
      end
      def.filled = true
    end
    if type(def) == "table" and def.filled then done = done + 1 end
  end
  return done
end

local function talk(what)
  return {
    { op = "faceplayer" }, { op = "opentext" },
    { op = "modcommand", verb = Run.VERB, args = { what } },
    { op = "closetext" }, { op = "end" },
  }
end

local function read(what, x)
  return {
    { op = "opentext" },
    { op = "modcommand", verb = Run.VERB, args = { what, x } },
    { op = "closetext" }, { op = "end" },
  }
end

function Run.scripts()
  local s = {}
  s[key("receptionist")] = talk("receptionist")
  s[key("hallClerk")] = talk("hallClerk")
  s[key("records")] = read("records")
  for _, x in ipairs(Run.DOOR_CELLS) do s[key("door:" .. x)] = read("door", x) end
  return s
end

-- The people and the doors, once; `clerkScript` is the BP clerk's.
function Run.apply(data, clerkScript, clerkSprite)
  local maps = data and data.gen2Maps
  if type(maps) ~= "table" then return false end
  data.gen2Scripts = data.gen2Scripts or {}
  for k, rows in pairs(Run.scripts()) do data.gen2Scripts[k] = rows end
  Run.fillMaps(maps)
  local A = Run.AT
  local lobby = maps[Run.LOBBY]
  -- The island's name on the hallway and the room too (src/Isle.lua's).
  for _, id in ipairs({ Run.HALL, Run.ROOM }) do
    if type(lobby) == "table" and type(maps[id]) == "table" and lobby.landmark then
      maps[id].landmark = lobby.landmark
    end
  end
  if type(lobby) == "table" then
    ensure(lobby, Run.TAG .. ":receptionist", function(i)
      return person(i, Run.SPRITES.receptionist, A.receptionist[1], A.receptionist[2], key("receptionist"))
    end)
    lobby.bgEvents = lobby.bgEvents or {}
    local signed = false
    for _, b in ipairs(lobby.bgEvents) do if b.scriptKey == key("records") then signed = true end end
    if not signed then
      lobby.bgEvents[#lobby.bgEvents + 1] = { kind = Run.BG_READ, x = Run.RECORDS_AT[1], y = Run.RECORDS_AT[2],
        scriptKey = key("records") }
    end
    if clerkScript and clerkSprite then
      ensure(lobby, Run.TAG .. ":clerk", function(i)
        return person(i, clerkSprite, A.clerk[1], A.clerk[2], clerkScript)
      end)
    end
  end
  local hall = maps[Run.HALL]
  if type(hall) == "table" then
    ensure(hall, Run.TAG .. ":hallClerk", function(i)
      return person(i, Run.SPRITES.receptionist, A.hallClerk[1], A.hallClerk[2], key("hallClerk"))
    end)
    hall.bgEvents = hall.bgEvents or {}
    for _, x in ipairs(Run.DOOR_CELLS) do
      local have = false
      for _, b in ipairs(hall.bgEvents) do if b.x == x and b.y == 0 then have = true end end
      if not have then
        hall.bgEvents[#hall.bgEvents + 1] = { kind = 1, x = x, y = 0, scriptKey = key("door:" .. x) }
      end
    end
  end
  local room = maps[Run.ROOM]
  if type(room) == "table" then
    -- The opponent first (object 2), hidden until a room shows him.
    ensure(room, Run.TAG .. ":opponent", function(i)
      return person(i, Run.SPRITES.nurse, A.opponent[1], A.opponent[2], nil, nil, Run.FIRST_FLAG)
    end)
    for n, at in ipairs(A.balls) do
      ensure(room, Run.TAG .. ":ball" .. n, function(i)
        return person(i, Run.SPRITES.ball, at[1], at[2], nil, nil, Run.FIRST_FLAG + n)
      end)
    end
  end
  return true
end

-- ------------------------------------------------------------ the scenes

local function show(vm, text, values)
  vm:showRaw(Run.fill(text, values))
end

local function yesNo(env, vm, text, values)
  return env.ask(vm, Run.fill(text, values))
end

-- After the warp nothing is said until the map is on screen.
local function warp(run, env, mapId, at, facing)
  local def = env.maps()[mapId]
  run("closetext", {})
  run("warpfacing", { facing = facing or Run.UP, group = def.group, map = def.map, x = at[1], y = at[2] })
  if env.arrive then env.arrive() end
end
Run.warp = warp

function Run.canFight(party)
  for _, mon in ipairs(party or {}) do
    if type(mon) == "table" and not mon.isEgg and (mon.hp == nil or mon.hp > 0) then return true end
  end
  return false
end

function Run.doorsText(state)
  local doors = state.doors or {}
  if #doors == 1 then return L.doors1 end
  return Run.fill(L.doors3, { D1 = R.LABELS[doors[1]], D2 = R.LABELS[doors[2]], D3 = R.LABELS[doors[3]] })
end

function Run.hallIntro(vm, state)
  show(vm, Run.fill(L.floor, { N = state.floor }) .. "\f" .. Run.doorsText(state))
end

-- The run over, back in the lobby healed, the line of how far it went.
local function backToLobby(vm, run, env, how)
  local store = env.store()
  local s = R.finish(store, how)
  env.heal()
  warp(run, env, Run.LOBBY, Run.AT.lobbyLanding, Run.UP)
  local last = s.last or { floor = s.floor, bp = s.bp }
  if how == "won" then show(vm, L.won) else show(vm, L.over, { N = last.floor }) end
  show(vm, L.overBp, { BP = last.bp or 0 })
  return how
end
Run.backToLobby = backToLobby

function Run.receptionistScene(vm, run, env)
  local store = env.store()
  local kept = R.state(store).prize
  if kept then
    show(vm, L.prizeHere)
    Run.givePrize(vm, env, kept)
    return "prize"
  end
  show(vm, L.hello)
  if not yesNo(env, vm, L.ask) then show(vm, L.helloNo) return "no" end
  if not Run.canFight(env.party()) then show(vm, L.noMon) return "no" end
  local bag = yesNo(env, vm, L.askBag)
  show(vm, bag and L.bagYes or L.bagNo)
  env.heal()
  local s = R.start(store, bag, env.seed())
  show(vm, L.go)
  warp(run, env, Run.HALL, Run.AT.hallLanding, Run.UP)
  Run.hallIntro(vm, s)
  return "started"
end

function Run.hallClerkScene(vm, run, env)
  local store = env.store()
  if not R.active(store) then
    -- A hallway with no run (nothing should leave one): the way out.
    warp(run, env, Run.LOBBY, Run.AT.lobbyLanding, Run.UP)
    return "out"
  end
  local s = R.state(store)
  Run.hallIntro(vm, s)
  show(vm, L.save)
  if not yesNo(env, vm, L.quit) then show(vm, L.stay) return "stay" end
  show(vm, L.quitKeep)
  return backToLobby(vm, run, env, "quit")
end

-- The floor's boss, from the seed (or the debug tab's pick).
function Run.bossOf(env, state)
  local list = Bosses.list(state.floor, env.hasKris and env.hasKris(), env.rivalLooks and env.rivalLooks())
  for _, boss in ipairs(list) do
    if state.debugBoss and boss.key == state.debugBoss then return boss end
  end
  local i = R.bossPick(state.seed, state.floor, #list)
  return i and list[i] or nil
end

-- What the room holds, rolled from the seed before the player walks in.
-- A ??? door's room is rolled once more: its kind is what it holds.
function Run.roomPlan(env, state, kind, door)
  local floor, seed = state.floor, state.seed
  local mystery = kind == "mystery"
  if mystery then kind = state.debugMystery or R.mysteryPick(seed, floor, door) end
  local plan = { kind = kind, floor = floor, mystery = mystery }
  if kind == "boss" then
    plan.boss = Run.bossOf(env, state)
    plan.sprite = plan.boss and plan.boss.sprite
    plan.palette = plan.boss and plan.boss.palette
    plan.who = plan.boss and plan.boss.who
  elseif kind == "trainer" or kind == "hard" then
    local roster = env.roster()
    local n = roster and #roster.trainers or 0
    if n > 0 then
      plan.index = R.trainerPick(seed, floor, n)
      plan.trainer = roster.trainers[plan.index + 1]
      plan.sprite = (roster.classSprites or {})[plan.trainer.classId]
    end
  elseif kind == "wild" or kind == "strong" then
    plan.pick = R.wildPick(env.wildPool(), seed, floor)
  elseif kind == "item" then
    plan.items = R.itemChoices(seed, floor)
  end
  return plan
end

-- The room's people for a room of `kind`: the balls shown or hidden by
-- their flags, the opponent dressed and hidden (he walks in).
function Run.dressRoom(env, plan)
  local def = env.maps()[Run.ROOM]
  env.setFlag(Run.FIRST_FLAG, true)
  for i = 1, 3 do env.setFlag(Run.FIRST_FLAG + i, plan.kind ~= "item") end
  local opp
  for _, o in ipairs(def and def.objects or {}) do
    if o.gleamingFrontier == Run.TAG .. ":opponent" then opp = o end
  end
  if opp then
    local name = plan.sprite or Run.SPRITES.fallback
    if plan.kind == "heal" or plan.kind == "trainee" then name = Run.SPRITES.nurse end
    if plan.kind == "vendor" then name = env.vendorSprite and env.vendorSprite() or Run.SPRITES.vendor end
    if env.hasSprite and not env.hasSprite(name) then name = Run.SPRITES.fallback end
    opp.sprite = name
    -- Cap in blue, Laser in purple (gleaming_rivals paints objects that
    -- carry gleamingRivalsWho); everyone else as Crystal has them.
    opp.palette = plan.palette or 0
    opp.gleamingRivalsWho = plan.who
    opp.x, opp.y = Run.AT.opponent[1], Run.AT.opponent[2]
  end
end

-- The steps from the door down to the mark (or back up).
function Run.walkBytes(step)
  local out = {}
  for i = 1, Run.AT.opponent[2] - Run.AT.door[2] do out[i] = step end
  out[#out + 1] = Run.STEP_END
  return out
end

function Run.walkIn(vm, run, env, plan)
  if not Run.PEOPLE[plan.kind] then return end
  local obj = Run.OPPONENT
  env.moveTo(obj, Run.AT.door)
  run("appear", { object = obj })
  env.setMovement(vm, Run.WALK_IN, Run.walkBytes(Run.STEP_DOWN))
  run("applymovement", { object = obj, movement = Run.WALK_IN })
  env.moveTo(obj, Run.AT.opponent)
end

function Run.walkOut(vm, run, env, plan)
  if not Run.PEOPLE[plan.kind] then return end
  local obj = Run.OPPONENT
  env.setMovement(vm, Run.WALK_OUT, Run.walkBytes(Run.STEP_UP))
  run("applymovement", { object = obj, movement = Run.WALK_OUT })
  run("disappear", { object = obj })
  env.moveTo(obj, Run.AT.opponent)
end

function Run.doorScene(vm, run, env, x)
  local store = env.store()
  if not R.active(store) then show(vm, L.shut) return "shut" end
  local s = R.state(store)
  local index, kind = R.doorAt(s, x)
  if not index then show(vm, L.shut) return "shut" end
  if not yesNo(env, vm, L.door, { KIND = R.LABELS[kind] }) then return "stay" end
  R.enter(store, index)
  local plan = Run.roomPlan(env, s, kind, index)
  Run.dressRoom(env, plan)
  warp(run, env, Run.ROOM, Run.AT.roomLanding, Run.UP)
  return Run.roomScene(vm, run, env, plan)
end

function Run.roomScene(vm, run, env, plan)
  local store = env.store()
  local s = R.state(store)
  local result
  env.wait(vm, Run.BEAT)
  Run.walkIn(vm, run, env, plan)
  if plan.kind == "heal" then
    show(vm, L.heal)
    env.heal()
    show(vm, L.healed)
    result = "cleared"
  elseif plan.kind == "item" then
    local labels = {}
    for i, id in ipairs(plan.items) do labels[i] = env.itemName(id) end
    local choice = env.menu(vm, L.balls, labels)
    if choice < 1 or choice > #plan.items then choice = 1 end
    local id = plan.items[choice]
    if env.giveItem(id) then
      show(vm, L.got, { PLAYER = env.playerName(), ITEM = labels[choice] })
    else
      show(vm, L.full)
    end
    result = "cleared"
  elseif plan.kind == "vendor" then
    Run.vendor(vm, env)
    result = "cleared"
  elseif plan.kind == "trainee" then
    Run.trainee(vm, env)
    result = "cleared"
  elseif plan.kind == "empty" then
    show(vm, L.empty)
    result = "cleared"
  else
    local outcome = Run.battle(vm, run, env, plan, s)
    if outcome == "aborted" then return "aborted" end
    result = R.outcome(outcome)
  end
  if result == "lose" then
    if plan.kind == "wild" or plan.kind == "strong" then show(vm, L.lost) end
    return backToLobby(vm, run, env, "lost")
  end
  if result == "win" then
    Run.walkOut(vm, run, env, plan)
    local points = R.points(Run.BATTLES[plan.kind] or plan.kind, s.floor, s.bag)
    env.pay(points)
    R.earned(store, points)
    show(vm, L.bp, { PLAYER = env.playerName(), BP = points })
  end
  if R.cleared(store) == "won" then
    local last = s.last or {}
    env.heal()
    warp(run, env, Run.LOBBY, Run.AT.lobbyLanding, Run.UP)
    show(vm, L.won)
    show(vm, L.overBp, { BP = last.bp or 0 })
    Run.prize(vm, env, s)
    return "won"
  end
  warp(run, env, Run.HALL, Run.AT.hallLanding, Run.UP)
  Run.hallIntro(vm, s)
  return result
end

-- The room's battle; the engine's outcome ("win", "lose", "run"...).
function Run.battle(vm, _run, env, plan, s)
  local ref = R.reference(env.party())
  local floor = s.floor
  if plan.kind == "wild" or plan.kind == "strong" then
    if not plan.pick then return "win" end
    local strong = plan.kind == "strong"
    show(vm, strong and L.strong or L.wild)
    local level = strong and R.strongLevel(ref, floor) or R.wildLevel(ref, floor)
    return env.wildBattle(vm, env.evolve(plan.pick.species, level), level)
  end
  if plan.kind == "boss" then
    if not plan.boss then return "win" end
    show(vm, L.boss)
    local hello, beaten = Bosses.lines(plan.boss.key)
    local names = { PLAYER = env.playerName() }
    if hello then show(vm, hello, names) end
    return env.bossBattle(vm, plan.boss, R.bossLevel(ref, floor), beaten and Run.fill(beaten, names))
  end
  if not plan.trainer then return "win" end
  if plan.kind == "hard" then
    show(vm, L.hard)
    return env.trainerBattle(vm, plan, R.trainerLevel(ref, floor), R.hardSize(floor), R.hardStatExp(floor))
  end
  return env.trainerBattle(vm, plan, R.trainerLevel(ref, floor), R.partySize(floor), R.statExp(floor))
end

-- ------------------------------------------------------------ ??? rooms

-- The vendor: R.VENDOR in the BP shop's own screen.
function Run.vendor(vm, env)
  show(vm, L.vendor)
  env.vendorShop(vm, R.VENDOR)
  show(vm, L.vendorBye)
end

-- The trainee nurse: one Pokemon of the player's choosing, healed.
function Run.trainee(vm, env)
  show(vm, L.trainee)
  local mon = env.pickMon(vm)
  if not mon then show(vm, L.traineeNo) return false end
  env.healOne(mon)
  show(vm, L.traineeDone, { MON = env.monName(mon) })
  return true
end

-- ------------------------------------------------------------ the prize

-- The tenth floor's prize, picked in the lobby.
function Run.prize(vm, env, s)
  local choices = R.prizeChoices(s.seed, env.caught)
  local labels = {}
  for i, sp in ipairs(choices) do labels[i] = env.speciesName(sp) end
  local choice = env.menu(vm, L.prize, labels)
  if choice < 1 or choice > #choices then choice = 1 end
  return Run.givePrize(vm, env, choices[choice])
end

-- `species` to the party, else the PC, else kept by the receptionist (the
-- save's `prize`) until there is room.
function Run.givePrize(vm, env, species)
  local s = R.state(env.store())
  local name = env.speciesName(species)
  local where = env.givePrize(vm, species, R.PRIZE_LEVEL)
  if where == "party" or where == "box" then
    s.prize = nil
    show(vm, L.prizeGot, { PLAYER = env.playerName(), MON = name })
    if where == "box" then show(vm, L.prizeBox, { MON = name }) end
    return where
  end
  s.prize = species
  show(vm, L.prizeKeep, { MON = name })
  return "kept"
end

-- ------------------------------------------------------------ the sign

function Run.recordsScene(vm, env)
  local s = R.state(env.store())
  show(vm, L.records, { BEST = s.best, RUNS = s.runs, WINS = s.wins, NOBAG = s.noBag, MOSTBP = s.mostBp })
  return "records"
end

-- One scene by name, as the script row names it.
function Run.scene(what, vm, run, env, x)
  if what == "receptionist" then return Run.receptionistScene(vm, run, env) end
  if what == "hallClerk" then return Run.hallClerkScene(vm, run, env) end
  if what == "door" then return Run.doorScene(vm, run, env, tonumber(x)) end
  if what == "records" then return Run.recordsScene(vm, env) end
  return nil
end

return Run
