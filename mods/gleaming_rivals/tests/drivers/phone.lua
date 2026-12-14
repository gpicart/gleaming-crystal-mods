-- Gleaming Rivals: Cap and Laser's phone, calls and tips
-- (docs/dev/cap-laser-plan.md, pull request 5; src/CapLaserPhone.lua and
-- src/Tips.lua).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     DRIVER_MODS="gleaming_ui gleaming_rivals gleaming_comforts gleaming_agenda gleaming_rematch" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/phone.lua
--
-- Cap's first battle in the Violet gate: after his line he gives his
-- number (the box and the jingle) and it is in the phone, for good.  With
-- a badge and Gleaming Comforts (EFFECTIVENESS off) he has a tip: he is in
-- the random callers' draw, calling him from the Pokegear tells it, and a
-- second call gets his idle line.  With Laser's number held, the AGENDA's
-- rematch call rings as Laser's.
-- Shots in SHOT_DIR (phone-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[phone] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[phone] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.shot(game, ("%s/phone-%d-%s.png"):format(out, shots, what))
  end
  local function press(btn, n)
    U.tap(game, btn)
    U.wait(n or 8)
  end
  local DELTA = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }

  local run = function()
    U.wait(60)
    local loader = game.mods
    local ex = loader.exports.gleaming_rivals
    if not ok(ex and ex.CapLaserPhone and ex.Tips, "the phone is in") then return finish() end
    local E, P = ex.Encounters, ex.CapLaserPhone
    local Phone = require("src.core.gen2.Phone")
    local world, save, data = game.world, game.save, game.data
    local events = world.events
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
    events:set(ids.EVENT_GOT_A_POKEMON_FROM_ELM, true)
    local EngineFlags = require("src.core.gen2.EngineFlags")
    for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(f), true)
    end
    save.player.badges = save.player.badges or {}
    Phone.addContact(save, ex.Kris.PHONE_INDEX)
    local Mon = require("src.battle.gen2.Mon")
    local list = {}
    for i, id in ipairs({ "ICE_BEAM", "PSYCHIC_M", "THUNDERBOLT", "FLAMETHROWER" }) do
      list[i] = { id = id, pp = 40, maxPp = 40 }
    end
    local m = Mon.new(data, "MEWTWO", 100, { moves = list })
    Mon.stampOT(save, m)
    save.party = { m }
    ok(not Phone.hasContact(save, P.INDEX.cap), "no number before the battle")

    -- Cap's first battle.
    local b = E.byKey("cap").battles[1]
    local trig = {}
    for _, t in ipairs(b.triggers) do trig[t[1] .. "," .. t[2]] = true end
    local cell, away
    for _, t in ipairs(b.triggers) do
      for _, dir in ipairs({ "down", "up", "left", "right" }) do
        local d = DELTA[dir]
        if not cell and not trig[(t[1] + d[1]) .. "," .. (t[2] + d[2])] then
          world:warpToMapId(b.map, t[1], t[2], "down")
          U.wait(30)
          if world.map:isWalkableCell(t[1] + d[1], t[2] + d[2]) then cell, away = t, dir end
        end
      end
    end
    if not ok(cell ~= nil, "a trigger with a free cell beside it") then return finish() end
    world:warpToMapId(b.map, cell[1] + DELTA[away][1], cell[2] + DELTA[away][2], "down")
    U.wait(60)
    local back = ({ up = "down", down = "up", left = "right", right = "left" })[away]
    U.hold(game, back, 12)
    U.wait(10)
    ok(world:scriptRunning(), "Cap's scene starts")
    local boxShot = false
    for _ = 1, 4000 do
      if not boxShot and events:get(P.GIVEN_FLAG.cap) then
        boxShot = true
        U.wait(120)
        shot("number")
        press("a", 120)
        shot("registered")
      end
      press("a", 6)
      if events:get(E.wonFlag("cap", 1)) and not world:scriptRunning()
          and game.stack:top() == game.overworld then break end
    end
    ok(events:get(E.wonFlag("cap", 1)), "battle 1 is over")
    ok(boxShot, "the number's box came up")
    ok(Phone.hasContact(save, P.INDEX.cap), "CAP is in the phone")
    ok(not Phone.canDelete(P.INDEX.cap), "and cannot be deleted")
    local c = Phone.CONTACTS[P.INDEX.cap]
    ok(c and c.name == "CAP", "named CAP (%s)", tostring(c and c.name))

    -- A tip.
    world:setEngineFlag(EngineFlags.id("ENGINE_ZEPHYRBADGE"), true)
    local comforts = loader.exports.gleaming_comforts
    ok(comforts and not comforts.effectivenessOn(), "EFFECTIVENESS off")
    ex.refreshPhone(world.map.id)
    local rec = loader.modSave.gleaming_rivals.tips or {}
    ok(ex.Tips.pending(rec, "cap") ~= nil, "Cap has a tip waiting (%s)",
      tostring(ex.Tips.pending(rec, "cap") and ex.Tips.pending(rec, "cap").key))
    ok(c.callerTime == P.ANYTIME, "so he is in the callers' draw")
    world:warpToMapId("ROUTE_31", 20, 10, "down")
    U.wait(60)
    local function callHim(what)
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
      if not ok(gear ~= nil, "%s: the Pokegear opened", what) then return end
      U.wait(20)
      gear:callContact(P.INDEX.cap)
      U.wait(160)
      shot(what .. "-1")
      press("a", 120)
      shot(what .. "-2")
      press("a", 120)
      shot(what .. "-3")
      press("a", 40)
      for _ = 1, 40 do
        local top = game.stack:top()
        if not (top and top.screenId == "Gen2Pokegear") and not world:scriptRunning() then break end
        press("b", 10)
      end
    end
    callHim("tip")
    rec = loader.modSave.gleaming_rivals.tips or {}
    ok(rec.told and rec.told.effect == true, "the EFFECTIVENESS tip is told")
    ok(c.callerTime == 0, "nothing more to tell: he doesn't call")
    callHim("idle")
    rec = loader.modSave.gleaming_rivals.tips or {}
    ok((rec.turn or {})["cap:out"] == 1, "the idle call turned no greeting")

    -- Laser's AGENDA call.
    ok(Phone.addContact(save, P.INDEX.laser) ~= false, "Laser's number held")
    local by = ex.callerFor("gleaming_rematch.call")
    ok(by and by.contact == P.INDEX.laser, "the rematch call is Laser's")
    local rematch = loader.exports.gleaming_rematch
    if rematch and rematch.setRedBeaten then rematch.setRedBeaten(true) end
    U.wait(30)
    local agenda = loader.exports.gleaming_agenda
    local okRing, why = agenda.ringNow("gleaming_rematch.call")
    ok(okRing, "the AGENDA rings (%s)", tostring(why))
    U.wait(200)
    shot("laser-ring")
    press("a", 120)
    shot("laser-call")
    for _ = 1, 400 do
      if not world:scriptRunning() then break end
      press("a", 10)
    end
    ok(not world:scriptRunning(), "the call is over")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[phone] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
