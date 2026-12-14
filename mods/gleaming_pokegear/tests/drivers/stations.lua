-- Gleaming Pokegear in the real game: Chill Channel and Battle Channel
-- (EXTRA STATIONS).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_pokegear" \
--     tools/driver.sh mods/gleaming_pokegear/tests/drivers/stations.lua
--
-- In Goldenrod: six stations on the dial; up from Buena's Password lands on
-- Chill Channel (11.5), which plays a song of its list with its title and
-- "A: next song" in the box; A plays another; a song that ends starts the
-- next; closing the Pokegear and entering a map keep the song; a battle
-- theme replaces it on Chill and comes back after, while Battle Channel
-- answers the battle's cue with its own song; EXTRA STATIONS OFF takes both
-- off the dial and stops the song.  Shots in SHOT_DIR (stations-<n>-<what>.png).
local U = require("tests.drivers.util")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Music = require("src.core.Music")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[stations] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[stations] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  local run = function()
    U.wait(60)
    local loader = game.mods
    local exports = loader.exports.gleaming_pokegear
    if not ok(exports and exports.installed and exports.stationsInstalled, "the mod is in") then return finish() end
    local Stations = exports.Stations
    local S = Stations.state
    local world = game.world
    for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
      world:setEngineFlag(EngineFlags.id(n), true)
    end
    world:warpToMapId("GOLDENROD_CITY", 12, 20, "down")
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
      local want = exports.radioDrawn() + 1
      for _ = 1, 300 do
        if exports.radioDrawn() > want then return end
        U.wait(1)
      end
    end
    local function shot(what)
      n = n + 1
      drawnOnce()
      U.still(game, ("%s/stations-%d-%s.png"):format(out, n, what))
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

    -- Gold and Silver have no Buena's Password (one station fewer) and no
    -- Suicune battle theme (GLEAMING_DRIVER_VERSION: tools/driver.sh).
    local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
    local Playlists = require("mods.gleaming_pokegear.src.Playlists")
    local songs = game.data.audio and game.data.audio.songs or {}
    local battle, suicune = Playlists.of("battle", songs), false
    for _, row in ipairs(battle) do suicune = suicune or row[1] == "Music_SuicuneBattle" end
    ok(suicune == crystal and #battle >= 10, "Battle Channel: %d songs, Suicune's theme %s", #battle,
      suicune and "in" or "out")
    gear.tuningKnob = crystal and 40 or 32
    gear.radioTuned = nil
    gear.gleamingDock = "radio"
    press("a", 12)
    ok(view().count == (crystal and 6 or 5), "%d stations in Goldenrod (%d)", crystal and 6 or 5, view().count or -1)
    press("up")
    ok(gear.tuningKnob == 44 and name() == "Chill Channel", "up from %s: Chill Channel (%d, %s)",
      crystal and "Buena" or "Lucky Channel", gear.tuningKnob, name())
    ok(S.on and S.id == "chill" and S.song ~= nil, "it plays a song of its list (%s)", tostring(S.song))
    ok(Music.current() == S.song, "the song is what plays (%s)", tostring(Music.current()))
    local lines = view().lines or {}
    ok(lines[1] == tostring(S.title) and lines[2] == "A: next song", "the box: %q / %q",
      lines[1] or "", lines[2] or "")
    shot("chill")
    local first = S.song
    press("a")
    ok(S.song ~= first and Music.current() == S.song, "A: another song (%s)", tostring(S.song))
    local played = S.played
    Stations.ended = function() return true end
    U.wait(3)
    Stations.ended = nil
    ok(S.played > played, "a song that ends starts the next (%d -> %d)", played, S.played)
    -- Battle Channel.
    press("up")
    ok(name() == "Battle Channel" and S.id == "battle", "up: Battle Channel (%s)", name())
    shot("battle")
    local song = S.song
    Music.play(game.data, "Music_JohtoWildBattle", true, { reason = "battle" })
    U.wait(2)
    ok(Music.current() == song, "a battle's cue keeps the station's song (%s)", tostring(Music.current()))
    -- Back to Chill, close the gear: the song stays.
    press("down")
    ok(S.id == "chill", "down: Chill again")
    local chill = S.song
    press("b", 10)
    press("b", 20)
    for _ = 1, 120 do
      if game.stack:top() == nil then break end
      U.wait(1)
    end
    ok(game.stack:top() == nil and Music.current() == chill, "closing the Pokegear keeps the song (%s, %s, %s)",
      tostring(Music.current()), tostring(chill), tostring(game.stack:top() and game.stack:top().screenId))
    world:warpToMapId("ROUTE_35", 10, 20, "down")
    U.wait(60)
    ok(Music.current() == chill, "entering a map keeps the song (%s)", tostring(Music.current()))
    Music.play(game.data, "Music_JohtoWildBattle", true, { reason = "battle" })
    U.wait(2)
    ok(Music.current() ~= chill, "on Chill a battle plays its own theme (%s)", tostring(Music.current()))
    world:playMapMusic()
    U.wait(4)
    ok(Music.current() == chill, "the map's cue brings the station's song back (%s)", tostring(Music.current()))
    -- EXTRA STATIONS OFF.
    loader.modOptions.gleaming_pokegear = loader.modOptions.gleaming_pokegear or {}
    loader.modOptions.gleaming_pokegear.stations = "off"
    U.wait(4)
    ok(not S.on, "OFF: the station stops")
    ok(Music.current() ~= chill, "OFF: the map's music back (%s)", tostring(Music.current()))
    local count = 0
    for _, row in ipairs(gear:stations()) do if row.station then count = count + 1 end end
    ok(count == (crystal and 4 or 3), "OFF: %d stations on the dial (%d)", crystal and 4 or 3, count)
    loader.modOptions.gleaming_pokegear.stations = "on"
    ok(exports.failed() == nil, "no drawing error (%s)", tostring(exports.failed()))
    finish()
  end
  local okRun, err = xpcall(run, debug.traceback)
  if not okRun then
    print("[stations] FAIL " .. tostring(err))
    love.event.quit(1)
  end
end
