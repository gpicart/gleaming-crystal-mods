-- Crystal's own Battle Tower pays Battle Points (docs/dev/frontier-plan.md,
-- decision 10): PER_WIN a battle won, and SEVENTH more for the seventh, so a
-- whole run of seven pays 20.  Crystal's vitamins at the counter stay.
local Tower = {}

Tower.PER_WIN = 2
Tower.SEVENTH = 6
Tower.RUN = 7

-- What a won battle pays, `streak` being the battle just won (1 to 7:
-- Crystal counts the battle in before it starts).
function Tower.pay(streak)
  streak = math.floor(tonumber(streak) or 0)
  if streak < 1 then return 0 end
  local n = Tower.PER_WIN
  if streak % Tower.RUN == 0 then n = n + Tower.SEVENTH end
  return n
end

return Tower
