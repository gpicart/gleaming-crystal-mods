-- Gleaming Pokegear PR 4 in the real game: the radio's dial.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_pokegear/tests/drivers/radio.lua
--
-- In Goldenrod by day: the card opens on the nearest station when the knob
-- sits on dead air; up and down land on stations only, the name and the
-- frequency follow, the show's lines fill the box; down from the lowest
-- turns it off and up turns it on again; past the last the needle stays.
-- At the Ruins of Alph the Unown's station is one more dot; in Kanto,
-- Places and People and Let's All Sing, and the Poke Flute with the EXPN
-- card.  B goes home; POKEGEAR CRYSTAL draws Crystal's card and its knob
-- moves two steps at a time.  EXTRA STATIONS is OFF here.  Shots in SHOT_DIR (radio-<n>-<what>.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[radio] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[radio] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local exports = loader.exports.gleaming_pokegear
    if not ok(exports and exports.installed, "the mod is in") then return finish() end
    local world = game.world
    -- Crystal's own stations only (tests/drivers/stations.lua has the two
    -- extra ones).
    loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
    loader.modOptions.gleaming_pokegear.stations = "off"
    for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(n), true)
    end
    local gear
    local function open(map, x, y)
      if gear then
        while game.stack:top() do
          game.stack:pop()
          U.wait(2)
        end
        gear = nil
      end
      world:warpToMapId(map, x, y, "down")
      for _ = 1, 600 do
        if not game.stack:top() and world:acceptsMenuInput() then break end
        U.wait(1)
      end
      game:openStartMenuItem("pokegear")
      for _ = 1, 180 do
        local top = game.stack:top()
        if top and top.screenId == "Gen2Pokegear" then gear = top break end
        U.wait(1)
      end
      U.wait(20)
      return gear ~= nil
    end
    local n = 0
    local function drawnOnce()
      local want = exports.radioDrawn() + 1
      for _ = 1, 300 do
        if exports.radioDrawn() > want then return end
        U.wait(1)
      end
    end
    local function shot(what)
      n = n + 1
      drawnOnce()
      U.still(game, ("%s/radio-%d-%s.png"):format(out, n, what))
    end
    local function press(btn, wait)
      U.tap(game, btn)
      U.wait(wait or 8)
    end
    local function view()
      drawnOnce()
      return gear.gleamingRadioView or {}
    end
    local function name()
      local b = view().block
      return b and b.name or "-"
    end
    local function cardId() return gear:card() and gear:card().id end
    -- Opens the radio from the home, the knob first set to `knob`.
    local function radio(knob)
      gear.tuningKnob = knob
      gear.radioTuned = nil
      gear.gleamingDock = "radio"
      press("a", 12)
      return cardId() == "radio"
    end

    -- Gold and Silver have no Buena's Password: one station fewer
    -- (GLEAMING_DRIVER_VERSION: tools/driver.sh).
    local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
    local here = crystal and 4 or 3
    if not ok(open("GOLDENROD_CITY", 12, 20), "the Pokegear opened") then return finish() end
    ok(radio(30), "the dock opens the radio")
    ok(gear.tuningKnob == 28, "dead air at 7.5+: the nearest station (knob %d)", gear.tuningKnob)
    ok(name() == "Pokémon Music", "Pokémon Music (%s)", name())
    ok(view().count == here, "%d stations in Goldenrod by day (%d)", here, view().count or -1)
    U.wait(240)
    local lines = view().lines or {}
    ok((lines[1] or "") ~= "", "the show's lines in the box (%q / %q)", lines[1] or "", lines[2] or "")
    shot("music")
    press("up")
    ok(gear.tuningKnob == 32 and name() == "Lucky Channel", "up: Lucky Channel (%d, %s)", gear.tuningKnob, name())
    ok(view().block.fm == "FM 8.5" and view().block.place == ("3 of %d here"):format(here),
      "FM 8.5, 3 of %d here (%s)", here, tostring(view().block.place))
    U.wait(240)
    shot("lucky")
    if crystal then
      press("up")
      ok(name() == "Buena's Password", "up: Buena's Password (%s)", name())
    end
    press("up")
    ok(gear.tuningKnob == (crystal and 40 or 32), "past the last one the needle stays (%d)", gear.tuningKnob)
    if crystal then shot("buena") end
    for _ = 1, crystal and 3 or 2 do press("down") end
    ok(gear.tuningKnob == 16 and name() == "Oak's Pokémon Talk", "down to Oak's Talk (%s)", name())
    press("down")
    ok(gear.tuningKnob == 0 and view().off and not view().block, "down from the lowest: off")
    ok(gear.radioOn == false, "off: no show playing")
    shot("off")
    press("up")
    ok(gear.tuningKnob == 16, "up: on again, the lowest station")
    press("b", 12)
    ok(cardId() == "clock", "B: home")

    -- The Ruins of Alph: the Unown's station.
    if ok(open("RUINS_OF_ALPH_OUTSIDE", 10, 12), "at the Ruins of Alph") then
      radio(52)
      ok(gear.tuningKnob == 52 and view().count == here + 1, "the Unown's station is one more dot (%d, %d)",
        gear.tuningKnob, view().count or -1)
      shot("unown")
    end

    -- Kanto: Places and People, Let's All Sing; the Poke Flute with the card.
    world:setEngineFlag(EngineFlags.id("ENGINE_EXPN_CARD"), true)
    if ok(open("VIRIDIAN_CITY", 20, 20), "in Viridian City") then
      radio(0)
      ok(view().off, "the knob at 0 stays off")
      press("up")
      ok(name() == "Places and People", "up: Places and People (%s)", name())
      press("up")
      ok(name() == "Let's All Sing!", "up: Let's All Sing! (%s)", name())
      press("up")
      ok(name() == "Poké Flute" and view().count == 3, "up: the Poke Flute, 3 here (%s)", name())
      shot("kanto")
    end

    -- POKEGEAR CRYSTAL: the engine's card and knob.
    loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
    loader.modOptions.gleaming_pokegear.gear = "crystal"
    local knob = gear.tuningKnob
    local before = exports.radioDrawn()
    press("down")
    ok(gear.tuningKnob == knob - 2, "CRYSTAL: the knob moves two steps (%d -> %d)", knob, gear.tuningKnob)
    U.wait(20)
    ok(exports.radioDrawn() == before, "CRYSTAL: Crystal's radio card")
    U.still(game, ("%s/radio-%d-%s.png"):format(out, n + 1, "crystal"))
    loader.modOptions.gleaming_pokegear.gear = "gleaming"
    ok(exports.failed() == nil, "no drawing error (%s)", tostring(exports.failed()))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[radio] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
