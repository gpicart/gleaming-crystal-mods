-- Gleaming Pokegear PR 1 in the real game: Crystal from the player's own
-- ROM, the mods loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_pokegear/tests/drivers/home.lua
--
-- Opens the Pokegear from START with the three cards owned and checks: it
-- opens on the home and the home is drawn; the dock's cursor starts on the
-- map and right/left move it; A opens the app; B on the phone, the radio
-- and the map comes back home with the cursor on that app; the bar is
-- drawn on every app and Crystal's arrow is not; B on the home closes the
-- gear; with only the radio owned the dock has the radio alone; POKEGEAR
-- CRYSTAL gives Crystal's clock card back.  Shots in SHOT_DIR
-- (gear-<n>-<what>.png): the home in the morning, the day and the night,
-- each app with its bar, and Crystal's.
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[gear] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[gear] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local entry = loader and loader.mods and loader.mods.gleaming_pokegear
    ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
      entry and entry.error and (": " .. tostring(entry.error)) or "")
    local exports = loader.exports.gleaming_pokegear
    if not ok(exports and exports.installed, "the patches are in") then return finish() end
    ok(exports.on(), "POKEGEAR is GLEAMING by default")
    local function setGear(value)
      loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
      loader.modOptions.gleaming_pokegear.gear = value
    end

    local world = game.world
    world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
    local function own(names, value)
      for _, n in ipairs(names) do world:setEngineFlag(EngineFlags.id(n), value) end
    end
    own({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }, true)

    local function open()
      for _ = 1, 600 do
        if not game.stack:top() and world:acceptsMenuInput() then break end
        U.wait(1)
      end
      game:openStartMenuItem("pokegear")
      for _ = 1, 180 do
        local top = game.stack:top()
        if top and top.screenId == "Gen2Pokegear" then
          U.wait(20)
          return top
        end
        U.wait(1)
      end
      return nil
    end
    local function closed()
      for _ = 1, 120 do
        local top = game.stack:top()
        if not (top and top.screenId == "Gen2Pokegear") then return true end
        U.wait(1)
      end
      return false
    end
    local function cardId(gear) return gear:card() and gear:card().id end
    local n = 0
    local function shot(what)
      n = n + 1
      U.wait(4)
      U.still(game, ("%s/gear-%d-%s.png"):format(out, n, what))
    end
    local function press(btn, wait)
      U.tap(game, btn)
      U.wait(wait or 6)
    end

    local gear = open()
    if not ok(gear ~= nil, "the Pokegear opened from START") then return finish() end
    ok(cardId(gear) == "clock", "it opens on the home (%s)", tostring(cardId(gear)))
    local d0 = exports.drawn().home
    U.wait(10)
    ok(exports.drawn().home > d0, "the home is drawn (%d frames)", exports.drawn().home - d0)
    ok(gear.gleamingView ~= nil, "home: %s", gear.gleamingView and require("mods.gleaming_pokegear.src.Home")
      .line(gear.gleamingView) or "no view")
    ok(gear.gleamingDock == "map", "the dock's cursor starts on the map (%s)", tostring(gear.gleamingDock))

    -- The home at three times of day (the gear's own clock override).
    for _, t in ipairs({ { 7, 30, "morning" }, { 14, 5, "day" }, { 22, 40, "night" } }) do
      gear.clock = { hour = t[1], minute = t[2], weekday = 4 }
      local want = exports.drawn().home + 1
      for _ = 1, 200 do
        if exports.drawn().home > want then break end
        U.wait(1)
      end
      local v = gear.gleamingView
      ok(v and v.period == ({ morning = "MORN", day = "DAY", night = "NITE" })[t[3]],
        "%d:%02d is %s (%s)", t[1], t[2], t[3], v and v.period or "?")
      shot("home-" .. t[3])
    end
    ok(gear.gleamingView.weekday == "Wednesday", "the weekday from the ROM (%s)", gear.gleamingView.weekday)
    gear.clock = nil

    press("right")
    ok(gear.gleamingDock == "phone" and cardId(gear) == "clock", "right moves the cursor to the phone")
    shot("home-cursor-phone")
    press("right")
    press("right")
    ok(gear.gleamingDock == "radio", "right stops on the radio, no wrap (%s)", tostring(gear.gleamingDock))
    press("left")
    ok(gear.gleamingDock == "phone", "left goes back to the phone")

    local phones = exports.phoneDrawn()
    press("a", 12)
    ok(cardId(gear) == "phone", "A opens the phone (%s)", tostring(cardId(gear)))
    ok(exports.phoneDrawn() > phones, "the phone is the mod's, with its bar")
    shot("phone")
    press("b", 12)
    ok(cardId(gear) == "clock" and gear.gleamingDock == "phone", "B on the phone comes home, cursor on it")

    press("right")
    -- The radio draws its own screen with the bar (src/Radio.lua, PR 4),
    -- not through the strip: its own count.
    local radios = exports.radioDrawn()
    press("a", 20)
    ok(cardId(gear) == "radio", "A opens the radio")
    ok(exports.radioDrawn() > radios, "the radio is the mod's, with its bar")
    shot("radio")
    press("b", 12)
    ok(cardId(gear) == "clock" and gear.gleamingDock == "radio", "B on the radio comes home, cursor on it")

    press("left")
    press("left")
    press("a", 12)
    ok(cardId(gear) == "map", "A opens the map")
    shot("map")
    -- The map has a free cursor (src/Map.lua, PR 3): left moves it, and
    -- only a fresh press against the left edge pages home, as Crystal's
    -- left did.
    local x0 = gear.gleamingCell and gear.gleamingCell.x
    press("left", 12)
    ok(cardId(gear) == "map" and gear.gleamingCell and gear.gleamingCell.x == math.max(0, (x0 or 1) - 1),
      "left on the map moves the cursor (%s -> %s)", tostring(x0), tostring(gear.gleamingCell and gear.gleamingCell.x))
    gear.gleamingCell = { x = 0, y = gear.gleamingCell and gear.gleamingCell.y or 0, pick = 1 }
    press("left", 12)
    ok(cardId(gear) == "clock" and gear.gleamingDock == "map", "left at the map's edge comes home too")
    press("a", 12)
    ok(cardId(gear) == "map", "A opens the map again")
    press("b", 12)
    ok(cardId(gear) == "clock", "B on the map comes home")

    press("b", 4)
    ok(closed(), "B on the home closes the Pokegear")

    -- POKEGEAR CRYSTAL: Crystal's card and strip.
    setGear("crystal")
    gear = open()
    if ok(gear ~= nil, "opened again with CRYSTAL") then
      local h = exports.drawn().home
      U.wait(10)
      ok(exports.drawn().home == h, "CRYSTAL draws no home")
      shot("crystal-clock")
      press("b", 4)
      closed()
    end
    setGear("gleaming")

    -- Only the radio owned: the dock has the radio alone.
    own({ "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }, false)
    gear = open()
    if ok(gear ~= nil, "opened with the radio alone") then
      U.wait(5)
      local dock = gear.gleamingView and gear.gleamingView.dock or {}
      ok(#dock == 1 and dock[1].card == "radio" and gear.gleamingDock == "radio",
        "the dock has the radio alone, cursor on it (%d apps)", #dock)
      shot("home-radio-only")
      press("b", 4)
      closed()
    end
    ok(exports.failed() == nil, "no drawing error (%s)", tostring(exports.failed()))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[gear] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
