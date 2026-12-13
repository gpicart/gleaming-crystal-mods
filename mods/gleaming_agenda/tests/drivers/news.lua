-- Gleaming Agenda PR 7 in the real game: the news station.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear gleaming_agenda gleaming_daily" \
--     tools/driver.sh mods/gleaming_agenda/tests/drivers/news.lua
--
-- 17.5 GLEAMING NEWS on the radio's dial (Gleaming Pokegear's and, with
-- POKEGEAR CRYSTAL, Crystal's card): tuned, Oak's talk's song plays and the
-- box reads the station's call, the day and the registry's news (a test
-- line and Gleaming Daily's, when installed) one row at a time.  Shots in
-- SHOT_DIR (news-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[news] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[news] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(what)
    n = n + 1
    U.wait(6)
    U.shot(game, ("%s/news-%d-%s.png"):format(out, n, what))
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local ex = loader.exports.gleaming_agenda
    if not ok(ex and ex.News, "the news station is installed") then return finish() end
    local News, world = ex.News, game.world
    local EngineFlags = require("src.core.gen2.EngineFlags")
    for _, f in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(f), true)
    end
    ex.add({ id = "test.news", kind = "news",
      lines = function() return { "The Bug-Catching Contest is on today in the National Park!" } end })
    world:warpToMapId("ROUTE_29", 50, 8, "left")
    U.wait(60)

    local function tuneNews(look)
      loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
      loader.modOptions.gleaming_pokegear.gear = look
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
      if not ok(gear ~= nil, "%s: the Pokegear opened", look) then return nil end
      U.wait(20)
      local found = false
      for _, row in ipairs(gear:stations()) do
        if row.station == News.ROW.station and row.knob == 68 then found = true end
      end
      ok(found, "%s: 17.5 on the dial", look)
      gear:switchCard("radio")
      gear.mode = "card"
      gear.tuningKnob = 68
      gear:tuneRadio()
      U.wait(30)
      ok(gear.radio and gear.radio.cur == News.ROW.station, "%s: tuned to the news", look)
      ok(gear.radioSong == News.SONG, "%s: Oak's talk's song (%s)", look, tostring(gear.radioSong))
      return gear
    end

    local gear = tuneNews("gleaming")
    if gear then
      local seen = {}
      for _ = 1, 12 do
        seen[#seen + 1] = gear.radio.bottom
        if gear.radio.bottom:find("National") then shot("gleaming") end
        U.wait(News.FRAMES + 2)
      end
      print("[news] rows: " .. table.concat(seen, " | "))
      local text = table.concat(seen, " ")
      ok(text:find("GLEAMING NEWS!") ~= nil, "the station's call")
      ok(text:find("Contest") ~= nil, "the registry's line")
      for _, r in ipairs(seen) do ok(#r <= 18, "18 columns: %s", r) end
      for _ = 1, 10 do
        local top = game.stack:top()
        if not (top and top.screenId == "Gen2Pokegear") then break end
        U.tap(game, "b")
        U.wait(8)
      end
    end
    gear = tuneNews("crystal")
    if gear then
      for _ = 1, 30 do
        if gear.radio.bottom:find("Contest") then break end
        U.wait(News.FRAMES + 2)
      end
      shot("crystal")
    end
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[news] FAIL error: " .. tostring(err))
    love.event.quit(1)
  end
end
