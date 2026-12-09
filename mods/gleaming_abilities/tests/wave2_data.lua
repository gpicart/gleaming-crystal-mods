-- The made-up data of wave 2's battles (tests/wave2_test.lua and
-- tests/coexist_test.lua): Crystal's species ids (the mod's table is keyed
-- by them) with made-up stats and types, moves in the shape gen1recomp's
-- import writes them, Crystal's text from gen1recomp's own fixture.  No ROM.
return function(T)
  local TYPES = {
    JOLTEON = { "ELECTRIC" }, POLIWAG = { "WATER" }, RHYHORN = { "GROUND", "ROCK" },
    GIRAFARIG = { "NORMAL", "PSYCHIC_TYPE" }, VULPIX = { "FIRE" }, GASTLY = { "GHOST", "POISON" },
    VOLTORB = { "ELECTRIC" }, PINECO = { "BUG" }, PSYDUCK = { "WATER" }, OCTILLERY = { "WATER" },
    SLOWPOKE = { "WATER", "PSYCHIC_TYPE" }, PERSIAN = { "NORMAL" }, DROWZEE = { "PSYCHIC_TYPE" },
    MANKEY = { "FIGHTING" }, SNORLAX = { "NORMAL" }, SLUGMA = { "FIRE" }, GOLDEEN = { "WATER" },
    CHIKORITA = { "GRASS" }, LICKITUNG = { "NORMAL" }, ZUBAT = { "POISON", "FLYING" },
    CATERPIE = { "BUG" }, DUNSPARCE = { "NORMAL" }, ABRA = { "PSYCHIC_TYPE" },
    KANGASKHAN = { "NORMAL" }, TENTACOOL = { "WATER", "POISON" }, KRABBY = { "WATER" },
    PIDGEY = { "NORMAL", "FLYING" }, STARYU = { "WATER" }, JIGGLYPUFF = { "NORMAL", "FAIRY" },
    WOBBUFFET = { "PSYCHIC_TYPE" }, DIGLETT = { "GROUND" }, MAGNEMITE = { "ELECTRIC", "STEEL" },
    RATTATA = { "NORMAL" }, MEOWTH = { "NORMAL" }, SKARMORY = { "STEEL", "FLYING" },
    MISDREAVUS = { "GHOST" },
  }

  local function species(id, types, index)
    return {
      id = id, index = index, name = id,
      baseStats = { hp = 80, attack = 80, defense = 80, speed = 50, specialAttack = 80, specialDefense = 80 },
      types = { types[1], types[2] or types[1] }, catchRate = 45, baseExp = 100,
      growthRate = "GROWTH_SLOW", genderRatio = 127, levelMoves = {}, evolutions = {},
    }
  end

  local data = T.fixtures.fresh()
  data.pokemon = { growthRates = {
    GROWTH_SLOW = { numerator = 5, denominator = 4, squared = 0, linear = 0, constant = 0 } } }
  local ids = {}
  for id in pairs(TYPES) do ids[#ids + 1] = id end
  table.sort(ids)
  for i, id in ipairs(ids) do data.pokemon[id] = species(id, TYPES[id], i) end
  data.moves = { generation = 2, source = "ROM:Moves" }
  local function move(id, type_, power, effect, chance)
    data.moves[id] = { id = id, name = id:gsub("_", " "), type = type_, power = power, accuracy = 100,
      accuracyRaw = 255, pp = 20, effect = effect, effectChance = chance and 100 or 0,
      effectChanceRaw = chance or 0 }
  end
  move("TACKLE", "NORMAL", 40, "EFFECT_NORMAL_HIT")
  move("THUNDERSHOCK", "ELECTRIC", 40, "EFFECT_PARALYZE_HIT", 26)
  move("THUNDER_WAVE", "ELECTRIC", 0, "EFFECT_PARALYZE")
  move("WATER_GUN", "WATER", 40, "EFFECT_NORMAL_HIT")
  move("VINE_WHIP", "GRASS", 45, "EFFECT_NORMAL_HIT")
  move("SLEEP_POWDER", "GRASS", 0, "EFFECT_SLEEP")
  move("POISONPOWDER", "POISON", 0, "EFFECT_POISON")
  move("EMBER", "FIRE", 40, "EFFECT_BURN_HIT", 26)
  move("WILL_O_WISP", "FIRE", 0, "EFFECT_BURN")
  move("EARTHQUAKE", "GROUND", 100, "EFFECT_NORMAL_HIT")
  move("SAND_ATTACK", "GROUND", 0, "EFFECT_ACCURACY_DOWN")
  move("SING", "NORMAL", 0, "EFFECT_SLEEP")
  move("PERISH_SONG", "NORMAL", 0, "EFFECT_PERISH_SONG")
  move("EXPLOSION", "NORMAL", 250, "EFFECT_SELFDESTRUCT")
  move("ROAR", "NORMAL", 0, "EFFECT_FORCE_SWITCH")
  move("ATTRACT", "NORMAL", 0, "EFFECT_ATTRACT")
  move("REST", "PSYCHIC_TYPE", 0, "EFFECT_HEAL")
  move("BODY_SLAM", "NORMAL", 85, "EFFECT_PARALYZE_HIT", 255)
  move("ICE_BEAM", "ICE", 90, "EFFECT_FREEZE_HIT", 255)
  move("CONFUSE_RAY", "GHOST", 0, "EFFECT_CONFUSE")
  move("SWAGGER", "NORMAL", 0, "EFFECT_SWAGGER")
  move("GROWL", "NORMAL", 0, "EFFECT_ATTACK_DOWN")
  move("LEER", "NORMAL", 0, "EFFECT_DEFENSE_DOWN")
  move("SCREECH", "NORMAL", 0, "EFFECT_DEFENSE_DOWN_2")
  move("SMOKESCREEN", "NORMAL", 0, "EFFECT_ACCURACY_DOWN")
  move("CHARM", "NORMAL", 0, "EFFECT_ATTACK_DOWN_2")
  move("AURORA_BEAM", "ICE", 65, "EFFECT_ATTACK_DOWN_HIT", 255)
  move("METAL_CLAW", "STEEL", 50, "EFFECT_ATTACK_UP_HIT", 255)
  move("HEADBUTT", "NORMAL", 70, "EFFECT_FLINCH_HIT", 100)
  move("SPLASH", "NORMAL", 0, "EFFECT_SPLASH")

  local text = require("tests.fixture_data.gen2_rom_text_s7_a").text(
    require("tests.fixture_data.gen2_rom_text_s7_b").text(nil, "crystal"), "crystal")
  for _, label in ipairs({ "AttackMissedText", "AttackMissed2Text", "DoesntAffectText", "ButItFailedText",
      "RegainedHealthText", "HPIsFullText", "BattleText_CantEscape", "BattleText_GotAwaySafely",
      "EnemyWithdrewText", "BattleText_EnemySentOut", "GoMonText", "BattleMonNicknameText" }) do
    text[label] = text[label] or (label .. "{PROMPT}")
  end
  data.text = text
  local types = {}
  local physical = { NORMAL = true, FIGHTING = true, FLYING = true, POISON = true, GROUND = true,
    ROCK = true, BUG = true, GHOST = true, STEEL = true }
  for name, index in pairs({ NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4, ROCK = 5,
      BUG = 7, GHOST = 8, STEEL = 9, FIRE = 20, WATER = 21, GRASS = 22, ELECTRIC = 23,
      PSYCHIC_TYPE = 24, ICE = 25, DRAGON = 26, DARK = 27, FAIRY = 28 }) do
    types[name] = { index = index, name = name, category = physical[name] and "physical" or "special" }
  end
  data.type_chart = { types = types, matchups = {
    { attacker = "ELECTRIC", defender = "GROUND", multiplier = 0 },
    { attacker = "GROUND", defender = "FLYING", multiplier = 0 },
    { attacker = "NORMAL", defender = "GHOST", multiplier = 0 },
  }, battleRules = require("tests.gen2_battle_rules_fixture")() }
  return data
end
