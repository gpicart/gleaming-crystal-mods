-- A stand-in for Gleaming Split in gleaming_moveset's tests: the exports
-- the moveset mod reads, and what was registered, for the tests to see.
return function(mod)
  local registered = {}
  mod.exports = mod.exports or {}
  mod.exports.registered = registered
  mod.exports.enabled = function() return true end
  mod.exports.register = function(moveId, category) registered[moveId] = category end
  mod.exports.categoryOf = function(moveId) return registered[moveId] end
end
