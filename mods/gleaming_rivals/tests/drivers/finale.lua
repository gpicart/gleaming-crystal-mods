-- Gleaming Rivals: Cap and Laser's ending, part one (docs/dev/cap-laser-plan.md,
-- pull request 7a; src/Finale.lua).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     DRIVER_MODS="gleaming_ui gleaming_rivals gleaming_house gleaming_ivs gleaming_frontier" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/finale.lua
--
-- RED beaten and both last story battles won, a day ago:
--   * the house's room: no visitor, the two above the table; the first step
--     in plays the invitation, and the guest book counts them;
--   * again with no house: Cap's call on a step outside;
--   * the summit: they stand either side of the way; walking up starts the
--     two fights (Laser first), the heal question, both teams raised to
--     RED's highest; the closing lines and the first win's prizes; then the
--     summit is empty.
-- Shots in SHOT_DIR (finale-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[finale] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[finale] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/finale-%d-%s.png"):format(out, shots, what))
  end
  local ChoiceBox = require("src.ui.ChoiceBox")

  local run = function()
    U.wait(60)
    local loader = game.mods
    local all = loader.exports
    local ex = all.gleaming_rivals
    if not ok(ex and ex.Finale, "the ending is in") then return finish() end
    local F, E, Scenes = ex.Finale, ex.Encounters, ex.Scenes
    local Phone = require("src.core.gen2.Phone")
    local world, save, data = game.world, game.save, game.data
    local events = world.events
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
    local EngineFlags = require("src.core.gen2.EngineFlags")
    for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_PHONE_CARD" }) do world:setEngineFlag(EngineFlags.id(f), true) end
    events:set(ids.EVENT_GOT_A_POKEMON_FROM_ELM, true)
    events:set(ids.EVENT_BEAT_ELITE_FOUR, true)
    for _, key in ipairs({ "cap", "laser" }) do
      for n = 1, #E.byKey(key).battles do events:set(E.wonFlag(key, n), true) end
    end
    local Mon = require("src.battle.gen2.Mon")
    local list = {}
    for i, id in ipairs({ "ICE_BEAM", "PSYCHIC_M", "THUNDERBOLT", "FLAMETHROWER" }) do
      list[i] = { id = id, pp = 40, maxPp = 40 }
    end
    local lead = Mon.new(data, "MEWTWO", 70, { moves = list })
    Mon.stampOT(save, lead)
    save.party = { lead }
    local ms = loader.modSave.gleaming_rivals
    ms.redBeaten = true
    local today = F.today(all.gleaming_clock)
    ms.finale = { start = today - 1 }
    ok(ex.finaleStage() == "beaten", "a day after: they have beaten RED (%s)", ex.finaleStage())
    local inv = Scenes.byKey("invitation")
    local function idle() return not world:scriptRunning() and game.stack:top() == game.overworld end
    local function through(n)
      for _ = 1, n or 600 do
        if idle() then break end
        local top = game.stack:top()
        local yesno = top ~= nil and getmetatable(top) == ChoiceBox
        U.tap(game, yesno and "a" or "a")
        U.wait(4)
      end
    end

    -- The house's room.
    local house = all.gleaming_house
    if house then
      house.setOwned(true)
      ok(ex.roomTaken(), "the room is theirs today")
      world:warpToMapId("GLEAMING_HOUSE_1F", 4, 7, "up")
      U.wait(60)
      ok(house.guests.waiting() == nil, "no other visitor")
      U.hold(game, "up", 12)
      U.wait(10)
      ok(world:scriptRunning(), "the first step starts the invitation")
      U.wait(120)
      shot("invitation")
      through()
      ok(events:get(Scenes.seenFlag(inv)), "seen")
      ok(ex.finaleStage() == "invited", "invited (%s)", ex.finaleStage())
      local book = house.guests.book()
      ok((book.cap or {}).visits == 1 and (book.laser or {}).visits == 1, "the guest book counts both")

      -- Again, with no house: Cap's call.
      events:set(Scenes.seenFlag(inv), false)
      house.setOwned(false)
    end
    ms.finale = { start = today - 1 }
    ok(ex.finaleStage() == "beaten", "again: the invitation waits")
    Phone.addContact(save, ex.CapLaserPhone.INDEX.cap)
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(60)
    U.hold(game, "left", 12)
    U.wait(20)
    ok(world:scriptRunning(), "Cap calls")
    U.wait(200)
    shot("call-ring")
    U.tap(game, "a")
    U.wait(60)
    shot("call")
    through()
    ok(ex.finaleStage() == "invited", "invited by phone (%s)", ex.finaleStage())

    -- The summit.
    world:warpToMapId(F.MAP, 9, 15, "up")
    U.wait(60)
    local function npcOf(who)
      for _, n in ipairs(world.npcs or {}) do
        if n.def and n.def.gleamingRivals == F.KEY .. ":" .. who then return n end
      end
    end
    local cap, laser = npcOf("cap"), npcOf("laser")
    ok(cap and not cap.hidden and cap.cellX == 7 and cap.cellY == 12, "Cap at (7,12)")
    ok(laser and not laser.hidden and laser.cellX == 11 and laser.cellY == 12, "Laser at (11,12)")
    ok(not world:scriptRunning(), "far below: nothing yet")
    U.hold(game, "up", 12)
    U.wait(10)
    U.hold(game, "up", 12)
    U.wait(10)
    ok(world:scriptRunning(), "near them: it starts")
    U.wait(80)
    shot("summit")
    local redTop = ex.redTop()
    -- Both fights, won; answers how many, whether the heal question came
    -- and the first foe's class.
    local function fightBoth(tag)
      local fights, foes, asked, firstClass = 0, {}, false, nil
      for _ = 1, 6000 do
        local top = game.stack:top()
        local b = top and top.battle
        if b then
          if not foes[b] then
            foes[b] = true
            fights = fights + 1
            local t = b.trainer or {}
            if fights == 1 then firstClass = t.classId or t.class end
            local high = 0
            for _, mon in ipairs(b.enemyParty or {}) do high = math.max(high, mon.level or 0) end
            if all.gleaming_shiny then
              local shiny = "-"
              for _, mon in ipairs(b.enemyParty or {}) do if mon.shiny then shiny = mon.species end end
              ok(shiny == "BLASTOISE" or shiny == "CHARIZARD", "%s fight %d: the shiny starter (%s)",
                tag, fights, shiny)
            end
            ok(high == math.max(redTop, 70), "%s fight %d: raised to %d (RED %d)", tag, fights, high, redTop)
            U.wait(100)
            shot(tag .. "-fight" .. fights)
          end
          for _, mon in ipairs(b.enemyParty or {}) do if (mon.hp or 0) > 1 then mon.hp = 1 end end
          if b.enemy and (b.enemy.hp or 0) > 1 then b.enemy.hp = 1 end
          for _, mon in ipairs(b.party or save.party) do if mon.maxHp then mon.hp = mon.maxHp end end
          if b.player and b.player.maxHp then b.player.hp = b.player.maxHp end
          if top.phase == "menu" and top.submit then
            pcall(top.submit, top, { kind = "move", move = "ICE_BEAM", index = 1 })
          end
        elseif top and getmetatable(top) == ChoiceBox and not asked then
          asked = true
          shot(tag .. "-heal")
        end
        U.tap(game, "a")
        U.wait(3)
        if fights >= 2 and idle() then break end
      end
      return fights, asked, firstClass
    end
    local fights, asked, firstClass = fightBoth("first")
    ok(firstClass == "CAP", "Cap first, Laser second the first time (%s)", tostring(firstClass))
    ok(fights == 2, "two fights (%d)", fights)
    ok(asked, "the heal question came")
    local rec = ms.finale or {}
    ok(rec.wins == 1, "won (%s)", tostring(rec.wins))
    ok(ex.finaleStage() == "won", "the stage: won")
    if all.gleaming_ivs then
      ok((save.inventory[all.gleaming_ivs.GOLD_CAP] or 0) >= 1, "a GOLD CAP")
    end
    if all.gleaming_frontier then ok(all.gleaming_frontier.count() >= F.BP_FIRST, "10 BP") end
    world:warpToMapId(F.MAP, 9, 15, "up")
    U.wait(60)
    local c2 = npcOf("cap")
    ok(c2 == nil or c2.hidden, "the summit is empty after")

    if all.gleaming_records then
      local marks = {}
      for _, m in ipairs(all.gleaming_records.marks()) do marks[m.key] = m.done end
      ok(marks.rivals == true and marks.summit == true, "RECORDS 2: Rivals and Summit (%s, %s)",
        tostring(marks.rivals), tostring(marks.summit))
    end
    -- The Lavender scene stands now; the house's ask line is the new one.
    ok(Scenes.active(Scenes.byKey("lavender"), ex.rivalEnv()), "Lavender's scene stands")
    ok(ex.houseGuest("cap").ask == F.ASK_AFTER.cap, "the house: Cap's new ask line")

    -- A week on: the rematch, Laser first, 5 BP.
    local agenda = all.gleaming_agenda
    if agenda then
      local function summitRow()
        for _, row in ipairs(agenda.rows("you")) do if row.title == "Mt. Silver" then return row end end
      end
      ok(summitRow() == nil, "the AGENDA: no summit row the week after")
      ms.finale.beat = today
      local news = table.concat(agenda.news() or {}, " | ")
      ok(news:find("Cap and Laser", 1, true) ~= nil, "GLEAMING NEWS: %s", news)
      ms.finale.beat = today - 9
      ms.finale.lastWin = today - 7
      ok(summitRow() ~= nil, "the AGENDA: Mt. Silver, Cap & Laser wait")
    end
    ms.finale.lastWin = today - 7
    local bp = all.gleaming_frontier and all.gleaming_frontier.count() or 0
    world:warpToMapId(F.MAP, 9, 15, "up")
    U.wait(60)
    cap, laser = npcOf("cap"), npcOf("laser")
    ok(cap and laser and not cap.hidden and not laser.hidden, "a week on: both wait again")
    U.hold(game, "up", 12)
    U.wait(10)
    U.hold(game, "up", 12)
    U.wait(10)
    ok(world:scriptRunning(), "the rematch starts")
    local f2, _, first2 = fightBoth("week")
    ok(f2 == 2, "two fights again (%d)", f2)
    ok(first2 == "LASER", "Laser first this time (%s)", tostring(first2))
    ok((ms.finale or {}).wins == 2, "won again")
    if all.gleaming_frontier then
      ok(all.gleaming_frontier.count() - bp == F.BP_WEEK, "5 BP (%d)", all.gleaming_frontier.count() - bp)
    end
    U.wait(30)
    shot("week-after")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[finale] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
