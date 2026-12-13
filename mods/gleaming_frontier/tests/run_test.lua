-- Gleaming Frontier PR 4 (docs/dev/frontier-plan.md): Trial Isle's run
-- (src/Rules.lua, src/Run.lua, src/Lines.lua).  Pure Lua, no ROM: the rules,
-- the maps' people and the scenes on stand-ins of the VM and the game.  The
-- real run (the warps, the walks, the battles) is the driver's
-- (tests/drivers/run.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Run = require("mods.gleaming_frontier.src.Run")
local R = Run.R
local L = Run.L

-- ------------------------------------------------------------ the rules
do
  -- The same seed rolls the same doors.
  for floor = 1, R.FLOORS do
    local a, b = R.rollDoors(1234, floor), R.rollDoors(1234, floor)
    T.eq(table.concat(a, ","), table.concat(b, ","), "floor " .. floor .. ": the seed's doors")
    if R.BOSS_FLOORS[floor] then
      T.eq(#a, 1, "floor " .. floor .. ": one door")
      T.eq(a[1], "boss", "floor " .. floor .. ": the boss")
    else
      T.eq(#a, 3, "floor " .. floor .. ": three doors")
      T.check(R.count(a, "heal") < 3, "floor " .. floor .. ": never three heals")
    end
  end
  for seed = 1, 200 do
    T.check(R.count(R.rollDoors(seed, 4), "heal") >= 1, "a heal before the first boss")
    T.check(R.count(R.rollDoors(seed, 9), "heal") >= 1, "and before the second")
    for floor = 1, 9 do
      for _, kind in ipairs(R.rollDoors(seed, floor)) do
        T.check(kind ~= "mystery", "no ??? door before pull request 5")
      end
    end
  end
  local st = { doors = { "trainer", "wild", "item" } }
  T.eq(select(2, R.doorAt(st, 5)), "trainer", "left door")
  T.eq(select(2, R.doorAt(st, 9)), "wild", "middle door")
  T.eq(select(2, R.doorAt(st, 13)), "item", "right door")
  T.eq(R.doorAt(st, 7), nil, "a shut door")
  T.eq(select(2, R.doorAt({ doors = { "boss" } }, 9)), "boss", "the boss's door is the middle")
  T.eq(R.doorAt({ doors = { "boss" } }, 5), nil, "the others are shut on a boss floor")

  T.eq(R.reference({ { level = 30 }, { level = 10 }, { level = 20 }, { level = 50, isEgg = true } }), 20,
    "the reference: the three highest, eggs out")
  T.eq(R.trainerLevel(20, 1), 16, "a trainer on floor 1")
  T.eq(R.wildLevel(20, 4), 19, "a wild Pokemon on floor 4")
  T.eq(R.bossLevel(20, 5), 22, "the floor 5 boss")
  T.eq(R.bossLevel(20, 10), 25, "the floor 10 boss")
  T.eq(R.trainerLevel(1, 1), R.MIN_LEVEL, "never below the least level")
  T.eq(R.bossLevel(99, 10), 100, "never past 100")
  T.eq(R.partySize(1), 3, "three on the low floors")
  T.eq(R.partySize(6), 4, "four from floor 6")
  T.eq(R.bossSize(5), 4, "the first boss one more")
  T.eq(R.bossSize(10), 5, "the second one more")
  T.eq(R.statExp(10), 65535, "the top floor's stat experience")
  T.eq(R.levelGroup(5), 1, "level 5: the first level group")
  T.eq(R.levelGroup(55), 6, "level 55: the sixth")
  T.eq(R.levelGroup(100), 10, "level 100: the last")

  T.eq(R.points("trainer", 1, true), 2, "a trainer pays 2 with the bag")
  T.eq(R.points("trainer", 1, false), 4, "4 without")
  T.eq(R.points("wild", 1, true), 1, "a wild Pokemon 1")
  T.eq(R.points("boss", 5, true), 5, "the first boss 5")
  T.eq(R.points("boss", 10, false), 20, "the second 20 without the bag")
  T.eq(R.outcome("win"), "win", "a win")
  T.eq(R.outcome("caught"), "win", "a catch pays")
  T.eq(R.outcome("run"), "cleared", "running clears the room")
  T.eq(R.outcome(nil), "lose", "nothing is a loss")

  local pool = R.wildPool({
    grass = { A = { slots = { DAY = { { species = "PIDGEY", level = 5 }, { species = "MEWTWO", level = 70 } },
      NITE = { { species = "PIDGEY", level = 3 } } } } },
    water = { B = { { species = "TENTACOOL", level = 20 } } },
  })
  T.eq(#pool, 2, "the pool: no legendary")
  T.eq(pool[1].species, "PIDGEY", "sorted")
  T.eq(pool[1].level, 3, "the lowest level met")
  T.eq(pool[2].species, "TENTACOOL", "the water's too")

  local rows = { { species = "A", item = "X" }, { species = "B", item = "X" }, { species = "A" }, { species = "C" },
    { species = "D" } }
  local picks = R.setPicks(rows, 7, 3, 3)
  T.eq(#picks, 3, "three sets")
  local sp, it = {}, {}
  for _, i in ipairs(picks) do
    T.check(not sp[rows[i].species], "no two of one species")
    sp[rows[i].species] = true
    if rows[i].item then
      T.check(not it[rows[i].item], "no two of one item")
      it[rows[i].item] = true
    end
  end
  local items = R.itemChoices(5, 2)
  T.eq(#items, 3, "three balls")
  T.check(items[1] ~= items[2] and items[2] ~= items[3] and items[1] ~= items[3], "three items, distinct")

  T.check(R.itemRefused("ESCAPE_ROPE", false, true), "no Escape Rope in the tower")
  T.check(R.itemRefused("POTION", true, false), "no bag in a run without it")
  T.check(not R.itemRefused("POTION", true, true), "the bag in a run with it")
  T.check(not R.itemRefused("POTION", false, false), "the bag in the lobby")

  -- The state: start, rooms, the end.
  local store = {}
  local s = R.start(store, false, 99)
  T.check(R.active(store), "a run")
  T.eq(s.floor, 1, "on floor 1")
  T.eq(s.runs, 1, "one run")
  R.enter(store, 1)
  T.eq(s.room.door, 1, "in a room")
  R.earned(store, 4)
  T.eq(R.cleared(store), "next", "the next floor")
  T.eq(s.floor, 2, "floor 2")
  T.eq(s.best, 2, "the best floor")
  for _ = 2, 9 do R.cleared(store) end
  T.eq(s.floor, 10, "floor 10")
  T.eq(R.cleared(store), "won", "won on floor 10")
  T.check(not R.active(store), "the run is over")
  T.eq(s.wins, 1, "a win")
  T.eq(s.noBag, 1, "a win without the bag")
  T.eq(s.mostBp, 4, "the most BP")
  T.eq(s.last.how, "won", "how it ended")
end

-- ------------------------------------------------------------ the lines
do
  local function lines(text)
    for line in (text .. "\n"):gmatch("([^\n\f\v]*)[\n\f\v]") do
      -- The accented e is one glyph (two bytes).
      local glyphs = line:gsub("\195\169", "e"):gsub("{PLAYER}", "PLAYERNAME"):gsub("{ITEM}", "MAX ELIXER")
        :gsub("{KIND}", "TRAINER"):gsub("{D%d}", "TRAINER"):gsub("{BP}", "20"):gsub("{N}", "10")
      T.check(#glyphs <= 18, "18 glyphs a line: " .. line)
    end
  end
  for _, text in pairs(L) do lines(text) end
end

-- ------------------------------------------------------------ the maps
do
  local recs = Run.records()
  T.eq(#recs, 2, "two maps")
  for _, r in ipairs(recs) do
    T.eq(r.group, 1, r.id .. ": Olivine's group")
    T.check(r.map >= 102 and r.map <= 105, r.id .. ": its number")
    T.eq(#r.blocks, r.width * r.height, r.id .. ": a whole grid")
    T.eq(#r.warps, 0, r.id .. ": no warp")
  end
  local data = {
    gen2Maps = {
      GLEAMING_TRIAL_ISLE_LOBBY = { objects = { { index = 1, sprite = "SPRITE_NURSE", x = 3, y = 6 } } },
      BATTLE_TOWER_HALLWAY = { width = 11, height = 2, blocks = { 4 }, tileset = "T", tilesetId = 22, music = 99,
        warps = { { x = 5, y = 0 } }, objects = { { sprite = "SPRITE_RECEPTIONIST" } } },
      BATTLE_TOWER_BATTLE_ROOM = { width = 4, height = 4, blocks = { 32 }, tileset = "T", tilesetId = 22 },
    },
  }
  for _, r in ipairs(recs) do data.gen2Maps[r.id] = r end
  for _ = 1, 3 do Run.apply(data, "clerk", "SPRITE_CLERK") end
  local maps = data.gen2Maps
  local hall, room, lobby = maps[Run.HALL], maps[Run.ROOM], maps[Run.LOBBY]
  T.eq(hall.blocks[1], 4, "the hallway is Crystal's")
  T.eq(#hall.warps, 0, "without its warps")
  T.eq(#hall.objects, 1, "one receptionist, however often")
  T.eq(#hall.bgEvents, #Run.DOOR_CELLS, "a sign on every door")
  T.eq(room.blocks[1], 32, "the room is Crystal's")
  T.eq(#room.objects, 4, "the opponent and three balls")
  T.eq(room.objects[1].gleamingFrontier, Run.TAG .. ":opponent", "the opponent is object 2")
  T.eq(room.objects[1].eventFlag, Run.FIRST_FLAG, "hidden by the mod's flag")
  T.eq(#lobby.objects, 3, "the nurse, the receptionist and the clerk")
  local scripts = data.gen2Scripts
  for _, o in ipairs(lobby.objects) do
    if o.gleamingFrontier then T.check(o.scriptKey ~= nil, o.gleamingFrontier .. " talks") end
  end
  for _, b in ipairs(hall.bgEvents) do T.check(scripts[b.scriptKey] ~= nil, "door " .. b.x .. " reads") end
  T.check(scripts[Run.key("receptionist")] ~= nil, "the receptionist's script")
end

-- ------------------------------------------------------------ the scenes
local function stage(opts)
  opts = opts or {}
  local log, said, answers = {}, {}, opts.answers or {}
  local store = opts.store or {}
  local party = opts.party or { { level = 30, hp = 50 } }
  local maps = {
    [Run.LOBBY] = { group = 1, map = 101 }, [Run.HALL] = { group = 1, map = 102 },
    [Run.ROOM] = { group = 1, map = 103, objects = { { gleamingFrontier = Run.TAG .. ":opponent" } } },
  }
  local vm = { showRaw = function(_, text) said[#said + 1] = text end }
  local env = {
    store = function() return store end, maps = function() return maps end,
    party = function() return party end, playerName = function() return "GOLD" end,
    ask = function(_, text)
      said[#said + 1] = text
      local a = table.remove(answers, 1)
      return a == nil and true or a
    end,
    heal = function() log[#log + 1] = "heal" end, seed = function() return 4242 end,
    wait = function() end, arrive = function() end,
    setFlag = function(n, v) log[#log + 1] = "flag " .. n .. " " .. tostring(v) end,
    hasSprite = function() return true end, moveTo = function() end, setMovement = function() end,
    roster = function()
      return { trainers = { { classId = "LASS", name = "ANN" } }, classSprites = { LASS = "SPRITE_LASS" } }
    end,
    wildPool = function() return { { species = "PIDGEY", level = 3 } } end,
    evolve = function(sp) return sp end, itemName = function(id) return id end,
    giveItem = function(id) log[#log + 1] = "item " .. id return true end,
    pay = function(n) log[#log + 1] = "pay " .. n end,
    menu = function() return opts.ball or 2 end,
    trainerBattle = function(_, plan, level, size)
      log[#log + 1] = ("trainer %s L%d x%d"):format(plan.trainer.name, level, size)
      return opts.outcome or "win"
    end,
    wildBattle = function(_, sp, level)
      log[#log + 1] = ("wild %s L%d"):format(sp, level)
      return opts.outcome or "win"
    end,
  }
  local ops = {}
  local function run(op, row) ops[#ops + 1] = { op = op, row = row } end
  return { vm = vm, env = env, run = run, log = log, said = said, ops = ops, store = store }
end

local function warpsTo(st, map)
  local last
  for _, o in ipairs(st.ops) do if o.op == "warpfacing" then last = o.row.map end end
  return last == map
end

local function has(list, text)
  for _, v in ipairs(list) do if v == text then return true end end
  return false
end

do -- The receptionist starts a run without the bag and sends the player up.
  local st = stage({ answers = { true, false } })
  T.eq(Run.scene("receptionist", st.vm, st.run, st.env), "started", "a run starts")
  T.check(R.active(st.store), "the run is on")
  T.eq(st.store.run.bag, false, "without the bag")
  T.check(has(st.log, "heal"), "the team healed")
  T.check(warpsTo(st, 102), "up to the hallway")
end

do -- No to the question: nothing starts.
  local st = stage({ answers = { false } })
  Run.scene("receptionist", st.vm, st.run, st.env)
  T.check(not R.active(st.store), "no run")
  T.eq(#st.ops, 0, "no warp")
end

do -- A team that can't battle.
  local st = stage({ answers = { true }, party = { { level = 10, hp = 0 } } })
  Run.scene("receptionist", st.vm, st.run, st.env)
  T.check(not R.active(st.store), "no run with a fainted team")
end

local function started(bag)
  local store = {}
  R.start(store, bag, 4242)
  return store
end

do -- A trainer's room won: the BP, the next floor.
  local store = started(true)
  store.run.doors = { "trainer", "wild", "item" }
  local st = stage({ store = store })
  local result = Run.scene("door", st.vm, st.run, st.env, 5)
  T.eq(result, "win", "the room won")
  T.check(has(st.log, "trainer ANN L26 x3"), "the trainer at the floor's level, three Pokemon")
  T.check(has(st.log, "pay 2"), "2 BP with the bag")
  T.eq(store.run.floor, 2, "on floor 2")
  T.eq(store.run.bp, 2, "the run's BP")
  T.check(warpsTo(st, 102), "back in the hallway")
  local appear = false
  for _, o in ipairs(st.ops) do if o.op == "appear" and o.row.object == Run.OPPONENT then appear = true end end
  T.check(appear, "the trainer walks in")
end

do -- A wild room without the bag: double.
  local store = started(false)
  store.run.doors = { "trainer", "wild", "item" }
  local st = stage({ store = store })
  Run.scene("door", st.vm, st.run, st.env, 9)
  T.check(has(st.log, "wild PIDGEY L27"), "the wild Pokemon at the floor's level")
  T.check(has(st.log, "pay 2"), "double without the bag")
end

do -- The item room: the ball picked, no points.
  local store = started(true)
  store.run.doors = { "trainer", "wild", "item" }
  local st = stage({ store = store, ball = 3 })
  Run.scene("door", st.vm, st.run, st.env, 13)
  local items = R.itemChoices(4242, 1)
  T.check(has(st.log, "item " .. items[3]), "the third ball's item")
  T.check(has(st.log, "flag " .. (Run.FIRST_FLAG + 1) .. " false"), "the balls shown")
  T.eq(store.run.bp, 0, "no points")
  T.eq(store.run.floor, 2, "on to floor 2")
end

do -- The heal room.
  local store = started(true)
  store.run.doors = { "heal", "wild", "item" }
  local st = stage({ store = store })
  Run.scene("door", st.vm, st.run, st.env, 5)
  T.check(has(st.log, "heal"), "healed")
  T.check(has(st.log, "flag " .. (Run.FIRST_FLAG + 1) .. " true"), "no balls")
end

do -- Lost: the lobby, the run over.
  local store = started(true)
  store.run.doors = { "trainer", "wild", "item" }
  local st = stage({ store = store, outcome = "lose" })
  T.eq(Run.scene("door", st.vm, st.run, st.env, 5), "lost", "the run lost")
  T.check(not R.active(store), "over")
  T.eq(store.run.last.how, "lost", "how")
  T.check(warpsTo(st, 101), "back in the lobby")
end

do -- A boss floor: the middle door, a bigger team.
  local store = started(true)
  store.run.floor, store.run.doors = 5, { "boss" }
  local st = stage({ store = store })
  T.eq(Run.scene("door", st.vm, st.run, st.env, 5), "shut", "only the middle opens")
  Run.scene("door", st.vm, st.run, st.env, 9)
  T.check(has(st.log, "trainer ANN L32 x4"), "the boss: two levels up, four Pokemon")
  T.check(has(st.log, "pay 5"), "5 BP")
end

do -- Floor 10 won: the lobby, the win.
  local store = started(true)
  store.run.floor, store.run.doors = 10, { "boss" }
  local st = stage({ store = store })
  T.eq(Run.scene("door", st.vm, st.run, st.env, 9), "won", "the tower won")
  T.check(not R.active(store), "over")
  T.eq(store.run.wins, 1, "a win")
  T.check(warpsTo(st, 101), "down to the lobby")
  T.check(has(st.said, L.won), "the receptionist's congratulations")
end

do -- The hallway's receptionist: stay, or quit and keep the BP.
  local store = started(true)
  local st = stage({ store = store, answers = { false } })
  T.eq(Run.scene("hallClerk", st.vm, st.run, st.env), "stay", "stay")
  T.check(R.active(store), "the run goes on")
  st = stage({ store = store, answers = { true } })
  T.eq(Run.scene("hallClerk", st.vm, st.run, st.env), "quit", "quit")
  T.check(not R.active(store), "the run is over")
  T.check(warpsTo(st, 101), "the lobby")
end

do -- A door with no run.
  local st = stage()
  T.eq(Run.scene("door", st.vm, st.run, st.env, 5), "shut", "no run, no door")
end

T.finish("gleaming_frontier run")
