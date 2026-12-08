-- EXP RATE for Pokemon Crystal (docs/dev/options-plan.md, gleaming_exp
-- PR 1).
--
-- The amount Crystal pays a Pokemon for a defeated foe, multiplied by the
-- rate and floored, after everything Crystal itself counts (a traded
-- Pokemon's boost, a trainer battle, the Lucky Egg, the Exp. Share's
-- split), and never below 1: a Pokemon that earned something still earns
-- something.  Nothing is stored; the option is read on every payment.
local Rate = {}

-- The option's values, in the order the row steps through them.
Rate.VALUES = { 100, 75, 50, 25 }
Rate.DEFAULT = 100

local valid = {}
for _, v in ipairs(Rate.VALUES) do valid[v] = true end

-- The rate as a number the option may hold, or the default.
function Rate.normalize(percent)
  percent = tonumber(percent)
  if percent and valid[percent] then return percent end
  return Rate.DEFAULT
end

-- The amount paid at `percent`.
function Rate.apply(amount, percent)
  amount = tonumber(amount)
  if not amount or amount <= 0 then return amount end
  percent = Rate.normalize(percent)
  if percent == 100 then return amount end
  return math.max(1, math.floor(amount * percent / 100))
end

-- The OPTIONS row's choices: { "100%", 100 }, ...
function Rate.choices()
  local out = {}
  for i, v in ipairs(Rate.VALUES) do out[i] = { v .. "%", v } end
  return out
end

return Rate
