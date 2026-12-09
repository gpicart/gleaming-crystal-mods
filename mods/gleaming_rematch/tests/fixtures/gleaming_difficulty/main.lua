-- A test stand-in for Gleaming Difficulty: only its `difficulty` export,
-- set by the test through `set`.
return function(mod)
  local level = "hard"
  mod.exports = mod.exports or {}
  mod.exports.difficulty = function() return level end
  mod.exports.set = function(v) level = v end
end
