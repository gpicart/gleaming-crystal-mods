-- Cap's and Laser's story teams (docs/dev/cap-laser-plan.md, pull request
-- 1), as Gleaming Crystal writes them (cart/runtime/rivals/Cap.lua and
-- Laser.lua): the same species, levels, sizes (six from Ecruteak on), moves,
-- held items and EV spreads.  What vanilla Crystal lacks is adapted:
--
--   * moves: a set is written with Gleaming's moves.  The registry's row
--     carries its Crystal version (each modern move replaced by its
--     fallback, CapLaserTeams.FALLBACK); with Gleaming Moveset installed
--     the battle gets the written moves back (CapLaserTrainer.dress);
--   * Polished's names for Crystal moves are Crystal's (FEINT_ATTACK is
--     FAINT_ATTACK, HEALINGLIGHT is MOONLIGHT);
--   * held items Crystal lacks are Crystal's nearest (CapLaserTeams.ITEMS);
--   * the EVs stay, for Gleaming EVs; the natures Gleaming writes stay
--     too, for Gleaming Natures (`nature`, none on a row Gleaming leaves
--     neutral).
--
--   CapLaserTeams.party(key, n)        the battle's rows, Crystal version:
--                                      { species, level, moves, item, evs,
--                                        gleamingMoves, nature }
--   CapLaserTeams.rows(key, name)      the class's trainers list and
--                                      { [memberId] = number }
--   CapLaserTeams.memberId(key, n)     "CAP3", "LASER1"
--   CapLaserTeams.crystalMoves(moves, species)
--                                      the written set with every modern
--                                      move replaced
local CapLaserTeams = {}

CapLaserTeams.KEYS = { "cap", "laser" }
CapLaserTeams.PREFIX = { cap = "CAP", laser = "LASER" }

-- The moves Gleaming Moveset adds that these sets use.  Anything else in a
-- set is one of Crystal's own.
CapLaserTeams.MODERN = {
  AIR_SLASH = true, AQUA_JET = true, AQUA_TAIL = true, BULLDOZE = true,
  BULLET_PUNCH = true, CALM_MIND = true, DARK_PULSE = true, DAZZLINGLEAM = true,
  DRAGON_CLAW = true, DRAGON_DANCE = true, DRAGON_PULSE = true, FLAME_CHARGE = true,
  FOCUS_BLAST = true, POWER_GEM = true, ROOST = true, SCALD = true,
  STONE_EDGE = true, SUCKER_PUNCH = true, U_TURN = true, WATER_PULSE = true,
  X_SCISSOR = true,
}

-- Each modern move's Crystal stand-in, in order of preference (the first
-- one the set does not already have).  `bySpecies` wins for that species.
CapLaserTeams.FALLBACK = {
  AIR_SLASH = { "WING_ATTACK" },
  AQUA_JET = { "QUICK_ATTACK", "EXTREMESPEED" },
  AQUA_TAIL = { "WATERFALL", "SURF" },
  BULLDOZE = { "MAGNITUDE" },
  BULLET_PUNCH = { "QUICK_ATTACK" },
  CALM_MIND = { "REFLECT", "BARRIER" },
  DARK_PULSE = { "FAINT_ATTACK", "BITE" },
  DAZZLINGLEAM = { "SWIFT" },
  DRAGON_CLAW = { "DRAGONBREATH", "OUTRAGE" },
  DRAGON_DANCE = { "AGILITY" },
  DRAGON_PULSE = { "DRAGONBREATH", "IRON_TAIL" },
  FLAME_CHARGE = { "FLAME_WHEEL" },
  FOCUS_BLAST = { "DYNAMICPUNCH" },
  POWER_GEM = { "ANCIENTPOWER" },
  ROOST = { "PROTECT", "AGILITY" },
  SCALD = { "SURF" },
  STONE_EDGE = { "ROCK_SLIDE" },
  SUCKER_PUNCH = { "DREAM_EATER" },
  U_TURN = { "FURY_CUTTER" },
  WATER_PULSE = { "BUBBLEBEAM" },
  X_SCISSOR = { "FURY_CUTTER" },
  bySpecies = {
    AMPHAROS = { DRAGON_PULSE = { "IRON_TAIL" }, POWER_GEM = { "FIRE_PUNCH", "THUNDERPUNCH" } },
    SCIZOR = { X_SCISSOR = { "STEEL_WING" }, ROOST = { "AGILITY" } },
    TYRANITAR = { DRAGON_DANCE = { "SCREECH" } },
    FERALIGATR = { DRAGON_DANCE = { "SCARY_FACE" } },
    CHARIZARD = { DRAGON_PULSE = { "DRAGONBREATH" }, ROOST = { "PROTECT" } },
  },
}

-- Polished's names for two of Crystal's own moves.
CapLaserTeams.RENAME = { FEINT_ATTACK = "FAINT_ATTACK", HEALINGLIGHT = "MOONLIGHT" }

-- Held items Crystal lacks, by item and (for the Life Orb) by species: the
-- species' own type booster.
CapLaserTeams.ITEMS = {
  ORAN_BERRY = "BERRY", SITRUS_BERRY = "GOLD_BERRY", LUM_BERRY = "MIRACLEBERRY",
  FOCUS_SASH = "FOCUS_BAND",
  LIFE_ORB = { SCIZOR = "METAL_COAT", BLASTOISE = "MYSTIC_WATER", GENGAR = "SPELL_TAG" },
}

-- Gleaming's EV names to Gleaming EVs' (src/Evs.lua ORDER).
CapLaserTeams.EV_KEYS = {
  hp = "hp", atk = "attack", def = "defense", spe = "speed", sat = "specialAttack", sdf = "specialDefense",
}

-- Nicknames by evolution line (Gleaming's battle/Nicknames.lua): Cap's are
-- a ship's, Laser's Miami in the 90s.
CapLaserTeams.NICKNAMES = {
  cap = {
    MAREEP = "BEACON", FLAAFFY = "BEACON", AMPHAROS = "BEACON",
    SQUIRTLE = "CANNON", WARTORTLE = "CANNON", BLASTOISE = "CANNON",
    ABRA = "SAGE", KADABRA = "SAGE", ALAKAZAM = "SAGE",
    SCYTHER = "CUTLASS", SCIZOR = "CUTLASS",
    VAPOREON = "MONSOON",
    DRATINI = "MISTRAL", DRAGONAIR = "MISTRAL", DRAGONITE = "MISTRAL",
  },
  laser = {
    CHARMANDER = "HEAT", CHARMELEON = "HEAT", CHARIZARD = "HEAT",
    GASTLY = "NEON", HAUNTER = "NEON", GENGAR = "NEON",
    UMBREON = "VICE",
    LARVITAR = "HURRICANE", PUPITAR = "HURRICANE", TYRANITAR = "HURRICANE",
    DRATINI = "SUNSET", DRAGONAIR = "SUNSET", DRAGONITE = "SUNSET",
    TOTODILE = "RIPTIDE", CROCONAW = "RIPTIDE", FERALIGATR = "RIPTIDE",
  },
}

local function m(level, species, moves, item, evs, nature)
  return { level = level, species = species, moves = moves, item = item, evs = evs, nature = nature }
end

-- The battles in story order.  `items`: what the AI may use in that battle
-- (Gleaming's per-battle list); `evs` on a battle: the EV total each
-- Pokemon has when its row names none (Gleaming's first battles, 40).
CapLaserTeams.BATTLES = {
  cap = {
    { items = { "POTION" }, evs = 40, party = {
      m(7, "MAREEP", { "TACKLE", "GROWL", "THUNDER_WAVE" }),
      m(8, "SQUIRTLE", { "TACKLE", "LEER", "WATER_GUN" }, "ORAN_BERRY"),
    } },
    { items = { "SUPER_POTION" }, party = {
      m(20, "KADABRA", { "CONFUSION", "DISABLE", "THUNDER_WAVE", "REFLECT" }),
      m(21, "FLAAFFY", { "SPARK", "DAZZLINGLEAM", "THUNDER_WAVE", "HEAL_BELL" }),
      m(23, "WARTORTLE", { "BITE", "WATER_PULSE", "RAPID_SPIN", "AQUA_JET" }, "ORAN_BERRY"),
    } },
    { items = { "SUPER_POTION" }, party = {
      m(30, "VAPOREON", { "WATER_PULSE", "AURORA_BEAM", "ROAR", "RECOVER" }, "MYSTIC_WATER"),
      m(29, "SCYTHER", { "SLASH", "WING_ATTACK", "AGILITY", "U_TURN" }),
      m(29, "DRATINI", { "THUNDER_WAVE", "AGILITY", "DRAGON_RAGE", "AQUA_JET" }),
      m(30, "KADABRA", { "PSYBEAM", "NIGHT_SHADE", "THUNDER_WAVE", "REFLECT" }),
      m(31, "AMPHAROS", { "THUNDERPUNCH", "POWER_GEM", "CONFUSE_RAY", "THUNDER_WAVE" }),
      m(33, "WARTORTLE", { "WATERFALL", "BITE", "RAPID_SPIN", "PROTECT" }, "SITRUS_BERRY"),
    } },
    { items = { "HYPER_POTION" }, party = {
      m(39, "VAPOREON", { "SCALD", "ICE_BEAM", "HAZE", "RECOVER" }, "LEFTOVERS", nil, "BOLD"),
      m(39, "DRAGONAIR", { "DRAGON_PULSE", "AQUA_TAIL", "THUNDER_WAVE", "AGILITY" }, "DRAGON_FANG"),
      m(39, "SCIZOR", { "BULLET_PUNCH", "X_SCISSOR", "SWORDS_DANCE", "ROOST" }, "METAL_COAT"),
      m(40, "ALAKAZAM", { "PSYCHIC_M", "SHADOW_BALL", "CALM_MIND", "RECOVER" }, "TWISTEDSPOON"),
      m(40, "AMPHAROS", { "THUNDER", "DRAGON_PULSE", "POWER_GEM", "THUNDER_WAVE" }, "MAGNET"),
      m(42, "BLASTOISE", { "AQUA_TAIL", "ICE_BEAM", "EARTHQUAKE", "RAPID_SPIN" }, "SITRUS_BERRY"),
    } },
    { items = { "HYPER_POTION" }, party = {
      m(46, "DRAGONAIR", { "DRAGON_PULSE", "AQUA_TAIL", "THUNDER_WAVE", "AGILITY" }, "DRAGON_FANG"),
      m(46, "VAPOREON", { "SCALD", "ICE_BEAM", "HAZE", "RECOVER" }, "LEFTOVERS", nil, "BOLD"),
      m(47, "SCIZOR", { "BULLET_PUNCH", "X_SCISSOR", "SWORDS_DANCE", "ROOST" }, "METAL_COAT"),
      m(47, "ALAKAZAM", { "PSYCHIC_M", "SHADOW_BALL", "FOCUS_BLAST", "CALM_MIND" }, "TWISTEDSPOON", nil, "TIMID"),
      m(48, "AMPHAROS", { "THUNDER", "FOCUS_BLAST", "POWER_GEM", "THUNDER_WAVE" }, "MAGNET", nil, "MODEST"),
      m(50, "BLASTOISE", { "SURF", "ICE_BEAM", "EARTHQUAKE", "RAPID_SPIN" }, "SITRUS_BERRY", nil, "MODEST"),
    } },
    { items = { "FULL_RESTORE" }, party = {
      m(61, "VAPOREON", { "SCALD", "ICE_BEAM", "HAZE", "RECOVER" }, "LEFTOVERS",
        { hp = 252, def = 252, sdf = 4 }, "BOLD"),
      m(62, "DRAGONITE", { "DRAGON_DANCE", "OUTRAGE", "EXTREMESPEED", "FIRE_PUNCH" }, "LUM_BERRY",
        { atk = 252, spe = 252, hp = 4 }, "ADAMANT"),
      m(62, "SCIZOR", { "BULLET_PUNCH", "X_SCISSOR", "SWORDS_DANCE", "ROOST" }, "LIFE_ORB",
        { hp = 252, atk = 252, sdf = 4 }, "ADAMANT"),
      m(63, "ALAKAZAM", { "PSYCHIC_M", "SHADOW_BALL", "FOCUS_BLAST", "CALM_MIND" }, "FOCUS_SASH",
        { sat = 252, spe = 252, hp = 4 }, "TIMID"),
      m(63, "AMPHAROS", { "THUNDER", "FOCUS_BLAST", "THUNDER_WAVE", "POWER_GEM" }, "SITRUS_BERRY",
        { hp = 252, sat = 252, sdf = 4 }, "MODEST"),
      m(66, "BLASTOISE", { "HYDRO_PUMP", "ICE_BEAM", "EARTHQUAKE", "RAPID_SPIN" }, "LIFE_ORB",
        { hp = 252, sat = 252, spe = 4 }, "MODEST"),
    } },
  },
  laser = {
    { items = { "POTION" }, evs = 40, party = {
      m(11, "CHARMANDER", { "SCRATCH", "GROWL", "EMBER", "SMOKESCREEN" }),
      m(13, "GASTLY", { "LICK", "HYPNOSIS", "DISABLE", "MEAN_LOOK" }, "ORAN_BERRY"),
    } },
    { items = { "SUPER_POTION" }, party = {
      m(24, "UMBREON", { "FEINT_ATTACK", "CONFUSE_RAY", "QUICK_ATTACK", "TOXIC" }),
      m(23, "DRATINI", { "DRAGON_RAGE", "AQUA_JET", "THUNDER_WAVE", "HEADBUTT" }),
      m(23, "LARVITAR", { "ROCK_SLIDE", "BITE", "SCARY_FACE", "BULLDOZE" }),
      m(24, "CROCONAW", { "BITE", "WATER_PULSE", "METAL_CLAW", "SCARY_FACE" }),
      m(25, "CHARMELEON", { "EMBER", "METAL_CLAW", "DRAGON_RAGE", "SMOKESCREEN" }),
      m(28, "HAUNTER", { "NIGHT_SHADE", "CONFUSE_RAY", "SUCKER_PUNCH", "HYPNOSIS" }, "ORAN_BERRY"),
    } },
    { items = { "SUPER_POTION" }, party = {
      m(32, "UMBREON", { "FEINT_ATTACK", "CONFUSE_RAY", "TOXIC", "PROTECT" }),
      m(31, "CROCONAW", { "BITE", "WATER_PULSE", "METAL_CLAW", "AGILITY" }),
      m(31, "PUPITAR", { "ROCK_SLIDE", "BITE", "EARTHQUAKE", "THRASH" }),
      m(32, "DRAGONAIR", { "DRAGONBREATH", "AQUA_TAIL", "AGILITY", "THUNDER_WAVE" }, "DRAGON_FANG"),
      m(33, "CHARMELEON", { "FLAME_CHARGE", "METAL_CLAW", "DRAGON_RAGE", "SCARY_FACE" }),
      m(35, "HAUNTER", { "SHADOW_BALL", "SUCKER_PUNCH", "CONFUSE_RAY", "HYPNOSIS" }, "SITRUS_BERRY"),
    } },
    { items = { "HYPER_POTION" }, party = {
      m(45, "UMBREON", { "DARK_PULSE", "TOXIC", "HEALINGLIGHT", "PROTECT" }, "LEFTOVERS"),
      m(46, "TYRANITAR", { "CRUNCH", "ROCK_SLIDE", "EARTHQUAKE", "DRAGON_DANCE" }, "HARD_STONE"),
      m(46, "DRAGONITE", { "DRAGON_CLAW", "AQUA_TAIL", "FIRE_PUNCH", "EXTREMESPEED" }, "DRAGON_FANG"),
      m(46, "FERALIGATR", { "WATERFALL", "CRUNCH", "ICE_PUNCH", "DRAGON_DANCE" }, "MYSTIC_WATER"),
      m(47, "CHARIZARD", { "FLAMETHROWER", "AIR_SLASH", "DRAGON_PULSE", "ROOST" }, "CHARCOAL"),
      m(49, "GENGAR", { "SHADOW_BALL", "SLUDGE_BOMB", "THUNDERBOLT", "HYPNOSIS" }, "SPELL_TAG"),
    } },
    { items = { "FULL_RESTORE" }, party = {
      m(56, "UMBREON", { "DARK_PULSE", "TOXIC", "HEALINGLIGHT", "PROTECT" }, "LEFTOVERS",
        { hp = 252, sdf = 252, def = 4 }, "CALM"),
      m(56, "FERALIGATR", { "WATERFALL", "CRUNCH", "ICE_PUNCH", "DRAGON_DANCE" }, "MYSTIC_WATER",
        { atk = 252, spe = 252, hp = 4 }, "ADAMANT"),
      m(57, "TYRANITAR", { "STONE_EDGE", "CRUNCH", "EARTHQUAKE", "DRAGON_DANCE" }, "HARD_STONE",
        { hp = 252, atk = 252, sdf = 4 }, "ADAMANT"),
      m(57, "DRAGONITE", { "OUTRAGE", "EXTREMESPEED", "FIRE_PUNCH", "DRAGON_DANCE" }, "SITRUS_BERRY",
        { atk = 252, spe = 252, hp = 4 }, "ADAMANT"),
      m(57, "CHARIZARD", { "FLAMETHROWER", "AIR_SLASH", "FOCUS_BLAST", "ROOST" }, "CHARCOAL",
        { sat = 252, spe = 252, hp = 4 }, "TIMID"),
      m(60, "GENGAR", { "SHADOW_BALL", "SLUDGE_BOMB", "FOCUS_BLAST", "HYPNOSIS" }, "LIFE_ORB",
        { sat = 252, spe = 252, hp = 4 }, "TIMID"),
    } },
  },
}

-- The written set with Crystal's names (FEINT_ATTACK, HEALINGLIGHT), the
-- modern moves kept: what a game with Gleaming Moveset fights with.
function CapLaserTeams.gleamingMoves(moves)
  local out = {}
  for i, id in ipairs(moves or {}) do out[i] = CapLaserTeams.RENAME[id] or id end
  return out
end

-- The set for a game without Gleaming Moveset: every modern move replaced
-- by the first stand-in the set does not already have.
function CapLaserTeams.crystalMoves(moves, species)
  local named = CapLaserTeams.gleamingMoves(moves)
  local has = {}
  for _, id in ipairs(named) do if not CapLaserTeams.MODERN[id] then has[id] = true end end
  local own = CapLaserTeams.FALLBACK.bySpecies[species] or {}
  local out = {}
  for _, id in ipairs(named) do
    if CapLaserTeams.MODERN[id] then
      local pick
      for _, list in ipairs({ own[id] or {}, CapLaserTeams.FALLBACK[id] or {} }) do
        for _, alt in ipairs(list) do
          if not has[alt] then pick = alt; break end
        end
        if pick then break end
      end
      if pick then
        has[pick] = true
        out[#out + 1] = pick
      end
    else
      out[#out + 1] = id
    end
  end
  return out
end

-- Crystal's nearest held item.
function CapLaserTeams.crystalItem(item, species)
  local to = item and CapLaserTeams.ITEMS[item]
  if type(to) == "table" then return to[species] end
  return to or item
end

-- Gleaming's spread with Gleaming EVs' keys; `total` (a battle's `evs`)
-- spreads that many evenly over the six when the row names none.
function CapLaserTeams.evs(row, total)
  local out = {}
  for _, key in pairs(CapLaserTeams.EV_KEYS) do out[key] = 0 end
  if row and row.evs then
    for k, v in pairs(row.evs) do out[CapLaserTeams.EV_KEYS[k]] = v end
    return out
  end
  if not total then return nil end
  local each = math.floor(total / 6)
  for _, key in pairs(CapLaserTeams.EV_KEYS) do out[key] = each end
  return out
end

function CapLaserTeams.battles(key)
  return CapLaserTeams.BATTLES[key]
end

function CapLaserTeams.party(key, n)
  local battle = CapLaserTeams.BATTLES[key] and CapLaserTeams.BATTLES[key][n]
  if not battle then return nil end
  local out = {}
  for i, row in ipairs(battle.party) do
    out[i] = {
      species = row.species, level = row.level,
      moves = CapLaserTeams.crystalMoves(row.moves, row.species),
      gleamingMoves = CapLaserTeams.gleamingMoves(row.moves),
      item = CapLaserTeams.crystalItem(row.item, row.species),
      evs = CapLaserTeams.evs(row, battle.evs),
      nature = row.nature,
    }
  end
  return out
end

function CapLaserTeams.memberId(key, n)
  return ("%s%d"):format(CapLaserTeams.PREFIX[key], n)
end

-- A class's trainers list: one member per battle, in story order (member
-- number n is battle n).
function CapLaserTeams.rows(key, name)
  local list, numbers = {}, {}
  for n in ipairs(CapLaserTeams.BATTLES[key] or {}) do
    local party = {}
    for i, row in ipairs(CapLaserTeams.party(key, n)) do
      party[i] = { species = row.species, level = row.level, moves = row.moves, item = row.item }
    end
    local id = CapLaserTeams.memberId(key, n)
    list[#list + 1] = {
      id = id, name = name, index = n, trainerType = "TRAINERTYPE_ITEM_MOVES", party = party,
    }
    numbers[id] = n
  end
  return list, numbers
end

return CapLaserTeams
