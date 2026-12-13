-- Gleaming Frontier: Battle Points, the Trial Isle, the Battle Hall and the
-- Battle Arcade for Pokemon Crystal (docs/dev/frontier-plan.md).
--
-- This file only puts the pieces in place:
--   * the training items: MACHO BRACE and the six Power items
--     (src/Training.lua).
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
end
