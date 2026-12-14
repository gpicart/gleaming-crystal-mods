-- Gleaming Celebi, PR 5: the hints in the real game, from the player's own
-- ROM, with the mods they go through.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_celebi gleaming_ui gleaming_pokegear \
--     gleaming_agenda gleaming_rivals gleaming_records gleaming_clock gleaming_debug" \
--     tools/driver.sh mods/gleaming_celebi/tests/drivers/hints.lua
--
-- After the Hall of Fame (shots in SHOT_DIR, hints-<n>-<what>.png):
--   * the AGENDA's GUIDE lists "Celebi" and not "The shrine again"; the
--     entry opens;
--   * Kris's first call is due and rings in Kris's name (the receptionist);
--   * the receptionist gives the ball: the stage moves on to Kurt;
--   * RECORDS 2 has a CELEBI mark, not met; COMPLETION's Pokedex row asks for
--     one species more with CELEBI EVENT on than off;
-- With a Celebi caught (the debug jump, as the menu's Jump to):
--   * "The shrine again" in the GUIDE; Kris's second call rings;
-- With the trip won (the mod's save): the CELEBI mark is met, the stage is
-- "done" and the second call is no longer due.
local U = require("tests.drivers.util")
local Phone = require("src.core.gen2.Phone")
local Mon = require("src.battle.gen2.Mon")
local HallOfFame = require("src.core.gen2.HallOfFame")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[hints] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[hints] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.wait(6)
    U.shot(game, ("%s/hints-%d-%s.png"):format(out, n, what))
  end
  local function press(btn, wait)
    U.tap(game, btn)
    U.wait(wait or 6)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local ex = loader.exports.gleaming_celebi
    local agenda = loader.exports.gleaming_agenda
    local rivals = loader.exports.gleaming_rivals
    local records = loader.exports.gleaming_records
    if not ok(ex and agenda and rivals and records, "Celebi, Agenda, Rivals and Records loaded") then
      return finish()
    end
    local world, save, data = game.world, game.save, game.data
    local EngineFlags = require("src.core.gen2.EngineFlags")
    for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(f), true)
    end
    local mon = Mon.new(data, "TYPHLOSION", 60)
    Mon.stampOT(save, mon)
    mon.hp = mon.maxHp
    save.party = { mon }
    save.inventory = save.inventory or {}
    save.inventory.GS_BALL = nil
    ok(Phone.addContact(save, rivals.Kris.PHONE_INDEX) ~= false, "Kris's number held")

    local function titles()
      local t = {}
      for _, e in ipairs(agenda.guide()) do t[#t + 1] = e.title end
      return t
    end
    local function has(list, want)
      for _, v in ipairs(list) do if v == want then return true end end
      return false
    end
    local function due()
      local t = {}
      for _, c in ipairs(agenda.calls({})) do t[#t + 1] = c.id end
      return t
    end
    local function ringAndShoot(id, what)
      local okR, why = agenda.ringNow(id)
      if not ok(okR, "ring %s (%s)", id, tostring(why)) then return end
      local lines = {}
      local TextBox = require("src.render.TextBox")
      local newBox = TextBox.new
      TextBox.new = function(g, text, ...)
        lines[#lines + 1] = (tostring(text):gsub("[\n\v\f]", " "))
        return newBox(g, text, ...)
      end
      U.wait(200)
      local shotDone = false
      for _ = 1, 400 do
        if not shotDone and #lines >= 2 then
          U.wait(120)
          shot(what)
          shotDone = true
        end
        if not world:scriptRunning() and not world.queuedScript then break end
        press("a", 10)
      end
      TextBox.new = newBox
      print("[hints] call " .. id .. ": " .. table.concat(lines, " | "))
      ok(not world:scriptRunning(), "the call is over")
      return lines
    end

    -- ------------------------------------------------------------ before
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(60)
    ok(ex.stage() == "wait", "before the Hall of Fame: wait (%s)", ex.stage())
    ok(not has(titles(), "Celebi"), "no Celebi in the GUIDE yet")
    ok(not has(due(), "gleaming_celebi.call_ball"), "no call yet")

    -- ------------------------------------------------------------ the ball
    local hof = HallOfFame.record(save)
    hof.entered, hof.count = true, 1
    ok(ex.stage() == "ball", "after the Hall of Fame: the receptionist (%s)", ex.stage())
    local t = titles()
    print("[hints] GUIDE: " .. table.concat(t, ", "))
    ok(has(t, "Celebi") and not has(t, "The shrine again"), "the GUIDE has Celebi, not The shrine again")
    ok(has(due(), "gleaming_celebi.call_ball"), "Kris's first call is due")

    -- The GUIDE entry in the Pokegear.
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    game:openStartMenuItem("pokegear")
    local gear
    for _ = 1, 180 do
      local top = game.stack:top()
      if top and top.screenId == "Gen2Pokegear" then gear = top break end
      U.wait(1)
    end
    if ok(gear ~= nil, "the Pokegear opened") then
      U.wait(20)
      for _ = 1, 3 do press("right") end
      press("a", 10)
      local Card = agenda.Card
      local st = Card.state(gear)
      st.page, st.day = "week", 0
      U.wait(6)
      press("right", 10)
      local idx
      for i, r in ipairs(Card.last.rows or {}) do if r.title == "Celebi" then idx = i end end
      if ok(st.page == "guide" and idx ~= nil, "the GUIDE page lists Celebi (row %s)", tostring(idx)) then
        for _ = 2, idx do press("down") end
        shot("guide-list")
        press("a", 10)
        local read = Card.last.read
        ok(read ~= nil, "the entry opens: %s", table.concat(read and read.lines or {}, " / "))
        shot("guide-celebi")
        press("b", 10)
      end
      for _ = 1, 10 do
        local top = game.stack:top()
        if not (top and top.screenId == "Gen2Pokegear") then break end
        press("b", 8)
      end
    end

    local lines = ringAndShoot("gleaming_celebi.call_ball", "call-receptionist") or {}
    local said = table.concat(lines, " ")
    ok(said:find("receptionist") ~= nil, "Kris names the receptionist")

    -- The receptionist gives the ball: the first call is no longer due.
    local mat
    for _, w in ipairs(data.gen2Maps.GOLDENROD_POKECENTER_1F.warps or {}) do
      if w.destMap == "GOLDENROD_CITY" then mat = mat or w end
    end
    world:warpToMapId("GOLDENROD_POKECENTER_1F", mat.x, mat.y - 1, "down")
    U.wait(200)
    U.tap(game, "down")
    U.wait(60)
    for _ = 1, 120 do
      local idle = not (world.vm and world.vm:running()) and game.stack:top() == game.overworld
      if idle and not world:busy() then break end
      U.tap(game, "a")
      U.wait(12)
    end
    ok((save.inventory.GS_BALL or 0) == 1, "the receptionist gave the GS Ball")
    ok(ex.stage() == "kurt", "the stage moves on to Kurt (%s)", ex.stage())
    ok(not has(due(), "gleaming_celebi.call_ball"), "the first call is no longer due")

    -- ------------------------------------------------------------ records
    local function mark()
      for _, m in ipairs(records.marks()) do if m.key == "celebi" then return m end end
    end
    local m = mark()
    ok(m ~= nil and m.label == "Celebi", "RECORDS 2 has a CELEBI mark")
    ok(m and not m.met, "not met before the trip")
    local function dexAll()
      for _, r in ipairs(records.completion().rows) do if r.key == "dex" then return r.all end end
    end
    local withCelebi = dexAll()
    loader.modOptions.gleaming_celebi = loader.modOptions.gleaming_celebi or {}
    loader.modOptions.gleaming_celebi.celebi = false
    local without = dexAll()
    loader.modOptions.gleaming_celebi.celebi = true
    ok(withCelebi == without + 1, "COMPLETION's Pokedex: %s with the event on, %s off", tostring(withCelebi),
      tostring(without))

    -- ------------------------------------------------------------ again
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(60)
    ok(ex.debugJump("again"), "jump: a Celebi caught")
    ok(ex.stage() == "again", "the stage: the shrine again (%s)", ex.stage())
    ok(save.party[1] and save.party[1].species == "CELEBI", "a Celebi leads the party")
    t = titles()
    ok(has(t, "Celebi") and has(t, "The shrine again"), "the GUIDE has both entries")
    ok(has(due(), "gleaming_celebi.call_again"), "Kris's second call is due")
    lines = ringAndShoot("gleaming_celebi.call_again", "call-shrine") or {}
    ok(table.concat(lines, " "):find("shrine") ~= nil, "Kris names the shrine")

    -- ------------------------------------------------------------ the trip won
    ex.setTrip("won")
    ok(ex.stage() == "done", "the trip won: done (%s)", ex.stage())
    m = mark()
    ok(m and m.met, "the CELEBI mark is met")
    ok(not has(due(), "gleaming_celebi.call_again"), "the second call is no longer due")
    ex.setTrip(nil)
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[hints] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
