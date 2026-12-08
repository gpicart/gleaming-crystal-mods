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
    path = "mods/gleaming_debug",
    exports = {},
    hooks = Hooks.new(),
    logged = {},
  }
  mod.log = {
    info = function(_, fmt, ...) mod.logged[#mod.logged + 1] = fmt:format(...) end,
    warn = function(_, fmt, ...) mod.logged[#mod.logged + 1] = fmt:format(...) end,
    error = function(_, fmt, ...) mod.logged[#mod.logged + 1] = fmt:format(...) end,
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
    -- The player's choice, as the options menu stores it.
    set = function(_, key, value) stored[key] = value end,
  }
  return mod
end

return FakeMod
