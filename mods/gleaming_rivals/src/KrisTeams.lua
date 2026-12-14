-- Kris's teams (docs/dev/rivals-plan.md, decision 6): eight meetings, the
-- starter weak against the player's plus a fixed team, every Pokemon
-- nicknamed.  The team's size follows Silver's at the same point of the
-- story, the levels a little under his.
--
-- NORMAL: species and levels; the moves are what the species knows at that
-- level (Crystal's rule for a trainer without moves).  HARD: the same
-- Pokemon at the same levels, with written moves and a held item, picked
-- when Gleaming Difficulty is above NORMAL.  Meeting 1 has no HARD team: it
-- is never changed (no scaling, no EVs, no difficulty).
--
--   KrisTeams.krisStarter(playerStarter)   the one weak against it
--   KrisTeams.stage(starter, level)        the starter's species at a level
--   KrisTeams.party(n, starter, hard)      { { species, level, moves?, item? } }
--   KrisTeams.rows(name)                   a class's trainers list (rivals'
--                                          registration), and the member ids
local KrisTeams = {}

KrisTeams.MEETINGS = 8

-- Kris takes the one the player's beats.
KrisTeams.WEAK_TO = { CYNDAQUIL = "CHIKORITA", TOTODILE = "CYNDAQUIL", CHIKORITA = "TOTODILE" }
KrisTeams.STARTERS = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }

function KrisTeams.krisStarter(playerStarter)
  return KrisTeams.WEAK_TO[playerStarter]
end

-- Crystal's evolution levels.
KrisTeams.LINES = {
  CHIKORITA = { { "CHIKORITA", 0 }, { "BAYLEEF", 16 }, { "MEGANIUM", 32 } },
  CYNDAQUIL = { { "CYNDAQUIL", 0 }, { "QUILAVA", 14 }, { "TYPHLOSION", 36 } },
  TOTODILE = { { "TOTODILE", 0 }, { "CROCONAW", 18 }, { "FERALIGATR", 30 } },
}

function KrisTeams.stage(starter, level)
  local line = KrisTeams.LINES[starter]
  if not line then return nil end
  local out = line[1][1]
  for _, step in ipairs(line) do
    if level >= step[2] then out = step[1] end
  end
  return out
end

-- The nicknames, by evolution line.
KrisTeams.NICKNAMES = {
  TOGEPI = "HOPE", TOGETIC = "HOPE",
  EEVEE = "SPARK", JOLTEON = "SPARK",
  HERACROSS = "CHAMP",
  MARILL = "BUBBLES", AZUMARILL = "BUBBLES",
  DRATINI = "DREAM", DRAGONAIR = "DREAM", DRAGONITE = "DREAM",
  CHIKORITA = "SPROUT", BAYLEEF = "SPROUT", MEGANIUM = "SPROUT",
  CYNDAQUIL = "EMBER", QUILAVA = "EMBER", TYPHLOSION = "EMBER",
  TOTODILE = "SPLASH", CROCONAW = "SPLASH", FERALIGATR = "SPLASH",
}

-- With Gleaming Abilities: the ability each one has (all difficulties).
KrisTeams.ABILITIES = {
  AZUMARILL = "HUGE_POWER",
  JOLTEON = "VOLT_ABSORB",
  HERACROSS = "GUTS",
  TOGETIC = "SERENE_GRACE", TOGEPI = "SERENE_GRACE",
}

-- With Gleaming Natures: the natures of the last two meetings (all
-- difficulties), chosen as Gleaming Crystal writes Cap's and Laser's last
-- teams (Adamant for a physical attacker, Timid for a fast special one,
-- Bold or Impish for the bulky ones): on Route 25 the starter and the two
-- strongest, at Mt. Silver all six.  The rest have none: neutral, or
-- Gleaming Difficulty's on HARD and ULTRA.
KrisTeams.NATURES = {
  [7] = {
    JOLTEON = "TIMID", AZUMARILL = "ADAMANT",
    MEGANIUM = "BOLD", TYPHLOSION = "TIMID", FERALIGATR = "ADAMANT",
  },
  [8] = {
    TOGETIC = "IMPISH", JOLTEON = "TIMID", HERACROSS = "ADAMANT", AZUMARILL = "ADAMANT",
    DRAGONITE = "ADAMANT",
    MEGANIUM = "BOLD", TYPHLOSION = "TIMID", FERALIGATR = "ADAMANT",
  },
}

-- The nature Kris's `species` has in meeting `n`, or nil.
function KrisTeams.nature(n, species)
  local list = KrisTeams.NATURES[tonumber(n) or 0]
  return list and list[species] or nil
end

-- The meeting a member id is from (KRIS7_TOTODILE_HARD: 7), or nil.
function KrisTeams.meetingOf(memberId)
  return tonumber(tostring(memberId or ""):match("^%u+(%d+)_"))
end

local function m(species, level, moves, item)
  return { species = species, level = level, moves = moves, item = item }
end

-- The fixed team at each meeting (the starter's level apart), in order of
-- appearance; the starter comes last.
KrisTeams.TEAM = {
  [1] = { starter = 5 },
  [2] = { starter = 13, m("TOGEPI", 11), m("EEVEE", 11) },
  [3] = { starter = 19, m("TOGEPI", 16), m("EEVEE", 16), m("HERACROSS", 17) },
  [4] = { starter = 27, m("TOGETIC", 24), m("JOLTEON", 24), m("HERACROSS", 25), m("MARILL", 24) },
  [5] = { starter = 34, m("TOGETIC", 30), m("JOLTEON", 31), m("HERACROSS", 31), m("AZUMARILL", 33) },
  [6] = { starter = 40, m("TOGETIC", 36), m("JOLTEON", 37), m("HERACROSS", 37), m("AZUMARILL", 37),
    m("DRAGONAIR", 36) },
  [7] = { starter = 49, m("TOGETIC", 45), m("JOLTEON", 46), m("HERACROSS", 46), m("AZUMARILL", 46),
    m("DRAGONAIR", 46) },
  [8] = { starter = 64, m("TOGETIC", 60), m("JOLTEON", 61), m("HERACROSS", 61), m("AZUMARILL", 61),
    m("DRAGONITE", 62) },
}

-- HARD: { [species] = { moves, item } } per meeting, the starter's three
-- stages included (only the one at that level is used).
local function s(moves, item) return { moves = moves, item = item } end
KrisTeams.HARD = {
  [2] = {
    TOGEPI = s({ "METRONOME", "PRESENT", "CHARM", "GROWL" }, "BERRY"),
    EEVEE = s({ "QUICK_ATTACK", "SAND_ATTACK", "TAIL_WHIP", "TACKLE" }, "BERRY"),
    CHIKORITA = s({ "RAZOR_LEAF", "REFLECT", "TACKLE", "GROWL" }, "BERRY"),
    CYNDAQUIL = s({ "EMBER", "SMOKESCREEN", "TACKLE", "LEER" }, "BERRY"),
    TOTODILE = s({ "WATER_GUN", "RAGE", "SCRATCH", "LEER" }, "BERRY"),
  },
  [3] = {
    TOGEPI = s({ "METRONOME", "PRESENT", "CHARM", "MUD_SLAP" }, "BERRY"),
    EEVEE = s({ "QUICK_ATTACK", "SAND_ATTACK", "GROWL", "HEADBUTT" }, "BERRY"),
    HERACROSS = s({ "HORN_ATTACK", "ENDURE", "FLAIL", "LEER" }, "BERRY"),
    BAYLEEF = s({ "RAZOR_LEAF", "REFLECT", "POISONPOWDER", "HEADBUTT" }, "BERRY"),
    QUILAVA = s({ "EMBER", "QUICK_ATTACK", "SMOKESCREEN", "LEER" }, "BERRY"),
    CROCONAW = s({ "WATER_GUN", "RAGE", "HEADBUTT", "LEER" }, "BERRY"),
  },
  [4] = {
    TOGETIC = s({ "SWEET_KISS", "METRONOME", "PRESENT", "ROLLOUT" }, "PINK_BOW"),
    JOLTEON = s({ "THUNDERSHOCK", "QUICK_ATTACK", "SAND_ATTACK", "HEADBUTT" }, "MAGNET"),
    HERACROSS = s({ "HORN_ATTACK", "FURY_ATTACK", "ENDURE", "FLAIL" }, "PINK_BOW"),
    MARILL = s({ "BUBBLEBEAM", "ROLLOUT", "DEFENSE_CURL", "BELLY_DRUM" }, "MYSTIC_WATER"),
    BAYLEEF = s({ "RAZOR_LEAF", "SYNTHESIS", "POISONPOWDER", "REFLECT" }, "MIRACLE_SEED"),
    QUILAVA = s({ "EMBER", "QUICK_ATTACK", "SMOKESCREEN", "MUD_SLAP" }, "CHARCOAL"),
    CROCONAW = s({ "BITE", "WATER_GUN", "SCARY_FACE", "RAGE" }, "MYSTIC_WATER"),
  },
  [5] = {
    TOGETIC = s({ "FLY", "ENCORE", "SWEET_KISS", "METRONOME" }, "PINK_BOW"),
    JOLTEON = s({ "THUNDERSHOCK", "DOUBLE_KICK", "QUICK_ATTACK", "SAND_ATTACK" }, "MAGNET"),
    HERACROSS = s({ "ENDURE", "FLAIL", "FURY_ATTACK", "COUNTER" }, "PINK_BOW"),
    AZUMARILL = s({ "BUBBLEBEAM", "ROLLOUT", "DEFENSE_CURL", "BELLY_DRUM" }, "MYSTIC_WATER"),
    MEGANIUM = s({ "RAZOR_LEAF", "BODY_SLAM", "SYNTHESIS", "REFLECT" }, "MIRACLE_SEED"),
    QUILAVA = s({ "FLAME_WHEEL", "QUICK_ATTACK", "SMOKESCREEN", "DIG" }, "CHARCOAL"),
    FERALIGATR = s({ "SURF", "BITE", "SCARY_FACE", "DIG" }, "MYSTIC_WATER"),
  },
  [6] = {
    TOGETIC = s({ "FLY", "ENCORE", "SWEET_KISS", "METRONOME" }, "PINK_BOW"),
    JOLTEON = s({ "THUNDERBOLT", "DOUBLE_KICK", "PIN_MISSILE", "QUICK_ATTACK" }, "MAGNET"),
    HERACROSS = s({ "TAKE_DOWN", "FLAIL", "ENDURE", "COUNTER" }, "PINK_BOW"),
    AZUMARILL = s({ "BELLY_DRUM", "DOUBLE_EDGE", "SURF", "ROLLOUT" }, "LEFTOVERS"),
    DRAGONAIR = s({ "DRAGONBREATH", "SLAM", "THUNDER_WAVE", "SURF" }, "DRAGON_FANG"),
    MEGANIUM = s({ "RAZOR_LEAF", "BODY_SLAM", "SYNTHESIS", "REFLECT" }, "MIRACLE_SEED"),
    TYPHLOSION = s({ "FLAME_WHEEL", "QUICK_ATTACK", "DIG", "SMOKESCREEN" }, "CHARCOAL"),
    FERALIGATR = s({ "SURF", "BITE", "SCARY_FACE", "SLASH" }, "MYSTIC_WATER"),
  },
  [7] = {
    TOGETIC = s({ "FLY", "DOUBLE_EDGE", "ENCORE", "SWEET_KISS" }, "PINK_BOW"),
    JOLTEON = s({ "THUNDERBOLT", "PIN_MISSILE", "DOUBLE_KICK", "THUNDER_WAVE" }, "MAGNET"),
    HERACROSS = s({ "REVERSAL", "EARTHQUAKE", "ENDURE", "TAKE_DOWN" }, "PINK_BOW"),
    AZUMARILL = s({ "BELLY_DRUM", "DOUBLE_EDGE", "SURF", "ROLLOUT" }, "LEFTOVERS"),
    DRAGONAIR = s({ "DRAGONBREATH", "SLAM", "THUNDER_WAVE", "AGILITY" }, "DRAGON_FANG"),
    MEGANIUM = s({ "RAZOR_LEAF", "BODY_SLAM", "SYNTHESIS", "LIGHT_SCREEN" }, "MIRACLE_SEED"),
    TYPHLOSION = s({ "FLAME_WHEEL", "SWIFT", "EARTHQUAKE", "QUICK_ATTACK" }, "CHARCOAL"),
    FERALIGATR = s({ "SURF", "SLASH", "BITE", "SCREECH" }, "MYSTIC_WATER"),
  },
  [8] = {
    TOGETIC = s({ "DOUBLE_EDGE", "FLY", "ENCORE", "SAFEGUARD" }, "LEFTOVERS"),
    JOLTEON = s({ "THUNDERBOLT", "SHADOW_BALL", "PIN_MISSILE", "THUNDER_WAVE" }, "MAGNET"),
    HERACROSS = s({ "MEGAHORN", "EARTHQUAKE", "REVERSAL", "ENDURE" }, "SILVERPOWDER"),
    AZUMARILL = s({ "BELLY_DRUM", "DOUBLE_EDGE", "SURF", "ICE_BEAM" }, "LEFTOVERS"),
    DRAGONITE = s({ "OUTRAGE", "WING_ATTACK", "THUNDER_WAVE", "AGILITY" }, "DRAGON_FANG"),
    MEGANIUM = s({ "RAZOR_LEAF", "BODY_SLAM", "SYNTHESIS", "SAFEGUARD" }, "LEFTOVERS"),
    TYPHLOSION = s({ "FLAMETHROWER", "EARTHQUAKE", "QUICK_ATTACK", "SMOKESCREEN" }, "CHARCOAL"),
    FERALIGATR = s({ "HYDRO_PUMP", "SLASH", "BITE", "EARTHQUAKE" }, "MYSTIC_WATER"),
  },
}

-- The party of meeting `n` with Kris's `starter`; `hard` for the HARD sets.
function KrisTeams.party(n, starter, hard)
  local team = KrisTeams.TEAM[n]
  if not (team and KrisTeams.LINES[starter]) then return nil end
  local sets = hard and KrisTeams.HARD[n] or nil
  local out = {}
  local function add(species, level)
    local set = sets and sets[species]
    out[#out + 1] = { species = species, level = level,
      moves = set and set.moves or nil, item = set and set.item or nil }
  end
  for _, mon in ipairs(team) do add(mon.species, mon.level) end
  add(KrisTeams.stage(starter, team.starter), team.starter)
  return out
end

-- The member id of meeting `n` with Kris's `starter`: KRIS3_CHIKORITA,
-- KRIS3_CHIKORITA_HARD.  `prefix` is the class (KRIS or CHRIS).
function KrisTeams.memberId(prefix, n, starter, hard)
  return ("%s%d_%s%s"):format(prefix, n, starter, hard and "_HARD" or "")
end

-- A class's trainers list, in a fixed order (member numbers are their
-- places, 1-based): for each meeting, the three starters, NORMAL then HARD.
-- Answers the list and { [memberId] = number }.
function KrisTeams.rows(prefix, name)
  local list, numbers = {}, {}
  for n = 1, KrisTeams.MEETINGS do
    for _, starter in ipairs(KrisTeams.STARTERS) do
      for _, hard in ipairs({ false, true }) do
        if not hard or KrisTeams.HARD[n] then
          local party = KrisTeams.party(n, starter, hard)
          local id = KrisTeams.memberId(prefix, n, starter, hard)
          list[#list + 1] = {
            id = id, name = name, index = #list + 1,
            trainerType = hard and "TRAINERTYPE_ITEM_MOVES" or "TRAINERTYPE_NORMAL",
            party = party,
          }
          numbers[id] = #list
        end
      end
    end
  end
  return list, numbers
end

return KrisTeams
