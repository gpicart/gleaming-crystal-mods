-- A stand-in for the `mod` object gen1recomp hands main.lua, with the
-- engine's real hook chain (src/mods/Hooks.lua) and options that behave as
-- the loader's (src/mods/Loader.lua: get falls back to the schema default).
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. package.path
local Hooks = require("src.mods.Hooks")

local FakeMod = {}

function FakeMod.new()
  local stored, schema = {}, {}
  local mod = {
    path = "mods/gleaming_split",
    exports = {},
    hooks = Hooks.new(),
    handlers = {},
  }
  -- Events: on() keeps the handlers, emit() (the tests') runs them.
  mod.events = {
    on = function(_, name, fn)
      mod.handlers[name] = mod.handlers[name] or {}
      table.insert(mod.handlers[name], fn)
    end,
  }
  function mod.emit(name, payload)
    for _, fn in ipairs(mod.handlers[name] or {}) do fn(payload) end
  end
  -- Another mod, as the loader's mod.find answers it: set mod.others[id].
  mod.others = {}
  function mod.find(id)
    local exports = mod.others[id]
    return exports and { id = id, version = "1.0.0", exports = exports } or nil
  end
  mod.options = {
    define = function(_, rows) schema = rows return rows end,
    get = function(_, key)
      if stored[key] ~= nil then return stored[key] end
      for _, row in ipairs(schema) do
        if row.key == key then return row.default end
      end
      return nil
    end,
    -- The player's choice, as the options menu stores it.
    set = function(_, key, value) stored[key] = value end,
  }
  return mod
end

return FakeMod
