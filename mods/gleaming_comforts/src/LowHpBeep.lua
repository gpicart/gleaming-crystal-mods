-- LOW HP BEEP: how long the low-HP alarm sounds in battle.
--
--   SHORT   three seconds (six of the alarm's two-tone cycles), then quiet
--           until the bar leaves the red and comes back: Gleaming's rule.
--   ALWAYS  Crystal's: for as long as the player's bar is red.
--   OFF     never.
--
-- Crystal beeps for as long as the bar is red.  Polished Crystal (and the
-- Gleaming cartridge after it) counts the alarm in wLowHealthAlarm's high
-- bits and stops it after a few cycles; Gleaming keeps it at three seconds.
--
-- The engine raises battle.low_health_alarm on every step of the battle
-- screen with ctx.on (the bar is red) and ctx.battle (the screen); vanilla
-- starts the loop when ctx.on and stops it when not, so turning ctx.on off
-- is all it takes.  The count lives on the battle screen, so a new battle
-- starts from zero.
local LowHpBeep = {}

LowHpBeep.SHORT, LowHpBeep.ALWAYS, LowHpBeep.OFF = "short", "always", "off"

LowHpBeep.CHOICES = {
  { "SHORT", LowHpBeep.SHORT }, { "ALWAYS", LowHpBeep.ALWAYS }, { "OFF", LowHpBeep.OFF },
}

-- Six cycles of 30 steps: three seconds at the game's 60 steps a second.
LowHpBeep.STEPS = 6 * 30

local FIELD = "gleamingLowHpSteps"

-- Whether the alarm sounds on this step, with `mode` the row's value.
-- `battle` keeps the count (any table); `on` is the engine's answer.
function LowHpBeep.allow(mode, battle, on)
  if not on then
    if battle then battle[FIELD] = nil end
    return false
  end
  if mode == LowHpBeep.OFF then return false end
  if mode ~= LowHpBeep.SHORT or not battle then return true end
  local steps = (battle[FIELD] or 0) + 1
  battle[FIELD] = steps
  return steps <= LowHpBeep.STEPS
end

-- The steps the alarm has sounded on this battle screen (the tests).
function LowHpBeep.steps(battle) return battle and battle[FIELD] or 0 end

-- Wraps the public hook; `mode()` answers the row's value.
function LowHpBeep.install(hooks, mode)
  hooks:wrap("battle.low_health_alarm", function(nextFn, ctx, ...)
    if ctx then ctx.on = LowHpBeep.allow(mode(), ctx.battle, ctx.on) end
    return nextFn(ctx, ...)
  end)
end

return LowHpBeep
