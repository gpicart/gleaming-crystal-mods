-- The house-for-sale call (src/SaleCall.lua) in the real game.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_house" \
--     tools/driver.sh mods/gleaming_house/tests/drivers/sale_call.lua
--
-- Three badges: no call; four, inside: none; four, outside: Elm calls
-- about the house in Cherrygrove, once; a house owned before the call is
-- told silently.  Shots in SHOT_DIR (sale-call-*.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[sale_call] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[sale_call] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local all = game.mods and game.mods.exports or {}
  local ex = all.gleaming_house
  if not ok(ex and ex.phone and ex.phone.ringSale, "the mod is loaded") then return finish() end
  if not game.save then U.newGame(game) U.wait(60) end
  local SaleCall = require("mods.gleaming_house.src.SaleCall")
  local EnginePhone = require("src.core.gen2.Phone")
  local world, save = game.world, game.save

  local function idle()
    return not world:scriptRunning() and not world.queuedScript and game.stack:top() == game.overworld
  end
  local shots = 0
  local function closeText(what)
    for i = 1, 300 do
      if idle() then break end
      if what and i % 8 == 0 and i <= 64 then
        shots = shots + 1
        U.still(game, ("%s/sale-call-%d-%s.png"):format(out, shots, what))
      end
      U.tap(game, "a") U.wait(6)
    end
    U.wait(20)
  end
  local function setBadges(n)
    local names = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" }
    save.player.badges = {}
    for i = 1, math.min(n, 8) do save.player.badges[names[i]] = true end
  end
  local calls = {}
  local receive = world.receivePhoneCall
  world.receivePhoneCall = function(w, call, ...)
    calls[#calls + 1] = call
    return receive(w, call, ...)
  end

  ex.setOwned(false)
  ex.store():set(SaleCall.SAVE, nil)
  EnginePhone.addContact(save, SaleCall.ELM)

  setBadges(3)
  world:warpToMapId("GOLDENROD_CITY", 24, 28, "down") U.wait(90)
  ok(ex.phone.ringSale() == false, "three badges: no call")

  setBadges(4)
  world:warpToMapId("GOLDENROD_DEPT_STORE_1F", 13, 5, "right") U.wait(90)
  ok(ex.phone.ringSale() == false, "inside: no call")
  world:warpToMapId("GOLDENROD_CITY", 24, 28, "down") U.wait(90)
  local rang, who = ex.phone.ringSale()
  ok(rang == true and who == "elm", "four badges, outside: Elm calls (%s)", tostring(who))
  ok(calls[#calls] and calls[#calls].contact == SaleCall.ELM, "on Elm's contact")
  local text = game.data.gen2Text[SaleCall.KEY .. ":elm"] or ""
  ok(text:find("CHERRYGROVE", 1, true) and text:find("DEPT.STORE", 1, true), "he says where")
  U.wait(30)
  closeText("elm")
  ok(ex.phone.ringSale() == false, "once in a save")

  -- Owned before it rang: told without a call.
  ex.store():set(SaleCall.SAVE, nil)
  ex.setOwned(true)
  local before = #calls
  ok(ex.phone.ringSale() == false and #calls == before, "the house owned: no call")
  ok(ex.store():get(SaleCall.SAVE) == true, "and told")
  ex.setOwned(false)
  finish()
end
