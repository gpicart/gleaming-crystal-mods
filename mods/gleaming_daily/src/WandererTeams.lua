-- The wandering trainers' teams, written by hand with Crystal's 251
-- (docs/dev/events-plan.md, gleaming_daily PR 5).
--
-- Ten classes, each with six Pokemon that join by the player's badges:
-- three with two or three badges (tier 1), four with four or five (tier 2),
-- five with six or seven (tier 3), six from eight on (tier 4).  So forty
-- teams.  A member:
--
--   forms   its species in each tier (nil before it joins); a level-up
--           evolution its battle level reaches is taken on top
--           (Alpha.grow), so a tier's form is the one its lowest level allows
--   slot    its ability with Gleaming Abilities: 1, 2 or 3 (hidden)
--   item    its held item on HARD and ULTRA
--   early   its moves on HARD and ULTRA in tiers 1 and 2
--   late    its moves on HARD and ULTRA in tiers 3 and 4
--
-- On NORMAL a member has Crystal's level-up moves and no item.  Every
-- written move is one Crystal lets that species have at the tier's lowest
-- level (tests/drivers/wanderer.lua checks them with Gleaming Difficulty's
-- Legal); the rules of Gleaming Difficulty's boss teams: one sleeper a
-- team, no luck items, no Return, Frustration, Hidden Power or Mean Look.
local function m(forms, slot, item, early, late)
  return { forms = forms, slot = slot, item = item, early = early, late = late }
end

local T = {}

-- The lowest level of each tier (the rule in src/Wanderer.lua: the
-- strongest leader beaten's ace + 2): Bugsy's 16 + 2, Morty's 25 + 2,
-- Pryce's 31 + 2, Clair's 40 + 2.
T.TIER_LEVEL = { 18, 27, 33, 42 }

T.CLASSES = {
  {
    class = "COOLTRAINERM", sprite = "SPRITE_COOLTRAINER_M", gender = "m",
    members = {
      m({ "GROWLITHE", "ARCANINE", "ARCANINE", "ARCANINE" }, 1, "CHARCOAL",
        { "EMBER", "BITE", "ROAR", "DIG" }, { "FLAMETHROWER", "BITE", "IRON_TAIL", "DIG" }),
      m({ "FLAAFFY", "FLAAFFY", "AMPHAROS", "AMPHAROS" }, 1, "MAGNET",
        { "THUNDERSHOCK", "THUNDER_WAVE", "HEADBUTT", "FIRE_PUNCH" },
        { "THUNDERBOLT", "THUNDERPUNCH", "FIRE_PUNCH", "THUNDER_WAVE" }),
      m({ "MARILL", "AZUMARILL", "AZUMARILL", "AZUMARILL" }, 2, "MYSTIC_WATER",
        { "WATER_GUN", "ROLLOUT", "DEFENSE_CURL", "ICY_WIND" }, { "SURF", "ICE_BEAM", "ROLLOUT", "DEFENSE_CURL" }),
      m({ nil, "HERACROSS", "HERACROSS", "HERACROSS" }, 2, "BLACKBELT_I",
        { "HORN_ATTACK", "FURY_ATTACK", "ROCK_SMASH", "EARTHQUAKE" },
        { "HORN_ATTACK", "COUNTER", "ROCK_SMASH", "EARTHQUAKE" }),
      m({ nil, nil, "GYARADOS", "GYARADOS" }, 1, "LEFTOVERS", nil, { "BITE", "SURF", "THUNDER", "DRAGON_RAGE" }),
      m({ nil, nil, nil, "RHYDON" }, 2, "HARD_STONE", nil, { "EARTHQUAKE", "STOMP", "IRON_TAIL", "SURF" }),
    },
  },
  {
    class = "COOLTRAINERF", sprite = "SPRITE_COOLTRAINER_F", gender = "f",
    members = {
      m({ "SKIPLOOM", "JUMPLUFF", "JUMPLUFF", "JUMPLUFF" }, 1, "MIRACLE_SEED",
        { "SLEEP_POWDER", "POISONPOWDER", "TACKLE", "GIGA_DRAIN" },
        { "SLEEP_POWDER", "LEECH_SEED", "GIGA_DRAIN", "DOUBLE_TEAM" }),
      m({ "STARYU", "STARMIE", "STARMIE", "STARMIE" }, 2, "MYSTIC_WATER",
        { "WATER_GUN", "RAPID_SPIN", "SWIFT", "ICY_WIND" }, { "SURF", "PSYCHIC_M", "RECOVER", "THUNDERBOLT" }),
      m({ "NIDORINA", "NIDOQUEEN", "NIDOQUEEN", "NIDOQUEEN" }, 1, "POISON_BARB",
        { "DOUBLE_KICK", "POISON_STING", "SCRATCH", "HEADBUTT" },
        { "EARTHQUAKE", "BODY_SLAM", "ICE_BEAM", "THUNDERBOLT" }),
      m({ nil, "GIRAFARIG", "GIRAFARIG", "GIRAFARIG" }, 1, "TWISTEDSPOON",
        { "CONFUSION", "STOMP", "AGILITY", "SHADOW_BALL" }, { "PSYCHIC_M", "SHADOW_BALL", "STOMP", "AGILITY" }),
      m({ nil, nil, "LAPRAS", "LAPRAS" }, 1, "NEVERMELTICE", nil, { "SURF", "ICE_BEAM", "BODY_SLAM", "CONFUSE_RAY" }),
      m({ nil, nil, nil, "EXEGGUTOR" }, 1, "MIRACLE_SEED", nil,
        { "GIGA_DRAIN", "PSYCHIC_M", "STUN_SPORE", "LEECH_SEED" }),
    },
  },
  {
    class = "BLACKBELT_T", sprite = "SPRITE_BLACK_BELT", gender = "m",
    members = {
      m({ "MACHOKE", "MACHOKE", "MACHAMP", "MACHAMP" }, 1, "BLACKBELT_I",
        { "KARATE_CHOP", "LOW_KICK", "LEER", "ROCK_SMASH" },
        { "KARATE_CHOP", "VITAL_THROW", "EARTHQUAKE", "FIRE_PUNCH" }),
      m({ "MANKEY", "PRIMEAPE", "PRIMEAPE", "PRIMEAPE" }, 3, "BERRY",
        { "KARATE_CHOP", "LOW_KICK", "ROCK_SMASH", "DIG" },
        { "KARATE_CHOP", "THUNDERPUNCH", "ICE_PUNCH", "DIG" }),
      m({ "GEODUDE", "GRAVELER", "GOLEM", "GOLEM" }, 2, "HARD_STONE",
        { "ROCK_THROW", "MAGNITUDE", "DEFENSE_CURL", "ROLLOUT" },
        { "EARTHQUAKE", "ROCK_THROW", "ROLLOUT", "FIRE_PUNCH" }),
      m({ nil, "HITMONLEE", "HITMONLEE", "HITMONLEE" }, 1, "BLACKBELT_I",
        { "HI_JUMP_KICK", "ROLLING_KICK", "MEDITATE", "ROCK_SMASH" },
        { "HI_JUMP_KICK", "ROLLING_KICK", "MEDITATE", "ROCK_SMASH" }),
      m({ nil, nil, "HITMONCHAN", "HITMONCHAN" }, 2, "BLACKBELT_I", nil,
        { "MACH_PUNCH", "FIRE_PUNCH", "ICE_PUNCH", "THUNDERPUNCH" }),
      m({ nil, nil, nil, "POLIWRATH" }, 1, "MYSTIC_WATER", nil, { "SURF", "ICE_BEAM", "BODY_SLAM", "HYPNOSIS" }),
    },
  },
  {
    class = "PSYCHIC_T", sprite = "SPRITE_YOUNGSTER", gender = "m",
    members = {
      m({ "KADABRA", "KADABRA", "ALAKAZAM", "ALAKAZAM" }, 1, "TWISTEDSPOON",
        { "CONFUSION", "DISABLE", "FIRE_PUNCH", "ICE_PUNCH" }, { "PSYCHIC_M", "FIRE_PUNCH", "ICE_PUNCH", "RECOVER" }),
      m({ "NATU", "XATU", "XATU", "XATU" }, 2, "SHARP_BEAK",
        { "PECK", "NIGHT_SHADE", "SWIFT", "STEEL_WING" }, { "PSYCHIC_M", "NIGHT_SHADE", "STEEL_WING", "FUTURE_SIGHT" }),
      m({ "DROWZEE", "HYPNO", "HYPNO", "HYPNO" }, 1, "BERRY",
        { "HYPNOSIS", "CONFUSION", "HEADBUTT", "DISABLE" }, { "HYPNOSIS", "PSYCHIC_M", "DREAM_EATER", "HEADBUTT" }),
      m({ nil, "ESPEON", "ESPEON", "ESPEON" }, 1, "TWISTEDSPOON",
        { "CONFUSION", "QUICK_ATTACK", "SAND_ATTACK", "SWIFT" },
          { "PSYCHIC_M", "BITE", "QUICK_ATTACK", "SHADOW_BALL" }),
      m({ nil, nil, "MR__MIME", "MR__MIME" }, 1, "LEFTOVERS", nil,
        { "PSYCHIC_M", "THUNDERBOLT", "LIGHT_SCREEN", "REFLECT" }),
      m({ nil, nil, nil, "SLOWBRO" }, 3, "LEFTOVERS", nil, { "SURF", "PSYCHIC_M", "ICE_BEAM", "DISABLE" }),
    },
  },
  {
    class = "BIRD_KEEPER", sprite = "SPRITE_YOUNGSTER", gender = "m",
    members = {
      m({ "PIDGEOTTO", "PIDGEOTTO", "PIDGEOTTO", "PIDGEOT" }, 1, "SHARP_BEAK",
        { "GUST", "QUICK_ATTACK", "MUD_SLAP", "SWIFT" }, { "WING_ATTACK", "QUICK_ATTACK", "STEEL_WING", "MUD_SLAP" }),
      m({ "SPEAROW", "FEAROW", "FEAROW", "FEAROW" }, 1, "BERRY",
        { "PECK", "FURY_ATTACK", "LEER", "MUD_SLAP" }, { "FURY_ATTACK", "PURSUIT", "STEEL_WING", "MUD_SLAP" }),
      m({ "HOOTHOOT", "NOCTOWL", "NOCTOWL", "NOCTOWL" }, 1, "BERRY",
        { "HYPNOSIS", "PECK", "MUD_SLAP", "SWIFT" }, { "HYPNOSIS", "STEEL_WING", "TAKE_DOWN", "MUD_SLAP" }),
      m({ nil, "MURKROW", "MURKROW", "MURKROW" }, 1, "BLACKGLASSES",
        { "PECK", "PURSUIT", "NIGHT_SHADE", "STEEL_WING" },
        { "FAINT_ATTACK", "STEEL_WING", "PURSUIT", "NIGHT_SHADE" }),
      m({ nil, nil, "DODRIO", "DODRIO" }, 2, "SHARP_BEAK", nil,
        { "DRILL_PECK", "TRI_ATTACK", "PURSUIT", "FURY_ATTACK" }),
      m({ nil, nil, nil, "SKARMORY" }, 1, "METAL_COAT", nil, { "STEEL_WING", "SWIFT", "AGILITY", "SAND_ATTACK" }),
    },
  },
  {
    class = "GENTLEMAN", sprite = "SPRITE_GENTLEMAN", gender = "m",
    members = {
      m({ "PONYTA", "PONYTA", "PONYTA", "RAPIDASH" }, 2, "CHARCOAL",
        { "EMBER", "TACKLE", "HEADBUTT", "IRON_TAIL" }, { "FLAMETHROWER", "STOMP", "IRON_TAIL", "HEADBUTT" }),
      m({ "SNUBBULL", "GRANBULL", "GRANBULL", "GRANBULL" }, 1, "PINK_BOW",
        { "BITE", "SCARY_FACE", "HEADBUTT", "FIRE_PUNCH" }, { "BITE", "FIRE_PUNCH", "THUNDERPUNCH", "ICE_PUNCH" }),
      m({ "FURRET", "FURRET", "FURRET", "FURRET" }, 2, "BERRY",
        { "QUICK_ATTACK", "FURY_SWIPES", "DIG", "ICE_PUNCH" },
        { "QUICK_ATTACK", "FURY_SWIPES", "ICE_PUNCH", "THUNDERPUNCH" }),
      m({ nil, "HOUNDOOM", "HOUNDOOM", "HOUNDOOM" }, 2, "BLACKGLASSES",
        { "EMBER", "BITE", "ROAR", "SMOG" }, { "FLAMETHROWER", "BITE", "SHADOW_BALL", "ROAR" }),
      m({ nil, nil, "PERSIAN", "PERSIAN" }, 1, "BERRY", nil, { "FAINT_ATTACK", "BITE", "SHADOW_BALL", "ICY_WIND" }),
      m({ nil, nil, nil, "ARCANINE" }, 1, "CHARCOAL", nil, { "FLAMETHROWER", "BITE", "IRON_TAIL", "DIG" }),
    },
  },
  {
    class = "SAGE", sprite = "SPRITE_SAGE", gender = "m",
    members = {
      m({ "BELLSPROUT", "WEEPINBELL", "VICTREEBEL", "VICTREEBEL" }, 1, "MIRACLE_SEED",
        { "VINE_WHIP", "SLEEP_POWDER", "POISONPOWDER", "GIGA_DRAIN" },
        { "RAZOR_LEAF", "SLUDGE_BOMB", "SLEEP_POWDER", "STUN_SPORE" }),
      m({ "GASTLY", "HAUNTER", "GENGAR", "GENGAR" }, 1, "SPELL_TAG",
        { "SHADOW_BALL", "LICK", "SPITE", "CURSE" }, { "SHADOW_BALL", "THUNDERBOLT", "ICE_PUNCH", "FIRE_PUNCH" }),
      m({ "ODDISH", "GLOOM", "VILEPLUME", "VILEPLUME" }, 1, "BERRY",
        { "ABSORB", "STUN_SPORE", "POISONPOWDER", "GIGA_DRAIN" },
        { "GIGA_DRAIN", "SLUDGE_BOMB", "STUN_SPORE", "MOONLIGHT" }),
      m({ nil, "MISDREAVUS", "MISDREAVUS", "MISDREAVUS" }, 1, "SPELL_TAG",
        { "PSYBEAM", "CONFUSE_RAY", "SPITE", "SHADOW_BALL" }, { "PSYBEAM", "SHADOW_BALL", "CONFUSE_RAY", "THUNDER" }),
      m({ nil, nil, "SUDOWOODO", "SUDOWOODO" }, 2, "HARD_STONE", nil,
        { "ROCK_SLIDE", "EARTHQUAKE", "ROCK_THROW", "THUNDERPUNCH" }),
      m({ nil, nil, nil, "JYNX" }, 1, "NEVERMELTICE", nil, { "ICE_BEAM", "PSYCHIC_M", "DOUBLESLAP", "LICK" }),
    },
  },
  {
    class = "HIKER", sprite = "SPRITE_POKEFAN_M", gender = "m",
    members = {
      m({ "ONIX", "ONIX", "ONIX", "STEELIX" }, 2, "HARD_STONE",
        { "ROCK_THROW", "BIND", "DIG", "SCREECH" }, { "ROCK_THROW", "EARTHQUAKE", "IRON_TAIL", "DIG" }),
      m({ "LARVITAR", "LARVITAR", "PUPITAR", "PUPITAR" }, 1, "SOFT_SAND",
        { "BITE", "SCREECH", "DIG", "SANDSTORM" }, { "ROCK_SLIDE", "BITE", "EARTHQUAKE", "DIG" }),
      m({ "PHANPY", "DONPHAN", "DONPHAN", "DONPHAN" }, 1, "SOFT_SAND",
        { "ROLLOUT", "DEFENSE_CURL", "ROCK_SMASH", "EARTHQUAKE" },
          { "EARTHQUAKE", "ROLLOUT", "DEFENSE_CURL", "ROCK_SMASH" }),
      m({ nil, "RHYHORN", "RHYHORN", "RHYHORN" }, 2, "HARD_STONE",
        { "HORN_ATTACK", "STOMP", "FURY_ATTACK", "ROCK_SMASH" }, { "EARTHQUAKE", "STOMP", "HORN_ATTACK", "IRON_TAIL" }),
      m({ nil, nil, "SANDSLASH", "SANDSLASH" }, 1, "SOFT_SAND", nil, { "EARTHQUAKE", "SLASH", "SWIFT", "ROCK_SMASH" }),
      m({ nil, nil, nil, "URSARING" }, 1, "LEFTOVERS", nil,
        { "FAINT_ATTACK", "FURY_SWIPES", "EARTHQUAKE", "ROCK_SMASH" }),
    },
  },
  {
    class = "BEAUTY", sprite = "SPRITE_BEAUTY", gender = "f",
    members = {
      m({ "VULPIX", "NINETALES", "NINETALES", "NINETALES" }, 1, "CHARCOAL",
        { "EMBER", "QUICK_ATTACK", "ROAR", "DIG" }, { "FLAMETHROWER", "CONFUSE_RAY", "QUICK_ATTACK", "IRON_TAIL" }),
      m({ "CLEFAIRY", "CLEFABLE", "CLEFABLE", "CLEFABLE" }, 1, "PINK_BOW",
        { "DOUBLESLAP", "SING", "ENCORE", "FIRE_PUNCH" }, { "ICE_BEAM", "THUNDERBOLT", "SING", "FIRE_PUNCH" }),
      m({ "SEEL", "SEEL", "SEEL", "DEWGONG" }, 1, "NEVERMELTICE",
        { "HEADBUTT", "ICY_WIND", "SURF", "REST" }, { "SURF", "ICE_BEAM", "AURORA_BEAM", "HEADBUTT" }),
      m({ nil, "SMOOCHUM", "JYNX", "JYNX" }, 1, "TWISTEDSPOON",
        { "POWDER_SNOW", "CONFUSION", "ICE_PUNCH", "LICK" }, { "ICE_BEAM", "PSYCHIC_M", "ICE_PUNCH", "LICK" }),
      m({ nil, nil, "MILTANK", "MILTANK" }, 1, "LEFTOVERS", nil, { "STOMP", "MILK_DRINK", "ROLLOUT", "EARTHQUAKE" }),
      m({ nil, nil, nil, "BELLOSSOM" }, 1, "MIRACLE_SEED", nil,
        { "GIGA_DRAIN", "SLUDGE_BOMB", "MOONLIGHT", "STUN_SPORE" }),
    },
  },
  {
    class = "POKEFANF", sprite = "SPRITE_POKEFAN_F", gender = "f",
    members = {
      m({ "TEDDIURSA", "TEDDIURSA", "URSARING", "URSARING" }, 1, "BERRY",
        { "FURY_SWIPES", "LICK", "SCRATCH", "DIG" }, { "FAINT_ATTACK", "FURY_SWIPES", "EARTHQUAKE", "ROCK_SMASH" }),
      m({ "PIKACHU", "PIKACHU", "RAICHU", "RAICHU" }, 1, "MAGNET",
        { "THUNDERSHOCK", "QUICK_ATTACK", "THUNDER_WAVE", "IRON_TAIL" },
        { "THUNDERBOLT", "QUICK_ATTACK", "THUNDER_WAVE", "IRON_TAIL" }),
      m({ "JIGGLYPUFF", "WIGGLYTUFF", "WIGGLYTUFF", "WIGGLYTUFF" }, 1, "PINK_BOW",
        { "SING", "POUND", "FIRE_PUNCH", "ICE_PUNCH" }, { "SING", "DOUBLESLAP", "FIRE_PUNCH", "THUNDERBOLT" }),
      m({ nil, "DUNSPARCE", "DUNSPARCE", "DUNSPARCE" }, 1, "BERRY",
        { "ROLLOUT", "PURSUIT", "HEADBUTT", "DIG" }, { "HEADBUTT", "PURSUIT", "THUNDER", "DIG" }),
      m({ nil, nil, "CHANSEY", "CHANSEY" }, 1, "LEFTOVERS", nil, { "SOFTBOILED", "ICE_BEAM", "THUNDERBOLT", "TOXIC" }),
      m({ nil, nil, nil, "TOGETIC" }, 1, "BERRY", nil, { "PSYCHIC_M", "FLAMETHROWER", "STEEL_WING", "ENCORE" }),
    },
  },
}

-- The team of `class` (a T.CLASSES row) in `tier` (1-4):
-- { { species, slot, item, moves } }.  `six` (ULTRA) fills the team up to
-- six from tier 3 on, with the members still to come in their tier 4 form;
-- earlier, their forms and moves would not be ones Crystal allows at those
-- levels.
function T.team(class, tier, six)
  local out = {}
  local want = tier + 2
  if six and tier >= 3 then want = 6 end
  for _, member in ipairs(class.members) do
    if #out >= want then break end
    local form = member.forms[tier] or (six and tier >= 3 and member.forms[4])
    if form then
      local moves = (tier <= 2 and member.early) or member.late or member.early
      out[#out + 1] = { species = form, slot = member.slot, item = member.item, moves = moves }
    end
  end
  return out
end

return T
