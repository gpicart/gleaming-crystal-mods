-- Gleaming Rockets PR 1 in the real game: Crystal from the player's own
-- ROM, with gleaming_debug installed beside the mod (for its warp).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_rockets" \
--     tools/driver.sh mods/gleaming_rockets/tests/drivers/rotation.lua
--
-- Checks: every place's maps are maps of the imported Crystal and load;
-- every event the places name is one of its flags; no heist before the
-- Radio Tower's flag, one after it, in Johto and only where the story is
-- done; Kanto's places join after the Hall of Fame; entering the heist's
-- map writes the period's record to the mod's save data; beating the four
-- slots ends it; ROCKET HEISTS OFF stops it.  No screen changes in PR 1.
local U = require("tests.drivers.util")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[rockets] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[rockets] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_rockets
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and save, "the Crystal world booted") then return finish() end
  local ex = loader.exports.gleaming_rockets
  local Places, Rotation = ex.Places, ex.Rotation
  local constants = data.gen2Constants
  local ids = {}
  for i, name in ipairs(constants and constants.eventFlagOrder or {}) do ids[name] = i - 1 end

  -- The places against the imported game.
  ok(type(ids[Places.START_EVENT]) == "number", "%s is flag %s", Places.START_EVENT, tostring(ids[Places.START_EVENT]))
  for _, place in ipairs(Places.LIST) do
    if place.event then
      ok(type(ids[place.event]) == "number", "%s: %s is flag %s", place.id, place.event, tostring(ids[place.event]))
    end
  end
  local debug = loader.exports.gleaming_debug
  local warp = debug and debug.Debug and debug.Debug.warp
  if not ok(warp ~= nil, "gleaming_debug's warp is there") then return finish() end
  for _, place in ipairs(Places.LIST) do
    for _, mapId in ipairs(place.maps) do
      local warped = warp(game, mapId)
      U.wait(30)
      ok(warped and game.world and game.world.map and game.world.map.id == mapId, "%s: %s loads", place.id, mapId)
    end
  end
  world = game.world

  -- Before and after the Radio Tower.
  local function setFlag(name, value) world.events:set(ids[name], value) end
  setFlag("EVENT_CLEARED_RADIO_TOWER", false)
  ok(ex.today() == nil, "no heist while the Radio Tower is not free")
  setFlag("EVENT_CLEARED_RADIO_TOWER", true)
  setFlag("EVENT_CLEARED_SLOWPOKE_WELL", false)
  setFlag("EVENT_CLEARED_ROCKET_HIDEOUT", false)
  save.hallOfFame = nil
  local seen = {}
  for day = 0, 3 * 40, 3 do
    local c = { day = day, trainerId = save.player.id, started = true, kanto = false,
      event = function(name) return world.events:get(ids[name]) end }
    local heist = Rotation.today(c, nil)
    seen[heist.place.id] = true
  end
  ok(seen.underground and seen.radio_tower and seen.union_cave, "the three open Johto places come up")
  ok(not seen.slowpoke_well and not seen.hideout and not seen.mt_moon, "never a place not open yet")
  save.hallOfFame = { count = 1 }
  setFlag("EVENT_RESTORED_POWER_TO_KANTO", true)
  seen = {}
  for day = 0, 3 * 80, 3 do
    local c = { day = day, trainerId = save.player.id, started = true, kanto = true,
      event = function(name) return world.events:get(ids[name]) end }
    seen[Rotation.today(c, nil).place.id] = true
  end
  ok(seen.power_plant and seen.game_corner and seen.mt_moon, "Kanto's places after the Hall of Fame")

  -- The live heist: entering its map settles the record.
  local heist = ex.today()
  if not ok(heist ~= nil, "a heist today (%s, %s day(s) left)", heist and heist.place.id or "-",
      tostring(heist and heist.daysLeft)) then return finish() end
  warp(game, heist.place.maps[1])
  U.wait(30)
  local rec = loader.mods.gleaming_rockets and ex.today().record
  ok(rec and rec.place == heist.place.id and rec.period == heist.period, "the period's record: %s, period %s",
    tostring(rec and rec.place), tostring(rec and rec.period))
  ok(not ex.beat(4), "the executive cannot fall first")
  ok(ex.beat(1) and ex.beat(2) and ex.beat(3) and ex.beat(4), "three grunts, then the executive")
  ok(ex.today().done, "the heist is over for the period")

  -- ROCKET HEISTS OFF.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_rockets = loader.modOptions.gleaming_rockets or {}
  loader.modOptions.gleaming_rockets.heists = false
  ok(ex.today() == nil, "ROCKET HEISTS OFF: no heist")
  return finish()
end
