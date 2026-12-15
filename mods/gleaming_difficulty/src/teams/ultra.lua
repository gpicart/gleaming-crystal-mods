-- The bosses' extra Pokemon (docs/dev/ai-scaling-difficulty-plan.md,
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
--
-- HARD brings the rows marked `hard` too (gpicart, 2026-12-15: the bosses'
-- team sizes of Polished and Gleaming Crystal on Hard, the size each one
-- has with the badges a player usually holds there).  They come first, so
-- ULTRA always has HARD's Pokemon.  Their species are Polished's for that
-- boss; one that is not in Crystal is its nearest Gen 2 Pokemon (Munchlax
-- is Snubbull, Perrserker a second Magneton, Weavile Sneasel, Tyranitar
-- Pupitar), and Wobbuffet is Slowking (Counter, Mirror Coat and Destiny
-- Bond are tactics SHARP does not weigh).
local function mon(species, item, moves) return { species = species, item = item, moves = moves } end
-- A row HARD brings too.
local function hard(species, item, moves)
  local row = mon(species, item, moves)
  row.hard = true
  return row
end

return {
  -- Falkner (7): Pidgey, Pidgeotto.  Power up to 60.  HARD: three, as Polished's.
  FALKNER1 = {
    hard("HOOTHOOT", "BERRY", { "WING_ATTACK", "TACKLE", "SUPERSONIC", "FORESIGHT" }),
    mon("SPEAROW", "SHARP_BEAK", { "PECK", "QUICK_ATTACK", "FAINT_ATTACK", "LEER" }),
    mon("NATU", "BERRY", { "PECK", "SWIFT", "QUICK_ATTACK", "LEER" }),
    mon("DODUO", "BERRY", { "PECK", "FAINT_ATTACK", "QUICK_ATTACK", "GROWL" }),
  },
  -- Bugsy (14): Butterfree, Beedrill, Scyther.  Power up to 60.  HARD: five
  -- (Polished's Yanma, Gleaming's Heracross).
  BUGSY1 = {
    hard("YANMA", "BERRY", { "QUICK_ATTACK", "GIGA_DRAIN", "LEECH_LIFE", "SWIFT" }),
    hard("HERACROSS", "BERRY", { "TACKLE", "FURY_CUTTER", "ROCK_SMASH", "LEER" }),
    mon("SPINARAK", "POISON_BARB", { "POISON_STING", "PURSUIT", "DIG", "SCARY_FACE" }),
  },
  -- Whitney (18): Clefairy, Miltank.  Power up to 65.  HARD: six (Polished's
  -- Teddiursa and Munchlax, Gleaming's Stantler and Tauros).
  WHITNEY1 = {
    hard("TEDDIURSA", "BERRY", { "SCRATCH", "FURY_SWIPES", "METAL_CLAW", "LICK" }),
    hard("SNUBBULL", "PINK_BOW", { "BITE", "TACKLE", "LICK", "SCARY_FACE" }),
    hard("STANTLER", "BERRY", { "TACKLE", "BITE", "REFLECT", "LEER" }),
    hard("TAUROS", "BERRY", { "HORN_ATTACK", "ROCK_SMASH", "ICY_WIND", "TAIL_WHIP" }),
  },
  -- Morty (21): Gastly, Haunter, Gengar, Haunter.  Power up to 80.  HARD:
  -- six (Polished's Misdreavus and Noctowl).
  MORTY1 = {
    hard("MISDREAVUS", "BERRY", { "SHADOW_BALL", "CONFUSE_RAY", "PSYWAVE", "SCREECH" }),
    hard("NOCTOWL", "BERRY", { "PECK", "FAINT_ATTACK", "STEEL_WING", "TOXIC" }),
  },
  -- Chuck (27): Primeape, Poliwrath.  HARD: six (Polished's Farfetch'd and
  -- Hitmontop, Gleaming's Machoke and Hitmonlee).
  CHUCK1 = {
    hard("FARFETCH_D", "SHARP_BEAK", { "SWORDS_DANCE", "STEEL_WING", "HEADBUTT", "QUICK_ATTACK" }),
    hard("HITMONTOP", "BERRY", { "HI_JUMP_KICK", "ROLLING_KICK", "PURSUIT", "QUICK_ATTACK" }),
    hard("MACHOKE", "BLACKBELT_I", { "KARATE_CHOP", "EARTHQUAKE", "ROLLING_KICK", "LEER" }),
    hard("HITMONLEE", "BERRY", { "HI_JUMP_KICK", "MACH_PUNCH", "HEADBUTT", "MEDITATE" }),
  },
  -- Jasmine (30): Magneton, Skarmory, Steelix.  HARD: six (Polished's
  -- Forretress and Scizor; her second Magnemite for Gleaming's Perrserker).
  JASMINE1 = {
    hard("FORRETRESS", "BERRY", { "TAKE_DOWN", "ROLLOUT", "REFLECT", "TOXIC" }),
    hard("SCIZOR", "METAL_COAT", { "METAL_CLAW", "WING_ATTACK", "PURSUIT", "AGILITY" }),
    hard("MAGNETON", "BERRY", { "THUNDERBOLT", "SWIFT", "SUPERSONIC", "TOXIC" }),
  },
  -- Pryce (27): Seel, Dewgong, Piloswine.  HARD: six (Polished's Sneasel,
  -- Cloyster and Lapras).
  PRYCE1 = {
    hard("SNEASEL", "NEVERMELTICE", { "STRENGTH", "DIG", "ICE_PUNCH", "QUICK_ATTACK" }),
    hard("CLOYSTER", "LEFTOVERS", { "ICE_BEAM", "SURF", "TOXIC", "SUPERSONIC" }),
    hard("LAPRAS", "BERRY", { "SURF", "ICE_BEAM", "BODY_SLAM", "CONFUSE_RAY" }),
  },
  -- Clair (37): three Dragonair, Kingdra.  HARD: six (Polished's Gyarados
  -- and Ampharos).
  CLAIR1 = {
    hard("GYARADOS", "MYSTIC_WATER", { "THRASH", "SURF", "ICE_BEAM", "DRAGONBREATH" }),
    hard("AMPHAROS", "GOLD_BERRY", { "THUNDERBOLT", "FIRE_PUNCH", "BODY_SLAM", "LIGHT_SCREEN" }),
  },
  -- Mahogany's executive F (23): Arbok, Gloom, Murkrow.  Power up to 80.
  EXECUTIVEF_2 = {
    mon("GOLBAT", "BERRY", { "STEEL_WING", "BITE", "CONFUSE_RAY", "LEECH_LIFE" }),
    mon("HOUNDOUR", "CHARCOAL", { "EMBER", "BITE", "PURSUIT", "LEER" }),
    mon("GRIMER", "BERRY", { "SLUDGE", "LICK", "HAZE", "TOXIC" }),
  },
  -- Mahogany's executive M (22): Zubat, Raticate, Koffing.  Power up to 80.
  -- HARD: four (Petrel's Muk, as a Grimer).
  EXECUTIVEM_4 = {
    hard("GRIMER", "BERRY", { "SLUDGE", "FIRE_PUNCH", "ICE_PUNCH", "TOXIC" }),
    mon("ARBOK", "POISON_BARB", { "BITE", "POISON_STING", "DIG", "LEER" }),
    mon("HOUNDOUR", "BERRY", { "EMBER", "BITE", "SMOG", "PURSUIT" }),
  },
  -- Radio Tower executive F (32): Arbok, Vileplume, Murkrow.
  EXECUTIVEF_1 = {
    mon("GOLBAT", "SHARP_BEAK", { "WING_ATTACK", "STEEL_WING", "BITE", "CONFUSE_RAY" }),
    mon("WEEZING", "BERRY", { "SLUDGE_BOMB", "FLAMETHROWER", "THUNDERBOLT", "PAIN_SPLIT" }),
    mon("HOUNDOOM", "CHARCOAL", { "FLAMETHROWER", "FAINT_ATTACK", "IRON_TAIL", "PURSUIT" }),
  },
  -- Radio Tower executive M, the director's office (33): Houndour, Koffing,
  -- Houndoom.  HARD: five (Archer's Gengar, and his Tyranitar as a Pupitar).
  EXECUTIVEM_1 = {
    hard("GENGAR", "LEFTOVERS", { "HYPNOSIS", "THUNDERBOLT", "ICE_PUNCH", "PSYCHIC_M" }),
    hard("PUPITAR", "HARD_STONE", { "ROCK_SLIDE", "EARTHQUAKE", "HEADBUTT", "SCREECH" }),
    mon("GOLBAT", "SHARP_BEAK", { "WING_ATTACK", "GIGA_DRAIN", "CONFUSE_RAY", "TOXIC" }),
  },
  -- Radio Tower executive M, the lone Golbat (36).  HARD: four (Proton's
  -- Qwilfish, Octillery and Weezing).
  EXECUTIVEM_2 = {
    hard("QWILFISH", "POISON_BARB", { "SLUDGE_BOMB", "SURF", "HEADBUTT", "HAZE" }),
    hard("OCTILLERY", "MYSTIC_WATER", { "OCTAZOOKA", "ICE_BEAM", "FLAMETHROWER", "PSYBEAM" }),
    hard("WEEZING", "BERRY", { "SLUDGE_BOMB", "THUNDERBOLT", "FLAMETHROWER", "PAIN_SPLIT" }),
    mon("RATICATE", "PINK_BOW", { "HYPER_FANG", "DIG", "SHADOW_BALL", "QUICK_ATTACK" }),
    mon("ARBOK", "POISON_BARB", { "GLARE", "SLUDGE_BOMB", "EARTHQUAKE", "CRUNCH" }),
  },
  -- Blaine (45): Magcargo, Magmar, Rapidash.
  BLAINE1 = {
    hard("ARCANINE", "CHARCOAL", { "FLAMETHROWER", "CRUNCH", "BODY_SLAM", "AGILITY" }),
    hard("NINETALES", "LEFTOVERS", { "FLAMETHROWER", "CONFUSE_RAY", "FAINT_ATTACK", "TOXIC" }),
    hard("FLAREON", "MIRACLEBERRY", { "FLAMETHROWER", "SHADOW_BALL", "IRON_TAIL", "BITE" }),
  },
  -- Sabrina (46): Espeon, Mr. Mime, Alakazam.  HARD: six (Polished's
  -- Girafarig and Hypno; Slowking for his Wobbuffet).
  SABRINA1 = {
    hard("GIRAFARIG", "GOLD_BERRY", { "PSYCHIC_M", "THUNDERBOLT", "SHADOW_BALL", "AMNESIA" }),
    hard("HYPNO", "GOLD_BERRY", { "HYPNOSIS", "PSYCHIC_M", "FIRE_PUNCH", "ICE_PUNCH" }),
    hard("SLOWKING", "LEFTOVERS", { "SURF", "PSYCHIC_M", "FLAMETHROWER", "AMNESIA" }),
  },
  -- Erika (41): Tangela, Jumpluff, Victreebel, Bellossom.  HARD: six
  -- (Polished's Sunflora and Vileplume).
  ERIKA1 = {
    hard("SUNFLORA", "MIRACLE_SEED", { "GIGA_DRAIN", "SLUDGE_BOMB", "GROWTH", "SYNTHESIS" }),
    hard("VILEPLUME", "GOLD_BERRY", { "PETAL_DANCE", "SLUDGE_BOMB", "STUN_SPORE", "MOONLIGHT" }),
  },
  -- Misty (42): Golduck, Quagsire, Lapras, Starmie.  HARD: six (Polished's
  -- Kingler and Lanturn).
  MISTY1 = {
    hard("KINGLER", "BERRY", { "CRABHAMMER", "STRENGTH", "DIG", "ICE_BEAM" }),
    hard("LANTURN", "MAGNET", { "THUNDERBOLT", "SURF", "CONFUSE_RAY", "THUNDER_WAVE" }),
  },
  -- Brock (41): Graveler, Rhyhorn, Omastar, Onix, Kabutops.
  BROCK1 = {
    hard("AERODACTYL", "SHARP_BEAK", { "ANCIENTPOWER", "EARTHQUAKE", "WING_ATTACK", "SCARY_FACE" }),
  },
  -- Bruno (42): Hitmontop, Hitmonlee, Hitmonchan, Steelix, Machamp.
  BRUNO1 = {
    hard("PRIMEAPE", "LEFTOVERS", { "CROSS_CHOP", "ROCK_SLIDE", "DIG", "MEDITATE" }),
  },
  -- Janine (33): Crobat, two Weezing, Ariados, Venomoth.  HARD: six
  -- (Polished's Nidoqueen).
  JANINE1 = {
    hard("NIDOQUEEN", "SOFT_SAND", { "EARTHQUAKE", "BODY_SLAM", "ICE_BEAM", "THUNDERBOLT" }),
  },
  -- Karen (42): Umbreon, Vileplume, Gengar, Murkrow, Houndoom.
  KAREN1 = {
    hard("SNEASEL", "BERRY", { "SHADOW_BALL", "DIG", "QUICK_ATTACK", "SCREECH" }),
  },
  -- Koga (40): Ariados, Venomoth, Forretress, Muk, Crobat.
  KOGA1 = {
    hard("WEEZING", "GOLD_BERRY", { "SLUDGE_BOMB", "FLAMETHROWER", "THUNDERBOLT", "HAZE" }),
  },
  -- Lt. Surge (40): Raichu, two Electrode, Magneton, Electabuzz.
  LT_SURGE1 = {
    hard("JOLTEON", "MIRACLEBERRY", { "THUNDERBOLT", "BITE", "SHADOW_BALL", "TOXIC" }),
  },
  -- Will (40): two Xatu, Jynx, Exeggutor, Slowbro.  HARD: six (Polished's
  -- Alakazam).
  WILL1 = {
    hard("ALAKAZAM", "TWISTEDSPOON", { "PSYCHIC_M", "RECOVER", "FIRE_PUNCH", "THUNDERPUNCH" }),
  },
  -- The rival in Azalea (12): Gastly, Zubat, his starter.  Power up to 60.
  -- HARD: four (Polished's Geodude).
  RIVAL1_2_ = {
    hard("GEODUDE", "BERRY", { "ROCK_THROW", "ROLLOUT", "DEFENSE_CURL", "MUD_SLAP" }),
    mon("MAGNEMITE", "BERRY", { "THUNDERSHOCK", "SWIFT", "SUPERSONIC", "TACKLE" }),
    mon("SNEASEL", "BERRY", { "SCRATCH", "QUICK_ATTACK", "BITE", "LEER" }),
  },
  -- The rival in the Burned Tower (18): Haunter, Magnemite, Zubat, his
  -- starter.  Power up to 80.  HARD: six (Polished's Drowzee and Sneasel).
  RIVAL1_3_ = {
    hard("DROWZEE", "TWISTEDSPOON", { "CONFUSION", "FIRE_PUNCH", "ICE_PUNCH", "LIGHT_SCREEN" }),
    hard("SNEASEL", "BERRY", { "BITE", "QUICK_ATTACK", "SCREECH", "DIG" }),
  },
  -- The rival in the Goldenrod Underground (28): Golbat, Magnemite, Haunter, Sneasel, his starter.
  RIVAL1_4_ = {
    hard("KADABRA", "TWISTEDSPOON", { "PSYCHIC_M", "FIRE_PUNCH", "ICE_PUNCH", "RECOVER" }),
  },
}
