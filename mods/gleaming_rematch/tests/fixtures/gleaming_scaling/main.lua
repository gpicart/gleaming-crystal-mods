-- A test stand-in for Gleaming Scaling: only its `request` export, which
-- keeps the asks it is handed.
return function(mod)
  mod.exports = mod.exports or {}
  mod.exports.asks = {}
  mod.exports.request = function(ask) mod.exports.asks[#mod.exports.asks + 1] = ask end
end
