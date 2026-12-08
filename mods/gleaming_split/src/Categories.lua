-- Which moves are physical, special or status, by the move itself (the rule
-- of the fourth generation on), for Pokemon Crystal's 251 moves.
--
-- Written by hand, from what the later games say about each move; nothing
-- here is read from a ROM.  Crystal itself decides by the move's TYPE (the
-- engine's type_chart.lua gives each type a category), so only the moves
-- where the two rules disagree are listed in DIFFERENT, with the move's
-- Crystal type next to it: a test fails on an entry that agrees with its
-- type.  Every other damaging move keeps the category its type gives.
-- STATUS lists the moves that deal no damage by themselves.
--
-- Move ids are the engine's (gen1recomp's Crystal manifest, `moveOrder`).
local Categories = {}

-- Crystal's rule: the type's category.  The engine's own type_chart.lua is
-- read first when the caller has it (a mod may add a type); this list is
-- the fallback and what the tests check the table against.
Categories.TYPE = {
  NORMAL = "physical", FIGHTING = "physical", FLYING = "physical",
  POISON = "physical", GROUND = "physical", ROCK = "physical",
  BIRD = "physical", BUG = "physical", GHOST = "physical", STEEL = "physical",
  CURSE_TYPE = "physical",
  FIRE = "special", WATER = "special", GRASS = "special",
  ELECTRIC = "special", PSYCHIC_TYPE = "special", ICE = "special",
  DRAGON = "special", DARK = "special",
}

-- The damaging moves whose own category is not their type's.
-- id = { category, Crystal type }
Categories.DIFFERENT = {
  -- Physical types, special moves.
  RAZOR_WIND = { "special", "NORMAL" },
  SONICBOOM = { "special", "NORMAL" },
  HYPER_BEAM = { "special", "NORMAL" },
  SWIFT = { "special", "NORMAL" },
  TRI_ATTACK = { "special", "NORMAL" },
  SNORE = { "special", "NORMAL" },
  HIDDEN_POWER = { "special", "NORMAL" },
  GUST = { "special", "FLYING" },
  AEROBLAST = { "special", "FLYING" },
  ACID = { "special", "POISON" },
  SMOG = { "special", "POISON" },
  SLUDGE = { "special", "POISON" },
  SLUDGE_BOMB = { "special", "POISON" },
  MUD_SLAP = { "special", "GROUND" },
  ANCIENTPOWER = { "special", "ROCK" },
  NIGHT_SHADE = { "special", "GHOST" },
  SHADOW_BALL = { "special", "GHOST" },
  -- Special types, physical moves.
  FIRE_PUNCH = { "physical", "FIRE" },
  FLAME_WHEEL = { "physical", "FIRE" },
  SACRED_FIRE = { "physical", "FIRE" },
  WATERFALL = { "physical", "WATER" },
  CLAMP = { "physical", "WATER" },
  CRABHAMMER = { "physical", "WATER" },
  VINE_WHIP = { "physical", "GRASS" },
  RAZOR_LEAF = { "physical", "GRASS" },
  THUNDERPUNCH = { "physical", "ELECTRIC" },
  SPARK = { "physical", "ELECTRIC" },
  ICE_PUNCH = { "physical", "ICE" },
  OUTRAGE = { "physical", "DRAGON" },
  BITE = { "physical", "DARK" },
  THIEF = { "physical", "DARK" },
  FAINT_ATTACK = { "physical", "DARK" },
  PURSUIT = { "physical", "DARK" },
  CRUNCH = { "physical", "DARK" },
  BEAT_UP = { "physical", "DARK" },
}

-- The moves that deal no damage by themselves.
Categories.STATUS = {}
for id in ([[
  SWORDS_DANCE WHIRLWIND SAND_ATTACK TAIL_WHIP LEER GROWL ROAR SING
  SUPERSONIC DISABLE MIST LEECH_SEED GROWTH POISONPOWDER STUN_SPORE
  SLEEP_POWDER STRING_SHOT THUNDER_WAVE TOXIC HYPNOSIS MEDITATE AGILITY
  TELEPORT MIMIC SCREECH DOUBLE_TEAM RECOVER HARDEN MINIMIZE SMOKESCREEN
  CONFUSE_RAY WITHDRAW DEFENSE_CURL BARRIER LIGHT_SCREEN HAZE REFLECT
  FOCUS_ENERGY METRONOME MIRROR_MOVE AMNESIA KINESIS SOFTBOILED GLARE
  POISON_GAS LOVELY_KISS TRANSFORM SPORE FLASH SPLASH ACID_ARMOR REST
  SHARPEN CONVERSION SUBSTITUTE SKETCH SPIDER_WEB MIND_READER NIGHTMARE
  CURSE CONVERSION2 COTTON_SPORE SPITE PROTECT SCARY_FACE SWEET_KISS
  BELLY_DRUM SPIKES FORESIGHT DESTINY_BOND PERISH_SONG DETECT LOCK_ON
  SANDSTORM ENDURE CHARM SWAGGER MILK_DRINK MEAN_LOOK ATTRACT SLEEP_TALK
  HEAL_BELL SAFEGUARD PAIN_SPLIT BATON_PASS ENCORE SWEET_SCENT MORNING_SUN
  SYNTHESIS MOONLIGHT RAIN_DANCE SUNNY_DAY PSYCH_UP
]]):gmatch("%S+") do
  Categories.STATUS[id] = true
end

local VALID = { physical = true, special = true, status = true }
-- Categories other mods gave their own moves (Categories.register).
local registered = {}

-- A move's category: "physical", "special" or "status".  `moveType` is the
-- move's type as the engine names it; `types` is the engine's
-- type_chart.lua `types` table, when the caller has it.  Returns nil for a
-- move this table cannot place (an unknown type), so the caller keeps the
-- engine's own answer.
function Categories.of(moveId, moveType, types)
  if registered[moveId] then return registered[moveId] end
  if Categories.STATUS[moveId] then return "status" end
  local diff = Categories.DIFFERENT[moveId]
  if diff then return diff[1] end
  local record = types and moveType and types[moveType]
  if record and record.category then return record.category end
  return moveType and Categories.TYPE[moveType] or nil
end

-- The category the move's type gives (Crystal's own rule).
function Categories.byType(moveType, types)
  local record = types and moveType and types[moveType]
  if record and record.category then return record.category end
  return moveType and Categories.TYPE[moveType] or nil
end

-- A mod that adds a move, or wants another category for one, names it here.
function Categories.register(moveId, category)
  assert(type(moveId) == "string", "move id must be a string")
  assert(VALID[category], "category must be physical, special or status")
  registered[moveId] = category
end

function Categories.unregister(moveId)
  registered[moveId] = nil
end

return Categories
