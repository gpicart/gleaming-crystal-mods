-- Gleaming Debug: a debug menu to test the other mods by hand
-- (docs/dev/debug-plan.md).  A development tool: it changes the save and
-- is never part of a Release.
--
-- This file only loads the menu, puts DEBUG at the end of START and hands
-- other mods the API through `mod.find("gleaming_debug").exports`.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Debug = require(src .. "Debug")

  Debug.reset()
  Debug.log = function(fmt, ...) mod.log:info(fmt, ...) end

  -- Outermost on START, so the row is the last one whatever other mods add.
  local PRIORITY = 1000
  mod.hooks:wrap("ui.start_menu.items", Debug.startHook, PRIORITY)

  local exports = mod.exports or {}
  mod.exports = exports
  for name, fn in pairs(Debug.api()) do exports[name] = fn end

  -- The menu's own rows, added through the same API as any other mod's.
  local deps = { Names = require(src .. "Names"), List = require(src .. "List") }
  deps.Items = require(src .. "Items")
  require(src .. "Party").register(exports, deps)
  deps.Items.register(exports, deps)
  exports.Debug = Debug
  mod.log:info("DEBUG is at the end of START; the first debug change backs the save up (.pre-debug)")
end
