-- Gleaming House PR 11 (docs/dev/house-plan.md) in the real game: Nora's
-- number and her calls.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_house gleaming_agenda" \
--     tools/driver.sh mods/gleaming_house/tests/drivers/phone.lua
--
-- Buying the house gives her number (it can't be deleted); at four badges
-- nothing is due; at five she calls outside about the GARDEN and the
-- GARDENER, once; not inside; calling her names what is open; the AGENDA's
-- YOU page has the upgrades' row.  Shots in SHOT_DIR (phone-*.png).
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
    U.still(game, ("%s/phone-%d-%s.png"):format(out, shots, what))
  end

  U.wait(60)
  local all = game.mods and game.mods.exports or {}
  local ex = all.gleaming_house
  if not ok(ex and ex.phone and ex.Phone and ex.Desk, "the mod is loaded") then return finish() end
  if not game.save then U.newGame(game) U.wait(60) end
  local Desk, Upgrades, P = ex.Desk, ex.Upgrades, ex.Phone
  local NoraPhone = require("mods.gleaming_house.src.NoraPhone")
  local EnginePhone = require("src.core.gen2.Phone")
  local world, save = game.world, game.save

  -- Every text box's words, in order.
  local said = {}
  local showRaw = world.vm.showRaw
  world.vm.showRaw = function(vm, text, ...)
    said[#said + 1] = tostring(text)
    return showRaw(vm, text, ...)
  end
  local asking = false
  local yesorno = world.vm.yesornoFn
  world.vm.yesornoFn = function(onChoose)
    asking = true
    return yesorno(function(...) asking = false return onChoose(...) end)
  end
  local function idle()
    return not world:scriptRunning() and not world.queuedScript and game.stack:top() == game.overworld
  end
  local function closeText(what)
    for i = 1, 300 do
      if idle() then break end
      if what and i == 4 then shot(what) end
      U.tap(game, "a") U.wait(6)
    end
    U.wait(20)
  end
  local function advanceTo(limit)
    for _ = 1, limit or 60 do
      if idle() then return false end
      if asking then return true end
      U.tap(game, "a") U.wait(8)
    end
    return false
  end
  local function setBadges(n)
    local names = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" }
    save.player.badges = {}
    for i = 1, math.min(n, 8) do save.player.badges[names[i]] = true end
  end
  local function heard(word)
    for _, t in ipairs(said) do if t:find(word, 1, true) then return true end end
    return false
  end

  -- ---------------------------------------------------------- the number
  ex.setOwned(false)
  for _, key in ipairs(Upgrades.ORDER) do ex.markUpgrade(key, false) end
  ex.store():set(P.KEY, nil)
  EnginePhone.removeContact(save, P.INDEX)
  setBadges(4)
  world:setMoney(0, 30000)
  ok(EnginePhone.CONTACTS[P.INDEX] and EnginePhone.CONTACTS[P.INDEX].name == "NORA", "NORA is a contact (39)")
  ok(EnginePhone.canDelete(P.INDEX) == false, "her number can't be deleted")
  world:warpToMapId("GOLDENROD_CITY", 24, 27, "down") U.wait(60)
  world:warpToMapId(Desk.MAP, 13, 5, "right") U.wait(90)
  world.player.facing = "right" U.wait(4)
  U.tap(game, "a") U.wait(30)
  ok(advanceTo(), "Nora asks to buy")
  U.tap(game, "a") U.wait(60)
  closeText("number")
  ok(ex.owned(), "the house is bought")
  ok(heard("number"), "she gives her number")
  ok(ex.phone.hasNumber(), "NORA is in the phone")
  ok(P.registered(ex.store()), "registered: what is open now counts as told")
  ok(#ex.phone.due() == 0, "four badges: no call due")

  -- ---------------------------------------------------------- the call
  setBadges(5)
  local due = ex.phone.due()
  ok(#due == 2 and due[1] == "garden" and due[2] == "gardener", "five badges: GARDEN and GARDENER due (%s)",
    table.concat(due, ","))
  -- Inside, no call.
  ok(ex.phone.ring() == false, "no call inside the store")
  world:warpToMapId("GOLDENROD_CITY", 24, 28, "down") U.wait(90)
  said = {}
  ok(ex.phone.ring() == true, "outside, she calls")
  U.wait(30)
  local text = game.data.gen2Text[NoraPhone.CALL] or ""
  ok(text:find("GARDEN", 1, true) and text:find("and GARDENER", 1, true), "the call names them")
  closeText("call")
  ok(#ex.phone.due() == 0, "told once: nothing due after")
  ok(ex.phone.ring() == false, "no second call")

  -- ---------------------------------------------------------- calling her
  local call = EnginePhone.call(save, P.INDEX, { clock = { day = 1, hour = 12, minute = 0 }, map = world.map.def })
  ok(call and call.scriptKey == NoraPhone.CALLEE, "calling her runs her answer (%s)", tostring(call and call.scriptKey))
  local answer = ex.phone.answer()
  ok(answer:find("GARDEN", 1, true), "she names what is open")
  local name, class = EnginePhone.contactName(P.INDEX, game.data.trainers)
  world.queuedScript = require("src.core.gen2.PhoneRing").script({ contact = P.INDEX, scriptKey = NoraPhone.CALLEE },
    name, class)
  U.wait(30)
  closeText("answer")
  for _, key in ipairs(Upgrades.ORDER) do ex.markUpgrade(key, true) end
  ok(ex.phone.answer():find("Nothing new", 1, true), "all bought: nothing new")

  -- ---------------------------------------------------------- the AGENDA
  local agenda = all.gleaming_agenda
  if agenda and agenda.rows then
    ex.markUpgrade("gardener", false)
    local found
    for _, r in ipairs(agenda.rows("you") or {}) do
      if r.title == "House upgrades" then found = r end
    end
    ok(found and found.count == 1, "the AGENDA's YOU: House upgrades 1")
  end

  -- ---------------------------------------------------------- a full phone
  ex.setOwned(false)
  ex.store():set(P.KEY, nil)
  EnginePhone.removeContact(save, P.INDEX)
  for id = 1, 37 do
    if EnginePhone.CONTACTS[id] then EnginePhone.addContact(save, id) end
  end
  if EnginePhone.openSlot(save, P.INDEX) ~= nil then
    -- Gleaming Pokegear's PHONE BOOK has room for every number.
    print("[phone] skip a full phone: this phone has room for every number")
    return finish()
  end
  ok(true, "the phone is full")
  world:setMoney(0, 30000)
  world:warpToMapId(Desk.MAP, 13, 5, "right") U.wait(90)
  world.player.facing = "right" U.wait(4)
  said = {}
  U.tap(game, "a") U.wait(30)
  advanceTo()
  U.tap(game, "a") U.wait(60)
  closeText()
  ok(ex.owned() and not ex.phone.hasNumber() and heard("full"), "full: she says so, no number")
  finish()
end
