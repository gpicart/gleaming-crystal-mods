-- Gleaming Frontier PR 7 (docs/dev/frontier-plan.md): the Battle Arcade in
-- the game.  The Arcade's receptionist takes three Pokemon, saves, and
-- walks the player into the room; before each battle the roulette spins
-- and A stops it; the panel lands on the battle; a win pays its points;
-- the next battle asks to go on, NO saves and leaves; the desk resumes; the
-- seventh win pays the challenge.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_frontier \
--     tools/driver.sh mods/gleaming_frontier/tests/drivers/arcade.lua
--   (DRIVER_MODS="gleaming_ui gleaming_frontier" for the GLEAMING look)
--
-- Shots in SHOT_DIR (arcade-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local tag = os.getenv("ARCADE_TAG") or "arcade"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[arcade] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[arcade] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/%s-%d-%s.png"):format(out, tag, shots, what))
  end
  local function top() return game.stack:top() end
  local function topId() local t = top() return t and t.screenId end
  local function idle(world) return not world:scriptRunning() and top() == game.overworld end
  local function tapUntil(cond, n, btn)
    for _ = 1, n or 400 do
      if cond() then return true end
      U.tap(game, btn or "a")
      U.wait(6)
    end
    return cond()
  end
  -- The driver wins a battle: every foe kept at 1 HP, the player's at full
  -- HP and PP.  A picks the first move, Surf: no type is immune to it.
  local function winBattle(cond, n)
    return tapUntil(function()
      local st = top()
      local b = st and st.battle
      if type(b) == "table" then
        for _, m in ipairs(b.enemyParty or {}) do if m.hp and m.hp > 1 then m.hp = 1 end end
        for _, m in ipairs(b.party or {}) do
          if m.maxHp and m.hp > 0 then m.hp = m.maxHp end
          for _, mv in ipairs(m.moves or {}) do mv.pp = mv.maxPp or mv.pp end
        end
      end
      return cond()
    end, n)
  end

  U.wait(60)
  local ex = game.mods.exports.gleaming_frontier
  if not ok(ex and ex.Annex and ex.Annex.Arcade, "the mod is loaded") then return finish() end
  local Annex = ex.Annex
  local Maps, Arcade, ArcadeBoard = Annex.Maps, Annex.Arcade, Annex.ArcadeBoard
  local world, data = game.world, game.data
  ok(data.gen2Maps[Maps.ARCADE_ROOM] ~= nil, "the Arcade's room is the game's")

  local Mon = require("src.battle.gen2.Mon")
  local function mk(species)
    local m = Mon.new(data, species, 70, { moves = {
      { id = "SURF", pp = 15, maxPp = 15 }, { id = "ICE_BEAM", pp = 10, maxPp = 10 },
      { id = "FLAMETHROWER", pp = 15, maxPp = 15 }, { id = "THUNDERBOLT", pp = 15, maxPp = 15 } } })
    Mon.stampOT(game.save, m)
    return m
  end
  game.save.party = { mk("MEWTWO"), mk("MEW"), mk("LUGIA"), mk("PIDGEY") }
  local lead = game.save.party[1]
  local before = { level = lead.level, exp = lead.experience, pp = lead.moves[1].pp }
  local bp0 = ex.count()

  -- The desk: YES, three Pokemon (the first three).
  world:warpToMapId(Maps.LOBBY, Maps.AT.arcadeFront.x, Maps.AT.arcadeFront.y, "up")
  U.wait(60)
  shot("desk")
  U.tap(game, "a")
  local picked = 0
  local spun = tapUntil(function()
    local id = topId()
    if id and id:find("Party") and picked < 3 then
      U.wait(10)
      -- The party menu keeps its cursor: one down a pick.
      if picked > 0 then U.tap(game, "down") U.wait(4) end
      picked = picked + 1
      if picked == 1 then shot("party") end
    end
    return id == ArcadeBoard.ID
  end, 900)
  ok(spun, "the desk leads to the room and the roulette (top %s, %d picked)", tostring(topId()), picked)
  ok(world.map.id == Maps.ARCADE_ROOM, "in the Arcade's room (%s)", tostring(world.map.id))
  local s = Annex.arcadeState()
  ok(s.active and #s.active.slots == 3 and s.active.slots[1] == 1 and s.active.slots[3] == 3,
    "three Pokemon entered (%s)", s.active and table.concat(s.active.slots, ",") or "-")
  shot("roulette")
  local board = top()
  ok(board and #board.board == 16, "sixteen panels")
  -- A stops it; force a known panel: the foe poisoned.
  board.board[board.index] = "POISON:foe"
  U.tap(game, "a")
  ok(tapUntil(function() return topId() == "Gen2BattleState" end, 400), "a battle starts")
  shot("battle")
  local b = top().battle
  local poisoned = 0
  for _, m in ipairs(b and b.enemyParty or {}) do if m.status == "poison" then poisoned = poisoned + 1 end end
  ok(#(b and b.enemyParty or {}) == 3, "three foes (%d)", #(b and b.enemyParty or {}))
  ok(poisoned >= 1, "the panel poisoned the foes (%d)", poisoned)
  ok(b and b.party[1] and b.party[1].level == 50, "the copies battle at level 50")
  -- Won: the next battle's question (A: YES) and the roulette again.
  winBattle(function() return topId() == ArcadeBoard.ID end, 3000)
  s = Annex.arcadeState()
  ok(s.active and s.active.battle == 1, "one battle won (%s)", s.active and s.active.battle or "-")
  ok(lead.level == before.level and lead.experience == before.exp and lead.moves[1].pp == before.pp,
    "the party is as it was")
  shot("after1")
  -- The second: the sun.
  board = top()
  board.board[board.index] = "SUN"
  U.tap(game, "a")
  ok(tapUntil(function() return topId() == "Gen2BattleState" end, 400), "the second battle starts")
  U.wait(240)
  b = top().battle
  ok(b and b.weather == "sun", "the panel's sun shines (%s)", tostring(b and b.weather))
  shot("sun")
  -- The yes/no answers of the scenes, scripted: NO to going on, YES to
  -- saving.
  local answers = {}
  local askYesNo = world.askYesNo
  world.askYesNo = function(self, onChoose)
    if #answers > 0 then return onChoose(table.remove(answers, 1)) end
    return askYesNo(self, onChoose)
  end
  answers = { false, true }
  winBattle(function() return idle(world) and world.map.id == Maps.LOBBY end, 3000)
  s = Annex.arcadeState()
  ok(world.map.id == Maps.LOBBY, "NO, then YES: saved and back in the lobby")
  ok(s.active and s.active.where == "saved" and s.active.battle == 2, "the challenge is kept as saved (%s, %s)",
    tostring(s.active and s.active.where), tostring(s.active and s.active.battle))
  shot("saved")
  -- The records.
  world:warpToMapId(Maps.LOBBY, Maps.AT.records.x, Maps.AT.records.y + 1, "up")
  U.wait(60)
  U.tap(game, "a")
  U.wait(60)
  shot("records")
  tapUntil(function() return idle(world) end)
  -- The desk resumes; the seventh battle.
  world:warpToMapId(Maps.LOBBY, Maps.AT.arcadeFront.x, Maps.AT.arcadeFront.y, "up")
  U.wait(60)
  answers = { true }
  U.tap(game, "a")
  ok(tapUntil(function()
    local a = Annex.arcadeState().active
    if a and a.where == "room" and a.battle == 2 then a.battle = 6 end
    return topId() == ArcadeBoard.ID
  end, 900), "the desk resumes the challenge")
  board = top()
  board.board[board.index] = "NOTHING"
  U.tap(game, "a")
  ok(tapUntil(function() return topId() == "Gen2BattleState" end, 400), "the seventh battle")
  winBattle(function() return idle(world) and world.map.id == Maps.LOBBY end, 3000)
  s = Annex.arcadeState()
  ok(s.active == nil, "seven wins: the challenge over")
  ok(s.streak == 3 and s.record == 3, "streak %d, record %d", s.streak, s.record)
  local want = Arcade.points(0, 0) + Arcade.points(0, 1) + Arcade.points(0, 6)
  ok(ex.count() - bp0 == want, "the points paid (%d of %d BP)", ex.count() - bp0, want)
  shot("won")
  finish()
end
