-- Gleaming Rockets: Team Rocket's heists in Pokemon Crystal
-- (docs/dev/events-plan.md, gleaming_rockets).
--
-- This file only puts the pieces in place:
--   * the option: ROCKET HEISTS ON/OFF (the mod's page under START > MODS);
--   * "today" (src/Day.lua): Gleaming Clock's day when it is installed,
--     else the computer's date;
--   * the rotation (src/Rotation.lua over src/Places.lua): once the Radio
--     Tower is free, Team Rocket holds one place for three days, then
--     another; the record of the period lives in the mod's save data;
--   * the exports other mods and the next pull requests read: today(),
--     beat(slot), on().
--
-- The squads on the maps, the song, the prize, the people's lines and the
-- story's Rocket teams come in the following pull requests.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Day = require(src .. "Day")
  local Places = require(src .. "Places")
  local Rotation = require(src .. "Rotation")

  mod.options:define({
    { key = "heists", type = "toggle", label = "ROCKET HEISTS", default = true },
  })
  local function on() return mod.options:get("heists") ~= false end

  local game
  mod.events:on("game.ready", function(payload) game = payload and payload.game end)

  -- An event flag's number from its name in constants/event_flags.asm:
  -- its place in the imported game's eventFlagOrder, counted from 0 (as
  -- the engine's FlagIds does).  Built once per dataset.
  local flagIds = setmetatable({}, { __mode = "k" })
  local function flagId(constants, name)
    local order = type(constants) == "table" and constants.eventFlagOrder
    if type(order) ~= "table" then return nil end
    local ids = flagIds[order]
    if not ids then
      ids = {}
      for i, flag in ipairs(order) do ids[flag] = i - 1 end
      flagIds[order] = ids
    end
    return ids[name]
  end

  -- An event flag by its name, read from the live world (false with no
  -- world loaded or an unknown name).
  local function eventSet(name)
    local world = game and game.world
    local events = world and world.events
    local id = flagId(game and game.data and game.data.gen2Constants, name)
    if not (events and type(id) == "number") then return false end
    local okGet, set = pcall(events.get, events, id)
    return okGet and set == true
  end

  -- Whether the Hall of Fame has been entered (the engine's record, read
  -- without creating it).
  local function hallOfFame(save)
    local record = type(save) == "table" and save.hallOfFame
    if type(record) ~= "table" then return false end
    return (tonumber(record.count) or 0) > 0 or record.entered == true
  end

  local function clock()
    local other = mod.find and mod.find("gleaming_clock")
    return other and other.exports or nil
  end

  -- Rotation.today's input for now.
  local function context()
    local save = game and game.save
    local world = game and game.world
    return {
      day = Day.today(clock()),
      trainerId = save and save.player and tonumber(save.player.id) or 0,
      started = eventSet(Places.START_EVENT),
      kanto = hallOfFame(save),
      event = eventSet,
      mapId = world and world.map and world.map.id or nil,
    }
  end

  -- The heist now (Rotation.today's table), or nil: none with ROCKET
  -- HEISTS OFF, before the Radio Tower is free, or with no save loaded.
  -- The period's record is written to the save data when it changes.
  local function today()
    if not on() or not (game and game.save) then return nil end
    local stored = mod.save and mod.save:get("heist")
    local heist, rec = Rotation.today(context(), stored)
    if rec ~= stored and mod.save then mod.save:set("heist", rec) end
    return heist
  end

  -- Slot `slot` of today's squad beaten (1..3 the grunts, 4 the
  -- executive, who ends the heist).  Returns true when it counted.
  local function beat(slot)
    local heist = today()
    if not heist or heist.done then return false end
    local counted = Rotation.beat(heist.record, slot)
    if counted and mod.save then mod.save:set("heist", heist.record) end
    return counted
  end

  -- Each map entered settles the period's record (a new period starts its
  -- heist; a squad kept past its days leaves once the player is out).
  mod.events:on("map.entered", function() pcall(today) end)

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Day = Day
  exports.Places = Places
  exports.Rotation = Rotation
  -- ROCKET HEISTS as it counts now.
  exports.on = on
  exports.today = today
  exports.beat = beat
end
