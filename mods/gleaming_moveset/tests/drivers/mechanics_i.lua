-- Gleaming Moveset, Mechanics I in the real game (plan, PR 6): Crystal from
-- the player's own ROM, both mods loaded by gen1recomp's loader, the battles
-- played through the battle screen.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/mechanics_i.lua
--
-- Checks: the six moves are in the game, play their own animations (wave 2) and
-- have their categories.  A trainer battle: Knock Off both ways (the
-- trainer's Berry goes, the player's Leftovers go and come back after the
-- battle), U-turn sends in the next Pokemon and the trainer's move lands on
-- it, Sucker Punch moves first against an attack.  A wild battle: Bug Bite
-- eats the wild Pokemon's Berry and heals, Trick swaps items.  Screenshots
-- in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[mechanics] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[mechanics] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function waitFor(n, fn)
    for _ = 1, n do
      if fn() then return true end
      U.wait(1)
    end
    return fn() and true or false
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_moveset
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and entry.state))
  local split = loader and loader.exports and loader.exports.gleaming_split
  if not split then return finish() end
  local data, world = game.data, game.world
  local anims = data.gen2BattleAnims and data.gen2BattleAnims.moves or {}
  local want = {
    U_TURN = { "QUICK_ATTACK", "physical" }, VOLT_SWITCH = { "SPARK", "special" },
    KNOCK_OFF = { "DOUBLESLAP", "physical" }, TRICK = { "KINESIS", "status" },
    BUG_BITE = { "BITE", "physical" }, SUCKER_PUNCH = { "FAINT_ATTACK", "physical" },
  }
  for id, w in pairs(want) do
    local m = data.moves[id]
    ok(m and m.index > 251, "%s is a move of the game (index %s)", id, tostring(m and m.index))
    ok(anims[id] == "gleaming_moveset:" .. id, "%s plays its own animation (wave 2)", id)
    ok(m and split.categoryOf(id, m.type, data.type_chart.types) == w[2], "%s is %s", id, w[2])
  end

  -- Plays the battle screen until it is back on the menu (or over), tapping
  -- through the lines; every line shown is kept, and `shots` maps a piece
  -- of text to the screenshot taken while it is on screen.
  local seen = {}
  local function play(screen, shots)
    local last
    for frame = 1, 4000 do
      if screen.message and screen.message ~= last then
        last = screen.message
        seen[#seen + 1] = last
        for needle, file in pairs(shots or {}) do
          if last:find(needle, 1, true) then
            waitFor(240, function() return not screen.typer or screen.typer:done() end)
            U.wait(20)
            U.still(game, out .. "/" .. file)
            shots[needle] = nil
          end
        end
      end
      if (screen.phase == "menu" and frame > 30) or screen.battle.over then break end
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
  end
  local function said(needle)
    for _, line in ipairs(seen) do
      if line:find(needle, 1, true) then return true end
    end
    return false
  end
  local function openBattle(opts)
    if not world:startBattle(opts) then return nil end
    local screen
    waitFor(600, function()
      local top = game.stack:top()
      if top and top.battle then screen = top return true end
    end)
    if not screen then return nil end
    for _ = 1, 900 do
      if screen.phase == "menu" then break end
      U.tap(game, "a")
      U.wait(2)
    end
    return screen
  end
  local function closeBattle(screen, outcome)
    screen.battle:endBattle(outcome)
    for _ = 1, 900 do
      local top = game.stack:top()
      if not (top and top.battle) then break end
      U.tap(game, "b")
      U.wait(2)
    end
  end
  local function moves(list)
    local out_ = {}
    for i, id in ipairs(list) do
      local pp = data.moves[id].pp
      out_[i] = { id = id, pp = pp, maxPp = pp }
    end
    return out_
  end
  local function use(screen, moveId)
    for index, m in ipairs(screen.battle.player.moves) do
      if m.id == moveId then return screen:submit({ kind = "move", move = moveId, index = index }) end
    end
  end

  -- ------------------------------------------------------ trainer battle
  local lead = Mon.new(data, "FERALIGATR", 50)
  lead.moves = moves({ "KNOCK_OFF", "U_TURN", "SUCKER_PUNCH", "SURF" })
  lead.item = "LEFTOVERS"
  local second = Mon.new(data, "MEGANIUM", 50)
  second.moves = moves({ "SUCKER_PUNCH", "RAZOR_LEAF" })
  second.item = nil
  game.save.party = { lead, second }
  local foe = Mon.new(data, "SNORLAX", 50)
  foe.moves = moves({ "KNOCK_OFF" })
  foe.item = "BERRY"
  local foe2 = Mon.new(data, "GOLEM", 50)
  foe2.moves = moves({ "TACKLE" })
  local screen = openBattle({ trainer = { name = "TESTER", class = 1, party = { foe, foe2 } } })
  if not ok(screen ~= nil and screen.phase == "menu", "a trainer battle opens on the menu") then return finish() end
  U.tap(game, "a")
  waitFor(60, function() return screen.phase == "moves" end)
  U.wait(20)
  ok(screen.phase == "moves", "the move list")
  ok(U.shot(game, out .. "/1-move-box.png"), "shot 1-move-box.png")
  U.tap(game, "b")
  U.wait(20)

  -- Turn 1: Knock Off both ways.
  local foeHp = foe.hp
  use(screen, "KNOCK_OFF")
  play(screen, { ["knocked off"] = "2-knocked-off.png" })
  ok(foe.hp < foeHp, "Knock Off hits the Snorlax")
  ok(foe.item == nil, "and knocks its Berry away (%s)", tostring(foe.item))
  ok(lead.item == nil, "the trainer's Knock Off takes the player's Leftovers (%s)", tostring(lead.item))
  ok(said("was knocked off!"), "the line is shown")

  -- Turn 2: U-turn; the trainer's move lands on the one that came in.
  local secondHp = second.hp
  use(screen, "U_TURN")
  play(screen, { ["came back"] = "3-came-back.png" })
  ok(screen.battle.player == second, "U-turn sends in Meganium")
  ok(said("came back!"), "with the came-back line")
  ok(second.hp < secondHp, "and the trainer's Knock Off hits Meganium (%d -> %d)", secondHp, second.hp)

  -- Turn 3: Sucker Punch from the slower Meganium against an attack.
  foeHp = foe.hp
  use(screen, "SUCKER_PUNCH")
  play(screen)
  ok(foe.hp < foeHp, "Sucker Punch hits the Snorlax (%d -> %d)", foeHp, foe.hp)
  ok(screen.battle.firstMover == "player", "and moves first (%s)", tostring(screen.battle.firstMover))

  closeBattle(screen, "win")
  ok(lead.item == "LEFTOVERS", "after the battle the Leftovers are back (%s)", tostring(lead.item))

  -- --------------------------------------------------------- wild battle
  local biter = Mon.new(data, "LEDIAN", 50)
  biter.moves = moves({ "BUG_BITE", "TRICK" })
  biter.item = "LEFTOVERS"
  biter.hp = biter.maxHp - 30
  game.save.party = { biter }
  local wild = Mon.new(data, "SNORLAX", 50, { wild = true })
  wild.moves = moves({ "SPLASH" })
  wild.item = "GOLD_BERRY"
  screen = openBattle({ wild = wild })
  if not ok(screen ~= nil and screen.phase == "menu", "a wild battle opens on the menu") then return finish() end
  local hp = biter.hp
  use(screen, "BUG_BITE")
  play(screen, { ["stole and ate"] = "4-ate-berry.png" })
  ok(wild.item == nil, "Bug Bite eats the GOLD BERRY")
  ok(biter.hp > hp, "and heals Ledian (%d -> %d)", hp, biter.hp)
  ok(said("stole and ate"), "the line is shown")
  wild.item = "BERRY"
  use(screen, "TRICK")
  play(screen, { ["switched items"] = "5-trick.png" })
  ok(biter.item == "BERRY" and wild.item == "LEFTOVERS", "Trick swaps the items (%s / %s)",
    tostring(biter.item), tostring(wild.item))
  closeBattle(screen, "run")
  ok(biter.item == "BERRY", "the player's own Trick on a wild Pokemon stays a trade")

  return finish()
end
