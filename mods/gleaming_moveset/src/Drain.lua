-- Draining Kiss gives back three quarters of the damage it deals, as in
-- the later games (gpicart's pick); Crystal's own drain (Absorb, Giga
-- Drain, Leech Life, Dream Eater) stays at half.
--
-- The engine heals with Effects.drainAmount(dealt), which is not told the
-- move (src/battle/gen2/Battle.lua, the drain arm after a hit), so no hook
-- reaches it: Battle:useMove is wrapped to note the move being used, and
-- drainAmount to answer for the moves listed here (permission
-- engine_internals).
local Drain = {}

-- Move id -> { numerator, denominator } of the damage dealt.
Drain.RATIO = { DRAINING_KISS = { 3, 4 } }

function Drain.amount(moveId, dealt)
  local ratio = Drain.RATIO[moveId]
  if not ratio then return nil end
  return math.max(1, math.floor((dealt or 0) * ratio[1] / ratio[2]))
end

function Drain.install(Patch, Battle, Effects)
  local current
  local wrapped = Patch.wrap(Battle, "useMove", "gleaming_moveset.drain.move",
    function(original, self, attacker, defender, moveId, ...)
      local previous = current
      current = moveId
      local function finish(ok, ...)
        current = previous
        if not ok then error((...), 0) end
        return ...
      end
      return finish(pcall(original, self, attacker, defender, moveId, ...))
    end)
  local wrappedAmount = Patch.wrap(Effects, "drainAmount", "gleaming_moveset.drain.amount",
    function(original, dealt, ...)
      return Drain.amount(current, dealt) or original(dealt, ...)
    end)
  -- Patch.wrap refuses a second copy: false when this was already done.
  return wrapped or wrappedAmount
end

return Drain
