-- The Hall's and the Arcade's sets with Gleaming Moveset's lists (its
-- MOVESETS option on GLEAMING): keyed by species, then the set's number
-- among that species' sets (1, 2...), the four moves that replace the
-- set's.  A set not listed keeps its moves (they are legal with Moveset's
-- lists too).  Checked by tools/frontier_sets.lua with gleaming_moveset
-- installed.
return {
  BEEDRILL = { [1] = { "POISON_JAB", "X_SCISSOR", "AGILITY", "SWORDS_DANCE" } },
  PIDGEOT = { [1] = { "AIR_SLASH", "STEEL_WING", "U_TURN", "ROOST" } },
  VILEPLUME = { [1] = { "SLEEP_POWDER", "GIGA_DRAIN", "SLUDGE_BOMB", "SYNTHESIS" } },
  PRIMEAPE = { [1] = { "DYNAMICPUNCH", "ROCK_SLIDE", "THUNDERPUNCH", "ICE_PUNCH" } },
  POLIWRATH = { [2] = { "DRAIN_PUNCH", "SURF", "HYPNOSIS", "EARTHQUAKE" } },
  ALAKAZAM = {
    [1] = { "PSYCHIC_M", "FIRE_PUNCH", "THUNDERPUNCH", "CALM_MIND" },
    [2] = { "PSYCHIC_M", "SHADOW_BALL", "FOCUS_BLAST", "CALM_MIND" },
  },
  MAGNETON = { [1] = { "THUNDERBOLT", "THUNDER_WAVE", "FLASH_CANNON", "VOLT_SWITCH" } },
  DODRIO = { [1] = { "DRILL_PECK", "BRAVE_BIRD", "FAINT_ATTACK", "AGILITY" } },
  HITMONLEE = { [1] = { "HI_JUMP_KICK", "STONE_EDGE", "SUCKER_PUNCH", "RAPID_SPIN" } },
  STARMIE = {
    [1] = { "SURF", "PSYCHIC_M", "THUNDERBOLT", "ICE_BEAM" },
    [2] = { "SCALD", "ICE_BEAM", "CONFUSE_RAY", "RAPID_SPIN" },
  },
  JYNX = { [1] = { "NASTY_PLOT", "ICE_BEAM", "PSYCHIC_M", "FOCUS_BLAST" } },
  MAGMAR = { [1] = { "FIRE_BLAST", "THUNDERPUNCH", "FOCUS_BLAST", "CONFUSE_RAY" } },
  PINSIR = { [1] = { "SWORDS_DANCE", "X_SCISSOR", "CLOSE_COMBAT", "STONE_EDGE" } },
  TAUROS = { [1] = { "DOUBLE_EDGE", "EARTHQUAKE", "ZEN_HEADBUTT", "PURSUIT" } },
  GYARADOS = { [1] = { "WATERFALL", "DRAGON_DANCE", "EARTHQUAKE", "CRUNCH" } },
  DRAGONITE = { [2] = { "EXTREMESPEED", "DYNAMICPUNCH", "THUNDER_WAVE", "SAFEGUARD" } },
  TYPHLOSION = { [2] = { "FIRE_BLAST", "SUNNY_DAY", "SOLARBEAM", "FOCUS_BLAST" } },
  ARIADOS = { [1] = { "SLUDGE_BOMB", "PSYCHIC_M", "TOXIC_SPIKES", "NIGHT_SHADE" } },
  XATU = { [1] = { "PSYCHIC_M", "AIR_SLASH", "CONFUSE_RAY", "GIGA_DRAIN" } },
  AMPHAROS = { [2] = { "THUNDER", "RAIN_DANCE", "DRAGON_PULSE", "FIRE_PUNCH" } },
  BELLOSSOM = { [1] = { "ENERGY_BALL", "SLEEP_POWDER", "SYNTHESIS", "MOONBLAST" } },
  AZUMARILL = { [1] = { "SURF", "ICE_BEAM", "RAIN_DANCE", "PLAY_ROUGH" } },
  JUMPLUFF = { [1] = { "SLEEP_POWDER", "LEECH_SEED", "GIGA_DRAIN", "U_TURN" } },
  YANMA = { [1] = { "AIR_SLASH", "BUG_BUZZ", "GIGA_DRAIN", "U_TURN" } },
  DUNSPARCE = { [1] = { "BODY_SLAM", "GLARE", "CURSE", "REST" } },
  GLIGAR = { [1] = { "EARTHQUAKE", "ACROBATICS", "KNOCK_OFF", "SWORDS_DANCE" } },
  GRANBULL = { [1] = { "PLAY_ROUGH", "CRUNCH", "THUNDERPUNCH", "CURSE" } },
  HERACROSS = { [1] = { "CLOSE_COMBAT", "EARTHQUAKE", "CURSE", "REST" } },
  CORSOLA = { [1] = { "SCALD", "POWER_GEM", "CALM_MIND", "TOXIC" } },
  HOUNDOOM = { [2] = { "FIRE_BLAST", "DARK_PULSE", "SUCKER_PUNCH", "SHADOW_BALL" } },
  KINGDRA = { [2] = { "SURF", "RAIN_DANCE", "DRAGON_PULSE", "BLIZZARD" } },
  STANTLER = { [1] = { "ZEN_HEADBUTT", "EARTHQUAKE", "HYPNOSIS", "MEGAHORN" } },
  BLISSEY = { [1] = { "CALM_MIND", "ICE_BEAM", "THUNDERBOLT", "TOXIC" } },
}
