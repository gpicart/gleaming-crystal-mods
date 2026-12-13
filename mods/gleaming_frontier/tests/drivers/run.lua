-- Gleaming Frontier PR 4: Trial Isle's run in the real game.  The lobby's
-- receptionist starts a run, the hallway's doors lead into the rooms (a
-- trainer who walks in, a wild Pokemon, the three balls, the nurse), each
-- room pays its points and sends the player up a floor; the hallway is saved
-- and continued from, its receptionist ends the run, and a lost room ends it
-- in the lobby without a black-out.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_frontier \
--     RUN_PHASE=1 tools/driver.sh mods/gleaming_frontier/tests/drivers/run.lua
--   ... then RUN_PHASE=2 (a new boot: continues in the hallway, quits, loses)
--
-- The battles are won (or lost) by setting the foe's (or the player's) HP to
-- 1 and pressing A: the driver checks the run, not the battle.
-- Shots in SHOT_DIR (run<phase>-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local phase = tonumber(os.getenv("RUN_PHASE") or "1") or 1
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[run] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[run] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/run%d-%d-%s.png"):format(out, phase, shots, what))
  end

  U.wait(60)
  local ex = game.mods.exports.gleaming_frontier
  if not ok(ex and ex.Run and ex.runEnv, "the mod is loaded") then return finish() end
  local Run, env = ex.Run, ex.runEnv
  local R = Run.R
  local world, data = game.world, game.data

  -- The answers to the scenes' questions, in order (the prompt still shows).
  local answers = {}
  local ask = env.ask
  env.ask = function(vm, text)
    local a = table.remove(answers, 1)
    if a == nil then return ask(vm, text) end
    vm:showRaw(text)
    return a
  end

  local function idle()
    return not world:scriptRunning() and game.stack:top() == game.overworld
  end
  -- Press A through the scene; in a battle, `win` sets the foe's HP to 1
  -- (or, not winning, the player's).  `seen` notes what showed up.
  local function play(win, seen)
    seen = seen or {}
    for _ = 1, 4000 do
      local top = game.stack:top()
      local battle = type(top) == "table" and rawget(top, "battle")
      if type(battle) ~= "table" or rawget(top, "phase") == nil or type(battle.enemy) ~= "table" then
        battle = nil
      end
      if battle then
        seen.battle = true
        if not seen.battleShot then
          seen.battleShot = true
          U.wait(90)
          shot("battle")
        end
        local mon = win and battle.enemy or battle.player
        if type(mon) == "table" and (mon.hp or 0) > 1 then mon.hp = 1 end
        -- Winning, the player's Pokemon never faints (no forced switch).
        local own = battle.player
        if win and type(own) == "table" and own.maxHp then own.hp = own.maxHp end
      end
      if world.map and world.map.id == Run.ROOM and not seen.room then
        seen.room = true
        U.wait(75)
        shot("room")
      end
      if idle() then return seen end
      -- Inside a battle's menus (the switch question, the party) B backs
      -- out; the battle's own menu and everything else take A.
      if battle then
        -- The battle menu's cursor back on FIGHT (top left), then A.
        U.tap(game, "left")
        U.tap(game, "up")
      end
      U.tap(game, (seen.battle and not battle and world.battleActive) and "b" or "a")
      U.wait(3)
    end
    return seen
  end
  local function door(x)
    -- Whatever text is up closes first.
    for _ = 1, 200 do
      if idle() then break end
      U.tap(game, "b")
      U.wait(4)
    end
    world:warpToMapId(Run.HALL, x, 1, "up")
    U.wait(40)
    U.tap(game, "a")
    U.wait(10)
  end
  local function state() return ex.runState() end

  local Mon = require("src.battle.gen2.Mon")
  -- The driver's team outruns and outlasts anything (it checks the run).
  local function toughen()
    for _, m in ipairs(game.save.party or {}) do
      m.moves = { { id = "THIEF", pp = 40, maxPp = 40 } }
      m.stats = m.stats or {}
      for _, k in ipairs({ "defense", "speed", "specialDefense" }) do m.stats[k] = 999 end
    end
  end
  if phase == 1 then
    local lead = Mon.new(data, "TYPHLOSION", 40, {})
    Mon.stampOT(game.save, lead)
    local second = Mon.new(data, "FERALIGATR", 36, {})
    Mon.stampOT(game.save, second)
    game.save.party = { lead, second }
    -- One move that hits every type (Dark has no immunity in Crystal).
    toughen()
    -- The lobby: the receptionist, the nurse, the BP clerk.
    world:warpToMapId(Run.LOBBY, Run.AT.lobbyLanding[1], Run.AT.lobbyLanding[2], "up")
    U.wait(90)
    local sprites = {}
    for _, npc in ipairs(world.npcs or {}) do
      if npc.def then sprites[#sprites + 1] = ("%s@%d,%d"):format(tostring(npc.def.sprite), npc.cellX, npc.cellY) end
    end
    print("[run] lobby people: " .. table.concat(sprites, " "))
    ok(#sprites >= 3, "three people at the lobby's counter")
    shot("lobby")
    local bp0 = ex.count()
    -- Yes to the challenge, no to the bag (double points).
    answers = { true, false }
    U.tap(game, "a")
    play(true)
    ok(world.map.id == Run.HALL, "the receptionist sends the player up to the hallway (%s)", tostring(world.map.id))
    ok(R.active and state().active, "a run is on")
    ok(state().floor == 1 and state().bag == false, "floor 1, without the bag")
    shot("hallway")

    -- Floor 1: a trainer.
    state().doors = { "trainer", "wild", "item" }
    answers = { true }
    door(5)
    local seen = play(true)
    ok(seen.battle, "the trainer's room has a battle")
    do
      local vm = world.vm
      print(("[run] after: map %s running %s co %s top %s room %s"):format(tostring(world.map.id),
        tostring(world:scriptRunning()), vm and vm.co and coroutine.status(vm.co) or "-",
        tostring(game.stack:top() == game.overworld), tostring(state().room and state().room.kind)))
      shot("after")
    end
    ok(world.map.id == Run.HALL and state().floor == 2, "won: up to floor 2 (%s, floor %s)",
      tostring(world.map.id), tostring(state().floor))
    ok(ex.count() - bp0 == 4, "4 BP for a trainer without the bag (%d)", ex.count() - bp0)
    ok(world.player.cellX == Run.AT.hallLanding[1], "the player is back by the elevator")

    -- Floor 2: the balls.
    state().doors = { "item", "heal", "wild" }
    local before = {}
    for k, v in pairs(game.save.inventory or {}) do before[k] = v end
    answers = { true }
    door(5)
    seen = play(true)
    ok(not seen.battle, "the item room has no battle")
    local items = R.itemChoices(state().seed, 2)
    local got = false
    for _, id in ipairs(items) do
      local function n(t)
        local v = t[id]
        return type(v) == "table" and (v.count or v.qty or 0) or (tonumber(v) or 0)
      end
      if n(game.save.inventory or {}) > n(before) then got = true end
    end
    ok(got, "one of the three balls' items is in the bag (%s)", table.concat(items, ","))
    ok(state().floor == 3, "floor 3")

    -- Floor 3: a wild Pokemon.
    state().doors = { "trainer", "heal", "wild" }
    local bp1 = ex.count()
    answers = { true }
    door(13)
    seen = play(true)
    ok(seen.battle, "the wild room has a battle")
    ok(ex.count() - bp1 == 2, "2 BP for a wild Pokemon without the bag (%d)", ex.count() - bp1)
    ok(state().floor == 4, "floor 4")

    -- Floor 4: the nurse.
    game.save.party[1].hp = 1
    state().doors = { "trainer", "heal", "wild" }
    answers = { true }
    door(9)
    play(true)
    ok(game.save.party[1].hp == game.save.party[1].maxHp, "the nurse heals (%d/%d)",
      game.save.party[1].hp, game.save.party[1].maxHp)
    ok(state().floor == 5, "floor 5")
    ok(state().doors[1] == "boss" and #state().doors == 1, "one door on floor 5: the boss")

    -- A shut door.
    door(7)
    play(true)
    ok(world.map.id == Run.HALL and state().floor == 5, "a shut door stays shut")
    -- The hallway is saved.
    ok(game:writeSave() == true, "the game saved in the hallway")
  else
    game:showMainMenu()
    U.wait(60)
    U.tap(game, "a")
    U.wait(40)
    U.tap(game, "a")
    U.wait(240)
    world = game.world
    toughen()
    ok(world.map and world.map.id == Run.HALL, "continued in the hallway (%s)", tostring(world.map and world.map.id))
    ok(state().active and state().floor == 5, "the run goes on, floor %s", tostring(state().floor))
    U.wait(60)
    shot("continued")
    -- The boss's room (a trainer until pull request 5).
    local bp0 = ex.count()
    answers = { true }
    door(9)
    local seen = play(true)
    ok(seen.battle, "the boss's battle")
    ok(ex.count() - bp0 == 10, "10 BP for the boss without the bag (%d)", ex.count() - bp0)
    ok(state().floor == 6, "floor 6")
    -- Quit with the hallway's receptionist.
    world:warpToMapId(Run.HALL, Run.AT.hallLanding[1] + 1, Run.AT.hallLanding[2], "up")
    U.wait(40)
    answers = { true }
    U.tap(game, "a")
    play(true)
    ok(world.map.id == Run.LOBBY, "quit: back in the lobby (%s)", tostring(world.map.id))
    ok(not state().active and state().last and state().last.how == "quit", "the run is over, quit")
    shot("quit")
    -- A new run, lost in its first room: the lobby, no black-out.
    world:warpToMapId(Run.LOBBY, Run.AT.lobbyLanding[1], Run.AT.lobbyLanding[2], "up")
    U.wait(60)
    answers = { true, true }
    U.tap(game, "a")
    play(true)
    ok(state().active and state().bag == true, "a second run, with the bag")
    state().doors = { "trainer", "trainer", "trainer" }
    -- One Pokemon left standing, at 1 HP.
    for i = 2, #game.save.party do game.save.party[i].hp = 0 end
    answers = { true }
    door(5)
    seen = play(false)
    ok(seen.battle, "a battle")
    ok(world.map.id == Run.LOBBY, "lost: back in the lobby, not home (%s)", tostring(world.map.id))
    ok(not state().active and state().last.how == "lost", "the run is over, lost")
    ok(game.save.party[1].hp == game.save.party[1].maxHp, "the team healed")
    ok(state().runs >= 2 and state().best >= 6, "the records: %d runs, best floor %d", state().runs, state().best)
    shot("lost")
  end
  finish()
end
