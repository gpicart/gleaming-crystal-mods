-- Gleaming Frontier: Battle Points, the Trial Isle, the Battle Hall and the
-- Battle Arcade for Pokemon Crystal (docs/dev/frontier-plan.md).
--
-- This file only puts the pieces in place:
--   * the training items: MACHO BRACE and the six Power items
--     (src/Training.lua).
--   * Trial Isle (src/Isle.lua): the island and the tower's lobby, maps of
--     the mod's own registered through the engine's maps registry, and the
--     sailor in Olivine's port who sails there from the fourth badge.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Patch = require(src .. "Patch")

  local exports = mod.exports or {}
  mod.exports = exports

  -- The training items.  Gleaming EVs, when installed, loads first
  -- (optional_dependencies), so the wraps sit outside its own.
  local Training = require(src .. "Training")
  Training.install(mod, Patch, function()
    local evs = mod.find and mod.find("gleaming_evs")
    return evs and evs.exports or nil
  end)
  -- The ids, for the shop: TRAINING_NEEDS_EVS[id] is true for the six
  -- Power items, sold only with Gleaming EVs.
  exports.TRAINING_ITEMS = Training.IDS
  exports.TRAINING_NEEDS_EVS = Training.NEEDS_EVS

  -- Trial Isle.
  local Isle = require(src .. "Isle")
  exports.Isle = Isle
  local function warn(msg) if mod.log and mod.log.warn then mod.log:warn(msg) end end
  if mod.content and mod.content.maps then
    for _, rec in ipairs(Isle.records()) do
      local ok, err = pcall(function() mod.content.maps:register(rec.id, rec) end)
      if not ok then warn(rec.id .. " is not on the map: " .. tostring(err)) end
    end
  end
  local game
  -- The port's sailor sails from the fourth badge.
  if mod.commands then
    local EngineFlags = require("src.core.gen2.EngineFlags")
    mod.commands:register(Isle.CAN_SAIL, function(ctx)
      local vm = ctx and ctx.vm
      local world = game and game.world
      local n = Isle.badges(function(name)
        local ok, id = pcall(EngineFlags.id, "ENGINE_" .. name .. "BADGE")
        return ok and id ~= nil and world ~= nil and world.engineFlag ~= nil and world:engineFlag(id) == true
      end)
      if vm then vm.scriptVar = n >= Isle.BADGES and 1 or 0 end
      return nil
    end)
  end
  local function place()
    local ok, err = pcall(Isle.apply, game and game.data)
    if not ok then warn("Trial Isle's people are not in place: " .. tostring(err)) end
  end
  mod.events:on("game.ready", function(payload)
    game = payload and payload.game
    place()
  end)
  mod.events:on("map.entered", function() place() end)
end
