-- Kris, Cap and Laser's pictures in the Pokégear's phone (gleaming_pokegear).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--     DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_rivals" \
--     tools/driver.sh mods/gleaming_rivals/tests/drivers/phone_pics.lua
--
-- Gives Elm, Joey, Kris, Cap and Laser's numbers, opens the phone and checks that
-- the three rivals' contacts name the sprite they walk with (Kris's follows
-- the player: CHRIS for a girl); shots of the list and of each one's card in
-- SHOT_DIR (pics-<n>-<what>.png).  Each card shows the battle pic of the
-- class they battle as, as Joey's does.
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Phone = require("src.core.gen2.Phone")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[pics] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[pics] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local gearMod = loader.exports.gleaming_pokegear
    local rivals = loader.exports.gleaming_rivals
    if not ok(gearMod and gearMod.installed and rivals, "the mods are in") then return finish() end
    local world, save = game.world, game.save
    world:warpToMapId("NEW_BARK_TOWN", 13, 6, "down")
    U.wait(30)
    for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(n), true)
    end
    local kris = rivals.Kris.PHONE_INDEX
    local cap, laser = rivals.CapLaserPhone.INDEX.cap, rivals.CapLaserPhone.INDEX.laser
    local joey
    for id, c in pairs(Phone.CONTACTS) do if c.member == "JOEY1" then joey = id end end
    for _, id in ipairs({ Phone.PHONECONTACT_ELM, joey, kris, cap, laser }) do Phone.addContact(save, id) end
    local want = save.player and save.player.gender == "female" and "SPRITE_CHRIS" or "SPRITE_KRIS"
    ok(Phone.CONTACTS[kris] and Phone.CONTACTS[kris].sprite == want, "Kris's contact walks as %s (%s)",
      want, tostring(Phone.CONTACTS[kris] and Phone.CONTACTS[kris].sprite))
    ok(Phone.CONTACTS[cap] and Phone.CONTACTS[cap].sprite == "SPRITE_COOLTRAINER_M", "Cap's: Cooltrainer")
    ok(Phone.CONTACTS[cap] and Phone.CONTACTS[cap].spritePalette == 9, "Cap's: PAL_NPC_BLUE")
    ok(Phone.CONTACTS[laser] and Phone.CONTACTS[laser].sprite == "SPRITE_ROCKER", "Laser's: Rocker")
    ok(Phone.CONTACTS[laser] and type(Phone.CONTACTS[laser].spriteColors) == "function", "Laser's: purple")
    local Pics = gearMod.phonePic
    for _, id in ipairs({ kris, cap, laser }) do
      ok(Pics and Pics(game, id) ~= nil, "a battle pic for the card of %d", id)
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
    local n = 0
    local function drawnOnce()
      local w = gearMod.phoneDrawn() + 1
      for _ = 1, 300 do
        if gearMod.phoneDrawn() > w then return end
        U.wait(1)
      end
    end
    local function shot(what)
      n = n + 1
      drawnOnce()
      U.still(game, ("%s/pics-%d-%s.png"):format(out, n, what))
    end
    local function press(btn, wait)
      U.tap(game, btn)
      U.wait(wait or 6)
    end
    press("right")
    press("a", 12)
    ok(gear:card() and gear:card().id == "phone", "the phone is open")
    drawnOnce()
    local v = gear.gleamingPhoneView
    ok(v and #v.rows == 4, "four rows (%s)", v and #v.rows or "?")
    shot("list")
    press("down")
    press("select", 12)
    shot("card-joey")
    press("down", 12)
    shot("card-kris")
    press("down", 12)
    shot("card-cap")
    press("down", 12)
    shot("card-laser")
    ok(gearMod.failed() == nil, "no drawing error (%s)", tostring(gearMod.failed()))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[pics] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
