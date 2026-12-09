-- The mod's OPTIONS rows (docs/dev/events-plan.md, decision 5): one ON/OFF
-- row per event, all ON, since installing the mod is asking for them.  The
-- order is the plan's.
local Rows = {}

Rows.LIST = {
  { key = "outbreak", label = "OUTBREAK" },
  { key = "weather", label = "DAILY WEATHER" },
  { key = "alpha", label = "ALPHA" },
  { key = "wanderer", label = "WANDERER" },
  { key = "challenger", label = "CHALLENGER" },
  { key = "missions", label = "MISSIONS" },
  { key = "market", label = "MARKET" },
  { key = "gift", label = "DAILY GIFT" },
}

Rows.KEYS = {}
for _, row in ipairs(Rows.LIST) do Rows.KEYS[row.key] = true end

-- The rows as mod.options:define takes them.
function Rows.schema()
  local out = {}
  for _, row in ipairs(Rows.LIST) do
    out[#out + 1] = { key = row.key, type = "toggle", label = row.label, default = true }
  end
  return out
end

-- Whether an event is on, from the option's stored value: anything but a
-- stored false is ON (a save from before the row existed reads ON).
function Rows.on(value)
  return value ~= false
end

return Rows
