-- Hail, Toxic Spikes and Trick Room in the real game (plan, PR 7):
-- Crystal from the player's own ROM, both mods loaded by gen1recomp's
-- loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/field.lua
--
-- One wild battle, played through the battle screen's own turns: Jynx
-- starts hail (the slow Snorlax, not Ice-type, loses a sixteenth at the end
-- of the turn), then twists the dimensions (the slow Snorlax moves first
-- for the next turns), while Snorlax lays Toxic Spikes on the player's
-- side; the mon Jynx switches to walks in poisoned.  Every line is shot as
-- it shows.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[field] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[field] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.failure and (": " .. tostring(entry.failure)) or "")
  local data, world = game.data, game.world
  for _, id in ipairs({ "HAIL", "TOXIC_SPIKES", "TRICK_ROOM" }) do
    local m = data.moves[id]
    ok(m and m.index > 251, "%s is a move of the game (index %s)", id, tostring(m and m.index))
  end
  local anims = data.gen2BattleAnims and data.gen2BattleAnims.moves
  ok(anims and anims.HAIL == "gleaming_moveset:HAIL" and anims.TOXIC_SPIKES == "gleaming_moveset:TOXIC_SPIKES"
    and anims.TRICK_ROOM == "gleaming_moveset:TRICK_ROOM", "they play their own animations (wave 2)")

  local lead = Mon.new(data, "JYNX", 50)
  lead.moves = {
    { id = "HAIL", pp = 10, maxPp = 10 },
    { id = "TRICK_ROOM", pp = 5, maxPp = 5 },
    { id = "TOXIC_SPIKES", pp = 20, maxPp = 20 },
    { id = "POUND", pp = 35, maxPp = 35 },
  }
  lead.item = nil
  local second = Mon.new(data, "SNORLAX", 50)
  second.item = nil
  -- No damage from ours while the field runs out: with the roller at 0
  -- every hit is a critical one, and a Gleaming list's Crunch knocked the
  -- foe out on turn 6, before Trick Room's last end of turn.
  second.moves = { { id = "DEFENSE_CURL", pp = 40, maxPp = 40 } }
  game.save.party = { lead, second }
  local foe = Mon.new(data, "SNORLAX", 50, { wild = true })
  foe.moves = { { id = "TOXIC_SPIKES", pp = 20, maxPp = 20 } }
  foe.item = nil
  ok(world:startBattle({ wild = foe }), "a wild battle starts")
  local screen
  waitFor(600, function()
    local top = game.stack:top()
    if top and top.battle then screen = top return true end
  end)
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  for _ = 1, 900 do
    if screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  ok(screen.phase == "menu", "the battle menu")
  local battle = screen.battle
  -- Crystal's 100% still misses 1 in 256; the foe's moves never miss here.
  battle.random = function() return 0 end

  -- One turn through the screen; `shots` maps a piece of a line to a file,
  -- shot the first time a box shows it.
  local said = {}
  local taken = {}
  local function turn(action, shots, later)
    shots = shots or {}
    local order = {}
    local seen = ""
    screen:submit(action)
    for frame = 1, 4000 do
      local message = screen.message and tostring(screen.message) or ""
      if message ~= "" and message ~= seen then
        seen = message
        said[#said + 1] = message
        order[#order + 1] = message
        for piece, file in pairs(shots) do
          if not taken[piece] and message:find(piece, 1, true) then
            U.wait(150)
            taken[piece] = U.still(game, out .. "/" .. file)
          end
        end
      end
      if screen.phase == "menu" or battle.over then break end
      if frame % 8 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    if not later then
      for piece, file in pairs(shots) do ok(taken[piece], "shot %s (%s)", file, piece) end
    end
    return table.concat(order, " | "):gsub("\n", " ")
  end

  -- Turn 1: Hail.  Snorlax lays Toxic Spikes.
  local foeHp = battle.enemy.hp
  local line = turn({ kind = "move", move = "HAIL", index = 1 },
    { ["started to"] = "1-hail-starts.png", ["HAIL hits"] = "2-hail-hits.png" })
  print("[field] turn 1: " .. line)
  ok(battle.weather == "hail", "it hails (%s)", tostring(battle.weather))
  local sixteenth = math.floor(battle.enemy.maxHp / 16)
  ok(foeHp - battle.enemy.hp == sixteenth, "Snorlax lost a sixteenth at the end of the turn (%d of %d)",
    foeHp - battle.enemy.hp, sixteenth)
  ok(lead.hp == lead.maxHp, "Jynx, Ice-type, lost nothing")

  -- Turn 2: Trick Room.  Jynx (speed %d) is faster than Snorlax.
  ok(battle:effectiveSpeed(lead) > battle:effectiveSpeed(battle.enemy), "Jynx is the faster")
  line = turn({ kind = "move", move = "TRICK_ROOM", index = 2 },
    { ["twisted the"] = "3-trick-room.png" })
  print("[field] turn 2: " .. line)
  ok(battle.firstMover == "enemy", "Trick Room went last (first mover %s)", tostring(battle.firstMover))

  -- Turn 3: under Trick Room the slow Snorlax moves first.
  line = turn({ kind = "move", move = "POUND", index = 4 })
  print("[field] turn 3: " .. line)
  ok(battle.firstMover == "enemy", "under Trick Room Snorlax moves first (first mover %s)",
    tostring(battle.firstMover))

  -- Turn 4: switch to Snorlax (ours), which walks in on two layers.
  line = turn({ kind = "switch", index = 2 }, { ["badly poisoned"] = "4-toxic-spikes.png" })
  print("[field] turn 4: " .. line)
  ok(battle.player == second, "Snorlax (ours) is in")
  ok(second.status == "toxic", "and badly poisoned by two layers (%s)", tostring(second.status))

  -- Let the weather and the dimensions run out.
  local ends = { ["stopped"] = "5-hail-stops.png", ["normal again"] = "6-trick-room-ends.png" }
  for i = 1, 4 do
    if battle.over then break end
    line = turn({ kind = "move", move = second.moves[1].id, index = 1 }, ends, true)
    print(("[field] turn %d: %s"):format(4 + i, line))
  end
  for piece, file in pairs(ends) do ok(taken[piece], "shot %s (%s)", file, piece) end
  local all = table.concat(said, " | ")
  ok(all:find("HAIL", 1, true) and all:find("stopped", 1, true), "hail stopped")
  ok(all:find("normal again", 1, true), "the dimensions came back")
  ok(battle.weather == nil, "no weather left")

  battle.over, battle.outcome = true, "run"
  for _ = 1, 600 do
    local top = game.stack:top()
    if not (top and top.battle) then break end
    U.tap(game, "b")
    U.wait(2)
  end
  finish()
end
