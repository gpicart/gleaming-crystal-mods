-- A stand-in for the `mod` object gen1recomp hands main.lua, with the
-- engine's real hook chain (src/mods/Hooks.lua), options that behave as the
-- loader's (get falls back to the schema default), events, and `find`
-- answering the small fakes a test gives for the other mods.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. package.path
local Hooks = require("src.mods.Hooks")

local FakeMod = {}

function FakeMod.new(others)
  local stored, schema, listeners = {}, {}, {}
  local mod = {
    path = "mods/gleaming_difficulty",
    exports = {},
    hooks = Hooks.new(),
  }
  mod.options = {
    define = function(_, rows) schema = rows return rows end,
    get = function(_, key)
      if stored[key] ~= nil then return stored[key] end
      for _, row in ipairs(schema) do
        if row.key == key then return row.default end
      end
      return nil
    end,
    set = function(_, key, value) stored[key] = value end,
    rows = function() return schema end,
  }
  mod.events = {
    on = function(_, name, fn) listeners[name] = listeners[name] or {}; table.insert(listeners[name], fn) end,
    emit = function(_, name, payload) for _, fn in ipairs(listeners[name] or {}) do fn(payload) end end,
  }
  mod.find = function(id)
    local exports = others and others[id]
    if not exports then return nil end
    return { id = id, version = "1.0.0", exports = exports }
  end
  return mod
end

return FakeMod
