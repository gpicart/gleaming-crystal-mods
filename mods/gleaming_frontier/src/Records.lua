-- Gleaming Frontier's rows on Gleaming Records' RECORDS page
-- (docs/dev/frontier-plan.md, pull request 8's records part).  Only used
-- when gleaming_records is installed: main.lua finds it at `game.ready` and
-- hands its exports here.  The counts are this mod's own records, kept in
-- its save data; Gleaming Records only shows them.
local Records = {}

-- { key, label, reader }: the reader's field of main.lua's `d`.
Records.ROWS = {
  { "gleaming_frontier.towerBest", "Tower floor", function(d) return d.run().best end },
  { "gleaming_frontier.hallBest", "Hall best", function(d) return d.hall().record end },
  { "gleaming_frontier.arcadeBest", "Arcade best", function(d) return d.arcade().record end },
  { "gleaming_frontier.cups", "Cups won", function(d) return d.cup.record().wins end },
}

-- `r` = Gleaming Records' exports; `d` = main.lua's readers (run(),
-- hall(), arcade()).  Answers how many rows went in.
function Records.register(r, d)
  if not (r and r.register) then return 0 end
  local n = 0
  for _, row in ipairs(Records.ROWS) do
    local read = row[3]
    local ok = r.register({ key = row[1], label = row[2], value = function()
      return tostring(math.floor(tonumber(read(d)) or 0))
    end })
    if ok then n = n + 1 end
  end
  return n
end

return Records
