-- RUN: on foot, a step in half the frames, with the walking frames (the
-- player's walk animation simply plays at the step's pace).
--
--   OFF     Crystal's pace.
--   HOLD    runs while B is held (B does nothing on Crystal's map).
--   ALWAYS  runs, and B held walks.
--
-- Never on the bike (the Cycling Road's downhill included) or on the water:
-- those keep Crystal's own pace.
local Run = {}

Run.OFF, Run.HOLD, Run.ALWAYS = "off", "hold", "always"

Run.CHOICES = { { "OFF", Run.OFF }, { "HOLD B", Run.HOLD }, { "ALWAYS", Run.ALWAYS } }

-- The other mods that answer B on Crystal's map with a faster step.  With one
-- of them installed RUN stays OFF, so two mods never answer the same press.
Run.OTHERS = { "gen2run", "rby_run_forrest", "running_shoes" }

local function holdingB(input)
  return input ~= nil and type(input.isDown) == "function" and input:isDown("b") == true
end

-- Whether this step runs, from the movement.speed ctx.
function Run.running(mode, ctx)
  if mode ~= Run.HOLD and mode ~= Run.ALWAYS then return false end
  ctx = ctx or {}
  if ctx.onBike or ctx.surfing or ctx.downhill then return false end
  local b = holdingB(ctx.input)
  if mode == Run.HOLD then return b end
  return not b
end

-- The step's frames: half of the walking pace's, never under 1.
function Run.frames(mode, frames, ctx)
  if not Run.running(mode, ctx) then return frames end
  return math.max(1, math.floor((tonumber(frames) or 16) / 2))
end

return Run
