-- What the Pokemon learn with MOVESETS on GLEAMING (docs/dev/moveset-plan.md,
-- "The lists").  Gleaming Crystal's own work, by species id.
--
-- LEVEL: whole level-up lists, { { level, move }, ... }, in place of
-- Crystal's (src/lists/, one file per part of the dex, written by
-- tests/tools/lists_from_gleaming.lua).  A species with none here keeps Crystal's
-- list (src/lists/Hold.lua names the ones still under review).
-- EVOLVE: the moves a species is taught as it evolves into it (Gleaming's
-- evolution moves, level-1 rows its earlier stage does not have).
-- LEVEL_ADD: rows added to Crystal's own list, for species with no LEVEL
-- yet (until PR 10 brings Johto's).
local PREFIX = ((...) or "src.Lists"):match("^(.-)[^%.]+$")

local Lists = { LEVEL = {}, EVOLVE = {} }

Lists.PARTS = { "Kanto" }

for _, part in ipairs(Lists.PARTS) do
  local data = require(PREFIX .. "lists." .. part)
  for species, rows in pairs(data.LEVEL) do
    assert(Lists.LEVEL[species] == nil, "gleaming_moveset: two lists for " .. species)
    Lists.LEVEL[species] = rows
  end
  for species, moves in pairs(data.EVOLVE or {}) do Lists.EVOLVE[species] = moves end
end

Lists.LEVEL_ADD = {
  -- Gleaming's Feraligatr learns Wave Crash at 54.
  FERALIGATR = { { level = 54, move = "WAVE_CRASH" } },
}

return Lists
