-- Trial Isle's bosses (docs/dev/frontier-plan.md, pull request 5): who
-- waits on floors 5 and 10, with what, and what they say.
--
-- The teams are COPIES of the ones written for other mods, so the tower
-- needs none of them installed (tests/boss_teams_test.lua checks the copy
-- still matches them):
--
-- * the sixteen leaders: the last four of gleaming_rematch's second teams
--   (src/LeaderTeams.lua, HARD src/LeaderTeamsHard.lua), abilities from
--   its src/LeaderAbilities.lua;
-- * the Elite Four, Lance and Red: Crystal's own teams, read from the game
--   when the battle starts (WILL1 ... RED1); HARD gleaming_difficulty's
--   src/teams/league.lua, at Crystal's levels slot by slot;
-- * Silver: his Indigo Plateau team (RIVAL2_2_<his starter>, the one strong
--   against the player's), HARD gleaming_difficulty's src/teams/johto.lua;
--   abilities from its src/teams/abilities.lua;
-- * Kris, only with gleaming_rivals installed (their class is that mod's):
--   meeting 8's team, from that mod.
--
-- Rows: { species, level, moves, item } (leaders), { species, item, evs,
-- moves } (HARD League and Silver: the level is Crystal's in that slot).
local B = {}

local function m(species, level, moves, item)
  return { species = species, level = level, moves = moves, item = item }
end
local SA, SP, AT, HP, DF, SD = "specialAttack", "speed", "attack", "hp", "defense", "specialDefense"
-- Two stats at 252 and a third at 6.
local function ev(a, b, c) return { [a] = 252, [b] = 252, [c] = 6 } end
local function h(species, item, evs, moves)
  return { species = species, item = item, evs = evs, moves = moves }
end
local function s(species, item, moves) return { species = species, item = item, moves = moves } end

-- ------------------------------------------------------------ floor 5

-- { class, the sprite who walks in, the name the battle shows }.
B.LEADERS = {
  { "FALKNER", "SPRITE_FALKNER" }, { "BUGSY", "SPRITE_BUGSY" }, { "WHITNEY", "SPRITE_WHITNEY" },
  { "MORTY", "SPRITE_MORTY" }, { "CHUCK", "SPRITE_CHUCK" }, { "JASMINE", "SPRITE_JASMINE" },
  { "PRYCE", "SPRITE_PRYCE" }, { "CLAIR", "SPRITE_CLAIR" }, { "BROCK", "SPRITE_BROCK" },
  { "MISTY", "SPRITE_MISTY" }, { "LT_SURGE", "SPRITE_SURGE" }, { "ERIKA", "SPRITE_ERIKA" },
  { "JANINE", "SPRITE_JANINE" }, { "SABRINA", "SPRITE_SABRINA" }, { "BLAINE", "SPRITE_BLAINE" },
  { "BLUE", "SPRITE_BLUE" },
}

-- The last four of each second team (the ace last).
B.LEADER_TEAMS = {
  FALKNER = {
    normal = {
      m("DODRIO", 73, { "DRILL_PECK", "TRI_ATTACK", "RETURN", "AGILITY" }, "POLKADOT_BOW"),
      m("XATU", 73, { "PSYCHIC_M", "DRILL_PECK", "CONFUSE_RAY", "FUTURE_SIGHT" }, "TWISTEDSPOON"),
      m("AERODACTYL", 74, { "EARTHQUAKE", "WING_ATTACK", "ANCIENTPOWER", "HYPER_BEAM" }, "HARD_STONE"),
      m("PIDGEOT", 76, { "RETURN", "FLY", "STEEL_WING", "QUICK_ATTACK" }, "SHARP_BEAK"),
    },
    hard = {
      m("DODRIO", 73, { "DRILL_PECK", "RETURN", "HIDDEN_POWER", "AGILITY" }, "SHARP_BEAK"),
      m("XATU", 73, { "PSYCHIC_M", "DRILL_PECK", "CONFUSE_RAY", "GIGA_DRAIN" }, "TWISTEDSPOON"),
      m("AERODACTYL", 74, { "EARTHQUAKE", "ANCIENTPOWER", "WING_ATTACK", "CURSE" }, "HARD_STONE"),
      m("PIDGEOT", 76, { "RETURN", "FLY", "STEEL_WING", "CURSE" }, "SHARP_BEAK"),
    },
  },
  BUGSY = {
    normal = {
      m("PINSIR", 73, { "SWORDS_DANCE", "SUBMISSION", "RETURN", "FURY_CUTTER" }, "GOLD_BERRY"),
      m("SCYTHER", 73, { "SWORDS_DANCE", "WING_ATTACK", "FURY_CUTTER", "BATON_PASS" }, "SHARP_BEAK"),
      m("HERACROSS", 74, { "MEGAHORN", "EARTHQUAKE", "REVERSAL", "ENDURE" }, "SILVERPOWDER"),
      m("SCIZOR", 76, { "SWORDS_DANCE", "METAL_CLAW", "FURY_CUTTER", "AGILITY" }, "METAL_COAT"),
    },
    hard = {
      m("PINSIR", 73, { "SWORDS_DANCE", "SUBMISSION", "RETURN", "HIDDEN_POWER" }, "SILVERPOWDER"),
      m("SCYTHER", 73, { "SWORDS_DANCE", "WING_ATTACK", "HIDDEN_POWER", "BATON_PASS" }, "SHARP_BEAK"),
      m("HERACROSS", 74, { "MEGAHORN", "EARTHQUAKE", "CURSE", "REST" }, "LEFTOVERS"),
      m("SCIZOR", 76, { "SWORDS_DANCE", "STEEL_WING", "HIDDEN_POWER", "BATON_PASS" }, "METAL_COAT"),
    },
  },
  WHITNEY = {
    normal = {
      m("KANGASKHAN", 73, { "RETURN", "EARTHQUAKE", "SHADOW_BALL", "ICE_BEAM" }, "PINK_BOW"),
      m("TAUROS", 73, { "RETURN", "EARTHQUAKE", "THUNDERBOLT", "IRON_TAIL" }, "POLKADOT_BOW"),
      m("URSARING", 74, { "RETURN", "EARTHQUAKE", "CRUNCH", "FIRE_PUNCH" }, "POLKADOT_BOW"),
      m("MILTANK", 76, { "MILK_DRINK", "BODY_SLAM", "EARTHQUAKE", "ROLLOUT" }, "MIRACLEBERRY"),
    },
    hard = {
      m("KANGASKHAN", 73, { "RETURN", "EARTHQUAKE", "SHADOW_BALL", "CURSE" }, "LEFTOVERS"),
      m("TAUROS", 73, { "RETURN", "EARTHQUAKE", "THUNDERBOLT", "CURSE" }, "PINK_BOW"),
      m("URSARING", 74, { "RETURN", "EARTHQUAKE", "CURSE", "REST" }, "LEFTOVERS"),
      m("MILTANK", 76, { "MILK_DRINK", "BODY_SLAM", "EARTHQUAKE", "CURSE" }, "LEFTOVERS"),
    },
  },
  MORTY = {
    normal = {
      m("XATU", 73, { "PSYCHIC_M", "NIGHT_SHADE", "CONFUSE_RAY", "FUTURE_SIGHT" }, "TWISTEDSPOON"),
      m("UMBREON", 73, { "FAINT_ATTACK", "MEAN_LOOK", "CONFUSE_RAY", "MOONLIGHT" }, "BLACKGLASSES"),
      m("MISDREAVUS", 74, { "SHADOW_BALL", "PERISH_SONG", "MEAN_LOOK", "PAIN_SPLIT" }, "SPELL_TAG"),
      m("GENGAR", 76, { "SHADOW_BALL", "THUNDERBOLT", "HYPNOSIS", "DESTINY_BOND" }, "LEFTOVERS"),
    },
    hard = {
      m("XATU", 73, { "PSYCHIC_M", "NIGHT_SHADE", "CONFUSE_RAY", "GIGA_DRAIN" }, "TWISTEDSPOON"),
      m("UMBREON", 73, { "FAINT_ATTACK", "MEAN_LOOK", "TOXIC", "MOONLIGHT" }, "LEFTOVERS"),
      m("MISDREAVUS", 74, { "SHADOW_BALL", "PERISH_SONG", "MEAN_LOOK", "PAIN_SPLIT" }, "LEFTOVERS"),
      m("GENGAR", 76, { "SHADOW_BALL", "THUNDERBOLT", "ICE_PUNCH", "DESTINY_BOND" }, "SPELL_TAG"),
    },
  },
  CHUCK = {
    normal = {
      m("HITMONLEE", 73, { "HI_JUMP_KICK", "MEGA_KICK", "REVERSAL", "ENDURE" }, "GOLD_BERRY"),
      m("PRIMEAPE", 73, { "CROSS_CHOP", "ROCK_SLIDE", "THUNDERPUNCH", "SCREECH" }, "GOLD_BERRY"),
      m("MACHAMP", 74, { "CROSS_CHOP", "EARTHQUAKE", "FIRE_BLAST", "VITAL_THROW" }, "LEFTOVERS"),
      m("POLIWRATH", 76, { "DYNAMICPUNCH", "HYDRO_PUMP", "ICE_BEAM", "HYPNOSIS" }, "MYSTIC_WATER"),
    },
    hard = {
      m("HITMONLEE", 73, { "HI_JUMP_KICK", "RETURN", "MEDITATE", "FORESIGHT" }, "BLACKBELT_I"),
      m("PRIMEAPE", 73, { "CROSS_CHOP", "ROCK_SLIDE", "RETURN", "MEDITATE" }, "BLACKBELT_I"),
      m("MACHAMP", 74, { "CROSS_CHOP", "EARTHQUAKE", "FIRE_BLAST", "CURSE" }, "LEFTOVERS"),
      m("POLIWRATH", 76, { "DYNAMICPUNCH", "HYDRO_PUMP", "BELLY_DRUM", "EARTHQUAKE" }, "LEFTOVERS"),
    },
  },
  JASMINE = {
    normal = {
      m("SKARMORY", 73, { "STEEL_WING", "DRILL_PECK", "TOXIC", "PROTECT" }, "LEFTOVERS"),
      m("SCIZOR", 73, { "METAL_CLAW", "SWORDS_DANCE", "WING_ATTACK", "AGILITY" }, "METAL_COAT"),
      m("AMPHAROS", 74, { "THUNDERBOLT", "FIRE_PUNCH", "LIGHT_SCREEN", "THUNDER_WAVE" }, "MAGNET"),
      m("STEELIX", 76, { "EARTHQUAKE", "IRON_TAIL", "CRUNCH", "CURSE" }, "METAL_COAT"),
    },
    hard = {
      m("SKARMORY", 73, { "DRILL_PECK", "STEEL_WING", "CURSE", "REST" }, "LEFTOVERS"),
      m("SCIZOR", 73, { "SWORDS_DANCE", "STEEL_WING", "HIDDEN_POWER", "AGILITY" }, "METAL_COAT"),
      m("AMPHAROS", 74, { "THUNDERBOLT", "FIRE_PUNCH", "THUNDER_WAVE", "REFLECT" }, "LEFTOVERS"),
      m("STEELIX", 76, { "EARTHQUAKE", "IRON_TAIL", "ROCK_SLIDE", "CURSE" }, "METAL_COAT"),
    },
  },
  PRYCE = {
    normal = {
      m("CLOYSTER", 73, { "SPIKES", "ICE_BEAM", "SURF", "PROTECT" }, "LEFTOVERS"),
      m("DEWGONG", 73, { "ICE_BEAM", "SURF", "REST", "SLEEP_TALK" }, "MINT_BERRY"),
      m("LAPRAS", 74, { "ICE_BEAM", "SURF", "THUNDERBOLT", "PERISH_SONG" }, "LEFTOVERS"),
      m("PILOSWINE", 76, { "BLIZZARD", "EARTHQUAKE", "ANCIENTPOWER", "AMNESIA" }, "NEVERMELTICE"),
    },
    hard = {
      m("CLOYSTER", 73, { "SPIKES", "ICE_BEAM", "SURF", "TOXIC" }, "LEFTOVERS"),
      m("DEWGONG", 73, { "ICE_BEAM", "SURF", "REST", "SLEEP_TALK" }, "LEFTOVERS"),
      m("LAPRAS", 74, { "ICE_BEAM", "SURF", "THUNDERBOLT", "CONFUSE_RAY" }, "LEFTOVERS"),
      m("PILOSWINE", 76, { "BLIZZARD", "EARTHQUAKE", "ROCK_SLIDE", "CURSE" }, "NEVERMELTICE"),
    },
  },
  CLAIR = {
    normal = {
      m("GYARADOS", 73, { "HYDRO_PUMP", "THUNDERBOLT", "ICE_BEAM", "DRAGONBREATH" }, "MYSTIC_WATER"),
      m("CHARIZARD", 73, { "FLAMETHROWER", "EARTHQUAKE", "DRAGONBREATH", "WING_ATTACK" }, "CHARCOAL"),
      m("DRAGONITE", 74, { "OUTRAGE", "THUNDERBOLT", "FIRE_BLAST", "ICE_BEAM" }, "LEFTOVERS"),
      m("KINGDRA", 76, { "HYDRO_PUMP", "DRAGONBREATH", "ICE_BEAM", "RAIN_DANCE" }, "DRAGON_FANG"),
    },
    hard = {
      m("GYARADOS", 73, { "HYDRO_PUMP", "THUNDERBOLT", "FIRE_BLAST", "RAIN_DANCE" }, "MYSTIC_WATER"),
      m("CHARIZARD", 73, { "FLAMETHROWER", "EARTHQUAKE", "ROCK_SLIDE", "BELLY_DRUM" }, "CHARCOAL"),
      m("DRAGONITE", 74, { "OUTRAGE", "FIRE_BLAST", "THUNDERBOLT", "ICE_PUNCH" }, "LEFTOVERS"),
      m("KINGDRA", 76, { "HYDRO_PUMP", "ICE_BEAM", "RAIN_DANCE", "DRAGONBREATH" }, "DRAGON_FANG"),
    },
  },
  BROCK = {
    normal = {
      m("KABUTOPS", 73, { "SLASH", "ANCIENTPOWER", "SURF", "GIGA_DRAIN" }, "HARD_STONE"),
      m("GOLEM", 74, { "EARTHQUAKE", "ROCK_SLIDE", "EXPLOSION", "FIRE_BLAST" }, "SOFT_SAND"),
      m("RHYDON", 75, { "EARTHQUAKE", "ROCK_SLIDE", "ICE_BEAM", "HORN_DRILL" }, "LEFTOVERS"),
      m("TYRANITAR", 77, { "ROCK_SLIDE", "CRUNCH", "EARTHQUAKE", "FIRE_BLAST" }, "HARD_STONE"),
    },
    hard = {
      m("KABUTOPS", 73, { "ANCIENTPOWER", "SURF", "SLASH", "RAPID_SPIN" }, "HARD_STONE"),
      m("GOLEM", 74, { "EARTHQUAKE", "ROCK_SLIDE", "EXPLOSION", "CURSE" }, "SOFT_SAND"),
      m("RHYDON", 75, { "EARTHQUAKE", "ROCK_SLIDE", "FIRE_BLAST", "CURSE" }, "LEFTOVERS"),
      m("TYRANITAR", 77, { "ROCK_SLIDE", "CRUNCH", "EARTHQUAKE", "CURSE" }, "LEFTOVERS"),
    },
  },
  MISTY = {
    normal = {
      m("QUAGSIRE", 73, { "EARTHQUAKE", "SURF", "AMNESIA", "REST" }, "MINT_BERRY"),
      m("GOLDUCK", 73, { "HYDRO_PUMP", "PSYCHIC_M", "ICE_BEAM", "CROSS_CHOP" }, "TWISTEDSPOON"),
      m("VAPOREON", 74, { "SURF", "ICE_BEAM", "ACID_ARMOR", "BATON_PASS" }, "LEFTOVERS"),
      m("STARMIE", 77, { "SURF", "PSYCHIC_M", "THUNDERBOLT", "RECOVER" }, "MYSTIC_WATER"),
    },
    hard = {
      m("QUAGSIRE", 73, { "EARTHQUAKE", "SURF", "CURSE", "REST" }, "LEFTOVERS"),
      m("GOLDUCK", 73, { "HYDRO_PUMP", "PSYCHIC_M", "ICE_BEAM", "CROSS_CHOP" }, "MYSTIC_WATER"),
      m("VAPOREON", 74, { "SURF", "ICE_BEAM", "ACID_ARMOR", "REST" }, "LEFTOVERS"),
      m("STARMIE", 77, { "SURF", "PSYCHIC_M", "THUNDERBOLT", "RECOVER" }, "LEFTOVERS"),
    },
  },
  LT_SURGE = {
    normal = {
      m("MAGNETON", 73, { "ZAP_CANNON", "LOCK_ON", "THUNDERBOLT", "TRI_ATTACK" }, "MAGNET"),
      m("JOLTEON", 73, { "THUNDERBOLT", "PIN_MISSILE", "SHADOW_BALL", "AGILITY" }, "MAGNET"),
      m("ELECTABUZZ", 75, { "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH", "CROSS_CHOP" }, "LEFTOVERS"),
      m("RAICHU", 77, { "THUNDERBOLT", "DYNAMICPUNCH", "IRON_TAIL", "THUNDER_WAVE" }, "MAGNET"),
    },
    hard = {
      m("MAGNETON", 73, { "ZAP_CANNON", "LOCK_ON", "THUNDERBOLT", "HIDDEN_POWER" }, "MAGNET"),
      m("JOLTEON", 73, { "THUNDERBOLT", "SHADOW_BALL", "THUNDER_WAVE", "BATON_PASS" }, "MAGNET"),
      m("ELECTABUZZ", 75, { "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH", "CROSS_CHOP" }, "MAGNET"),
      m("RAICHU", 77, { "THUNDERBOLT", "DYNAMICPUNCH", "IRON_TAIL", "ENCORE" }, "LEFTOVERS"),
    },
  },
  ERIKA = {
    normal = {
      m("VICTREEBEL", 73, { "RAZOR_LEAF", "SLUDGE_BOMB", "SLEEP_POWDER", "SWORDS_DANCE" }, "POISON_BARB"),
      m("BELLOSSOM", 74, { "PETAL_DANCE", "SOLARBEAM", "SUNNY_DAY", "MOONLIGHT" }, "MIRACLE_SEED"),
      m("EXEGGUTOR", 74, { "PSYCHIC_M", "GIGA_DRAIN", "SLEEP_POWDER", "EGG_BOMB" }, "LEFTOVERS"),
      m("VILEPLUME", 77, { "PETAL_DANCE", "SLUDGE_BOMB", "SLEEP_POWDER", "MOONLIGHT" }, "MIRACLE_SEED"),
    },
    hard = {
      m("VICTREEBEL", 73, { "RAZOR_LEAF", "SLUDGE_BOMB", "SLEEP_POWDER", "SWORDS_DANCE" }, "MIRACLE_SEED"),
      m("BELLOSSOM", 74, { "SOLARBEAM", "SUNNY_DAY", "MOONLIGHT", "SLUDGE_BOMB" }, "MIRACLE_SEED"),
      m("EXEGGUTOR", 74, { "PSYCHIC_M", "GIGA_DRAIN", "SLEEP_POWDER", "SYNTHESIS" }, "LEFTOVERS"),
      m("VILEPLUME", 77, { "SOLARBEAM", "SLUDGE_BOMB", "SLEEP_POWDER", "SUNNY_DAY" }, "MIRACLE_SEED"),
    },
  },
  JANINE = {
    normal = {
      m("MUK", 73, { "SLUDGE_BOMB", "FIRE_BLAST", "MINIMIZE", "ACID_ARMOR" }, "LEFTOVERS"),
      m("WEEZING", 74, { "SLUDGE_BOMB", "FLAMETHROWER", "THUNDERBOLT", "DESTINY_BOND" }, "POISON_BARB"),
      m("VENOMOTH", 74, { "PSYCHIC_M", "SLUDGE_BOMB", "SLEEP_POWDER", "GIGA_DRAIN" }, "SILVERPOWDER"),
      m("CROBAT", 77, { "WING_ATTACK", "TOXIC", "CONFUSE_RAY", "MEAN_LOOK" }, "SHARP_BEAK"),
    },
    hard = {
      m("MUK", 73, { "SLUDGE_BOMB", "FIRE_BLAST", "THUNDERBOLT", "CURSE" }, "LEFTOVERS"),
      m("WEEZING", 74, { "SLUDGE_BOMB", "FLAMETHROWER", "THUNDERBOLT", "EXPLOSION" }, "POISON_BARB"),
      m("VENOMOTH", 74, { "PSYCHIC_M", "SLUDGE_BOMB", "SLEEP_POWDER", "GIGA_DRAIN" }, "POISON_BARB"),
      m("CROBAT", 77, { "WING_ATTACK", "TOXIC", "CONFUSE_RAY", "MEAN_LOOK" }, "LEFTOVERS"),
    },
  },
  SABRINA = {
    normal = {
      m("SLOWBRO", 73, { "SURF", "PSYCHIC_M", "AMNESIA", "FLAMETHROWER" }, "MINT_BERRY"),
      m("GIRAFARIG", 73, { "PSYCHIC_M", "CRUNCH", "THUNDERBOLT", "AGILITY" }, "TWISTEDSPOON"),
      m("ESPEON", 75, { "PSYCHIC_M", "SHADOW_BALL", "MORNING_SUN", "BATON_PASS" }, "LEFTOVERS"),
      m("ALAKAZAM", 77, { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }, "TWISTEDSPOON"),
    },
    hard = {
      m("SLOWBRO", 73, { "SURF", "PSYCHIC_M", "FLAMETHROWER", "REST" }, "LEFTOVERS"),
      m("GIRAFARIG", 73, { "PSYCHIC_M", "CRUNCH", "THUNDERBOLT", "BATON_PASS" }, "TWISTEDSPOON"),
      m("ESPEON", 75, { "PSYCHIC_M", "SHADOW_BALL", "MORNING_SUN", "BATON_PASS" }, "TWISTEDSPOON"),
      m("ALAKAZAM", 77, { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }, "TWISTEDSPOON"),
    },
  },
  BLAINE = {
    normal = {
      m("FLAREON", 73, { "FLAMETHROWER", "SHADOW_BALL", "BITE", "BATON_PASS" }, "LEFTOVERS"),
      m("HOUNDOOM", 74, { "FLAMETHROWER", "CRUNCH", "SHADOW_BALL", "ROAR" }, "BLACKGLASSES"),
      m("MAGMAR", 75, { "FIRE_BLAST", "THUNDERPUNCH", "PSYCHIC_M", "CONFUSE_RAY" }, "CHARCOAL"),
      m("ARCANINE", 77, { "EXTREMESPEED", "FLAMETHROWER", "CRUNCH", "IRON_TAIL" }, "CHARCOAL"),
    },
    hard = {
      m("FLAREON", 73, { "FLAMETHROWER", "SHADOW_BALL", "IRON_TAIL", "BATON_PASS" }, "CHARCOAL"),
      m("HOUNDOOM", 74, { "FLAMETHROWER", "CRUNCH", "SOLARBEAM", "SUNNY_DAY" }, "LEFTOVERS"),
      m("MAGMAR", 75, { "FIRE_BLAST", "THUNDERPUNCH", "CROSS_CHOP", "PSYCHIC_M" }, "CHARCOAL"),
      m("ARCANINE", 77, { "EXTREMESPEED", "FLAMETHROWER", "CRUNCH", "IRON_TAIL" }, "LEFTOVERS"),
    },
  },
  BLUE = {
    normal = {
      m("RHYDON", 76, { "EARTHQUAKE", "ROCK_SLIDE", "FIRE_BLAST", "THUNDERBOLT" }, "SOFT_SAND"),
      m("ALAKAZAM", 77, { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "ICE_PUNCH" }, "TWISTEDSPOON"),
      m("ARCANINE", 78, { "EXTREMESPEED", "FLAMETHROWER", "CRUNCH", "IRON_TAIL" }, "CHARCOAL"),
      m("PIDGEOT", 80, { "RETURN", "FLY", "STEEL_WING", "QUICK_ATTACK" }, "SHARP_BEAK"),
    },
    hard = {
      m("RHYDON", 76, { "EARTHQUAKE", "ROCK_SLIDE", "FIRE_BLAST", "CURSE" }, "LEFTOVERS"),
      m("ALAKAZAM", 77, { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }, "TWISTEDSPOON"),
      m("ARCANINE", 78, { "EXTREMESPEED", "FLAMETHROWER", "CRUNCH", "IRON_TAIL" }, "CHARCOAL"),
      m("PIDGEOT", 80, { "RETURN", "FLY", "STEEL_WING", "CURSE" }, "SHARP_BEAK"),
    },
  },
}

-- ------------------------------------------------------------ floor 10

-- { key, class, Crystal's member, sprite }.  "SILVER" picks his member by
-- his starter; "KRIS", "CAP" and "LASER" are gleaming_rivals' (Cap's and
-- Laser's look comes from that mod).
B.FINALS = {
  { "WILL", "WILL", "WILL1", "SPRITE_WILL" },
  { "KOGA", "KOGA", "KOGA1", "SPRITE_KOGA" },
  { "BRUNO", "BRUNO", "BRUNO1", "SPRITE_BRUNO" },
  { "KAREN", "KAREN", "KAREN1", "SPRITE_KAREN" },
  { "LANCE", "CHAMPION", "LANCE", "SPRITE_LANCE" },
  { "RED", "RED", "RED1", "SPRITE_RED" },
  { "SILVER", "RIVAL2", "RIVAL2_2_", "SPRITE_RIVAL" },
  { "KRIS", "KRIS", nil, "SPRITE_KRIS" },
  { "CAP", "CAP", nil, "SPRITE_COOLTRAINER_M" },
  { "LASER", "LASER", nil, "SPRITE_ROCKER" },
}

-- HARD, by Crystal's member: gleaming_difficulty's league.lua.
B.LEAGUE_HARD = {
  WILL1 = {
    h("XATU", "LEFTOVERS", ev(SP, SA, HP), { "PSYCHIC_M", "DRILL_PECK", "CONFUSE_RAY", "HAZE" }),
    h("JYNX", "NEVERMELTICE", ev(SP, SA, HP), { "LOVELY_KISS", "ICE_BEAM", "PSYCHIC_M", "DREAM_EATER" }),
    h("EXEGGUTOR", "MIRACLE_SEED", ev(HP, SA, DF), { "PSYCHIC_M", "GIGA_DRAIN", "STUN_SPORE", "LEECH_SEED" }),
    h("SLOWBRO", "MINT_BERRY", ev(HP, SA, DF), { "SURF", "PSYCHIC_M", "FLAMETHROWER", "REST" }),
    h("XATU", "TWISTEDSPOON", ev(SP, SA, HP), { "PSYCHIC_M", "DRILL_PECK", "GIGA_DRAIN", "TOXIC" }),
  },
  KOGA1 = {
    h("ARIADOS", "POISON_BARB", ev(HP, AT, DF), { "SLUDGE_BOMB", "NIGHT_SHADE", "GIGA_DRAIN", "TOXIC" }),
    h("VENOMOTH", "TWISTEDSPOON", ev(SP, SA, HP), { "SLEEP_POWDER", "PSYCHIC_M", "GIGA_DRAIN", "SLUDGE_BOMB" }),
    h("FORRETRESS", "LEFTOVERS", ev(HP, DF, AT), { "TOXIC", "REFLECT", "HYPER_BEAM", "EXPLOSION" }),
    h("MUK", "MINT_BERRY", ev(HP, AT, DF), { "SLUDGE_BOMB", "FIRE_BLAST", "CURSE", "REST" }),
    h("CROBAT", "SHARP_BEAK", ev(AT, SP, HP), { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "TOXIC" }),
  },
  BRUNO1 = {
    h("HITMONTOP", "LEFTOVERS", ev(HP, AT, SD), { "HI_JUMP_KICK", "MACH_PUNCH", "PURSUIT", "TOXIC" }),
    h("HITMONLEE", "BLACKBELT_I", ev(AT, SP, HP), { "HI_JUMP_KICK", "MACH_PUNCH", "MEDITATE", "ROLLING_KICK" }),
    h("HITMONCHAN", "LEFTOVERS", ev(HP, AT, DF), { "HI_JUMP_KICK", "MACH_PUNCH", "MEGA_PUNCH", "AGILITY" }),
    h("STEELIX", "METAL_COAT", ev(HP, AT, DF), { "EARTHQUAKE", "ROCK_SLIDE", "IRON_TAIL", "CURSE" }),
    h("MACHAMP", "MINT_BERRY", ev(HP, AT, DF), { "CROSS_CHOP", "EARTHQUAKE", "CURSE", "REST" }),
  },
  KAREN1 = {
    h("UMBREON", "LEFTOVERS", ev(HP, SD, DF), { "FAINT_ATTACK", "TOXIC", "CONFUSE_RAY", "REST" }),
    h("VILEPLUME", "MIRACLE_SEED", ev(HP, SA, SD), { "SLEEP_POWDER", "GIGA_DRAIN", "SLUDGE_BOMB", "MOONLIGHT" }),
    h("GENGAR", "LEFTOVERS", ev(SP, SA, HP), { "THUNDERBOLT", "ICE_PUNCH", "PSYCHIC_M", "DESTINY_BOND" }),
    h("MURKROW", "SHARP_BEAK", ev(AT, SP, HP), { "DRILL_PECK", "FAINT_ATTACK", "HAZE", "TOXIC" }),
    h("HOUNDOOM", "BLACKGLASSES", ev(SP, SA, HP), { "CRUNCH", "FLAMETHROWER", "PURSUIT", "TOXIC" }),
  },
  LANCE = {
    h("GYARADOS", "MYSTIC_WATER", ev(SP, SA, HP), { "SURF", "ICE_BEAM", "THUNDERBOLT", "HYPER_BEAM" }),
    h("DRAGONITE", "MAGNET", ev(SP, SA, HP), { "THUNDER_WAVE", "THUNDERBOLT", "ICE_BEAM", "HYPER_BEAM" }),
    h("DRAGONITE", "DRAGON_FANG", ev(HP, SA, SD), { "DRAGONBREATH", "FIRE_BLAST", "SURF", "HAZE" }),
    h("AERODACTYL", "HARD_STONE", ev(AT, SP, HP), { "ANCIENTPOWER", "EARTHQUAKE", "WING_ATTACK", "HYPER_BEAM" }),
    h("CHARIZARD", "CHARCOAL", ev(SP, SA, HP), { "FLAMETHROWER", "DRAGONBREATH", "EARTHQUAKE", "HYPER_BEAM" }),
    h("DRAGONITE", "LEFTOVERS", ev(SP, SA, HP), { "OUTRAGE", "FIRE_BLAST", "THUNDERBOLT", "THUNDER_WAVE" }),
  },
  RED1 = {
    h("PIKACHU", "LIGHT_BALL", ev(SP, SA, HP), { "THUNDERBOLT", "THUNDER_WAVE", "QUICK_ATTACK", "IRON_TAIL" }),
    h("ESPEON", "TWISTEDSPOON", ev(SP, SA, HP), { "PSYCHIC_M", "MORNING_SUN", "BITE", "TOXIC" }),
    h("SNORLAX", "LEFTOVERS", ev(HP, AT, SD), { "CURSE", "BODY_SLAM", "EARTHQUAKE", "REST" }),
    h("VENUSAUR", "MIRACLE_SEED", ev(HP, SA, SD), { "SLEEP_POWDER", "GIGA_DRAIN", "LEECH_SEED", "SYNTHESIS" }),
    h("CHARIZARD", "CHARCOAL", ev(SP, SA, AT), { "FLAMETHROWER", "EARTHQUAKE", "ROCK_SLIDE", "DRAGONBREATH" }),
    h("BLASTOISE", "MYSTIC_WATER", ev(HP, SA, SD), { "SURF", "ICE_BEAM", "EARTHQUAKE", "HAZE" }),
  },
}

-- Silver's HARD, by his starter: gleaming_difficulty's johto.lua RIVAL2_2_.
B.SILVER_HARD = {
  CHIKORITA = {
    s("SNEASEL", "BERRY", { "STRENGTH", "DIG", "QUICK_ATTACK", "ICE_PUNCH" }),
    s("CROBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "TOXIC" }),
    s("MAGNETON", "MAGNET", { "THUNDERBOLT", "TRI_ATTACK", "THUNDER_WAVE", "SUPERSONIC" }),
    s("GENGAR", "LEFTOVERS", { "HYPNOSIS", "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH" }),
    s("ALAKAZAM", "TWISTEDSPOON", { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }),
    s("MEGANIUM", "MIRACLE_SEED", { "RAZOR_LEAF", "BODY_SLAM", "EARTHQUAKE", "SYNTHESIS" }),
  },
  CYNDAQUIL = {
    s("SNEASEL", "BERRY", { "STRENGTH", "DIG", "QUICK_ATTACK", "ICE_PUNCH" }),
    s("CROBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "TOXIC" }),
    s("MAGNETON", "MAGNET", { "THUNDERBOLT", "TRI_ATTACK", "THUNDER_WAVE", "SUPERSONIC" }),
    s("GENGAR", "LEFTOVERS", { "HYPNOSIS", "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH" }),
    s("ALAKAZAM", "TWISTEDSPOON", { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }),
    s("TYPHLOSION", "CHARCOAL", { "FIRE_BLAST", "THUNDERPUNCH", "EARTHQUAKE", "QUICK_ATTACK" }),
  },
  TOTODILE = {
    s("SNEASEL", "BERRY", { "STRENGTH", "DIG", "QUICK_ATTACK", "ICE_PUNCH" }),
    s("CROBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "TOXIC" }),
    s("MAGNETON", "MAGNET", { "THUNDERBOLT", "TRI_ATTACK", "THUNDER_WAVE", "SUPERSONIC" }),
    s("GENGAR", "LEFTOVERS", { "HYPNOSIS", "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH" }),
    s("ALAKAZAM", "TWISTEDSPOON", { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }),
    s("FERALIGATR", "MYSTIC_WATER", { "SURF", "EARTHQUAKE", "ICE_PUNCH", "ROCK_SLIDE" }),
  },
}
-- Silver takes the one strong against the player's.
B.SILVER_STARTER = { CHIKORITA = "CYNDAQUIL", CYNDAQUIL = "TOTODILE", TOTODILE = "CHIKORITA" }
B.STARTERS = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }

-- ------------------------------------------------------------ abilities

-- With gleaming_abilities: one a species (its slot found by the mod).
B.ABILITIES = {
  leaders = {
    AERODACTYL = "PRESSURE",
    ALAKAZAM = "MAGIC_GUARD",
    AMPHAROS = "STATIC",
    ARCANINE = "INTIMIDATE",
    BELLOSSOM = "CHLOROPHYLL",
    CHARIZARD = "BLAZE",
    CLOYSTER = "SHELL_ARMOR",
    CROBAT = "INFILTRATOR",
    DEWGONG = "THICK_FAT",
    DODRIO = "EARLY_BIRD",
    DRAGONITE = "MULTISCALE",
    ELECTABUZZ = "STATIC",
    ESPEON = "MAGIC_BOUNCE",
    EXEGGUTOR = "CHLOROPHYLL",
    FLAREON = "FLASH_FIRE",
    GENGAR = "CURSED_BODY",
    GIRAFARIG = "INNER_FOCUS",
    GOLDUCK = "SWIFT_SWIM",
    GOLEM = "STURDY",
    GYARADOS = "INTIMIDATE",
    HERACROSS = "GUTS",
    HITMONLEE = "RECKLESS",
    HOUNDOOM = "FLASH_FIRE",
    JOLTEON = "VOLT_ABSORB",
    KABUTOPS = "BATTLE_ARMOR",
    KANGASKHAN = "SCRAPPY",
    KINGDRA = "SNIPER",
    LAPRAS = "WATER_ABSORB",
    MACHAMP = "NO_GUARD",
    MAGMAR = "FLAME_BODY",
    MAGNETON = "MAGNET_PULL",
    MILTANK = "THICK_FAT",
    MISDREAVUS = "LEVITATE",
    MUK = "STICKY_HOLD",
    PIDGEOT = "KEEN_EYE",
    PILOSWINE = "THICK_FAT",
    PINSIR = "MOLD_BREAKER",
    POLIWRATH = "WATER_ABSORB",
    PRIMEAPE = "DEFIANT",
    QUAGSIRE = "UNAWARE",
    RAICHU = "LIGHTNING_ROD",
    RHYDON = "LIGHTNING_ROD",
    SCIZOR = "TECHNICIAN",
    SCYTHER = "TECHNICIAN",
    SKARMORY = "STURDY",
    SLOWBRO = "REGENERATOR",
    STARMIE = "NATURAL_CURE",
    STEELIX = "STURDY",
    TAUROS = "INTIMIDATE",
    TYRANITAR = "SAND_STREAM",
    UMBREON = "SYNCHRONIZE",
    URSARING = "GUTS",
    VAPOREON = "WATER_ABSORB",
    VENOMOTH = "TINTED_LENS",
    VICTREEBEL = "CHLOROPHYLL",
    VILEPLUME = "CHLOROPHYLL",
    WEEZING = "LEVITATE",
    XATU = "MAGIC_BOUNCE",
  },
  league = {
    AERODACTYL = "PRESSURE",
    ALAKAZAM = "MAGIC_GUARD",
    ARIADOS = "INSOMNIA",
    BLASTOISE = "TORRENT",
    CHARIZARD = "BLAZE",
    CROBAT = "INNER_FOCUS",
    DRAGONITE = "MULTISCALE",
    ESPEON = "MAGIC_BOUNCE",
    EXEGGUTOR = "CHLOROPHYLL",
    FERALIGATR = "SHEER_FORCE",
    FORRETRESS = "STURDY",
    GENGAR = "CURSED_BODY",
    GYARADOS = "INTIMIDATE",
    HITMONCHAN = "IRON_FIST",
    HITMONLEE = "RECKLESS",
    HITMONTOP = "INTIMIDATE",
    HOUNDOOM = "FLASH_FIRE",
    JYNX = "OBLIVIOUS",
    MACHAMP = "NO_GUARD",
    MAGNETON = "STURDY",
    MEGANIUM = "OVERGROW",
    MUK = "POISON_TOUCH",
    MURKROW = "PRANKSTER",
    ONIX = "STURDY",
    PIKACHU = "STATIC",
    SLOWBRO = "REGENERATOR",
    SNEASEL = "INNER_FOCUS",
    SNORLAX = "THICK_FAT",
    STEELIX = "STURDY",
    TYPHLOSION = "BLAZE",
    UMBREON = "SYNCHRONIZE",
    VENOMOTH = "TINTED_LENS",
    VENUSAUR = "OVERGROW",
    VILEPLUME = "CHLOROPHYLL",
    XATU = "MAGIC_BOUNCE",
  },
}

-- ------------------------------------------------------------ lines

-- { walking in, beaten } (Gleaming Crystal's, plus Silver's and Kris's),
-- 18 letters a line; {PLAYER} is filled in.
B.LINES = {
  FALKNER = { "Up here, my birds\nrule the sky!", "Grounded again...\nYou fly higher." },
  BUGSY = { "I've studied you.\nNow, the test!", "Fascinating! I'll\nwrite that down." },
  WHITNEY = { "This tower is SO\nmuch fun! Battle!", "Waaah! Not fair!\n...Okay, fine." },
  MORTY = { "I saw this battle\nin a vision.", "The vision ended\ndifferently..." },
  CHUCK = { "WAHAHAH! Let my\nfists do the talk!", "Oof! What a\nworkout that was!" },
  JASMINE = { "Um... I'll do my\nbest. Ready?", "You are strong...\nlike steel." },
  PRYCE = { "Old ice is hard\nto break, child.", "Hm. The ice\ncracks at last." },
  CLAIR = { "Dragons bow to no\none. Prove it!", "...Fine. You\nearned this one." },
  BROCK = { "My rock-hard will\nwon't crumble!", "Solid work. You\nreally rock." },
  MISTY = { "Ready to get\nsoaked? Let's go!", "Hmph! I'll win\nnext time!" },
  LT_SURGE = { "Hey, kid! Ready\nfor a shock?", "Wow! You're\nelectric, kid!" },
  ERIKA = { "Oh, a guest...\nShall we battle?", "My... you bloom\nso beautifully." },
  JANINE = { "Fa-la-la! You\nwon't see me!", "Aww... Father\nwould scold me." },
  SABRINA = { "I already know\nhow this ends.", "...I did not\nforesee that." },
  BLAINE = { "Hah! Hope you\nbrought BURN HEAL!", "I've burnt out!\nWell done!" },
  BLUE = { "Took you long\nenough. Let's go!", "Tch. Smell ya\nlater, then." },
  WILL = { "My psychic power\nis at its peak.", "Impossible... my\nmind was clear." },
  KOGA = { "Fwahaha! Poison\nand illusion!", "My ninja arts\nfailed me..." },
  BRUNO = { "Hoo hah! Brace\nyourself!", "My muscles still\nhave far to go!" },
  KAREN = { "Strong POKéMON?\nShow me yours.", "You love your\nPOKéMON. I see." },
  LANCE = { "This is the top.\nCome, trainer!", "You are a true\nchampion." },
  RED = { "...", "..." },
  SILVER = { "...You again.\nLet's see if you\vgot any better.", "...Tch. Fine.\nYou're strong." },
  KRIS = { "{PLAYER}! I knew\nyou'd make it up\vhere! Let's go!", "Wow, amazing!\nThat was so fun!" },
  -- Gleaming Crystal's Trial Isle lines.
  CAP = { "I've studied your\nteam. My move.", "I had you figured\nout... again?!" },
  LASER = { "Finally! I've been\nwaiting all day!", "Tch! Next time\nyou're mine!" },
}

return B
