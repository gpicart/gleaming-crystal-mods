-- Phone calls from different mods kept apart (gpicart 2026-12-15: two
-- calls rang one right after the other at four badges).  Every call the
-- world receives, any mod's or Crystal's own, counts; a mod rings only once
-- 64 steps have passed since the last one.
--
--   CallGap.install()   wraps the engine's World:receivePhoneCall once,
--                       whichever mod comes first (permission
--                       engine_internals), to count the calls on the world
--                       (world.gleamingCallSerial)
--   CallGap.new()       a mod's own gap:
--     gap.rang(world)   true when a call rang since the last look (the
--                       count starts again from the next step)
--     gap.ready(world)  one step more; true once 64 steps passed since the
--                       last call (and on the first step)
--
-- Every mod that rings carries a copy of this file: each mod stands alone.
local CallGap = {}

CallGap.GAP = 64
CallGap.FIELD = "gleamingCallSerial"
local MARK = "__gleamingCallGap"

function CallGap.install(World)
  if World == nil then
    local ok, mod = pcall(require, "src.world.gen2.World")
    if not ok then return false end
    World = mod
  end
  if type(World) ~= "table" or World[MARK] then return false end
  local original = World.receivePhoneCall
  if type(original) ~= "function" then return false end
  World[MARK] = true
  World.receivePhoneCall = function(self, ...)
    if type(self) == "table" then self[CallGap.FIELD] = (self[CallGap.FIELD] or 0) + 1 end
    return original(self, ...)
  end
  return true
end

function CallGap.new()
  local seen, since = 0, CallGap.GAP - 1
  local gap = {}
  function gap.rang(world)
    local serial = (type(world) == "table" and world[CallGap.FIELD]) or 0
    if serial == seen then return false end
    seen, since = serial, 0
    return true
  end
  function gap.ready(world)
    if gap.rang(world) then return false end
    since = since + 1
    return since >= CallGap.GAP
  end
  return gap
end

return CallGap
