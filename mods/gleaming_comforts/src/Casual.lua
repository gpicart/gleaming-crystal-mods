-- CASUAL: Gleaming Crystal's option for a player with little time
-- (docs/dev/casual-cup-shiny-plan.md, part 4).  Nothing in a battle
-- changes.  With the row on:
--
--   * trainers pay double: the base of the engine's prize (Prize.award,
--     which every Gen 2 trainer battle pays through: Crystal's trainers,
--     the rematches, and the trainers other mods start) is doubled before
--     the Amulet Coin's own doubling and Mom's share;
--   * what our mods charge in money costs half, rounded down to ¥100 and
--     never below ¥100 (Casual.price).  This mod charges nothing itself:
--     the others ask `exports.price(n)` where they charge and where they say
--     the price, so CASUAL works with any of them missing.  Crystal's own
--     marts, the Game Corner and BP are not touched.
--
-- The row can be switched at any time; nothing is taken back when it goes
-- off.  A price is asked when it is charged, so it counts at once.
local Casual = {}

-- How many times the trainers' base pay is counted.
Casual.PAY_FACTOR = 2

-- The smallest price CASUAL leaves, and its step.
Casual.STEP = 100

-- `amount` as CASUAL charges it: half, rounded down to ¥100, never below
-- ¥100 for a price that was not free.  With `on` false, `amount` itself
-- (whole).  A free or negative price stays as it is.
function Casual.price(amount, on)
  amount = math.floor(tonumber(amount) or 0)
  if amount <= 0 or not on then return amount end
  return math.max(Casual.STEP, math.floor(amount / (2 * Casual.STEP)) * Casual.STEP)
end

-- The prize's options with CASUAL's base: a copy, the base doubled.  The
-- engine's own table is never changed.
function Casual.awardOpts(opts, on)
  if not on or type(opts) ~= "table" then return opts end
  local out = {}
  for k, v in pairs(opts) do out[k] = v end
  out.baseMoney = math.floor(tonumber(opts.baseMoney) or 0) * Casual.PAY_FACTOR
  return out
end

return Casual
