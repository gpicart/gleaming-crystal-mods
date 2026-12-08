-- The one way this mod changes an engine function (permission
-- engine_internals), for the places no public hook reaches.
--
--   Patch.wrap(World, "checkTrainerBattle", "gleaming_debug.blind", function(original, self, ...) ... end)
--
-- The target is checked when the patch is made: a missing function stops
-- the load with its name, instead of a nil that fails in the middle of a
-- battle.  The same wrapper put on twice is refused, so loading twice never
-- stacks a second copy.
local Patch = {}

local mine = setmetatable({}, { __mode = "k" })  -- installed function -> tag

function Patch.wrap(owner, name, tag, fn)
  assert(type(owner) == "table", "Patch.wrap: no table to patch for " .. tostring(name))
  local original = owner[name]
  if type(original) ~= "function" then
    error(("gleaming_debug needs the engine's %s, which is a %s here (written for gen1recomp v0.4.7)")
      :format(name, type(original)), 0)
  end
  -- Walk down our own wrappers: the same tag on any of them means done.
  local f = original
  while mine[f] do
    if mine[f].tag == tag then return false end
    f = mine[f].original
  end
  local wrapper = function(...) return fn(original, ...) end
  mine[wrapper] = { tag = tag, original = original }
  owner[name] = wrapper
  return true
end

return Patch
