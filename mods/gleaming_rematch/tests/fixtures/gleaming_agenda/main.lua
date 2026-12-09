-- A test stand-in for Gleaming Agenda: its registry's API 1 `add`, which
-- keeps the specs it is handed by id.
return function(mod)
  mod.exports = mod.exports or {}
  local specs = {}
  mod.exports.API = 1
  mod.exports.specs = specs
  mod.exports.add = function(spec)
    if type(spec) ~= "table" or type(spec.id) ~= "string" then return nil, "no id" end
    specs[spec.id] = spec
    return true
  end
end
