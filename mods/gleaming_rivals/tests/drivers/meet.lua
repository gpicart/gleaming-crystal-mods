-- Gleaming Rivals PR 4 (docs/dev/rivals-plan.md): Kris's meetings 2 to 8 (PR 4 and 5)
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_rivals" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/meet.lua
--
-- MEETING=n (2..8, default 2) and MEET_X (the trigger cell's x, default
-- the first) pick the meeting.  NB_GENDER=female plays as the girl.
-- The save is put past the lab with the meeting's condition (badges or
-- story events) and a strong party; the player steps onto the trigger
-- cell: Kris walks up, battles with meeting n's team (nicknames, size),
-- gives the present and leaves; the meeting is done and does not start
-- again, not even after a save and a reload.  Shots in SHOT_DIR (meet<n>-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[meet] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[meet] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local meeting = tonumber(os.getenv("MEETING") or "2") or 2
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/meet%d-%d-%s.png"):format(out, meeting, shots, what))
  end

  local run = function()
    local wantGender = os.getenv("NB_GENDER")
    if wantGender then game.save.player = game.save.player or {} game.save.player.gender = wantGender end
    if wantGender == "female" then game.save.player.name = "KRIS" end
    U.wait(60)
    local ex = game.mods.exports.gleaming_rivals
    if not ok(ex and ex.Meetings, "the meetings are in") then return finish() end
    local Meetings, Lab, KrisTeams = ex.Meetings, ex.Lab, ex.KrisTeams
    local m = Meetings.LIST[meeting]
    local world, save, data = game.world, game.save, game.data
    local events = world.events
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)

    -- Past the lab with Cyndaquil (Kris has Chikorita), and the condition.
    for _, id in ipairs({ ids.EVENT_GOT_A_POKEMON_FROM_ELM, ids.EVENT_GOT_CYNDAQUIL_FROM_ELM,
        Lab.FLAG_MET, Lab.FLAG_DONE }) do
      events:set(id, true)
    end
    save.player.badges = save.player.badges or {}
    local BADGES = { "ZEPHYR", "HIVE", "PLAIN", "FOG" }
    for i = 1, math.min(meeting - 1, 4) do save.player.badges[BADGES[i]] = true end
    if meeting >= 4 then events:set(ids.EVENT_RELEASED_THE_BEASTS, true) end
    if meeting >= 5 then events:set(ids.EVENT_DECIDED_TO_HELP_LANCE, true) end
    if meeting >= 6 then save.player.badges.RISING = true end
    if meeting >= 7 then events:set(ids.EVENT_BEAT_ELITE_FOUR, true) end
    if meeting >= 8 then events:set(ids.EVENT_OPENED_MT_SILVER, true) end
    ok(ex.meetingDue(m.map) == meeting, "meeting %d is due on %s (%s)", meeting, m.map,
      tostring(ex.meetingDue(m.map)))
    for _, other in ipairs(Meetings.ORDER) do
      if other ~= meeting then
        ok(ex.meetingDue(Meetings.LIST[other].map) ~= other, "and meeting %d is not", other)
      end
    end

    local Mon = require("src.battle.gen2.Mon")
    local lead = Mon.new(data, "TYPHLOSION", 100, { moves = { { id = "FLAMETHROWER", pp = 15, maxPp = 15 } } })
    Mon.stampOT(save, lead)
    save.party = { lead }

    -- One step before the trigger cell, then onto it.
    local want = tonumber(os.getenv("MEET_X") or "") or m.triggers[1].x
    local cell
    for _, t in ipairs(m.triggers) do if t.x == want then cell = t end end
    cell = cell or m.triggers[1]
    local walk = Meetings.WALK[meeting]
    local from = Meetings.OPPOSITE[walk]
    local d = ({ up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } })[from]
    local sx, sy = cell.x + d[1], cell.y + d[2]
    world:warpToMapId(m.map, sx, sy, walk)
    U.wait(60)
    local itemId
    for id, item in pairs(data.items) do
      if type(item) == "table" and item.index == m.present.item then itemId = id end
    end
    local before = (save.inventory and save.inventory[itemId]) or 0
    U.hold(game, walk, 12)
    U.wait(10)

    local function krisNpc()
      for _, npc in ipairs(world.npcs or {}) do
        if npc.def and npc.def.gleamingRivals == Meetings.TAG .. ":" .. meeting then return npc end
      end
      return nil
    end
    local Music = require("src.core.Music")
    local walked, inBattle, foe = false, false, nil
    local walkUpSong, battleSong
    for _ = 1, 3000 do
      local top = game.stack:top()
      local battle = top and top.battle
      if battle and not inBattle then
        inBattle = true
        U.wait(120)
        battleSong = Music.current()
        shot("battle")
        foe = battle.enemyParty
      end
      local k = krisNpc()
      if not walked and not inBattle and k and not k.moving and world:scriptRunning()
          and math.abs(k.cellX - world.player.cellX) + math.abs(k.cellY - world.player.cellY) == 1 then
        walked = true
        walkUpSong = Music.current()
        U.wait(100)
        shot("walks-up")
      end
      U.tap(game, "a")
      U.wait(6)
      if events:get(Meetings.doneFlag(meeting)) and not world:scriptRunning()
          and game.stack:top() == game.overworld then break end
    end
    ok(walked, "Kris walked up next to the player")
    ok(inBattle, "they battled")
    local classes = game.data.trainers.classes
    local classId = (os.getenv("NB_GENDER") == "female") and "CHRIS" or "KRIS"
    local KrisTrainer = ex.KrisTrainer or require("mods.gleaming_rivals.src.KrisTrainer")
    ok(walkUpSong == classes[classId].encounterMusic, "Kris's walk-up song plays (%s, %s)",
      tostring(classes[classId].encounterMusic), tostring(walkUpSong))
    ok(battleSong == KrisTrainer.battleMusic(classId, meeting), "meeting %d's battle song plays (%s, %s)", meeting,
      tostring(KrisTrainer.battleMusic(classId, meeting)), tostring(battleSong))
    local team = KrisTeams.party(meeting, "CHIKORITA", false)
    if foe then
      ok(#foe == #team, "Kris's team has %d (%d)", #team, #foe)
      local names = {}
      for i, mon in ipairs(foe) do
        names[i] = (mon.nickname or "?") .. "=" .. tostring(mon.species)
        ok(mon.nickname == KrisTeams.NICKNAMES[mon.species], "%s is %s", tostring(mon.species),
          tostring(mon.nickname))
      end
      print("[meet] team: " .. table.concat(names, ", "))
    end
    ok(events:get(Meetings.doneFlag(meeting)), "the meeting is done")
    local now = (save.inventory and save.inventory[itemId]) or 0
    ok(now == before + m.present.quantity, "the present: %d %s (%d -> %d)", m.present.quantity,
      tostring(itemId), before, now)
    local k = krisNpc()
    ok(k == nil or k.hidden, "Kris left")
    ok(ex.meetingDue(m.map) == nil, "not due any more")
    shot("after")

    -- Stepping on the cells again starts nothing.
    U.hold(game, from, 12)
    U.wait(10)
    U.hold(game, walk, 12)
    U.wait(30)
    ok(not world:scriptRunning(), "the cells are quiet now")

    -- Saved and loaded again (a load drops flags past Crystal's 2048; the
    -- mod keeps its own): still done, and the cells stay quiet.
    local Save = require("src.core.gen2.Save")
    ok(game:writeSave() ~= false, "the game saved")
    local back = Save.load(save.version, data)
    if ok(back ~= nil, "the save is read back") then
      game:continueGame(back)
      U.wait(120)
      world, events = game.world, game.world.events
      ok(events:get(Meetings.doneFlag(meeting)), "after the reload the meeting is still done")
      ok(ex.meetingDue(m.map) == nil, "and not due")
      U.hold(game, from, 12)
      U.wait(10)
      U.hold(game, walk, 12)
      U.wait(30)
      ok(not world:scriptRunning(), "the cells are quiet after the reload")
    end
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[meet] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
