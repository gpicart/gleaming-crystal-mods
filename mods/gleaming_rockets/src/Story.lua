-- ROCKET TEAMS: the story's Rocket battles with teams written again from
-- Crystal's 251 (docs/dev/events-plan.md, decision 11).
--
-- Every row Crystal fights is here, by its member id: the same number of
-- Pokemon, and each one at the level Crystal gives that slot (the level is
-- read from the team the battle built, so it is Crystal's by construction).
-- Each place has its own kind of team, and the old classics (Rattata, Zubat,
-- Ekans, Koffing, Grimer) are about a third of it:
--   * the Slowpoke Well: the cave's own (Spinarak, Gastly) and Houndour;
--   * the hideout under Mahogany: bugs, poison and the lake's Qwilfish;
--   * the Underground: thieves' Pokemon (Meowth, Sneasel, Drowzee);
--   * the Radio Tower: the electric ones that took the transmitter
--     (Magnemite, Voltorb, Elekid, Mareep's line) and Gastly's line; the
--     executive with Crystal's six Koffing keeps a few of them;
--   * Route 24's lone grunt: a Hypno, Kanto's.
-- Crystal's rows nobody fights (GRUNTM_12, 22, 23, 26, 27 and 30) stay
-- as they are.
--
-- The grunts' Pokemon learn what the species knows at that level (Crystal's
-- grunts are rows without moves).  The executives carry four moves each,
-- every one the species can have at that level in Crystal, and a second
-- set for Gleaming Difficulty's HARD and ULTRA (a held item, 510 EVs),
-- written in the same way as that mod's own bosses (the two met in
-- Mahogany keep its early power cap of 80).
local Story = {}

Story.GLEAMING = "gleaming"
Story.CRYSTAL = "crystal"

-- The grunts: member id -> species in slot order.
Story.GRUNTS = {
  -- The Slowpoke Well (Azalea Town).
  GRUNTM_29 = { "RATTATA", "SPINARAK" },
  GRUNTM_1 = { "HOUNDOUR" },
  GRUNTM_2 = { "ZUBAT", "GASTLY", "EKANS" },
  GRUNTF_1 = { "SNUBBULL", "EKANS" },
  -- Route 24, under Nugget Bridge.
  GRUNTM_31 = { "HYPNO" },
  -- The hideout under Mahogany's shop.
  GRUNTM_16 = { "RATTATA", "VENONAT", "SPINARAK", "SENTRET" },
  GRUNTM_17 = { "QWILFISH" },
  GRUNTM_18 = { "RATTATA", "SPINARAK", "GLIGAR" },
  GRUNTM_19 = { "VENONAT", "PARAS" },
  GRUNTM_20 = { "DROWZEE", "GASTLY" },
  GRUNTM_21 = { "ZUBAT", "GRIMER", "HOUNDOUR" },
  GRUNTM_28 = { "MURKROW" },
  GRUNTF_5 = { "EKANS", "SKIPLOOM" },
  -- Goldenrod's Underground and its warehouse.
  GRUNTM_11 = { "MEOWTH", "KOFFING", "RATICATE" },
  GRUNTM_13 = { "SNEASEL" },
  GRUNTM_25 = { "GRIMER", "DROWZEE" },
  GRUNTF_3 = { "GLOOM", "GRANBULL" },
  GRUNTM_14 = { "MEOWTH", "GOLBAT" },
  GRUNTM_15 = { "HYPNO", "KOFFING" },
  GRUNTM_24 = { "KOFFING", "HOUNDOUR" },
  -- The Radio Tower.
  GRUNTM_3 = { "RATICATE", "MAGNEMITE" },
  GRUNTM_4 = { "GRIMER", "VOLTORB", "FLAAFFY" },
  GRUNTM_5 = { "MAREEP", "ELEKID", "MAGNEMITE", "VOLTORB", "RATICATE" },
  GRUNTM_6 = { "GOLBAT", "HAUNTER" },
  GRUNTF_2 = { "GRANBULL" },
  GRUNTM_7 = { "KOFFING", "MAREEP", "VOLTORB", "MAGNEMITE" },
  GRUNTM_8 = { "HYPNO" },
  GRUNTM_9 = { "RATICATE", "FLAAFFY" },
  GRUNTM_10 = { "MAREEP", "GOLBAT", "GRIMER" },
  GRUNTF_4 = { "EKANS", "SNUBBULL", "HOPPIP", "GLOOM" },
}

-- Two stats at 252 and six in a third (gleaming_difficulty's rule).
local function ev(a, b, c) return { [a] = 252, [b] = 252, [c] = 6 } end
local SA, SP, AT, HP, DF, SD = "specialAttack", "speed", "attack", "hp", "defense", "specialDefense"

local function mon(species, moves, hard) return { species = species, moves = moves, hard = hard } end
local function set(item, evs, moves) return { item = item, evs = evs, moves = moves } end

-- The executives: member id -> { species, moves, hard = HARD's set }.
Story.EXECUTIVES = {
  -- The hideout under Mahogany (22-25): power 80 at most on HARD.
  EXECUTIVEM_4 = {
    mon("GOLBAT", { "LEECH_LIFE", "SUPERSONIC", "BITE", "CONFUSE_RAY" },
      set("SHARP_BEAK", ev(AT, SP, HP), { "BITE", "STEEL_WING", "CONFUSE_RAY", "TOXIC" })),
    mon("HOUNDOUR", { "EMBER", "ROAR", "SMOG", "BITE" },
      set("CHARCOAL", ev(SA, SP, HP), { "EMBER", "BITE", "PURSUIT", "TOXIC" })),
    mon("KOFFING", { "TACKLE", "SMOG", "SELFDESTRUCT", "SLUDGE" },
      set("POISON_BARB", ev(HP, DF, AT), { "SLUDGE", "PSYBEAM", "TOXIC", "PAIN_SPLIT" })),
  },
  EXECUTIVEF_2 = {
    mon("ARBOK", { "WRAP", "POISON_STING", "BITE", "GLARE" },
      set("PINK_BOW", ev(AT, SP, HP), { "GLARE", "SLAM", "CRUNCH", "PURSUIT" })),
    mon("WEEPINBELL", { "VINE_WHIP", "SLEEP_POWDER", "STUN_SPORE", "ACID" },
      set("MIRACLE_SEED", ev(SA, HP, SD), { "SLEEP_POWDER", "GIGA_DRAIN", "ACID", "STUN_SPORE" })),
    mon("MURKROW", { "PECK", "PURSUIT", "HAZE", "MUD_SLAP" },
      set("SHARP_BEAK", ev(AT, SP, HP), { "DRILL_PECK", "PURSUIT", "HAZE", "TOXIC" })),
  },
  -- The Radio Tower (30-36).
  EXECUTIVEM_2 = {
    mon("CROBAT", { "BITE", "CONFUSE_RAY", "WING_ATTACK", "SUPERSONIC" },
      set("LEFTOVERS", ev(AT, SP, HP), { "WING_ATTACK", "CONFUSE_RAY", "STEEL_WING", "TOXIC" })),
  },
  EXECUTIVEM_3 = {
    mon("KOFFING", { "SMOG", "SELFDESTRUCT", "SLUDGE", "SMOKESCREEN" },
      set("LEFTOVERS", ev(HP, DF, AT), { "SLUDGE_BOMB", "THUNDERBOLT", "SELFDESTRUCT", "TOXIC" })),
    mon("MAGNEMITE", { "THUNDERSHOCK", "SONICBOOM", "THUNDER_WAVE", "LOCK_ON" },
      set("MAGNET", ev(SA, SP, HP), { "THUNDERBOLT", "THUNDER_WAVE", "SWIFT", "TOXIC" })),
    mon("GOLBAT", { "BITE", "CONFUSE_RAY", "WING_ATTACK", "SUPERSONIC" },
      set("SHARP_BEAK", ev(AT, SP, HP), { "WING_ATTACK", "CONFUSE_RAY", "STEEL_WING", "TOXIC" })),
    mon("ELECTRODE", { "SCREECH", "SONICBOOM", "SELFDESTRUCT", "ROLLOUT" },
      set("MAGNET", ev(SA, SP, HP), { "THUNDERBOLT", "SWIFT", "SELFDESTRUCT", "TOXIC" })),
    mon("GRIMER", { "DISABLE", "SLUDGE", "MINIMIZE", "HARDEN" },
      set("POISON_BARB", ev(HP, AT, SD), { "SLUDGE_BOMB", "FIRE_PUNCH", "THUNDERPUNCH", "HAZE" })),
    mon("KOFFING", { "POISON_GAS", "SMOG", "SELFDESTRUCT", "SLUDGE" },
      set("CHARCOAL", ev(HP, DF, AT), { "SLUDGE_BOMB", "FLAMETHROWER", "PAIN_SPLIT", "DESTINY_BOND" })),
  },
  EXECUTIVEF_1 = {
    mon("ARIADOS", { "NIGHT_SHADE", "LEECH_LIFE", "CONSTRICT", "SCARY_FACE" },
      set("POISON_BARB", ev(AT, HP, SD), { "SLUDGE_BOMB", "GIGA_DRAIN", "NIGHT_SHADE", "TOXIC" })),
    mon("VILEPLUME", { "ABSORB", "SWEET_SCENT", "STUN_SPORE", "ACID" },
      set("MIRACLE_SEED", ev(SA, HP, SD), { "SLEEP_POWDER", "GIGA_DRAIN", "SLUDGE_BOMB", "MOONLIGHT" })),
    mon("MURKROW", { "PECK", "PURSUIT", "HAZE", "NIGHT_SHADE" },
      set("BLACKGLASSES", ev(AT, SP, HP), { "DRILL_PECK", "FAINT_ATTACK", "HAZE", "TOXIC" })),
  },
  EXECUTIVEM_1 = {
    mon("HAUNTER", { "HYPNOSIS", "LICK", "NIGHT_SHADE", "CONFUSE_RAY" },
      set("SPELL_TAG", ev(SA, SP, HP), { "HYPNOSIS", "DREAM_EATER", "THUNDERBOLT", "CONFUSE_RAY" })),
    mon("MAGNETON", { "THUNDERSHOCK", "SONICBOOM", "THUNDER_WAVE", "LOCK_ON" },
      set("MAGNET", ev(SA, SP, HP), { "THUNDERBOLT", "THUNDER_WAVE", "SWIFT", "TOXIC" })),
    mon("HOUNDOOM", { "EMBER", "SMOG", "BITE", "FAINT_ATTACK" },
      set("BLACKGLASSES", ev(SA, SP, HP), { "FLAMETHROWER", "FAINT_ATTACK", "SLUDGE_BOMB", "ROAR" })),
  },
}

-- The abilities on HARD for the executives' species Gleaming Difficulty
-- has none for (its src/teams/abilities.lua names the rest).
Story.ABILITIES = { WEEPINBELL = "CHLOROPHYLL" }

-- A member's rows for ROCKET TEAMS GLEAMING: { species, moves } in slot
-- order (moves nil: the species' own at its level), or nil.
function Story.rows(memberId)
  if type(memberId) ~= "string" then return nil end
  local grunt = Story.GRUNTS[memberId]
  if grunt then
    local out = {}
    for i, species in ipairs(grunt) do out[i] = { species = species } end
    return out
  end
  local exec = Story.EXECUTIVES[memberId]
  if exec then
    local out = {}
    for i, row in ipairs(exec) do out[i] = { species = row.species, moves = row.moves } end
    return out
  end
  return nil
end

-- HARD's rows of an executive, as Gleaming Difficulty's src/Teams.lua
-- reads them ({ species, item, evs, moves }), or nil.
function Story.hard(memberId)
  local exec = type(memberId) == "string" and Story.EXECUTIVES[memberId]
  if not exec then return nil end
  local out = {}
  for i, row in ipairs(exec) do
    out[i] = { species = row.species, item = row.hard.item, evs = row.hard.evs, moves = row.hard.moves }
  end
  return out
end

-- Writes the team Crystal built again (in place): each slot keeps its
-- level and becomes the row's species.  `build(species, level, moves)`
-- makes a party Pokemon.  A team whose size is not the rows' (another mod
-- changed Crystal's row) stays as it is.  Returns whether it wrote it.
function Story.rewrite(memberId, party, build)
  local rows = Story.rows(memberId)
  if not rows or type(party) ~= "table" or #party ~= #rows then return false end
  local built = {}
  for i, row in ipairs(rows) do
    local level = tonumber(party[i] and party[i].level)
    built[i] = level and build(row.species, level, row.moves)
    if not built[i] then return false end
  end
  for i, m in ipairs(built) do party[i] = m end
  return true
end

-- A table for Gleaming Difficulty's Teams.register: answers HARD's rows of
-- an executive while `gleaming()` says ROCKET TEAMS is GLEAMING, nothing
-- otherwise (so Difficulty's own Crystal teams count).
function Story.wave(gleaming)
  return setmetatable({}, { __index = function(_, memberId)
    if gleaming() then return Story.hard(memberId) end
    return nil
  end })
end

return Story
