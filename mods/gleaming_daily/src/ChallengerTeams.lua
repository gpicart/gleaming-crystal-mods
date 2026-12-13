-- The Champion's challengers, written by hand with Crystal's 251
-- (docs/dev/events-plan.md, gleaming_daily PR 6).
--
-- Twenty-four teams of six in four tiers by the player's streak of
-- defenses: 0-4 fully evolved Pokemon, 5-9 stronger ones, 10-19 with a
-- pseudo-legendary (Dragonite or Tyranitar), from 20 with a legendary (the
-- birds, the beasts, Mewtwo; never Ho-Oh or Lugia).  A Pokemon has one set
-- wherever it appears (SETS): its ability slot with Gleaming Abilities
-- (1, 2 or 3), its held item and its four moves.  Every move is one Crystal
-- lets that species have at level 70, the lowest a challenger fights at
-- (tests/drivers/challenger.lua checks them with Gleaming Difficulty's
-- Legal); the rules of Gleaming Difficulty's boss teams: one sleeper a team,
-- no luck items, no Return, Frustration, Hidden Power or Mean Look.
local C = {}

C.LEVEL = 70
C.TIERS = { 0, 5, 10, 20 }

local function s(slot, item, moves) return { slot = slot, item = item, moves = moves } end

C.SETS = {
  AERODACTYL = s(1, "HARD_STONE", { "ANCIENTPOWER", "EARTHQUAKE", "BITE", "WING_ATTACK" }),
  ALAKAZAM = s(1, "TWISTEDSPOON", { "PSYCHIC_M", "FIRE_PUNCH", "ICE_PUNCH", "RECOVER" }),
  AMPHAROS = s(1, "MAGNET", { "THUNDERBOLT", "FIRE_PUNCH", "THUNDER_WAVE", "IRON_TAIL" }),
  ARCANINE = s(1, "CHARCOAL", { "FLAMETHROWER", "EXTREMESPEED", "IRON_TAIL", "DIG" }),
  ARTICUNO = s(1, "NEVERMELTICE", { "ICE_BEAM", "AGILITY", "REFLECT", "MIST" }),
  BLISSEY = s(1, "LEFTOVERS", { "SOFTBOILED", "ICE_BEAM", "THUNDERBOLT", "TOXIC" }),
  CLOYSTER = s(2, "NEVERMELTICE", { "SURF", "ICE_BEAM", "SPIKE_CANNON", "SPIKES" }),
  CROBAT = s(1, "POISON_BARB", { "WING_ATTACK", "CONFUSE_RAY", "TOXIC", "STEEL_WING" }),
  DODRIO = s(2, "SHARP_BEAK", { "DRILL_PECK", "TRI_ATTACK", "AGILITY", "PURSUIT" }),
  DRAGONITE = s(1, "DRAGON_FANG", { "OUTRAGE", "THUNDERBOLT", "FIRE_BLAST", "ICE_BEAM" }),
  ESPEON = s(1, "LEFTOVERS", { "PSYCHIC_M", "BITE", "MORNING_SUN", "SHADOW_BALL" }),
  EXEGGUTOR = s(1, "MIRACLE_SEED", { "PSYCHIC_M", "GIGA_DRAIN", "STUN_SPORE", "EGG_BOMB" }),
  FEAROW = s(1, "MIRACLEBERRY", { "DRILL_PECK", "PURSUIT", "STEEL_WING", "MUD_SLAP" }),
  GIRAFARIG = s(1, "TWISTEDSPOON", { "PSYCHIC_M", "SHADOW_BALL", "AGILITY", "BATON_PASS" }),
  GOLEM = s(2, "HARD_STONE", { "EARTHQUAKE", "EXPLOSION", "FIRE_PUNCH", "ROLLOUT" }),
  GRANBULL = s(1, "PINK_BOW", { "BITE", "FIRE_PUNCH", "THUNDERPUNCH", "HEADBUTT" }),
  GYARADOS = s(1, "LEFTOVERS", { "HYDRO_PUMP", "THUNDER", "ICE_BEAM", "DRAGON_RAGE" }),
  HERACROSS = s(2, "MIRACLEBERRY", { "MEGAHORN", "EARTHQUAKE", "COUNTER", "ROCK_SMASH" }),
  HITMONCHAN = s(1, "BLACKBELT_I", { "MACH_PUNCH", "FIRE_PUNCH", "ICE_PUNCH", "THUNDERPUNCH" }),
  HITMONLEE = s(2, "BLACKBELT_I", { "HI_JUMP_KICK", "MEGA_KICK", "ROLLING_KICK", "MEDITATE" }),
  HITMONTOP = s(1, "LEFTOVERS", { "TRIPLE_KICK", "ROLLING_KICK", "DIG", "QUICK_ATTACK" }),
  HOUNDOOM = s(2, "BLACKGLASSES", { "FLAMETHROWER", "CRUNCH", "SHADOW_BALL", "ROAR" }),
  HYPNO = s(1, "MIRACLEBERRY", { "HYPNOSIS", "PSYCHIC_M", "DREAM_EATER", "FIRE_PUNCH" }),
  JOLTEON = s(1, "MAGNET", { "THUNDERBOLT", "PIN_MISSILE", "DOUBLE_KICK", "AGILITY" }),
  JUMPLUFF = s(1, "MIRACLE_SEED", { "SLEEP_POWDER", "LEECH_SEED", "GIGA_DRAIN", "DOUBLE_TEAM" }),
  JYNX = s(3, "NEVERMELTICE", { "ICE_BEAM", "PSYCHIC_M", "LOVELY_KISS", "DREAM_EATER" }),
  KANGASKHAN = s(2, "LEFTOVERS", { "DIZZY_PUNCH", "EARTHQUAKE", "BITE", "ICE_PUNCH" }),
  KINGDRA = s(1, "DRAGON_FANG", { "SURF", "ICE_BEAM", "DRAGONBREATH", "AGILITY" }),
  LAPRAS = s(1, "LEFTOVERS", { "SURF", "ICE_BEAM", "THUNDERBOLT", "CONFUSE_RAY" }),
  MACHAMP = s(2, "BLACKBELT_I", { "CROSS_CHOP", "EARTHQUAKE", "FIRE_PUNCH", "ICE_PUNCH" }),
  MEWTWO = s(1, "TWISTEDSPOON", { "PSYCHIC_M", "ICE_BEAM", "THUNDERBOLT", "SHADOW_BALL" }),
  MOLTRES = s(1, "CHARCOAL", { "FLAMETHROWER", "STEEL_WING", "AGILITY", "WING_ATTACK" }),
  MR__MIME = s(2, "GOLD_BERRY", { "PSYCHIC_M", "THUNDERBOLT", "LIGHT_SCREEN", "REFLECT" }),
  NIDOKING = s(1, "SOFT_SAND", { "EARTHQUAKE", "ICE_BEAM", "THUNDERBOLT", "FIRE_BLAST" }),
  NIDOQUEEN = s(1, "SOFT_SAND", { "EARTHQUAKE", "ICE_BEAM", "THUNDERBOLT", "BODY_SLAM" }),
  NINETALES = s(3, "CHARCOAL", { "FLAMETHROWER", "CONFUSE_RAY", "IRON_TAIL", "QUICK_ATTACK" }),
  NOCTOWL = s(1, "LEFTOVERS", { "HYPNOSIS", "CONFUSION", "DREAM_EATER", "STEEL_WING" }),
  PERSIAN = s(2, "MIRACLEBERRY", { "SLASH", "FAINT_ATTACK", "SHADOW_BALL", "ICY_WIND" }),
  PIDGEOT = s(1, "SHARP_BEAK", { "WING_ATTACK", "QUICK_ATTACK", "STEEL_WING", "MUD_SLAP" }),
  POLIWRATH = s(1, "GOLD_BERRY", { "SURF", "ICE_BEAM", "SUBMISSION", "HYPNOSIS" }),
  PORYGON2 = s(2, "LEFTOVERS", { "TRI_ATTACK", "ICE_BEAM", "THUNDERBOLT", "RECOVER" }),
  PRIMEAPE = s(3, "MIRACLEBERRY", { "CROSS_CHOP", "THUNDERPUNCH", "ICE_PUNCH", "DIG" }),
  QUAGSIRE = s(2, "SOFT_SAND", { "SURF", "EARTHQUAKE", "AMNESIA", "RAIN_DANCE" }),
  RAIKOU = s(1, "MAGNET", { "THUNDERBOLT", "CRUNCH", "REFLECT", "QUICK_ATTACK" }),
  RHYDON = s(2, "HARD_STONE", { "EARTHQUAKE", "THUNDERBOLT", "IRON_TAIL", "FIRE_BLAST" }),
  SCIZOR = s(2, "METAL_COAT", { "METAL_CLAW", "SLASH", "WING_ATTACK", "AGILITY" }),
  SKARMORY = s(1, "METAL_COAT", { "STEEL_WING", "SWIFT", "AGILITY", "FURY_ATTACK" }),
  SLOWBRO = s(3, "LEFTOVERS", { "SURF", "PSYCHIC_M", "AMNESIA", "ICE_BEAM" }),
  SLOWKING = s(3, "LEFTOVERS", { "SURF", "PSYCHIC_M", "ICE_BEAM", "AMNESIA" }),
  SNORLAX = s(2, "LEFTOVERS", { "BODY_SLAM", "EARTHQUAKE", "REST", "SLEEP_TALK" }),
  STARMIE = s(2, "MYSTIC_WATER", { "SURF", "PSYCHIC_M", "RECOVER", "THUNDERBOLT" }),
  STEELIX = s(1, "METAL_COAT", { "EARTHQUAKE", "IRON_TAIL", "CRUNCH", "ROAR" }),
  SUICUNE = s(1, "MYSTIC_WATER", { "SURF", "ICE_BEAM", "MIRROR_COAT", "ROAR" }),
  TAUROS = s(1, "PINK_BOW", { "TAKE_DOWN", "EARTHQUAKE", "IRON_TAIL", "HEADBUTT" }),
  TYRANITAR = s(1, "HARD_STONE", { "CRUNCH", "ROCK_SLIDE", "EARTHQUAKE", "FIRE_BLAST" }),
  VAPOREON = s(1, "MYSTIC_WATER", { "SURF", "ICE_BEAM", "ACID_ARMOR", "BITE" }),
  VENUSAUR = s(3, "MIRACLE_SEED", { "RAZOR_LEAF", "SLEEP_POWDER", "SYNTHESIS", "LEECH_SEED" }),
  VILEPLUME = s(1, "MIRACLEBERRY", { "GIGA_DRAIN", "SLUDGE_BOMB", "STUN_SPORE", "MOONLIGHT" }),
  XATU = s(2, "SHARP_BEAK", { "PSYCHIC_M", "NIGHT_SHADE", "FUTURE_SIGHT", "CONFUSE_RAY" }),
  ZAPDOS = s(1, "MAGNET", { "THUNDERBOLT", "DRILL_PECK", "THUNDER_WAVE", "LIGHT_SCREEN" }),
}

-- { class, the six } by tier; the class is one of src/WandererTeams.lua's.
C.TEAMS = {
  {
    { "COOLTRAINERM", { "ARCANINE", "GYARADOS", "AMPHAROS", "HERACROSS", "SNORLAX", "STARMIE" } },
    { "COOLTRAINERF", { "JUMPLUFF", "LAPRAS", "NIDOQUEEN", "GIRAFARIG", "VAPOREON", "VILEPLUME" } },
    { "BLACKBELT_T", { "MACHAMP", "HITMONTOP", "POLIWRATH", "HITMONLEE", "GOLEM", "PRIMEAPE" } },
    { "PSYCHIC_T", { "ALAKAZAM", "XATU", "ESPEON", "HYPNO", "SLOWBRO", "MR__MIME" } },
    { "BIRD_KEEPER", { "PIDGEOT", "FEAROW", "NOCTOWL", "DODRIO", "SKARMORY", "CROBAT" } },
    { "GENTLEMAN", { "ARCANINE", "HOUNDOOM", "GRANBULL", "PERSIAN", "KINGDRA", "TAUROS" } },
  },
  {
    { "COOLTRAINERM", { "SCIZOR", "RHYDON", "JOLTEON", "SNORLAX", "CLOYSTER", "EXEGGUTOR" } },
    { "COOLTRAINERF", { "BLISSEY", "QUAGSIRE", "AERODACTYL", "VENUSAUR", "LAPRAS", "ESPEON" } },
    { "BLACKBELT_T", { "HERACROSS", "MACHAMP", "HITMONCHAN", "KANGASKHAN", "STEELIX", "POLIWRATH" } },
    { "PSYCHIC_T", { "ALAKAZAM", "STARMIE", "SLOWKING", "JYNX", "GIRAFARIG", "EXEGGUTOR" } },
    { "BIRD_KEEPER", { "CROBAT", "SKARMORY", "AERODACTYL", "XATU", "DODRIO", "PIDGEOT" } },
    { "GENTLEMAN", { "ARCANINE", "NINETALES", "HOUNDOOM", "TAUROS", "KANGASKHAN", "PORYGON2" } },
  },
  {
    { "COOLTRAINERM", { "DRAGONITE", "SCIZOR", "SNORLAX", "STARMIE", "ARCANINE", "EXEGGUTOR" } },
    { "COOLTRAINERF", { "TYRANITAR", "GYARADOS", "JOLTEON", "ESPEON", "HERACROSS", "VENUSAUR" } },
    { "BLACKBELT_T", { "DRAGONITE", "LAPRAS", "MACHAMP", "ALAKAZAM", "RHYDON", "CROBAT" } },
    { "BEAUTY", { "TYRANITAR", "BLISSEY", "SKARMORY", "VAPOREON", "AMPHAROS", "HOUNDOOM" } },
    { "SAGE", { "TYRANITAR", "SCIZOR", "NIDOKING", "STARMIE", "JYNX", "CLOYSTER" } },
    { "HIKER", { "DRAGONITE", "HITMONTOP", "KANGASKHAN", "SLOWKING", "NINETALES", "AERODACTYL" } },
  },
  {
    { "PSYCHIC_T", { "MEWTWO", "DRAGONITE", "SNORLAX", "SCIZOR", "STARMIE", "HERACROSS" } },
    { "BIRD_KEEPER", { "ZAPDOS", "TYRANITAR", "GYARADOS", "ALAKAZAM", "MACHAMP", "BLISSEY" } },
    { "GENTLEMAN", { "MOLTRES", "DRAGONITE", "VAPOREON", "EXEGGUTOR", "RHYDON", "CROBAT" } },
    { "COOLTRAINERF", { "ARTICUNO", "TYRANITAR", "ARCANINE", "JOLTEON", "STEELIX", "ESPEON" } },
    { "BEAUTY", { "SUICUNE", "DRAGONITE", "HERACROSS", "AMPHAROS", "HOUNDOOM", "SKARMORY" } },
    { "COOLTRAINERM", { "RAIKOU", "TYRANITAR", "LAPRAS", "SCIZOR", "NIDOKING", "MR__MIME" } },
  },
}

-- The tier (1-4) for a streak of defenses.
function C.tier(streak)
  streak = tonumber(streak) or 0
  for t = #C.TIERS, 1, -1 do
    if streak >= C.TIERS[t] then return t end
  end
  return 1
end

-- A team's rows: { { species, slot, item, moves } }.
function C.rows(team)
  local out = {}
  for i, species in ipairs(team[2]) do
    local set = C.SETS[species]
    out[i] = { species = species, slot = set.slot, item = set.item, moves = set.moves }
  end
  return out
end

return C
