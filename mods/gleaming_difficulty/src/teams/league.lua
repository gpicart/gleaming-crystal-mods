-- evs shorthand: list of {stat,amount}
local function ev(a, b, c) return { [a] = 252, [b] = 252, [c] = 6 } end
local SA, SP, AT, HP, DF, SD = "specialAttack", "speed", "attack", "hp", "defense", "specialDefense"
return {
  WILL1 = {
    { species = "XATU", moves = { "PSYCHIC_M", "DRILL_PECK", "CONFUSE_RAY", "HAZE" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
    { species = "JYNX", moves = { "LOVELY_KISS", "ICE_BEAM", "PSYCHIC_M", "DREAM_EATER" }, item = "NEVERMELTICE", evs = ev(SA, SP, HP) },
    { species = "EXEGGUTOR", moves = { "PSYCHIC_M", "GIGA_DRAIN", "STUN_SPORE", "LEECH_SEED" }, item = "MIRACLE_SEED", evs = ev(SA, HP, DF) },
    { species = "SLOWBRO", moves = { "SURF", "PSYCHIC_M", "FLAMETHROWER", "REST" }, item = "MINT_BERRY", evs = ev(HP, SA, DF) },
    { species = "XATU", moves = { "PSYCHIC_M", "DRILL_PECK", "GIGA_DRAIN", "TOXIC" }, item = "TWISTEDSPOON", evs = ev(SA, SP, HP) },
  },
  KOGA1 = {
    { species = "ARIADOS", moves = { "SLUDGE_BOMB", "NIGHT_SHADE", "GIGA_DRAIN", "TOXIC" }, item = "POISON_BARB", evs = ev(AT, HP, DF) },
    { species = "VENOMOTH", moves = { "SLEEP_POWDER", "PSYCHIC_M", "GIGA_DRAIN", "SLUDGE_BOMB" }, item = "TWISTEDSPOON", evs = ev(SA, SP, HP) },
    { species = "FORRETRESS", moves = { "TOXIC", "REFLECT", "HYPER_BEAM", "EXPLOSION" }, item = "LEFTOVERS", evs = ev(HP, DF, AT) },
    { species = "MUK", moves = { "SLUDGE_BOMB", "FIRE_BLAST", "CURSE", "REST" }, item = "MINT_BERRY", evs = ev(AT, HP, DF) },
    { species = "CROBAT", moves = { "WING_ATTACK", "STEEL_WING", "CONFUSE_RAY", "TOXIC" }, item = "SHARP_BEAK", evs = ev(AT, SP, HP) },
  },
  BRUNO1 = {
    { species = "HITMONTOP", moves = { "HI_JUMP_KICK", "MACH_PUNCH", "PURSUIT", "TOXIC" }, item = "LEFTOVERS", evs = ev(AT, HP, SD) },
    { species = "HITMONLEE", moves = { "HI_JUMP_KICK", "MACH_PUNCH", "MEDITATE", "ROLLING_KICK" }, item = "BLACKBELT_I", evs = ev(AT, SP, HP) },
    { species = "HITMONCHAN", moves = { "HI_JUMP_KICK", "MACH_PUNCH", "MEGA_PUNCH", "AGILITY" }, item = "LEFTOVERS", evs = ev(AT, HP, DF) },
    { species = "ONIX", moves = { "EARTHQUAKE", "ROCK_SLIDE", "IRON_TAIL", "CURSE" }, item = "HARD_STONE", evs = ev(AT, DF, HP) },
    { species = "MACHAMP", moves = { "CROSS_CHOP", "EARTHQUAKE", "CURSE", "REST" }, item = "MINT_BERRY", evs = ev(AT, HP, DF) },
  },
  KAREN1 = {
    { species = "UMBREON", moves = { "FAINT_ATTACK", "TOXIC", "CONFUSE_RAY", "REST" }, item = "LEFTOVERS", evs = ev(HP, SD, DF) },
    { species = "VILEPLUME", moves = { "SLEEP_POWDER", "GIGA_DRAIN", "SLUDGE_BOMB", "MOONLIGHT" }, item = "MIRACLE_SEED", evs = ev(SA, HP, SD) },
    { species = "GENGAR", moves = { "THUNDERBOLT", "ICE_PUNCH", "PSYCHIC_M", "DESTINY_BOND" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
    { species = "MURKROW", moves = { "DRILL_PECK", "FAINT_ATTACK", "HAZE", "TOXIC" }, item = "SHARP_BEAK", evs = ev(AT, SP, HP) },
    { species = "HOUNDOOM", moves = { "CRUNCH", "FLAMETHROWER", "PURSUIT", "TOXIC" }, item = "BLACKGLASSES", evs = ev(SA, SP, HP) },
  },
  LANCE = {
    { species = "GYARADOS", moves = { "SURF", "ICE_BEAM", "THUNDERBOLT", "HYPER_BEAM" }, item = "MYSTIC_WATER", evs = ev(SA, SP, HP) },
    { species = "DRAGONITE", moves = { "THUNDER_WAVE", "THUNDERBOLT", "ICE_BEAM", "HYPER_BEAM" }, item = "MAGNET", evs = ev(SA, SP, HP) },
    { species = "DRAGONITE", moves = { "DRAGONBREATH", "FIRE_BLAST", "SURF", "HAZE" }, item = "DRAGON_FANG", evs = ev(SA, HP, SD) },
    { species = "AERODACTYL", moves = { "ANCIENTPOWER", "EARTHQUAKE", "WING_ATTACK", "HYPER_BEAM" }, item = "HARD_STONE", evs = ev(AT, SP, HP) },
    { species = "CHARIZARD", moves = { "FLAMETHROWER", "DRAGONBREATH", "EARTHQUAKE", "HYPER_BEAM" }, item = "CHARCOAL", evs = ev(SA, SP, HP) },
    { species = "DRAGONITE", moves = { "OUTRAGE", "FIRE_BLAST", "THUNDERBOLT", "THUNDER_WAVE" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
  },
  -- Mahogany hideout (cap 80)
  EXECUTIVEM_4 = {
    { species = "ZUBAT", moves = { "BITE", "STEEL_WING", "CONFUSE_RAY", "TOXIC" }, item = "SHARP_BEAK", evs = ev(AT, SP, HP) },
    { species = "RATICATE", moves = { "HYPER_FANG", "QUICK_ATTACK", "BITE", "SCARY_FACE" }, item = "PINK_BOW", evs = ev(AT, SP, HP) },
    { species = "KOFFING", moves = { "SLUDGE", "PSYBEAM", "TOXIC", "PAIN_SPLIT" }, item = "POISON_BARB", evs = ev(HP, DF, AT) },
  },
  EXECUTIVEF_2 = {
    { species = "ARBOK", moves = { "GLARE", "SLAM", "CRUNCH", "PURSUIT" }, item = "PINK_BOW", evs = ev(AT, SP, HP) },
    { species = "GLOOM", moves = { "SLEEP_POWDER", "GIGA_DRAIN", "ACID", "SYNTHESIS" }, item = "MIRACLE_SEED", evs = ev(SA, HP, SD) },
    { species = "MURKROW", moves = { "DRILL_PECK", "PURSUIT", "HAZE", "TOXIC" }, item = "SHARP_BEAK", evs = ev(AT, SP, HP) },
  },
  -- Radio Tower
  EXECUTIVEF_1 = {
    { species = "ARBOK", moves = { "GLARE", "SLUDGE_BOMB", "EARTHQUAKE", "CRUNCH" }, item = "POISON_BARB", evs = ev(AT, SP, HP) },
    { species = "VILEPLUME", moves = { "SLEEP_POWDER", "GIGA_DRAIN", "SLUDGE_BOMB", "MOONLIGHT" }, item = "MIRACLE_SEED", evs = ev(SA, HP, SD) },
    { species = "MURKROW", moves = { "DRILL_PECK", "FAINT_ATTACK", "HAZE", "TOXIC" }, item = "BLACKGLASSES", evs = ev(AT, SP, HP) },
  },
  EXECUTIVEM_1 = {
    { species = "HOUNDOUR", moves = { "FLAMETHROWER", "FAINT_ATTACK", "PURSUIT", "TOXIC" }, item = "CHARCOAL", evs = ev(SA, SP, HP) },
    { species = "KOFFING", moves = { "SLUDGE_BOMB", "THUNDERBOLT", "HAZE", "SELFDESTRUCT" }, item = "LEFTOVERS", evs = ev(HP, DF, AT) },
    { species = "HOUNDOOM", moves = { "FLAMETHROWER", "FAINT_ATTACK", "SLUDGE_BOMB", "ROAR" }, item = "BLACKGLASSES", evs = ev(SA, SP, HP) },
  },
  EXECUTIVEM_2 = {
    { species = "GOLBAT", moves = { "WING_ATTACK", "CONFUSE_RAY", "STEEL_WING", "TOXIC" }, item = "LEFTOVERS", evs = ev(AT, SP, HP) },
  },
  EXECUTIVEM_3 = {
    { species = "KOFFING", moves = { "SLUDGE_BOMB", "THUNDERBOLT", "SELFDESTRUCT", "TOXIC" }, item = "LEFTOVERS", evs = ev(HP, DF, AT) },
    { species = "KOFFING", moves = { "SLUDGE_BOMB", "FLAMETHROWER", "SELFDESTRUCT", "PAIN_SPLIT" }, item = "CHARCOAL", evs = ev(HP, DF, AT) },
    { species = "KOFFING", moves = { "SLUDGE_BOMB", "PSYBEAM", "SELFDESTRUCT", "DESTINY_BOND" }, item = "POISON_BARB", evs = ev(HP, DF, AT) },
    { species = "WEEZING", moves = { "SLUDGE_BOMB", "THUNDERBOLT", "FLAMETHROWER", "SELFDESTRUCT" }, item = "LEFTOVERS", evs = ev(HP, DF, AT) },
    { species = "KOFFING", moves = { "SLUDGE_BOMB", "FIRE_BLAST", "SELFDESTRUCT", "TOXIC" }, item = "MIRACLEBERRY", evs = ev(HP, DF, AT) },
    { species = "KOFFING", moves = { "SLUDGE_BOMB", "THUNDER", "SELFDESTRUCT", "PAIN_SPLIT" }, item = "MINT_BERRY", evs = ev(HP, DF, AT) },
  },
  BROCK1 = {
    { species = "GRAVELER", moves = { "EARTHQUAKE", "ROCK_SLIDE", "CURSE", "EXPLOSION" }, item = "LEFTOVERS", evs = ev(AT, HP, DF) },
    { species = "RHYHORN", moves = { "EARTHQUAKE", "ROCK_SLIDE", "IRON_TAIL", "SCARY_FACE" }, item = "SOFT_SAND", evs = ev(AT, HP, DF) },
    { species = "OMASTAR", moves = { "SURF", "ICE_BEAM", "HAZE", "TOXIC" }, item = "MYSTIC_WATER", evs = ev(SA, HP, DF) },
    { species = "ONIX", moves = { "EARTHQUAKE", "ROCK_SLIDE", "IRON_TAIL", "CURSE" }, item = "HARD_STONE", evs = ev(AT, DF, HP) },
    { species = "KABUTOPS", moves = { "SLASH", "SURF", "GIGA_DRAIN", "HYPER_BEAM" }, item = "LEFTOVERS", evs = ev(AT, SP, HP) },
  },
  MISTY1 = {
    { species = "GOLDUCK", moves = { "SURF", "ICE_BEAM", "PSYCHIC_M", "HYPNOSIS" }, item = "TWISTEDSPOON", evs = ev(SA, SP, HP) },
    { species = "QUAGSIRE", moves = { "EARTHQUAKE", "SURF", "CURSE", "REST" }, item = "LEFTOVERS", evs = ev(AT, HP, DF) },
    { species = "LAPRAS", moves = { "SURF", "ICE_BEAM", "THUNDERBOLT", "BODY_SLAM" }, item = "NEVERMELTICE", evs = ev(SA, HP, SD) },
    { species = "STARMIE", moves = { "SURF", "PSYCHIC_M", "THUNDERBOLT", "RECOVER" }, item = "MYSTIC_WATER", evs = ev(SA, SP, HP) },
  },
  LT_SURGE1 = {
    { species = "RAICHU", moves = { "THUNDERBOLT", "THUNDER_WAVE", "IRON_TAIL", "QUICK_ATTACK" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
    { species = "ELECTRODE", moves = { "THUNDERBOLT", "LIGHT_SCREEN", "TOXIC", "EXPLOSION" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
    { species = "MAGNETON", moves = { "THUNDERBOLT", "THUNDER_WAVE", "TRI_ATTACK", "TOXIC" }, item = "MAGNET", evs = ev(SA, HP, DF) },
    { species = "ELECTRODE", moves = { "THUNDER", "SCREECH", "HYPER_BEAM", "EXPLOSION" }, item = "MIRACLEBERRY", evs = ev(SA, SP, HP) },
    { species = "ELECTABUZZ", moves = { "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH", "PSYCHIC_M" }, item = "MAGNET", evs = ev(SA, SP, HP) },
  },
  ERIKA1 = {
    { species = "TANGELA", moves = { "GIGA_DRAIN", "SLUDGE_BOMB", "REFLECT", "TOXIC" }, item = "LEFTOVERS", evs = ev(HP, DF, SA) },
    { species = "JUMPLUFF", moves = { "SLEEP_POWDER", "LEECH_SEED", "GIGA_DRAIN", "ENCORE" }, item = "LEFTOVERS", evs = ev(HP, SP, SD) },
    { species = "VICTREEBEL", moves = { "GROWTH", "GIGA_DRAIN", "SLUDGE_BOMB", "SYNTHESIS" }, item = "POISON_BARB", evs = ev(SA, AT, HP) },
    { species = "BELLOSSOM", moves = { "GIGA_DRAIN", "SLUDGE_BOMB", "STUN_SPORE", "MOONLIGHT" }, item = "MIRACLE_SEED", evs = ev(SA, HP, SD) },
  },
  JANINE1 = {
    { species = "CROBAT", moves = { "WING_ATTACK", "CONFUSE_RAY", "TOXIC", "BITE" }, item = "SHARP_BEAK", evs = ev(AT, SP, HP) },
    { species = "WEEZING", moves = { "SLUDGE_BOMB", "THUNDERBOLT", "HAZE", "SELFDESTRUCT" }, item = "LEFTOVERS", evs = ev(HP, DF, AT) },
    { species = "WEEZING", moves = { "SLUDGE_BOMB", "FLAMETHROWER", "TOXIC", "SELFDESTRUCT" }, item = "POISON_BARB", evs = ev(AT, HP, DF) },
    { species = "ARIADOS", moves = { "SLUDGE_BOMB", "PSYCHIC_M", "NIGHT_SHADE", "SCARY_FACE" }, item = "LEFTOVERS", evs = ev(AT, HP, DF) },
    { species = "VENOMOTH", moves = { "SLEEP_POWDER", "PSYCHIC_M", "GIGA_DRAIN", "SLUDGE_BOMB" }, item = "TWISTEDSPOON", evs = ev(SA, SP, HP) },
  },
  SABRINA1 = {
    { species = "ESPEON", moves = { "PSYCHIC_M", "BITE", "TOXIC", "QUICK_ATTACK" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
    { species = "MR__MIME", moves = { "PSYCHIC_M", "THUNDERBOLT", "LIGHT_SCREEN", "ENCORE" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
    { species = "ALAKAZAM", moves = { "PSYCHIC_M", "FIRE_PUNCH", "THUNDERPUNCH", "RECOVER" }, item = "TWISTEDSPOON", evs = ev(SA, SP, HP) },
  },
  BLAINE1 = {
    { species = "MAGCARGO", moves = { "FLAMETHROWER", "ROCK_SLIDE", "AMNESIA", "REST" }, item = "MINT_BERRY", evs = ev(HP, SA, DF) },
    { species = "MAGMAR", moves = { "FLAMETHROWER", "THUNDERPUNCH", "PSYCHIC_M", "CONFUSE_RAY" }, item = "LEFTOVERS", evs = ev(SA, SP, HP) },
    { species = "RAPIDASH", moves = { "FIRE_BLAST", "HYPNOSIS", "STOMP", "IRON_TAIL" }, item = "CHARCOAL", evs = ev(SA, SP, AT) },
  },
  BLUE1 = {
    { species = "PIDGEOT", moves = { "WING_ATTACK", "STEEL_WING", "TOXIC", "WHIRLWIND" }, item = "SHARP_BEAK", evs = ev(AT, SP, HP) },
    { species = "ALAKAZAM", moves = { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "REFLECT" }, item = "TWISTEDSPOON", evs = ev(SA, SP, HP) },
    { species = "RHYDON", moves = { "EARTHQUAKE", "ROCK_SLIDE", "CURSE", "REST" }, item = "LEFTOVERS", evs = ev(AT, HP, DF) },
    { species = "GYARADOS", moves = { "HYDRO_PUMP", "ICE_BEAM", "THUNDERBOLT", "ROAR" }, item = "MYSTIC_WATER", evs = ev(SA, SP, HP) },
    { species = "EXEGGUTOR", moves = { "SLEEP_POWDER", "PSYCHIC_M", "GIGA_DRAIN", "LEECH_SEED" }, item = "MIRACLE_SEED", evs = ev(SA, HP, DF) },
    { species = "ARCANINE", moves = { "FLAMETHROWER", "EXTREMESPEED", "CRUNCH", "BODY_SLAM" }, item = "CHARCOAL", evs = ev(SA, SP, AT) },
  },
  RED1 = {
    { species = "PIKACHU", moves = { "THUNDERBOLT", "THUNDER_WAVE", "QUICK_ATTACK", "IRON_TAIL" }, item = "LIGHT_BALL", evs = ev(SA, SP, HP) },
    { species = "ESPEON", moves = { "PSYCHIC_M", "MORNING_SUN", "BITE", "TOXIC" }, item = "TWISTEDSPOON", evs = ev(SA, SP, HP) },
    { species = "SNORLAX", moves = { "CURSE", "BODY_SLAM", "EARTHQUAKE", "REST" }, item = "LEFTOVERS", evs = ev(HP, AT, SD) },
    { species = "VENUSAUR", moves = { "SLEEP_POWDER", "GIGA_DRAIN", "LEECH_SEED", "SYNTHESIS" }, item = "MIRACLE_SEED", evs = ev(SA, HP, SD) },
    { species = "CHARIZARD", moves = { "FLAMETHROWER", "EARTHQUAKE", "ROCK_SLIDE", "DRAGONBREATH" }, item = "CHARCOAL", evs = ev(SA, SP, AT) },
    { species = "BLASTOISE", moves = { "SURF", "ICE_BEAM", "EARTHQUAKE", "HAZE" }, item = "MYSTIC_WATER", evs = ev(SA, HP, SD) },
  },
}
