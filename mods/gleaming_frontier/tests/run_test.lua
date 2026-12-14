-- Gleaming Frontier PRs 4 and 5 (docs/dev/frontier-plan.md): Trial Isle's
-- run (src/Rules.lua, src/Run.lua, src/Lines.lua, src/Bosses.lua).  Pure Lua, no ROM: the rules,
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
  local mysteries, doors = 0, 0
  for seed = 1, 200 do
    T.check(R.count(R.rollDoors(seed, 4), "heal") >= 1, "a heal before the first boss")
    T.check(R.count(R.rollDoors(seed, 9), "heal") >= 1, "and before the second")
    for floor = 1, 9 do
      for _, kind in ipairs(R.rollDoors(seed, floor)) do
        doors = doors + 1
        if kind == "mystery" then mysteries = mysteries + 1 end
      end
    end
  end
  T.check(mysteries > doors * 0.05 and mysteries < doors * 0.15, "??? doors about one in ten")
  local inside = {}
  for seed = 1, 400 do
    local k = R.mysteryPick(seed, 3, 2)
    inside[k] = (inside[k] or 0) + 1
    T.eq(k, R.mysteryPick(seed, 3, 2), "the same ??? room again")
  end
  for _, w in ipairs(R.MYSTERY) do T.check((inside[w[1]] or 0) > 0, "a ??? room can hold " .. w[1]) end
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
  T.eq(R.hardSize(1), 4, "a ??? trainer one more")
  T.eq(R.hardSize(6), 5, "five from floor 6")
  T.eq(R.hardStatExp(1), R.statExp(4), "trained as three floors up")
  T.eq(R.strongLevel(20, 4), 24, "a strong wild Pokemon five levels up")
  local sh = R.shiftLevels({ 73, 73, 74, 76 }, 32)
  T.eq(table.concat(sh, ","), "29,29,30,32", "the ace at the target, the rest moved as much")
  sh = R.shiftLevels({ 81, 73, 75 }, 90)
  T.eq(table.concat(sh, ","), "90,82,84", "the ace is the highest, not the last")
  T.eq(R.shiftLevels({ 5 }, 1)[1], R.MIN_LEVEL, "never below the least level")
  local all = function() return true end
  local none = function() return false end
  for seed = 1, 100 do
    local c = R.prizeChoices(seed, none)
    local starter = false
    for _, s in ipairs(R.STARTERS) do if c[3] == s then starter = true end end
    T.check(starter, "a starter third while the Pokedex lacks one")
    T.check(c[1] ~= c[2] and c[2] ~= c[3] and c[1] ~= c[3], "three different")
    c = R.prizeChoices(seed, all)
    T.eq(#c, 3, "three with every starter caught")
    T.check(c[1] ~= c[2] and c[2] ~= c[3] and c[1] ~= c[3], "still different")
  end
  local onlyTotodile = function(sp) return sp ~= "TOTODILE" end
  T.eq(R.prizeChoices(7, onlyTotodile)[3], "TOTODILE", "the one starter missing")
  T.eq(R.statExp(10), 65535, "the top floor's stat experience")
  T.eq(R.levelGroup(5), 1, "level 5: the first level group")
  T.eq(R.levelGroup(55), 6, "level 55: the sixth")
  T.eq(R.levelGroup(100), 10, "level 100: the last")

  T.eq(R.points("trainer", 1, true), 2, "a trainer pays 2 with the bag")
  T.eq(R.points("trainer", 1, false), 4, "4 without")
  T.eq(R.points("wild", 1, true), 1, "a wild Pokemon 1")
  T.eq(R.points("boss", 5, true), 5, "the first boss 5")
  T.eq(R.points("boss", 10, false), 20, "the second 20 without the bag")
  T.eq(R.points("hard", 1, true), 4, "a ??? trainer 4")
  T.eq(R.points("strong", 1, true), 2, "a strong wild Pokemon 2")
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
  T.eq(#lobby.bgEvents, 1, "the records sign, once")
  T.eq(lobby.bgEvents[1].x, Run.RECORDS_AT[1], "on the counter")
  T.check(scripts[lobby.bgEvents[1].scriptKey] ~= nil, "the sign reads")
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
    hasKris = function() return opts.kris == true end,
    bossBattle = function(_, boss, level, beaten)
      log[#log + 1] = ("boss %s L%d"):format(boss.key, level)
      log[#log + 1] = "beaten " .. tostring(beaten)
      return opts.outcome or "win"
    end,
    vendorSprite = function() return "SPRITE_CLERK" end,
    vendorShop = function(_, rows) log[#log + 1] = "vendor " .. #rows end,
    pickMon = function() return opts.pick end,
    healOne = function(mon) mon.hp = mon.maxHp log[#log + 1] = "healOne" end,
    monName = function() return "MON" end,
    speciesName = function(sp) return sp end,
    caught = function() return false end,
    givePrize = function(_, sp, level)
      log[#log + 1] = ("prize %s L%d"):format(sp, level)
      return opts.room or "party"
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
  local boss = Run.bossOf(st.env, store.run)
  Run.scene("door", st.vm, st.run, st.env, 9)
  T.check(boss.leader, "a leader on floor 5")
  T.check(has(st.log, ("boss %s L32"):format(boss.key)), "the boss: the ace two levels up")
  local _, beaten = Run.Bosses.lines(boss.key)
  T.check(has(st.log, "beaten " .. beaten), "their own line when beaten")
  local hello = Run.Bosses.lines(boss.key)
  T.check(has(st.said, hello), "and walking in")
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

do -- Floor 10's bosses; Kris only with gleaming_rivals; the prize.
  local seen, kris = {}, false
  for seed = 1, 300 do
    local b = Run.bossOf({ hasKris = function() return false end }, { floor = 10, seed = seed })
    seen[b.key] = true
    local k = Run.bossOf({ hasKris = function() return true end }, { floor = 10, seed = seed })
    if k.key == "KRIS" then kris = true end
  end
  for _, key in ipairs({ "WILL", "KOGA", "BRUNO", "KAREN", "LANCE", "RED", "SILVER" }) do
    T.check(seen[key], key .. " can wait on floor 10")
  end
  T.check(not seen.KRIS, "no Kris without gleaming_rivals")
  T.check(kris, "Kris with it")
  local looks = { CAP = { sprite = "SPRITE_COOLTRAINER_M", palette = 9, who = "cap" },
    LASER = { sprite = "SPRITE_ROCKER", palette = 12, who = "laser" } }
  local cl = {}
  for seed = 1, 300 do
    local b = Run.bossOf({ hasKris = function() return true end, rivalLooks = function() return looks end },
      { floor = 10, seed = seed })
    cl[b.key] = b
  end
  T.check(cl.CAP ~= nil and cl.LASER ~= nil, "Cap and Laser wait on floor 10 with gleaming_rivals")
  T.eq(cl.LASER and cl.LASER.who, "laser", "Laser in his purple")
  local plan = Run.roomPlan({ hasKris = function() return true end, rivalLooks = function() return looks end },
    { floor = 10, seed = 1, debugBoss = "CAP" }, "boss", 1)
  T.eq(plan.palette, 9, "Cap's blue goes on the opponent")
  T.check(not seen.CAP and not seen.LASER, "not without it")
  local store = started(true)
  store.run.floor, store.run.doors = 10, { "boss" }
  local st = stage({ store = store, ball = 2 })
  Run.scene("door", st.vm, st.run, st.env, 9)
  local c = R.prizeChoices(4242, function() return false end)
  T.check(has(st.log, "prize " .. c[2] .. " L10"), "the prize picked, at level 10")
  T.check(store.run.prize == nil, "given")
end

do -- No room for the prize: the receptionist keeps it, then gives it.
  local store = started(true)
  store.run.floor, store.run.doors = 10, { "boss" }
  local st = stage({ store = store, room = nil, ball = 1 })
  st.env.givePrize = function() return nil end
  Run.scene("door", st.vm, st.run, st.env, 9)
  local kept = store.run.prize
  T.check(kept ~= nil, "kept")
  st = stage({ store = store })
  T.eq(Run.scene("receptionist", st.vm, st.run, st.env), "prize", "the receptionist gives it first")
  T.check(has(st.log, "prize " .. kept .. " L10"), "the kept one")
  T.eq(store.run.prize, nil, "nothing kept any more")
end

do -- The ??? rooms: for each kind, a seed whose left door holds it.
  local function enter(kind, opts)
    local seed
    for n = 1, 2000 do
      if R.mysteryPick(n, 2, 1) == kind then seed = n break end
    end
    local store = {}
    R.start(store, true, seed)
    store.run.floor = 2
    store.run.doors = { "mystery", "mystery", "mystery" }
    opts = opts or {}
    opts.store = store
    local st = stage(opts)
    st.result = Run.scene("door", st.vm, st.run, st.env, 5)
    return st, store
  end
  local st = enter("hard")
  T.check(has(st.log, "trainer ANN L27 x4"), "a ??? trainer: one Pokemon more")
  T.check(has(st.log, "pay 4"), "4 BP")
  st = enter("strong")
  T.check(has(st.log, "wild PIDGEY L33"), "a strong wild Pokemon: five levels up")
  T.check(has(st.log, "pay 2"), "2 BP")
  local store
  st, store = enter("empty")
  T.check(has(st.said, L.empty), "an empty room")
  T.eq(store.run.floor, 3, "on to floor 3")
  local mon = { hp = 1, maxHp = 50 }
  enter("trainee", { pick = mon })
  T.eq(mon.hp, 50, "the trainee heals the one picked")
  st = enter("trainee")
  T.check(has(st.said, L.traineeNo), "none picked")
  st = enter("vendor")
  T.check(has(st.log, "vendor " .. #R.VENDOR), "the vendor's shelf in the BP shop")
  T.check(has(st.said, L.vendorBye), "and goodbye")
end

do -- The records sign.
  local store = started(true)
  local st = stage({ store = store })
  Run.scene("records", st.vm, st.run, st.env)
  T.check(st.said[1]:find("Runs: 1", 1, true) ~= nil, "the runs")
end

do -- The bosses' teams.
  local Bosses = Run.Bosses
  local B = Bosses.B
  T.eq(#Bosses.list(5), 16, "sixteen leaders")
  T.eq(#Bosses.list(10, false), 7, "seven on floor 10")
  T.eq(#Bosses.list(10, true), 8, "eight with Kris")
  T.eq(#Bosses.list(10, true, { CAP = {}, LASER = {} }), 10, "ten with Cap and Laser")
  T.eq(B.LINES.CAP[1], "I've studied your\nteam. My move.", "Cap's line from Gleaming")
  for _, row in ipairs(B.LEADERS) do
    local team = B.LEADER_TEAMS[row[1]]
    T.eq(#team.normal, 4, row[1] .. ": four")
    T.eq(#team.hard, 4, row[1] .. ": four on HARD")
    local hello, beaten = Bosses.lines(row[1])
    T.check(hello and beaten, row[1] .. "'s lines")
  end
  for _, row in ipairs(B.FINALS) do
    local hello, beaten = Bosses.lines(row[1])
    T.check(hello and beaten, row[1] .. "'s lines")
  end
  local rom = {
    WILL = { WILL1 = { { species = "XATU", level = 40 }, { species = "JYNX", level = 41 } } },
    RIVAL2 = { RIVAL2_2_TOTODILE = { { species = "SNEASEL", level = 45 }, { species = "FERALIGATR", level = 50 } } },
    KRIS = { [9] = { { species = "TOGETIC", level = 50 } } },
    CAP = { CAP6 = { { species = "BLASTOISE", level = 60 } } },
  }
  local ctx = { rom = function(c, m) return rom[c] and rom[c][m] end }
  local rows = Bosses.rows({ key = "WILL", class = "WILL", member = "WILL1" }, ctx)
  T.eq(rows[2].species, "JYNX", "Crystal's team on NORMAL")
  T.eq(rows[2].moves, nil, "with Crystal's moves")
  ctx.hard = true
  rows = Bosses.rows({ key = "WILL", class = "WILL", member = "WILL1" }, ctx)
  T.eq(rows[2].item, "NEVERMELTICE", "HARD's set")
  T.eq(rows[2].level, 41, "at Crystal's level")
  T.check(rows[2].evs ~= nil, "with its spread")
  ctx.hard, ctx.playerStarter = false, "CYNDAQUIL"
  rows = Bosses.rows({ key = "SILVER", class = "RIVAL2", member = "RIVAL2_2_" }, ctx)
  T.eq(rows[2].species, "FERALIGATR", "Silver's starter beats the player's")
  ctx.kris = function() return { classId = "KRIS", member = 9 } end
  ctx.rival = function(key) return { classId = key:upper(), member = key:upper() .. "6" } end
  local crows, cclass, cmember = Bosses.rows({ key = "CAP", class = "CAP" }, ctx)
  T.eq(cclass .. ":" .. tostring(cmember), "CAP:CAP6", "Cap's last story member")
  T.eq(crows and crows[1].species, "BLASTOISE", "his rows")
  local krows, classId = Bosses.rows({ key = "KRIS", class = "KRIS" }, ctx)
  T.eq(krows[1].species, "TOGETIC", "Kris's meeting from gleaming_rivals")
  T.eq(classId, "KRIS", "in their class")
  rows = Bosses.rows({ key = "FALKNER", class = "FALKNER", leader = true }, {})
  T.eq(rows[4].species, "PIDGEOT", "Falkner's ace last")
end

do -- The copies still match the mods they were copied from.
  local B = Run.Bosses.B
  local LT = dofile("mods/gleaming_rematch/src/LeaderTeams.lua")
  local LH = dofile("mods/gleaming_rematch/src/LeaderTeamsHard.lua")
  local LA = dofile("mods/gleaming_rematch/src/LeaderAbilities.lua")
  local LG = dofile("mods/gleaming_difficulty/src/teams/league.lua")
  local JO = dofile("mods/gleaming_difficulty/src/teams/johto.lua")
  local DA = dofile("mods/gleaming_difficulty/src/teams/abilities.lua")
  local function same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
  end
  for class, team in pairs(B.LEADER_TEAMS) do
    for i = 1, 4 do
      T.check(same(team.normal[i], LT[class][#LT[class] - 4 + i]), class .. " " .. i .. " as gleaming_rematch's")
      T.check(same(team.hard[i], LH[class][#LH[class] - 4 + i]), class .. " " .. i .. " HARD as rematch's")
      T.eq(B.ABILITIES.leaders[team.normal[i].species], LA[team.normal[i].species], "the ability as rematch's")
    end
  end
  for member, rows in pairs(B.LEAGUE_HARD) do
    T.check(same(rows, LG[member]), member .. " as gleaming_difficulty's")
  end
  for starter, rows in pairs(B.SILVER_HARD) do
    T.check(same(rows, JO["RIVAL2_2_" .. starter]), "Silver's " .. starter .. " team as difficulty's")
  end
  for species, id in pairs(B.ABILITIES.league) do
    T.eq(id, DA[species], species .. "'s ability as difficulty's")
  end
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
