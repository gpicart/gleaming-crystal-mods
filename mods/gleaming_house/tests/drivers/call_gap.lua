-- Calls from different mods kept apart (src/CallGap.lua) in the real game.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_house gleaming_moveset gleaming_split" \
--     tools/driver.sh mods/gleaming_house/tests/drivers/call_gap.lua
--
-- Four badges outside, Elm's number held: the house-for-sale call and
-- Gleaming Moveset's TM calls are all due at once.  Steps are sent one by
-- one (the engine's world.stepped); every call must come 64 steps or more
-- after the one before.
local U = require("tests.drivers.util")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[call_gap] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[call_gap] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local all = game.mods and game.mods.exports or {}
  local ex = all.gleaming_house
  if not ok(ex and ex.phone, "the house is loaded") then return finish() end
  if not game.save then U.newGame(game) U.wait(60) end
  local Runtime = require("src.mods.Runtime")
  local EnginePhone = require("src.core.gen2.Phone")
  local world, save = game.world, game.save
  local SaleCall = require("mods.gleaming_house.src.SaleCall")

  ex.setOwned(false)
  ex.store():set(SaleCall.SAVE, nil)
  EnginePhone.addContact(save, 4)
  local names = { "ZEPHYR", "HIVE", "PLAIN", "FOG" }
  save.player.badges = {}
  for _, n in ipairs(names) do save.player.badges[n] = true end
  world:warpToMapId("GOLDENROD_CITY", 24, 28, "down") U.wait(90)

  local step, calls = 0, {}
  local receive = world.receivePhoneCall
  world.receivePhoneCall = function(w, call, ...)
    calls[#calls + 1] = { step = step, key = call and call.scriptKey }
    print(("[call_gap] call %s at step %d"):format(tostring(call and call.scriptKey), step))
    return receive(w, call, ...)
  end
  local function idle()
    return not world:scriptRunning() and not world.queuedScript and game.stack:top() == game.overworld
  end
  for _ = 1, 400 do
    step = step + 1
    Runtime.emit("world.stepped", { mapId = world.map.id, x = 24, y = 28, tile = 0 })
    U.wait(1)
    for _ = 1, 300 do
      if idle() then break end
      U.tap(game, "a") U.wait(6)
    end
  end
  ok(#calls >= 2, "at least two calls rang (%d)", #calls)
  local sale = false
  for i, c in ipairs(calls) do
    if c.key == SaleCall.KEY then sale = true end
    if i > 1 then
      local d = c.step - calls[i - 1].step
      ok(d >= 64, "call %d came %d steps after the one before", i, d)
    end
  end
  ok(sale, "the house-for-sale call was one of them")
  finish()
end
