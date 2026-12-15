-- The marts' TMs by badge and the two calls about them (src/Places.lua,
-- src/MartCalls.lua), in the real game.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_moveset/tests/drivers/mart_calls.lua
--
-- Checks: with no badge Violet's mart sells none of the mod's TMs; with
-- Falkner's badge it does once a map is entered; outside, the marts' call
-- rings (Cap with Gleaming Rivals and his number, else Elm) and is told
-- once; with the eight badges Goldenrod's floor has ICE BEAM and the
-- Goldenrod call rings.  Screenshots in SHOT_DIR.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[martcalls] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[martcalls] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function has(list, x)
    for _, v in ipairs(list or {}) do if v == x then return true end end
    return false
  end

  U.wait(60)
  local loader = game.mods
  local ex = loader.exports.gleaming_moveset
  if not ok(ex and ex.ringMartCall, "Gleaming Moveset loaded") then return finish() end
  if not (game.save and game.world) then U.newGame(game) end
  local world, save = game.world, game.save
  local lists = game.data.gen2Marts.lists
  local rivals = loader.exports.gleaming_rivals
  local Phone = require("src.core.gen2.Phone")

  -- The driver's new game skips Elm's lab, where his number is given.
  Phone.addContact(save, ex.MartCalls.ELM)
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(60)
  ok(not has(lists[3], "TM_AERIAL_ACE"), "no badge: Violet has no AERIAL ACE")
  save.player.badges.ZEPHYR = true
  world:warpToMapId("ROUTE_30", 7, 30, "up")
  U.wait(60)
  ok(has(lists[3], "TM_AERIAL_ACE"), "Falkner's badge: Violet sells AERIAL ACE")

  local function ring(id, name)
    -- Another mod's box (the COMPLETION badge count) may be up: the call
    -- waits for it, as in the game.
    for i = 1, 900 do
      if not game.stack:top() and world:acceptsMenuInput() and not world:scriptRunning()
        and not world:busy() then break end
      if i % 60 == 0 then U.tap(game, "a") end
      U.wait(1)
    end
    local rang, why = ex.ringMartCall()
    U.wait(5)
    ok(world:scriptRunning() and why == name, "%s: the phone rings (%s, %s)", id, tostring(rang), tostring(why))
    local told = (loader.modSave.gleaming_moveset or {}).told or {}
    ok(told[id] == true, "%s: told", id)
    U.wait(200)
    U.shot(game, ("%s/martcalls-%s-ring.png"):format(out, id))
    for i = 1, 6 do
      U.tap(game, "a")
      U.wait(30)
      if i == 2 then U.shot(game, ("%s/martcalls-%s-%s.png"):format(out, id, name)) end
    end
    for _ = 1, 400 do
      if not world:scriptRunning() then break end
      U.tap(game, "a")
      U.wait(10)
    end
    ok(not world:scriptRunning(), "%s: the call ends", id)
  end

  local capName = "elm"
  if rivals and rivals.CapLaserPhone then
    Phone.addContact(save, rivals.CapLaserPhone.INDEX.cap)
    capName = "cap"
  end
  ring("marts", capName)
  ex.ringMartCall()
  U.wait(5)
  ok(not world:scriptRunning(), "said once: no second ring")

  -- Five badges: the egg-move tutor's stronger moves.
  for _, b in ipairs({ "HIVE", "PLAIN", "FOG", "STORM" }) do save.player.badges[b] = true end
  ring("egg5", capName)
  for _, b in ipairs({ "MINERAL", "GLACIER", "RISING" }) do save.player.badges[b] = true end
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(60)
  ok(has(lists[10], "TM_ICE_BEAM") and not has(lists[17], "TM_ICE_BEAM"),
    "eight badges: ICE BEAM at Goldenrod 5F, never at Mahogany")
  local krisName = "elm"
  if rivals and rivals.Kris then
    Phone.addContact(save, rivals.Kris.PHONE_INDEX)
    krisName = "kris"
  end
  ring("goldenrod", krisName)
  ring("egg8", "elm")
  finish()
end
