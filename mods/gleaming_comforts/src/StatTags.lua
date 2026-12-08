-- STAT TAGS: a side's stat changes as short tags, "ATK▲2", "SPD▼1", in
-- Crystal's stat order (docs/dev/options-plan.md, wave 2).
local StatTags = {}

StatTags.ORDER = {
  { key = "attack", label = "ATK" }, { key = "defense", label = "DEF" },
  { key = "speed", label = "SPD" }, { key = "specialAttack", label = "SAT" },
  { key = "specialDefense", label = "SDF" }, { key = "accuracy", label = "ACC" },
  { key = "evasion", label = "EVA" },
}

-- The changed stats of `stages` (Battle.newStages()'s shape), at most
-- `limit`: { { label = "ATK", stage = 2 }, ... }.
function StatTags.list(stages, limit)
  local out = {}
  if type(stages) ~= "table" then return out end
  for _, stat in ipairs(StatTags.ORDER) do
    local stage = tonumber(stages[stat.key]) or 0
    if stage ~= 0 then
      if limit and #out >= limit then break end
      out[#out + 1] = { label = stat.label, stage = stage }
    end
  end
  return out
end

-- "ATK", "up" or "down", and the size: the three pieces a tag is drawn from.
function StatTags.parts(tag)
  return tag.label, tag.stage > 0 and "up" or "down", tostring(math.abs(tag.stage))
end

return StatTags
