-- A test stand-in for Gleaming Clock: only its `day` export, set by the
-- test through `setDay`.
return function(mod)
  local day = 100
  mod.exports = mod.exports or {}
  mod.exports.day = function() return day end
  mod.exports.setDay = function(d) day = d end
end
