-- Gleaming Pokegear PR 2 in the real game: the phone card.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_pokegear/tests/drivers/phone.lua
--
-- Gives the player Mom, Elm and six trainers (with a hole in wPhoneList),
-- Joey ready for a rematch, Beverly holding a Nugget and Ralph's swarm on,
-- then checks on the phone card: the list has no empty row and starts on
-- the first number; up and down walk the held numbers and scroll; the rows
-- carry names, class and place, and the marks; SELECT opens a number's card
-- (up and down: the next number, B back to the list); A opens the menu and
-- DELETE takes out the number picked, not the slot under the cursor; a call
-- shows its lines in the box; B on the list goes home; POKEGEAR CRYSTAL
-- draws Crystal's card; PHONE BOOK NO LIMIT holds more than ten (CRYSTAL
-- refuses a new one but keeps them); PHONE OFFERS KEEP leaves the rematch
-- and the Nugget after the daily reset (DAILY drops them).  Shots in SHOT_DIR (phone-<n>-<what>.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Phone = require("src.core.gen2.Phone")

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

  local run = function()
    U.wait(60)
    local loader = game.mods
    local exports = loader.exports.gleaming_pokegear
    if not ok(exports and exports.installed, "the mod is in") then return finish() end
    local function setGear(value)
      loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
      loader.modOptions.gleaming_pokegear.gear = value
    end
    local world, save = game.world, game.save
    world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
    -- Gold and Silver keep a rematch in an event flag and have no gift or
    -- news flags (GLEAMING_DRIVER_VERSION: tools/driver.sh).
    local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
    local flags = { "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }
    if crystal then
      for _, n in ipairs({ "ENGINE_JOEY_READY_FOR_REMATCH", "ENGINE_BEVERLY_HAS_NUGGET", "ENGINE_QWILFISH_SWARM" }) do
        flags[#flags + 1] = n
      end
    end
    for _, n in ipairs(flags) do
      world:setEngineFlag(EngineFlags.id(n), true)
    end
    local function idOf(member)
      for id, c in pairs(Phone.CONTACTS) do
        if c.member == member then return id end
      end
      return nil
    end
    if not crystal then
      ok(Phone.setRematchReady(world.events, idOf("JOEY1"), true), "Joey's rematch event set")
    end
    local ids = { Phone.PHONECONTACT_MOM, Phone.PHONECONTACT_ELM }
    for _, m in ipairs({ "JOEY1", "WADE1", "RALPH1", "BEVERLY1", "LIZ1", "TODD1" }) do
      ids[#ids + 1] = idOf(m)
    end
    ok(#ids == 8, "eight numbers to give (%d)", #ids)
    for _, id in ipairs(ids) do Phone.addContact(save, id) end
    Phone.removeContact(save, idOf("WADE1"))
    Phone.addContact(save, idOf("WADE1"))
    -- A hole: Liz out again.
    Phone.removeContact(save, idOf("LIZ1"))
    local held = 0
    for _, id in ipairs(Phone.contacts(save)) do if id ~= 0 then held = held + 1 end end
    ok(held == 7, "seven numbers held (%d)", held)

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
    if not ok(gear ~= nil, "the Pokegear opened") then return finish() end
    U.wait(20)
    local n = 0
    local function drawnOnce()
      local want = exports.phoneDrawn() + 1
      for _ = 1, 300 do
        if exports.phoneDrawn() > want then return end
        U.wait(1)
      end
    end
    local function shot(what)
      n = n + 1
      drawnOnce()
      U.still(game, ("%s/phone-%d-%s.png"):format(out, n, what))
    end
    local function press(btn, wait)
      U.tap(game, btn)
      U.wait(wait or 6)
    end
    local function cardId() return gear:card() and gear:card().id end

    press("right")
    press("a", 12)
    ok(cardId() == "phone", "the dock opens the phone")
    drawnOnce()
    local v = gear.gleamingPhoneView
    ok(v and #v.rows == 4 and v.below and not v.above, "four rows, more below (%s)", v and #v.rows or "?")
    ok(v and v.rows[1].name == "Mom", "the first row is Mom (%s)", v and v.rows[1].name or "?")
    shot("list")
    press("down")
    press("down")
    drawnOnce()
    v = gear.gleamingPhoneView
    local joey = v.rows[3]
    ok(joey and joey.name == "Joey" and joey.className == "Youngster" and joey.place == "Route 30",
      "Joey, Youngster, Route 30 (%s, %s, %s)", joey and joey.name, joey and joey.className, joey and joey.place)
    ok(joey and joey.marks[1] and joey.marks[1].kind == "rematch", "Joey wants a rematch")
    shot("list-joey")
    for _ = 1, 6 do press("down") end
    drawnOnce()
    v = gear.gleamingPhoneView
    ok(gear.phoneScroll == 3 and gear.phoneCursor == 3, "down stops at the seventh number (%d+%d)",
      gear.phoneScroll, gear.phoneCursor)
    ok(v.above and not v.below, "more above, none below")
    local list = gear:phoneList()
    local last = 0
    for _, id in ipairs(list) do if id ~= 0 then last = id end end
    ok(gear:phoneSelection() == last, "the last held number (holes out)")
    shot("list-end")
    press("up")
    press("up")
    ok(gear:phoneSelection() == idOf("RALPH1") or gear:phoneSelection() == idOf("BEVERLY1"),
      "up walks back (%d)", gear:phoneSelection())

    -- Joey's card.
    for _ = 1, 10 do if gear:phoneSelection() == idOf("JOEY1") then break end press("up") end
    press("select", 10)
    ok(gear.gleamingInfo, "SELECT opens the number's card")
    drawnOnce()
    local info = gear.gleamingPhoneView and gear.gleamingPhoneView.info
    if crystal then
      ok(info and info.day and info.day.weekday == 1, "Joey calls on Mondays")
    else
      -- Gold and Silver have no day-call flags: the card names no day.
      ok(info and info.day == nil, "Joey's card names no day (no day-call flags)")
    end
    shot("info-joey")
    press("down", 10)
    drawnOnce()
    info = gear.gleamingPhoneView.info
    ok(info and info.id == gear:phoneSelection() and info.id ~= idOf("JOEY1"), "down: the next number's card")
    for _ = 1, 10 do if gear:phoneSelection() == idOf("BEVERLY1") then break end press("down") end
    shot("info-beverly")
    for _ = 1, 10 do if gear:phoneSelection() == Phone.PHONECONTACT_MOM then break end press("up") end
    shot("info-mom")
    press("b", 10)
    ok(not gear.gleamingInfo and cardId() == "phone", "B closes the card, back on the list")

    -- The menu and Delete.
    for _ = 1, 10 do if gear:phoneSelection() == idOf("RALPH1") then break end press("down") end
    press("a", 10)
    ok(gear.phoneSubmenu == "callDeleteCancel", "A opens Call/Delete/Cancel")
    press("down")
    shot("menu")
    press("a", 10)
    ok(not Phone.hasContact(save, idOf("RALPH1")), "Delete took out Ralph")
    ok(Phone.hasContact(save, idOf("BEVERLY1")) and Phone.hasContact(save, idOf("JOEY1")), "and nobody else")

    -- A call.
    for _ = 1, 10 do if gear:phoneSelection() == Phone.PHONECONTACT_MOM then break end press("up") end
    press("a", 10)
    press("a", 30)
    ok(gear.call ~= nil, "A, A calls Mom")
    shot("call")
    for _ = 1, 40 do
      if not gear.call and game.stack:top() == gear then break end
      press("a", 10)
    end
    ok(gear.call == nil, "the call ended")
    press("b", 10)
    ok(cardId() == "clock", "B on the list goes home")

    setGear("crystal")
    press("a", 12)
    if cardId() ~= "phone" then gear:switchCard("phone") end
    U.wait(20)
    local before = exports.phoneDrawn()
    U.wait(20)
    ok(exports.phoneDrawn() == before, "CRYSTAL: Crystal's phone card")
    shot("crystal")
    setGear("gleaming")

    -- PHONE BOOK NO LIMIT: past Crystal's ten.
    local given = 0
    for _, m in ipairs({ "LIZ1", "RALPH1", "JACK1", "HUEY1", "GAVEN1", "BETH1", "JOSE1", "REENA1",
        "GINA1", "ALAN1", "DANA1", "CHAD1" }) do
      local id = idOf(m)
      if id and Phone.addContact(save, id) then given = given + 1 end
    end
    held = 0
    for _, id in ipairs(Phone.contacts(save)) do if id ~= 0 then held = held + 1 end end
    ok(exports.unlimited() and held > 10, "NO LIMIT: %d numbers held (%d given now)", held, given)
    ok(Phone.CONTACT_LIST_SIZE > 10, "the book has %d slots", Phone.CONTACT_LIST_SIZE)
    gear:switchCard("phone")
    U.wait(10)
    for _ = 1, 20 do press("down", 3) end
    drawnOnce()
    v = gear.gleamingPhoneView
    ok(gear:phoneSelection() ~= 0 and v and v.above and not v.below, "the list reaches the last of %d", held)
    shot("no-limit")
    loader.modOptions.gleaming_pokegear.book = "crystal"
    local okAdd = Phone.addContact(save, idOf("ERIN1") or idOf("PARRY1"))
    ok(not okAdd, "CRYSTAL: no new number past ten")
    ok(Phone.hasContact(save, idOf("CHAD1") or 0), "CRYSTAL: the numbers held stay")
    loader.modOptions.gleaming_pokegear.book = "nolimit"

    -- PHONE OFFERS KEEP: midnight leaves Joey's rematch and Beverly's Nugget.
    -- Gold and Silver never drop a rematch at midnight: nothing to keep.
    if not crystal then
      local Apricorns = require("src.core.gen2.Apricorns")
      Apricorns.dailyReset(save)
      ok(Phone.isReadyForRematch(world.events, idOf("JOEY1")), "Joey's rematch past midnight")
      ok(exports.failed() == nil, "no drawing error (%s)", tostring(exports.failed()))
      return finish()
    end
    local Apricorns = require("src.core.gen2.Apricorns")
    world:setEngineFlag(EngineFlags.id("ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON"), true)
    Apricorns.dailyReset(save)
    ok(world:engineFlag(EngineFlags.id("ENGINE_JOEY_READY_FOR_REMATCH")), "KEEP: Joey's rematch past midnight")
    ok(world:engineFlag(EngineFlags.id("ENGINE_BEVERLY_HAS_NUGGET")), "KEEP: Beverly's Nugget past midnight")
    ok(not world:engineFlag(EngineFlags.id("ENGINE_GOLDENROD_DEPT_STORE_SALE_IS_ON")), "the sale still ends")
    loader.modOptions.gleaming_pokegear.offers = "daily"
    Apricorns.dailyReset(save)
    ok(not world:engineFlag(EngineFlags.id("ENGINE_JOEY_READY_FOR_REMATCH")), "DAILY: Crystal's midnight")
    loader.modOptions.gleaming_pokegear.offers = "keep"
    ok(exports.failed() == nil, "no drawing error (%s)", tostring(exports.failed()))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[phone] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
