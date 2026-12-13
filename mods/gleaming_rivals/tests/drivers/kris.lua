-- Gleaming Rivals PR 1 (docs/dev/rivals-plan.md): Kris at home
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_rivals" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/kris.lua
--
-- NB_GENDER=female plays as the girl (Kris is then Chris).
-- A save past Elm's lab that never saw the scene (src/Lab.lua). In the
-- neighbour's house of New Bark (Kris's home): the protagonist not chosen stands
-- by the stools with that protagonist's sprite; talking asks for the
-- number, A (yes) registers it; the number can't be deleted; talking again
-- gives the line for the badges; with two badges the line moves on; from
-- the Pokegear, calling the number gives the same line.
-- Shots in SHOT_DIR (kris-<n>-<what>.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Phone = require("src.core.gen2.Phone")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[kris] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[kris] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.still(game, ("%s/kris-%d-%s.png"):format(out, n, what))
  end

  local run = function()
    local wantGender = os.getenv("NB_GENDER")
    if wantGender then game.save.player = game.save.player or {} game.save.player.gender = wantGender end
    U.wait(60)
    local ex = game.mods.exports.gleaming_rivals
    if not ok(ex and ex.Kris, "the neighbour is in") then return finish() end
    local Kris = ex.Kris
    local who = Kris.who(game.save.player and game.save.player.gender)
    local id = Kris.PHONE_INDEX
    local world, save = game.world, game.save

    -- A save already past Elm's lab without the scene (the mod installed
    -- later): Kris is at home and asks for the number there.
    local ids = require("src.core.gen2.FlagIds").events(game.data.gen2Constants)
    world.events:set(ids.EVENT_GOT_A_POKEMON_FROM_ELM, true)
    world:warpToMapId("NEW_BARK_TOWN", 13, 6, "down")
    U.wait(40)
    world:warpToMapId("PLAYERS_NEIGHBORS_HOUSE", 5, 5, "up")
    U.wait(60)
    ok(Phone.CONTACTS[id] and Phone.CONTACTS[id].name == who.name, "the number is %s's (%s)",
      who.name, Phone.CONTACTS[id] and Phone.CONTACTS[id].name or "none")
    local object
    for _, o in ipairs(game.data.gen2Maps.PLAYERS_NEIGHBORS_HOUSE.objects) do
      if o.gleamingAgenda then object = o end
    end
    ok(object and object.sprite == who.sprite and object.x == 5 and object.y == 4,
      "%s stands by the stools (%s)", who.name, object and object.sprite or "none")
    ok(ex.krisState() == 0, "no number before talking")
    shot("room")

    -- The yes/no is the VM's own (no screen on the stack): A says yes.
    for _ = 1, 60 do
      U.tap(game, "a")
      U.wait(30)
      if Phone.hasContact(save, id) then break end
    end
    ok(Phone.hasContact(save, id), "yes registers the number")
    U.wait(30)
    shot("registered")
    for _ = 1, 10 do U.tap(game, "a") U.wait(40) end
    ok(Phone.canDelete(id) == false, "the number can't be deleted")
    ok(Phone.canDelete(Phone.PHONECONTACT_MOM) == false, "Mom still can't either")
    ok(ex.krisState() == 1, "the line is the first one (%d)", ex.krisState())

    -- The line before any badge.
    U.tap(game, "a")
    U.wait(90)
    shot("line-start")
    for _ = 1, 6 do U.tap(game, "a") U.wait(40) end

    -- Two badges: the Goldenrod line.
    world:setEngineFlag(EngineFlags.id("ENGINE_ZEPHYRBADGE"), true)
    world:setEngineFlag(EngineFlags.id("ENGINE_HIVEBADGE"), true)
    ok(ex.krisState() == 2, "two badges move the line on (%d)", ex.krisState())

    -- The Pokegear: outside, call the number.
    world:warpToMapId("NEW_BARK_TOWN", 13, 6, "down")
    U.wait(40)
    for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(f), true)
    end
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
    gear:switchCard("phone")
    U.wait(20)
    for _ = 1, 12 do
      if gear:phoneSelection() == id then break end
      U.tap(game, "down")
      U.wait(6)
    end
    ok(gear:phoneSelection() == id, "the number is on the list")
    shot("list")
    U.tap(game, "a")
    U.wait(10)
    ok(gear.phoneSubmenu == "callCancel", "the menu has no Delete (%s)", tostring(gear.phoneSubmenu))
    U.tap(game, "a")
    U.wait(40)
    ok(gear.call and gear.call.contact == id and gear.call.scriptKey == Kris.KEY .. ":callee",
      "the call runs the neighbour's script")
    U.wait(60)
    shot("call")
    for _ = 1, 40 do
      if not gear.call and game.stack:top() == gear then break end
      U.tap(game, "a")
      U.wait(10)
    end
    ok(gear.call == nil, "the call ended")
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[kris] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
