-- Gleaming House: a house of your own for Pokemon Crystal
-- (docs/dev/house-plan.md).
--
-- This file only puts the pieces in place:
--   * the options HOUSE (ON/OFF; off, Cherrygrove is as Crystal made it and
--     a house bought stays bought) and CHEAP IMPROVEMENTS (Nora's).
--   * the save data (mod.save): `owned`, the house is the player's.
--   * the house on the town (src/Town.lua): the front, the fenced yard and
--     the sign in Cherrygrove's north-east clearing, set before each map is
--     built (a wrap of World.setMap) and again when the option changes.
--   * Nora and the house advisor at their desk in Goldenrod's Dept. Store
--     1F (src/Nora.lua): buying the house and its upgrades (save key
--     `upgrades`, src/Upgrades.lua).
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")
  local Town = require(src .. "Town")
  local exports = mod.exports or {}
  mod.exports = exports
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  local game

  exports.API = 1
  exports.Town = Town

  mod.options:define({
    { key = "house", type = "toggle", label = "HOUSE", default = true },
    { key = "cheap", type = "toggle", label = "CHEAP IMPROVEMENTS", default = false },
  })
  local function on() return mod.options:get("house") ~= false end
  exports.on = on

  -- The house is the player's (Nora sells it, pull request 3).
  local function owned() return mod.save ~= nil and mod.save:get("owned") == true end
  exports.owned = owned
  -- Where the door leads once the house is owned: the room (pull request
  -- 2).  `nil` keeps the door shut.
  exports.room = nil

  local function state()
    local room = exports.room
    return { on = on(), owned = owned(), room = room and room.id,
      roomGroup = room and room.group, roomMap = room and room.map }
  end
  local function place()
    local data = game and game.data
    if not data then return false end
    local ok, res = pcall(Town.apply, data, state())
    if not ok then warn("the house is not on the town: " .. tostring(res)) return false end
    if res == false then warn("Cherrygrove is not the map the house was planned on: left alone") end
    return res
  end
  -- Puts the lot as the state says now and redraws the town if the player
  -- is on it (or beside it).
  local function refresh()
    if not place() then return end
    local world = game and game.world
    if world and world.map and world.refreshMapImages then pcall(world.refreshMapImages, world) end
  end
  exports.refresh = refresh
  function exports.setOwned(v)
    if mod.save then mod.save:set("owned", v and true or nil) end
    refresh()
  end

  mod.events:on("game.ready", function(payload)
    game = payload and payload.game or game
    place()
  end)
  -- Before a map is built: the save may have changed (CONTINUE, a new game).
  local okW, World = pcall(require, "src.world.gen2.World")
  if okW and type(World) == "table" then
    Patch.wrap(World, "setMap", "gleaming_house.town", function(original, self, ...)
      if game and self == game.world then place() end
      return original(self, ...)
    end)
  end
  mod.events:on("mod.options_changed", function(payload)
    if payload and payload.mod == "gleaming_house" and payload.key == "house" then refresh() end
  end)

  -- Nora, the advisor and the upgrades (pull request 3).
  local Upgrades = require(src .. "Upgrades")
  exports.Upgrades = Upgrades
  exports.Agent = require(src .. "Agent")
  exports.Desk = require(src .. "Desk")
  exports.nora = require(src .. "Nora").install(mod, {
    Patch = Patch, on = on, owned = owned, setOwned = exports.setOwned,
    game = function() return game end,
  })
  -- Whether an upgrade is bought, for the services' own pull requests.
  function exports.has(key) return Upgrades.has(mod.save, key) end
  -- Marks one bought (or not, `yes` false): the debug tab's (pull request 12).
  function exports.markUpgrade(key, yes) return Upgrades.mark(mod.save, key, yes) end
end
