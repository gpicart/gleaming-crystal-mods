-- ULTRA's extra Pokemon (docs/dev/ai-scaling-difficulty-plan.md,
-- gleaming_difficulty PR 5): on ULTRA every boss brings six.  The rows
-- here fill a team up after its own rows (src/teams/johto.lua, league.lua):
-- they go in before the team's last Pokemon, in this order, at the team's
-- lowest level (Crystal's, or gleaming_scaling's raise), as many as six
-- needs.  Keyed by Crystal's member id, or the prefix of the rival's three
-- teams.  Same rules as the written teams: legal moves at that level, the
-- early bosses' power cap (Teams.STAGES), one sleeper a team, no luck
-- items, no move SHARP does not weigh; the spread is src/Difficulty.lua's
-- rule.  Gen 2's categories go by type (Dark, Fire, Water, Grass,
-- Electric, Psychic, Ice and Dragon are special).
local function mon(species, item, moves) return { species = species, item = item, moves = moves } end

return {
  -- Falkner (7): Pidgey, Pidgeotto.  Power up to 60.
  FALKNER1 = {
    mon("HOOTHOOT", "BERRY", { "WING_ATTACK", "TACKLE", "SUPERSONIC", "FORESIGHT" }),
    mon("SPEAROW", "SHARP_BEAK", { "PECK", "QUICK_ATTACK", "FAINT_ATTACK", "LEER" }),
    mon("NATU", "BERRY", { "PECK", "SWIFT", "QUICK_ATTACK", "LEER" }),
    mon("DODUO", "BERRY", { "PECK", "FAINT_ATTACK", "QUICK_ATTACK", "GROWL" }),
  },
  -- Bugsy (14): Butterfree, Beedrill, Scyther.  Power up to 60.
  BUGSY1 = {
    mon("YANMA", "BERRY", { "QUICK_ATTACK", "GIGA_DRAIN", "LEECH_LIFE", "SWIFT" }),
    mon("SPINARAK", "POISON_BARB", { "POISON_STING", "PURSUIT", "DIG", "SCARY_FACE" }),
    mon("PINECO", "BERRY", { "TACKLE", "PIN_MISSILE", "REFLECT", "TOXIC" }),
  },
  -- Whitney (18): Clefairy, Miltank.  Power up to 65.
  WHITNEY1 = {
    mon("TEDDIURSA", "BERRY", { "SCRATCH", "FURY_SWIPES", "METAL_CLAW", "LICK" }),
    mon("SNUBBULL", "PINK_BOW", { "BITE", "TACKLE", "LICK", "SCARY_FACE" }),
    mon("AIPOM", "BERRY", { "SCRATCH", "PURSUIT", "DOUBLESLAP", "SCREECH" }),
    mon("STANTLER", "BERRY", { "TACKLE", "BITE", "REFLECT", "LEER" }),
  },
  -- Morty (21): Gastly, Haunter, Gengar, Haunter.  Power up to 80.
  MORTY1 = {
    mon("MISDREAVUS", "BERRY", { "SHADOW_BALL", "CONFUSE_RAY", "PSYWAVE", "SCREECH" }),
    mon("NOCTOWL", "BERRY", { "PECK", "FAINT_ATTACK", "STEEL_WING", "TOXIC" }),
  },
  -- Chuck (27): Primeape, Poliwrath.
  CHUCK1 = {
    mon("MACHOKE", "BLACKBELT_I", { "KARATE_CHOP", "EARTHQUAKE", "ROLLING_KICK", "LEER" }),
    mon("HERACROSS", "BERRY", { "HORN_ATTACK", "EARTHQUAKE", "FURY_ATTACK", "LEER" }),
    mon("HITMONTOP", "BERRY", { "HI_JUMP_KICK", "ROLLING_KICK", "PURSUIT", "QUICK_ATTACK" }),
    mon("HITMONCHAN", "BERRY", { "HI_JUMP_KICK", "MACH_PUNCH", "COMET_PUNCH", "AGILITY" }),
  },
  -- Jasmine (30): Magneton, Skarmory, Steelix.
  JASMINE1 = {
    mon("SCIZOR", "METAL_COAT", { "METAL_CLAW", "WING_ATTACK", "PURSUIT", "AGILITY" }),
    mon("SANDSLASH", "SOFT_SAND", { "EARTHQUAKE", "SLASH", "IRON_TAIL", "TOXIC" }),
    mon("MAGNETON", "BERRY", { "THUNDERBOLT", "SWIFT", "SUPERSONIC", "TOXIC" }),
  },
  -- Pryce (27): Seel, Dewgong, Piloswine.
  PRYCE1 = {
    mon("JYNX", "NEVERMELTICE", { "LOVELY_KISS", "ICE_BEAM", "PSYCHIC_M", "DREAM_EATER" }),
    mon("CLOYSTER", "LEFTOVERS", { "ICE_BEAM", "SURF", "TOXIC", "SUPERSONIC" }),
    mon("LAPRAS", "BERRY", { "SURF", "ICE_BEAM", "BODY_SLAM", "CONFUSE_RAY" }),
  },
  -- Clair (37): three Dragonair, Kingdra.
  CLAIR1 = {
    mon("GYARADOS", "MYSTIC_WATER", { "THRASH", "SURF", "ICE_BEAM", "DRAGONBREATH" }),
    mon("SEADRA", "DRAGON_FANG", { "SURF", "ICE_BEAM", "DRAGONBREATH", "AGILITY" }),
  },
  -- Mahogany's executive F (23): Arbok, Gloom, Murkrow.  Power up to 80.
  EXECUTIVEF_2 = {
    mon("GOLBAT", "BERRY", { "STEEL_WING", "BITE", "CONFUSE_RAY", "LEECH_LIFE" }),
    mon("HOUNDOUR", "CHARCOAL", { "EMBER", "BITE", "PURSUIT", "LEER" }),
    mon("GRIMER", "BERRY", { "SLUDGE", "LICK", "HAZE", "TOXIC" }),
  },
  -- Mahogany's executive M (22): Zubat, Raticate, Koffing.  Power up to 80.
  EXECUTIVEM_4 = {
    mon("ARBOK", "POISON_BARB", { "BITE", "POISON_STING", "DIG", "LEER" }),
    mon("HOUNDOUR", "BERRY", { "EMBER", "BITE", "SMOG", "PURSUIT" }),
    mon("DROWZEE", "TWISTEDSPOON", { "HYPNOSIS", "CONFUSION", "FIRE_PUNCH", "ICE_PUNCH" }),
  },
  -- Radio Tower executive F (32): Arbok, Vileplume, Murkrow.
  EXECUTIVEF_1 = {
    mon("GOLBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "BITE", "CONFUSE_RAY" }),
    mon("WEEZING", "BERRY", { "SLUDGE_BOMB", "FLAMETHROWER", "THUNDERBOLT", "PAIN_SPLIT" }),
    mon("HOUNDOOM", "CHARCOAL", { "FLAMETHROWER", "FAINT_ATTACK", "IRON_TAIL", "PURSUIT" }),
  },
  -- Radio Tower executive M, the director's office (33): Houndour, Koffing, Houndoom.
  EXECUTIVEM_1 = {
    mon("GOLBAT", "SHARP_BEAK", { "WING_ATTACK", "GIGA_DRAIN", "CONFUSE_RAY", "TOXIC" }),
    mon("ARBOK", "POISON_BARB", { "SLUDGE_BOMB", "EARTHQUAKE", "CRUNCH", "BITE" }),
    mon("HYPNO", "TWISTEDSPOON", { "HYPNOSIS", "PSYCHIC_M", "THUNDERPUNCH", "ICE_PUNCH" }),
  },
  -- Radio Tower executive M, the lone Golbat (36).
  EXECUTIVEM_2 = {
    mon("RATICATE", "PINK_BOW", { "HYPER_FANG", "DIG", "SHADOW_BALL", "QUICK_ATTACK" }),
    mon("ARBOK", "POISON_BARB", { "GLARE", "SLUDGE_BOMB", "EARTHQUAKE", "CRUNCH" }),
    mon("MUK", "LEFTOVERS", { "SLUDGE_BOMB", "FIRE_PUNCH", "HAZE", "TOXIC" }),
    mon("WEEZING", "BERRY", { "SLUDGE_BOMB", "THUNDERBOLT", "FLAMETHROWER", "PAIN_SPLIT" }),
    mon("HOUNDOOM", "CHARCOAL", { "FLAMETHROWER", "FAINT_ATTACK", "SHADOW_BALL", "PURSUIT" }),
  },
  -- Blaine (45): Magcargo, Magmar, Rapidash.
  BLAINE1 = {
    mon("ARCANINE", "CHARCOAL", { "FLAMETHROWER", "CRUNCH", "BODY_SLAM", "AGILITY" }),
    mon("NINETALES", "LEFTOVERS", { "FLAMETHROWER", "CONFUSE_RAY", "FAINT_ATTACK", "TOXIC" }),
    mon("FLAREON", "MIRACLEBERRY", { "FLAMETHROWER", "SHADOW_BALL", "IRON_TAIL", "BITE" }),
  },
  -- Sabrina (46): Espeon, Mr. Mime, Alakazam.
  SABRINA1 = {
    mon("HYPNO", "GOLD_BERRY", { "HYPNOSIS", "PSYCHIC_M", "FIRE_PUNCH", "ICE_PUNCH" }),
    mon("SLOWKING", "LEFTOVERS", { "SURF", "PSYCHIC_M", "FLAMETHROWER", "AMNESIA" }),
    mon("EXEGGUTOR", "MIRACLE_SEED", { "PSYCHIC_M", "GIGA_DRAIN", "EGG_BOMB", "STUN_SPORE" }),
  },
  -- Erika (41): Tangela, Jumpluff, Victreebel, Bellossom.
  ERIKA1 = {
    mon("SUNFLORA", "MIRACLE_SEED", { "GIGA_DRAIN", "SLUDGE_BOMB", "GROWTH", "SYNTHESIS" }),
    mon("PARASECT", "BERRY", { "SLASH", "GIGA_DRAIN", "SLUDGE_BOMB", "LIGHT_SCREEN" }),
  },
  -- Misty (42): Golduck, Quagsire, Lapras, Starmie.
  MISTY1 = {
    mon("VAPOREON", "LEFTOVERS", { "SURF", "ICE_BEAM", "HAZE", "TOXIC" }),
    mon("LANTURN", "MAGNET", { "THUNDERBOLT", "SURF", "CONFUSE_RAY", "THUNDER_WAVE" }),
  },
  -- Brock (41): Graveler, Rhyhorn, Omastar, Onix, Kabutops.
  BROCK1 = {
    mon("AERODACTYL", "SHARP_BEAK", { "ANCIENTPOWER", "EARTHQUAKE", "WING_ATTACK", "SCARY_FACE" }),
  },
  -- Bruno (42): Hitmontop, Hitmonlee, Hitmonchan, Steelix, Machamp.
  BRUNO1 = {
    mon("PRIMEAPE", "LEFTOVERS", { "CROSS_CHOP", "ROCK_SLIDE", "DIG", "MEDITATE" }),
  },
  -- Janine (33): Crobat, two Weezing, Ariados, Venomoth.
  JANINE1 = {
    mon("TENTACRUEL", "MYSTIC_WATER", { "SURF", "SLUDGE_BOMB", "ICE_BEAM", "TOXIC" }),
  },
  -- Karen (42): Umbreon, Vileplume, Gengar, Murkrow, Houndoom.
  KAREN1 = {
    mon("SNEASEL", "BERRY", { "SHADOW_BALL", "DIG", "QUICK_ATTACK", "SCREECH" }),
  },
  -- Koga (40): Ariados, Venomoth, Forretress, Muk, Crobat.
  KOGA1 = {
    mon("WEEZING", "GOLD_BERRY", { "SLUDGE_BOMB", "FLAMETHROWER", "THUNDERBOLT", "HAZE" }),
  },
  -- Lt. Surge (40): Raichu, two Electrode, Magneton, Electabuzz.
  LT_SURGE1 = {
    mon("JOLTEON", "MIRACLEBERRY", { "THUNDERBOLT", "BITE", "SHADOW_BALL", "TOXIC" }),
  },
  -- Will (40): two Xatu, Jynx, Exeggutor, Slowbro.
  WILL1 = {
    mon("GIRAFARIG", "GOLD_BERRY", { "PSYCHIC_M", "THUNDERBOLT", "SHADOW_BALL", "AMNESIA" }),
  },
  -- The rival in Azalea (12): Gastly, Zubat, his starter.  Power up to 60.
  RIVAL1_2_ = {
    mon("MAGNEMITE", "BERRY", { "THUNDERSHOCK", "SWIFT", "SUPERSONIC", "TACKLE" }),
    mon("SNEASEL", "BERRY", { "SCRATCH", "QUICK_ATTACK", "BITE", "LEER" }),
    mon("KADABRA", "TWISTEDSPOON", { "CONFUSION", "LIGHT_SCREEN", "ENCORE", "BARRIER" }),
  },
  -- The rival in the Burned Tower (18): Haunter, Magnemite, Zubat, his starter.  Power up to 80.
  RIVAL1_3_ = {
    mon("SNEASEL", "BERRY", { "BITE", "QUICK_ATTACK", "SCREECH", "DIG" }),
    mon("KADABRA", "TWISTEDSPOON", { "CONFUSION", "FIRE_PUNCH", "THUNDERPUNCH", "LIGHT_SCREEN" }),
  },
  -- The rival in the Goldenrod Underground (28): Golbat, Magnemite, Haunter, Sneasel, his starter.
  RIVAL1_4_ = {
    mon("KADABRA", "TWISTEDSPOON", { "PSYCHIC_M", "FIRE_PUNCH", "ICE_PUNCH", "RECOVER" }),
  },
}
