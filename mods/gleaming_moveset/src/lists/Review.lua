-- The review of the lines Gleaming wrote for a last stage Crystal lacks
-- (plan, PR 10), as gpicart approved it: what changes in Gleaming's list
-- of the stage that is the last one here.  Read by
-- tests/tools/lists_from_gleaming.lua when it writes the lists; the game
-- reads the lists it wrote.
--
-- Unchanged after the review (their lists already carry the moves of the
-- missing stage): Magneton, Magmar, Primeape, Lickitung, Tangela,
-- Dunsparce, Aipom, Yanma, Murkrow, Stantler, Misdreavus, Girafarig,
-- Gligar, Sneasel, Piloswine, Togetic, Porygon2.
return {
  -- Rows added ({ level, move }) and rows moved to another level.
  LEVEL = {
    -- Written for Electivire (physical); Crystal's Electabuzz leans special.
    ELECTABUZZ = {
      add = { { 40, "THUNDERBOLT" }, { 55, "THUNDER" } },
      move = { WILD_CHARGE = 43, CROSS_CHOP = 46 },
    },
    -- The missing stage's evolution move goes to the last stage here.
    RHYDON = { add = { { 1, "IRON_HEAD" } } },
    URSARING = { add = { { 1, "BULLDOZE" } } },
  },
  -- Evolution moves added (level-1 rows above).
  EVOLVE = {
    RHYDON = { "IRON_HEAD" },
    URSARING = { "BULLDOZE" },
  },
}
