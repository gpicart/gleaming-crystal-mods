-- What the Pokemon learn with MOVESETS on GLEAMING (docs/dev/moveset-plan.md,
-- "The lists").  Gleaming Crystal's own work, by species id.
--
-- LEVEL_ADD: level-up rows added to Crystal's own list.  PRs 9 and 10 of the
-- plan replace this with whole lists per species (LEVEL); until then only
-- the moves this mod already has are taught.
local Lists = {}

Lists.LEVEL_ADD = {
  -- Gleaming's Feraligatr learns Wave Crash at 54.
  FERALIGATR = { { level = 54, move = "WAVE_CRASH" } },
}

return Lists
