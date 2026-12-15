-- Gleaming Rivals: the mod's event flags survive a save and a reload
-- (src/SavedFlags.lua).  The engine's load drops every flag past Crystal's
-- 2048, and the mod's are 4600 on: before the fix a won battle or a done
-- meeting was not any more after a reload (Kris caught up again on the same
-- route, Cap came in late for a battle already fought).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_rivals" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/saved_flags.lua
--
-- 1. Cap's first two battles won, Kris's meeting 3 done, Falkner and Whitney
--    beaten: saved, loaded, all still won/done, nothing owed.
-- 2. A save from before the fix (Cap's number held, no flag of his): after
--    the load his first battle counts as fought, nothing owed.
local U = require("tests.drivers.util")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[saved] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[saved] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end
  local run = function()
    U.wait(60)
    local ex = game.mods.exports.gleaming_rivals
    local E, Meetings, Lab = ex.Encounters, ex.Meetings, ex.Lab
    local Save = require("src.core.gen2.Save")
    local Phone = require("src.core.gen2.Phone")
    local data = game.data
    local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
    local cap = E.byKey("cap")
    local function reload()
      ok(game:writeSave() ~= false, "the game saved")
      local back = Save.load(game.save.version, data)
      if not ok(back ~= nil, "the save is read back") then return false end
      game:continueGame(back)
      U.wait(120)
      return true
    end

    -- 1. Flags of ours, saved and loaded.
    local events = game.world.events
    for _, id in ipairs({ ids.EVENT_GOT_A_POKEMON_FROM_ELM, ids.EVENT_GOT_CYNDAQUIL_FROM_ELM,
        ids.EVENT_BEAT_FALKNER, ids.EVENT_BEAT_WHITNEY, Lab.FLAG_MET, Lab.FLAG_DONE }) do
      events:set(id, true)
    end
    events:set(E.wonFlag("cap", 1), true)
    events:set(E.wonFlag("cap", 2), true)
    events:set(Meetings.doneFlag(3), true)
    Phone.addContact(game.save, ex.CapLaserPhone.INDEX.cap)
    if not reload() then return finish() end
    events = game.world.events
    ok(events:get(E.wonFlag("cap", 1)) and events:get(E.wonFlag("cap", 2)), "Cap 1 and 2 still won")
    ok(events:get(Meetings.doneFlag(3)), "Kris's meeting 3 still done")
    ok(events:get(Lab.FLAG_DONE), "the lab battle still over")
    ok(events:get(ids.EVENT_BEAT_WHITNEY), "Crystal's own flag kept")
    ok(E.owed(cap, ex.rivalEnv()) == nil, "Cap owes no battle")

    -- 2. A save from before the fix: his number, no flag.
    events:set(E.wonFlag("cap", 1), false)
    events:set(E.wonFlag("cap", 2), false)
    events:set(ex.CapLaserPhone.GIVEN_FLAG.cap, false)
    events:set(ids.EVENT_BEAT_WHITNEY, false)
    if game.save.modData and game.save.modData.gleaming_rivals then
      game.save.modData.gleaming_rivals.flagBytes = nil
    end
    -- As an old save: written with nothing of ours kept.
    local ok1 = game:writeSave() ~= false
    local back = Save.load(game.save.version, data)
    if back and back.modData and back.modData.gleaming_rivals then back.modData.gleaming_rivals.flagBytes = nil end
    ok(ok1 and back ~= nil, "an old-style save")
    ok(E.owed(cap, ex.rivalEnv()) == 1, "before the load Cap's first battle reads as owed")
    game:continueGame(back)
    U.wait(120)
    events = game.world.events
    ok(events:get(E.wonFlag("cap", 1)), "after the load Cap 1 counts as fought (his number is held)")
    ok(events:get(ex.CapLaserPhone.GIVEN_FLAG.cap), "and his number as given")
    ok(E.owed(cap, ex.rivalEnv()) == nil, "nothing owed: no catch-up")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[saved] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
