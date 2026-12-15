-- Gleaming Moveset: a TM ball picked up and a TM gift given stay so after a
-- save and a reload (src/SavedFlags.lua; the engine's load drops flags past
-- Crystal's 2048, and the mod's are 4096 on).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_split gleaming_moveset" \
--     tools/driver.sh mods/gleaming_moveset/tests/drivers/saved_flags.lua
local U = require("tests.drivers.util")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[saved] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local run = function()
    U.wait(60)
    local Places = require("mods.gleaming_moveset.src.Places")
    local Save = require("src.core.gen2.Save")
    local events = game.world.events
    events:set(Places.ballFlag(1), true)
    events:set(Places.giftFlag(1), true)
    ok(game:writeSave() ~= false, "the game saved")
    local back = Save.load(game.save.version, game.data)
    if ok(back ~= nil, "the save is read back") then
      game:continueGame(back)
      U.wait(120)
      events = game.world.events
      ok(events:get(Places.ballFlag(1)), "the TM ball stays picked up")
      ok(events:get(Places.giftFlag(1)), "the TM gift stays given")
      ok(not events:get(Places.ballFlag(2)), "another ball still there")
    end
    print("[saved] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[saved] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
