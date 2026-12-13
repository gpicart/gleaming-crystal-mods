-- Gleaming Frontier PR 6 (docs/dev/frontier-plan.md): the annex and the
-- Battle Hall in the game.  The island's annex door leads to the annex's
-- lobby; the Hall's receptionist takes one Pokemon, saves, and walks the
-- player into the room; the type list; the opponent walks in; the battle
-- with the level-50 copy leaves the party as it was; a win raises the
-- type's rank; B on the list saves and leaves; the desk resumes; the tenth
-- win pays the points.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_frontier \
--     tools/driver.sh mods/gleaming_frontier/tests/drivers/hall.lua
--   (DRIVER_MODS="gleaming_ui gleaming_frontier" for the GLEAMING look)
--
-- Shots in SHOT_DIR (hall-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local tag = os.getenv("HALL_TAG") or "hall"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[hall] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[hall] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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
  -- A until `cond()` (or the overworld is idle when no cond), at most n taps.
  local function tapUntil(cond, n, btn)
    for _ = 1, n or 400 do
      if cond() then return true end
      U.tap(game, btn or "a")
      U.wait(6)
    end
    return cond()
  end
  -- The driver wins a battle: the foe kept at 1 HP and the player's at full
  -- every tap (a foe's ability or a critical hit cannot turn it).
  local function winBattle(cond, n)
    return tapUntil(function()
      local st = top()
      local b = st and st.battle
      if b then
        for _, m in ipairs(b.enemyParty or {}) do if m.hp and m.hp > 1 then m.hp = 1 end end
        for _, m in ipairs(b.party or {}) do if m.maxHp then m.hp = m.maxHp end end
      end
      return cond()
    end, n)
  end

  U.wait(60)
  local ex = game.mods.exports.gleaming_frontier
  if not ok(ex and ex.Annex and ex.Isle, "the mod is loaded") then return finish() end
  local Annex, Isle = ex.Annex, ex.Isle
  local Maps, Hall = Annex.Maps, Annex.Hall
  local world, data = game.world, game.data
  ok(data.gen2Maps[Maps.LOBBY] ~= nil and data.gen2Maps[Maps.HALL_ROOM] ~= nil, "the annex's two maps are the game's")
  ok(world:mapIdByGroupMap(Maps.GROUP, Maps.LOBBY_MAP) == Maps.LOBBY, "the lobby is found by its group and number")

  local Mon = require("src.battle.gen2.Mon")
  -- Thunderbolt first (A picks it): no FIRE type is immune (Psychic misses
  -- Houndoom).
  local lead = Mon.new(data, "MEWTWO", 70, { moves = {
    { id = "THUNDERBOLT", pp = 15, maxPp = 15 }, { id = "PSYCHIC_M", pp = 10, maxPp = 10 },
    { id = "ICE_BEAM", pp = 10, maxPp = 10 }, { id = "FLAMETHROWER", pp = 15, maxPp = 15 } } })
  Mon.stampOT(game.save, lead)
  local second = Mon.new(data, "PIDGEY", 5, {})
  Mon.stampOT(game.save, second)
  game.save.party = { lead, second }
  local before = { level = lead.level, hp = lead.hp, exp = lead.experience, pp = lead.moves[1].pp }
  local bp0 = ex.count()

  -- The island's annex door.
  world:warpToMapId(Isle.ID, Isle.ANNEX_DOOR.x, Isle.ANNEX_DOOR.y + 1, "up")
  U.wait(90)
  shot("door")
  U.hold(game, "up", 20)
  U.wait(150)
  ok(world.map.id == Maps.LOBBY, "the annex's door leads to its lobby (%s)", tostring(world.map.id))
  shot("lobby")
  local desk
  for _, npc in ipairs(world.npcs or {}) do
    if npc.def and npc.def.annex == "hallDesk" then desk = npc end
  end
  ok(desk ~= nil, "the Hall's receptionist is at her desk")
  -- The records.
  world:warpToMapId(Maps.LOBBY, Maps.AT.records.x, Maps.AT.records.y + 1, "up")
  U.wait(60)
  U.tap(game, "a")
  U.wait(40)
  ok(world:scriptRunning(), "the blue machine reads the records")
  shot("records")
  tapUntil(function() return idle(world) end)

  -- A challenge: YES, the first Pokemon, the save, the room, the list.
  world:warpToMapId(Maps.LOBBY, Maps.AT.hallFront.x, Maps.AT.hallFront.y, "up")
  U.wait(60)
  U.tap(game, "a")
  local listed = tapUntil(function() return topId() == "GleamingFrontierHallTypes" end, 600)
  ok(listed, "the desk leads to the room and its type list (top %s)", tostring(topId()))
  ok(world.map.id == Maps.HALL_ROOM, "in the Hall's room (%s)", tostring(world.map.id))
  ok(world.player.cellX == Maps.AT.player.x and world.player.cellY == Maps.AT.player.y,
    "the player walked in to (%d,%d)", world.player.cellX, world.player.cellY)
  local s = Annex.state()
  ok(s.active and s.active.where == "room" and s.active.slot == 1, "a challenge under way with slot 1")
  local Save = require("src.core.gen2.Save")
  U.wait(20)
  shot("types")
  -- To FIRE (the tenth: the list's tenth row, the top of the grid's second column).
  local grid = top().gleaming and top():gleaming()
  ok(grid == (os.getenv("HALL_LOOK") == "gleaming"), "the %s look", grid and "GLEAMING" or "CRYSTAL")
  if grid then
    U.tap(game, "right") U.wait(4)
  else
    for _ = 1, 9 do U.tap(game, "down") U.wait(4) end
  end
  U.wait(10)
  shot("types-fire")
  U.tap(game, "a")
  U.wait(70)
  shot("opponent")
  local opp = Annex.state().active and Annex.state().active.lastType
  ok(opp == "FIRE", "FIRE picked (%s)", tostring(opp))
  -- The opponent walks in; the battle (A picks the first move).
  local battled = tapUntil(function() return topId() == "Gen2BattleState" end, 300)
  ok(battled, "a battle starts")
  shot("battle")
  local foe = battled and top().battle and top().battle.enemyParty and top().battle.enemyParty[1]
  ok(foe and foe.level == Hall.level(1), "the foe is at level %d (%s)", Hall.level(1), tostring(foe and foe.level))
  local fire = false
  for _, t in ipairs(foe and data.pokemon[foe.species].types or {}) do if t == "FIRE" then fire = true end end
  ok(fire, "the foe is a FIRE type (%s)", tostring(foe and foe.species))
  local mine = battled and top().battle and top().battle.party and top().battle.party[1]
  ok(mine and mine.level == 50, "the player's Pokemon battles at level 50 (%s)", tostring(mine and mine.level))
  -- The driver wins it: the foe at 1 HP.
  winBattle(function() return topId() == "GleamingFrontierHallTypes" end, 1500)
  s = Annex.state()
  ok(s.ranks.FIRE == 2, "the win raised FIRE to rank 2 (%s)", tostring(s.ranks.FIRE))
  ok(s.active and s.active.battle == 1, "one battle won")
  ok(lead.level == before.level and lead.experience == before.exp and lead.moves[1].pp == before.pp,
    "the party's Pokemon is as it was (Lv%d, %d exp, %d PP)", lead.level, lead.experience, lead.moves[1].pp)
  shot("types-after")
  -- B: save and leave.
  U.tap(game, "b")
  U.wait(30)
  tapUntil(function() return idle(world) and world.map.id == Maps.LOBBY end, 600)
  ok(world.map.id == Maps.LOBBY, "B saves and leaves to the lobby")
  s = Annex.state()
  ok(s.active and s.active.where == "saved", "the challenge is kept as saved (%s, streak %d)",
    tostring(s.active and s.active.where), s.streak)
  local disk = Save.load and Save.load()
  ok(disk ~= nil, "the game was saved")
  shot("saved")
  -- Back at the desk: resumed, nine more (the ninth won by the driver).
  world:warpToMapId(Maps.LOBBY, Maps.AT.hallFront.x, Maps.AT.hallFront.y, "up")
  U.wait(60)
  U.tap(game, "a")
  ok(tapUntil(function() return topId() == "GleamingFrontierHallTypes" end, 600), "the desk resumes the challenge")
  Annex.state().active.battle = 9
  U.tap(game, "a")
  ok(tapUntil(function() return topId() == "Gen2BattleState" end, 300), "the tenth battle")
  winBattle(function() return idle(world) and world.map.id == Maps.LOBBY end, 2500)
  s = Annex.state()
  ok(world.map.id == Maps.LOBBY and s.active == nil, "ten wins: back in the lobby, the challenge over")
  ok(s.streak == 2 and s.record == 2, "streak %d, record %d", s.streak, s.record)
  local bp = ex.count() - bp0
  ok(bp == Hall.points(2) + Hall.points(2), "the points paid (%d BP)", bp)
  shot("won")
  finish()
end
