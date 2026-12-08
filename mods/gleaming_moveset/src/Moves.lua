-- The moves this mod adds to Pokemon Crystal (docs/dev/moveset-plan.md).
--
-- Written by hand: a move's numbers, type and category are facts about the
-- later games, and where Gleaming Crystal chose its own numbers those are
-- ours.  Nothing here is read from a ROM.
--
-- Each record is what the engine's `moves` registry takes for Gen 2
-- (gen1recomp src/mods/Schemas.lua, R.moves), plus three fields of this
-- mod's own, taken out before the record is registered:
--   category     physical, special or status, handed to Gleaming Split
--                (its exports.register): Crystal itself decides by type;
--   borrowAnim   the Crystal move whose battle animation plays until the
--                move has its own (plan, "Animations");
--   description  two lines of at most 18 characters, joined by <NEXT>, as
--                Crystal's own (the summary's move screen and the TM shop
--                print it at column 1).
-- Names are in capitals and at most 12 characters, as Crystal's are.
-- `effect` is one of Crystal's move effects (its moveEffectOrder), one of
-- this mod's own (Moves.OWN_EFFECTS), registered in `move_effects`, or one
-- the engine already has a `move_effects` record for (EFFECT_BURN).
-- Two more fields of this mod's own carry the small rules a record cannot:
--   highCrit     the engine's own field (Gen 1 reads it, Gen 2 does not):
--                src/Rules.lua puts the move in Crystal's table of high
--                critical moves, beside Slash's;
--   chargeLine   for a move on a two-turn effect, the line its first turn
--                says after the user's name, in place of the one the effect
--                would pick (src/Rules.lua);
--   everyKickRolls  on Triple Kick's effect, three kicks with an accuracy
--                roll each, in place of Crystal's random count (src/Rules.lua).
local Moves = {}

-- In the order they were added; the registry gives each one a script index
-- above Crystal's 251 in this order.
Moves.ORDER = {
  "WAVE_CRASH",
  -- PR 2: Gleaming Crystal's own moves that are data only.
  "LIQUIDATION", "LAVA_PLUME", "MUD_SHOT", "POISON_FANG", "DISCHARGE",
  "LEAF_BLADE", "SHADOW_SNEAK", "DUAL_CHOP", "STRUGGLE_BUG", "SIGNAL_BEAM",
  "SNARL", "MIRROR_SHOT", "PSYCHO_CUT", "VACUUM_WAVE", "TRIPLE_AXEL",
  "PHANTOM_FORCE",
  -- PR 5: the moves with a small rule each (src/SmallRules.lua).
  "FIRE_FANG", "ICE_FANG", "THUNDER_FANG", "DRACO_METEOR", "CLOSE_COMBAT",
  "CALM_MIND", "BULK_UP", "DRAGON_DANCE", "HONE_CLAWS", "SHELL_SMASH",
  "FLAME_CHARGE", "FLARE_BLITZ", "FOUL_PLAY", "WILL_O_WISP", "HEX",
  "VENOSHOCK", "ACROBATICS", "GYRO_BALL", "PSYSTRIKE", "HURRICANE", "NASTY_PLOT",
  -- PR 6, Mechanics I (src/MechanicsI.lua).
  "U_TURN", "VOLT_SWITCH", "KNOCK_OFF", "TRICK", "BUG_BITE", "SUCKER_PUNCH",
  -- Fairy (PR 8; the type is src/Fairy.lua).
  "MOONBLAST", "PLAY_ROUGH", "DAZZLINGLEAM", "DISARM_VOICE", "DRAINING_KISS",
  "SPIRIT_BREAK", "PIXIE_SLAP",
}

-- PR 7, Mechanics II: appended in their own block (PRs 2 to 8 each append
-- theirs; the order only sets the script index).
for _, id in ipairs({ "HAIL", "TOXIC_SPIKES", "TRICK_ROOM" }) do Moves.ORDER[#Moves.ORDER + 1] = id end

-- The effects this mod adds, by the module that runs each one.
Moves.OWN_EFFECTS = {
  EFFECT_HAIL = "Hail", EFFECT_TOXIC_SPIKES = "ToxicSpikes", EFFECT_TRICK_ROOM = "TrickRoom",
  EFFECT_SWITCH_HIT = "MechanicsI", EFFECT_KNOCK_OFF = "MechanicsI", EFFECT_TRICK = "MechanicsI",
  EFFECT_BUG_BITE = "MechanicsI", EFFECT_SUCKER_PUNCH = "MechanicsI",
}

Moves.LIST = {
  -- Scarlet and Violet's strong physical Water move.  Crystal's recoil
  -- effect, so a quarter of the damage comes back (the plan's proposed
  -- simplification; a third if that is turned down).
  WAVE_CRASH = {
    name = "WAVE CRASH", type = "WATER", power = 120, accuracy = 100, pp = 10,
    effect = "EFFECT_RECOIL_HIT", effectChance = 0,
    category = "physical", borrowAnim = "WATERFALL",
    description = "A wave charge that<NEXT>also hurts user.",
  },

  -- PR 2: Gleaming Crystal's own moves that are data only.  Their numbers
  -- are the later games' (Gleaming's choice), each on an effect Crystal has.

  -- The middle physical Water move: 85, 20% Defense down (Crunch's effect).
  LIQUIDATION = {
    name = "LIQUIDATION", type = "WATER", power = 85, accuracy = 100, pp = 10,
    effect = "EFFECT_DEFENSE_DOWN_HIT", effectChance = 20,
    category = "physical", borrowAnim = "CRABHAMMER",
    description = "A water slam that<NEXT>may lower Defense.",
  },
  -- Fire's special move between Ember and Flamethrower: 80, 30% burn.
  LAVA_PLUME = {
    name = "LAVA PLUME", type = "FIRE", power = 80, accuracy = 100, pp = 15,
    effect = "EFFECT_BURN_HIT", effectChance = 30,
    category = "special", borrowAnim = "FLAMETHROWER",
    description = "Scarlet flames<NEXT>that may burn.",
  },
  -- Ground's special move between Mud-Slap and Earth Power: 55, always
  -- lowers Speed (Icy Wind's effect).
  MUD_SHOT = {
    name = "MUD SHOT", type = "GROUND", power = 55, accuracy = 95, pp = 15,
    effect = "EFFECT_SPEED_DOWN_HIT", effectChance = 100,
    category = "special", borrowAnim = "MUD_SLAP",
    description = "Hurls mud that<NEXT>lowers Speed.",
  },
  -- Poison's physical move between Poison Sting and Poison Jab: 50, 50%
  -- poison.
  POISON_FANG = {
    name = "POISON FANG", type = "POISON", power = 50, accuracy = 100, pp = 15,
    effect = "EFFECT_POISON_HIT", effectChance = 50,
    category = "physical", borrowAnim = "BITE",
    description = "A toxic bite that<NEXT>often poisons.",
  },
  -- Electric's special move between Thundershock and Thunderbolt: 80, 30%
  -- paralysis.
  DISCHARGE = {
    name = "DISCHARGE", type = "ELECTRIC", power = 80, accuracy = 100, pp = 15,
    effect = "EFFECT_PARALYZE_HIT", effectChance = 30,
    category = "special", borrowAnim = "THUNDERBOLT",
    description = "A flare of sparks<NEXT>that may paralyze.",
  },
  -- Grass's physical move between Seed Bomb and Power Whip: 90, a high
  -- critical rate as Slash's.
  LEAF_BLADE = {
    name = "LEAF BLADE", type = "GRASS", power = 90, accuracy = 100, pp = 15,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0, highCrit = true,
    category = "physical", borrowAnim = "RAZOR_LEAF",
    description = "Has a high criti-<NEXT>cal hit ratio.",
  },
  -- Ghost's physical priority move: 40, first as Quick Attack (Crystal
  -- gives the priority by effect).
  SHADOW_SNEAK = {
    name = "SHADOW SNEAK", type = "GHOST", power = 40, accuracy = 100, pp = 30,
    effect = "EFFECT_PRIORITY_HIT", effectChance = 0,
    category = "physical", borrowAnim = "FAINT_ATTACK",
    description = "A shadow strike.<NEXT>Always goes first.",
  },
  -- Dragon's early physical move: 40 twice (Double Kick's effect).
  DUAL_CHOP = {
    name = "DUAL CHOP", type = "DRAGON", power = 40, accuracy = 90, pp = 15,
    effect = "EFFECT_DOUBLE_HIT", effectChance = 0,
    category = "physical", borrowAnim = "KARATE_CHOP",
    description = "Chops the foe with<NEXT>brutal hits twice.",
  },
  -- Bug's early special move: 50, always lowers Sp. Atk.
  STRUGGLE_BUG = {
    name = "STRUGGLE BUG", type = "BUG", power = 50, accuracy = 100, pp = 20,
    effect = "EFFECT_SP_ATK_DOWN_HIT", effectChance = 100,
    category = "special", borrowAnim = "SCREECH",
    description = "A resisting buzz.<NEXT>Lowers Sp.Atk.",
  },
  -- Bug's middle special move: 75, 10% confusion (Psybeam's effect).
  SIGNAL_BEAM = {
    name = "SIGNAL BEAM", type = "BUG", power = 75, accuracy = 100, pp = 15,
    effect = "EFFECT_CONFUSE_HIT", effectChance = 10,
    category = "special", borrowAnim = "PSYBEAM",
    description = "A strange beam<NEXT>that may confuse.",
  },
  -- Dark's early special move: 55, always lowers Sp. Atk.
  SNARL = {
    name = "SNARL", type = "DARK", power = 55, accuracy = 95, pp = 15,
    effect = "EFFECT_SP_ATK_DOWN_HIT", effectChance = 100,
    category = "special", borrowAnim = "ROAR",
    description = "A fierce yell that<NEXT>lowers Sp.Atk.",
  },
  -- Steel's early special move: 65, 30% accuracy down (Octazooka's effect).
  MIRROR_SHOT = {
    name = "MIRROR SHOT", type = "STEEL", power = 65, accuracy = 85, pp = 10,
    effect = "EFFECT_ACCURACY_DOWN_HIT", effectChance = 30,
    category = "special", borrowAnim = "FLASH",
    description = "A flash of light<NEXT>may cut accuracy.",
  },
  -- Psychic's middle physical move: 70, a high critical rate as Slash's.
  PSYCHO_CUT = {
    name = "PSYCHO CUT", type = "PSYCHIC_TYPE", power = 70, accuracy = 100, pp = 20,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0, highCrit = true,
    category = "physical", borrowAnim = "SLASH",
    description = "Has a high criti-<NEXT>cal hit ratio.",
  },
  -- Fighting's early special move: 40, first as Mach Punch.
  VACUUM_WAVE = {
    name = "VACUUM WAVE", type = "FIGHTING", power = 40, accuracy = 100, pp = 30,
    effect = "EFFECT_PRIORITY_HIT", effectChance = 0,
    category = "special", borrowAnim = "MACH_PUNCH",
    description = "A vacuum punch.<NEXT>Always goes first.",
  },
  -- Ice's three spinning kicks, each harder (20, 40, 60): Triple Kick's
  -- effect, with each kick after the first rolling its own accuracy and the
  -- move stopping at the first miss (src/Rules.lua, everyKickRolls).
  TRIPLE_AXEL = {
    name = "TRIPLE AXEL", type = "ICE", power = 20, accuracy = 90, pp = 10,
    effect = "EFFECT_TRIPLE_KICK", effectChance = 0, everyKickRolls = true,
    category = "physical", borrowAnim = "TRIPLE_KICK",
    description = "Three spin kicks,<NEXT>each one harder.",
  },
  -- Ghost's strong physical move: 90 on Fly's effect, gone on the first
  -- turn and striking on the second.  None of the moves that reach a
  -- flying Pokemon reach it; its first turn has its own line.
  PHANTOM_FORCE = {
    name = "PHANTOMFORCE", type = "GHOST", power = 90, accuracy = 100, pp = 10,
    effect = "EFFECT_FLY", effectChance = 0,
    category = "physical", borrowAnim = "FLY",
    chargeLine = "\nvanished at once!{PROMPT}",
    description = "Vanishes, then<NEXT>strikes next turn.",
  },

  -- PR 5: a small rule each, in src/SmallRules.lua.  Where Crystal has an
  -- effect for part of the move, the record carries it and the rule adds
  -- the rest.

  -- Gleaming's three fangs (65, 95, 15): Crystal's status effect at 10%,
  -- and a flinch at another 10% (SmallRules.FLINCH).
  FIRE_FANG = {
    name = "FIRE FANG", type = "FIRE", power = 65, accuracy = 95, pp = 15,
    effect = "EFFECT_BURN_HIT", effectChance = 10,
    category = "physical", borrowAnim = "FIRE_PUNCH",
    description = "A fiery bite. May<NEXT>burn or flinch.",
  },
  ICE_FANG = {
    name = "ICE FANG", type = "ICE", power = 65, accuracy = 95, pp = 15,
    effect = "EFFECT_FREEZE_HIT", effectChance = 10,
    category = "physical", borrowAnim = "ICE_PUNCH",
    description = "An icy bite. May<NEXT>freeze or flinch.",
  },
  THUNDER_FANG = {
    name = "THUNDER FANG", type = "ELECTRIC", power = 65, accuracy = 95, pp = 15,
    effect = "EFFECT_PARALYZE_HIT", effectChance = 10,
    category = "physical", borrowAnim = "THUNDERPUNCH",
    description = "A shocking bite.<NEXT>May stun/flinch.",
  },
  -- The user's own stats fall after the hit (SmallRules.SELF).
  DRACO_METEOR = {
    name = "DRACO METEOR", type = "DRAGON", power = 130, accuracy = 90, pp = 5,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "special", borrowAnim = "OUTRAGE",
    description = "Comets that sharp-<NEXT>ly cut own SP.ATK",
  },
  CLOSE_COMBAT = {
    name = "CLOSE COMBAT", type = "FIGHTING", power = 120, accuracy = 100, pp = 5,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "physical", borrowAnim = "CROSS_CHOP",
    description = "All-out fight that<NEXT>lowers own guard.",
  },
  -- Two or more stats at once: Crystal's one-stat effect for the first,
  -- the rest after it (SmallRules.SELF).
  CALM_MIND = {
    name = "CALM MIND", type = "PSYCHIC_TYPE", power = 0, accuracy = 100, pp = 20,
    effect = "EFFECT_SP_ATK_UP", effectChance = 0,
    category = "status", borrowAnim = "MEDITATE",
    description = "Raises SPCL.ATK<NEXT>and SPCL.DEF.",
  },
  BULK_UP = {
    name = "BULK UP", type = "FIGHTING", power = 0, accuracy = 100, pp = 20,
    effect = "EFFECT_ATTACK_UP", effectChance = 0,
    category = "status", borrowAnim = "HARDEN",
    description = "Raises ATTACK and<NEXT>DEFENSE.",
  },
  DRAGON_DANCE = {
    name = "DRAGON DANCE", type = "DRAGON", power = 0, accuracy = 100, pp = 20,
    effect = "EFFECT_ATTACK_UP", effectChance = 0,
    category = "status", borrowAnim = "AGILITY",
    description = "Raises ATTACK and<NEXT>SPEED.",
  },
  HONE_CLAWS = {
    name = "HONE CLAWS", type = "DARK", power = 0, accuracy = 100, pp = 15,
    effect = "EFFECT_ATTACK_UP", effectChance = 0,
    category = "status", borrowAnim = "SHARPEN",
    description = "Raises ATTACK and<NEXT>accuracy.",
  },
  SHELL_SMASH = {
    name = "SHELL SMASH", type = "NORMAL", power = 0, accuracy = 100, pp = 15,
    effect = "EFFECT_ATTACK_UP_2", effectChance = 0,
    category = "status", borrowAnim = "WITHDRAW",
    description = "Sharply raises 3<NEXT>stats, drops 2.",
  },
  -- Crystal has the effect's name but no move on it and no rule for it,
  -- so the whole +2 is SmallRules.SELF's.
  NASTY_PLOT = {
    name = "NASTY PLOT", type = "DARK", power = 0, accuracy = 100, pp = 20,
    effect = "EFFECT_SP_ATK_UP_2", effectChance = 0,
    category = "status", borrowAnim = "AMNESIA",
    description = "Sharply raises<NEXT>user's SPCL.ATK.",
  },
  -- The user's Speed rises after every hit (SmallRules.SELF).
  FLAME_CHARGE = {
    name = "FLAME CHARGE", type = "FIRE", power = 50, accuracy = 100, pp = 20,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "physical", borrowAnim = "FLAME_WHEEL",
    description = "A fiery charge<NEXT>that ups SPEED.",
  },
  -- Crystal's recoil (a quarter, the plan's proposed simplification), a
  -- burn at 10% and it thaws the user (SmallRules.BURN, THAWS_USER).
  FLARE_BLITZ = {
    name = "FLARE BLITZ", type = "FIRE", power = 120, accuracy = 100, pp = 15,
    effect = "EFFECT_RECOIL_HIT", effectChance = 10,
    category = "physical", borrowAnim = "SACRED_FIRE",
    description = "A fiery tackle<NEXT>that hurts user.",
  },
  -- Gleaming's Foul Play (95, 100, 15): the target's own Attack and its
  -- stages (SmallRules.damage).
  FOUL_PLAY = {
    name = "FOUL PLAY", type = "DARK", power = 95, accuracy = 100, pp = 15,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "physical", borrowAnim = "FAINT_ATTACK",
    description = "Uses the foe's own<NEXT>ATTACK to hit it.",
  },
  -- A burn, as Crystal's sleep and paralysis moves land theirs: the
  -- engine's EFFECT_BURN record, which no Crystal move uses.  Fire types
  -- are not burned.
  WILL_O_WISP = {
    name = "WILL-O-WISP", type = "FIRE", power = 0, accuracy = 85, pp = 15,
    effect = "EFFECT_BURN", effectChance = 0,
    category = "status", borrowAnim = "CONFUSE_RAY",
    description = "Sinister flames<NEXT>that burn the foe.",
  },
  -- Twice the power in one case each (SmallRules.damage).
  HEX = {
    name = "HEX", type = "GHOST", power = 65, accuracy = 100, pp = 10,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "special", borrowAnim = "NIGHT_SHADE",
    description = "Doubly strong if<NEXT>foe has a status.",
  },
  VENOSHOCK = {
    name = "VENOSHOCK", type = "POISON", power = 65, accuracy = 100, pp = 10,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "special", borrowAnim = "SLUDGE",
    description = "Doubly strong if<NEXT>foe is poisoned.",
  },
  ACROBATICS = {
    name = "ACROBATICS", type = "FLYING", power = 55, accuracy = 100, pp = 15,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "physical", borrowAnim = "WING_ATTACK",
    description = "Doubly strong if<NEXT>user holds none.",
  },
  -- Power from the two Speeds, 1 to 150; the stored 1 prints as "---", as
  -- Flail's and Reversal's do (SmallRules.damage).
  GYRO_BALL = {
    name = "GYRO BALL", type = "STEEL", power = 1, accuracy = 100, pp = 5,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "physical", borrowAnim = "RAPID_SPIN",
    description = "Stronger the<NEXT>slower the user.",
  },
  -- Special, against the target's Defense (SmallRules.damage).
  PSYSTRIKE = {
    name = "PSYSTRIKE", type = "PSYCHIC_TYPE", power = 100, accuracy = 100, pp = 10,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "special", borrowAnim = "PSYCHIC_M",
    description = "Psychic wave that<NEXT>hits DEFENSE.",
  },
  -- Confuses at 30%; Thunder's weather rule (sure in rain, half in sun) and
  -- it reaches a target up in the air (SmallRules.accuracy).
  HURRICANE = {
    name = "HURRICANE", type = "FLYING", power = 110, accuracy = 70, pp = 10,
    effect = "EFFECT_CONFUSE_HIT", effectChance = 30,
    category = "special", borrowAnim = "GUST",
    description = "A wind storm. May<NEXT>cause confusion.",
  },

  -- PR 6, Mechanics I: the numbers of the later games; the rules are in
  -- src/MechanicsI.lua.
  U_TURN = {
    name = "U-TURN", type = "BUG", power = 70, accuracy = 100, pp = 20,
    effect = "EFFECT_SWITCH_HIT", effectChance = 0,
    category = "physical", borrowAnim = "QUICK_ATTACK",
    description = "Hits, then the<NEXT>user switches out.",
  },
  VOLT_SWITCH = {
    name = "VOLT SWITCH", type = "ELECTRIC", power = 70, accuracy = 100, pp = 20,
    effect = "EFFECT_SWITCH_HIT", effectChance = 0,
    category = "special", borrowAnim = "SPARK",
    description = "Hits, then the<NEXT>user switches out.",
  },
  KNOCK_OFF = {
    name = "KNOCK OFF", type = "DARK", power = 65, accuracy = 100, pp = 20,
    effect = "EFFECT_KNOCK_OFF", effectChance = 0,
    category = "physical", borrowAnim = "DOUBLESLAP",
    description = "Knocks away the<NEXT>foe's held item.",
  },
  TRICK = {
    name = "TRICK", type = "PSYCHIC_TYPE", power = 0, accuracy = 100, pp = 10,
    effect = "EFFECT_TRICK", effectChance = 0,
    category = "status", borrowAnim = "KINESIS",
    description = "Swaps held items<NEXT>with the foe.",
  },
  BUG_BITE = {
    name = "BUG BITE", type = "BUG", power = 60, accuracy = 100, pp = 20,
    effect = "EFFECT_BUG_BITE", effectChance = 0,
    category = "physical", borrowAnim = "BITE",
    description = "Bites and eats the<NEXT>foe's held BERRY.",
  },
  SUCKER_PUNCH = {
    name = "SUCKER PUNCH", type = "DARK", power = 70, accuracy = 100, pp = 5,
    effect = "EFFECT_SUCKER_PUNCH", effectChance = 0,
    category = "physical", borrowAnim = "FAINT_ATTACK",
    description = "Strikes first if<NEXT>the foe attacks.",
  },

  -- PR 7, Mechanics II (src/Hail.lua, src/ToxicSpikes.lua, src/TrickRoom.lua).
  -- Advance's weather: five turns, a sixteenth of max HP off every mon that
  -- is not Ice-type at the end of each one, and Blizzard never misses.
  HAIL = {
    name = "HAIL", type = "ICE", power = 0, accuracy = 100, pp = 10,
    effect = "EFFECT_HAIL", effectChance = 0,
    category = "status", borrowAnim = "BLIZZARD",
    description = "A hailstorm that<NEXT>lasts five turns.",
  },
  -- Diamond and Pearl's: up to two layers on the foe's side; one poisons
  -- what walks in, two badly poison it.
  TOXIC_SPIKES = {
    name = "TOXIC SPIKES", type = "POISON", power = 0, accuracy = 100, pp = 20,
    effect = "EFFECT_TOXIC_SPIKES", effectChance = 0,
    category = "status", borrowAnim = "SPIKES",
    description = "Spikes that poison<NEXT>foes switching in.",
  },
  -- Diamond and Pearl's: for five turns the slower mon moves first.
  -- Priority -7, so it goes last.
  TRICK_ROOM = {
    name = "TRICK ROOM", type = "PSYCHIC_TYPE", power = 0, accuracy = 100, pp = 5,
    effect = "EFFECT_TRICK_ROOM", effectChance = 0,
    category = "status", borrowAnim = "BARRIER",
    description = "Slower ones move<NEXT>first for 5 turns.",
  },

  -- Fairy (PR 8).  Ids are Gleaming Crystal's, so its lists carry over.
  MOONBLAST = {
    name = "MOONBLAST", type = "FAIRY", power = 95, accuracy = 100, pp = 15,
    effect = "EFFECT_SP_ATK_DOWN_HIT", effectChance = 30,
    category = "special", borrowAnim = "MOONLIGHT",
    description = "Moon power. May<NEXT>lower SPCL.ATK.",
  },
  PLAY_ROUGH = {
    name = "PLAY ROUGH", type = "FAIRY", power = 90, accuracy = 90, pp = 10,
    effect = "EFFECT_ATTACK_DOWN_HIT", effectChance = 10,
    category = "physical", borrowAnim = "FURY_SWIPES",
    description = "Rough play. May<NEXT>lower ATTACK.",
  },
  DAZZLINGLEAM = {
    name = "DAZZLINGLEAM", type = "FAIRY", power = 80, accuracy = 100, pp = 10,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "special", borrowAnim = "FLASH",
    description = "A powerful flash<NEXT>of light.",
  },
  -- Never misses: Swift's effect.
  DISARM_VOICE = {
    name = "DISARM VOICE", type = "FAIRY", power = 40, accuracy = 100, pp = 15,
    effect = "EFFECT_ALWAYS_HIT", effectChance = 0,
    category = "special", borrowAnim = "SWEET_KISS",
    description = "A charming cry<NEXT>that never misses.",
  },
  -- Three quarters of the damage back, as in the later games (src/Drain.lua).
  DRAINING_KISS = {
    name = "DRAININGKISS", type = "FAIRY", power = 50, accuracy = 100, pp = 10,
    effect = "EFFECT_LEECH_HIT", effectChance = 0,
    category = "special", borrowAnim = "GIGA_DRAIN",
    description = "A kiss that steals<NEXT>HP from the foe.",
  },
  SPIRIT_BREAK = {
    name = "SPIRIT BREAK", type = "FAIRY", power = 75, accuracy = 100, pp = 15,
    effect = "EFFECT_SP_ATK_DOWN_HIT", effectChance = 100,
    category = "physical", borrowAnim = "MEGA_PUNCH",
    description = "A mighty hit that<NEXT>lowers SPCL.ATK.",
  },
  -- Gleaming Crystal's own: Fairy's early physical move.
  PIXIE_SLAP = {
    name = "PIXIE SLAP", type = "FAIRY", power = 40, accuracy = 100, pp = 30,
    effect = "EFFECT_NORMAL_HIT", effectChance = 0,
    category = "physical", borrowAnim = "DOUBLESLAP",
    description = "A sparkling slap<NEXT>with fairy power.",
  },
}

-- The modern moves Gleaming Crystal's lists take for granted (plan, PR 3):
-- data only, each on an effect one of Crystal's own moves already uses (so
-- the engine models it).  Nasty Plot waits for PR 5: no Crystal move
-- raises SPCL.ATK two stages, and the engine has no rule for that effect.
-- Numbers are the later games' (Roost and Brave Bird with the plan's
-- simplifications: no type lost, a quarter of recoil).  Kept in a block of their own and appended to ORDER,
-- so the other move PRs never touch the same lines.
local MODERN_ORDER = {
  "AERIAL_ACE", "AIR_SLASH", "AQUA_JET", "AQUA_TAIL", "ASTONISH", "AURA_SPHERE",
  "BRAVE_BIRD", "BUG_BUZZ", "BULLDOZE", "BULLET_PUNCH", "DARK_PULSE", "DRAGON_CLAW",
  "DRAGON_PULSE", "DRAIN_PUNCH", "EARTH_POWER", "ENERGY_BALL", "EXTRASENSORY",
  "FLASH_CANNON", "FOCUS_BLAST", "GIGA_IMPACT", "GUNK_SHOT", "HYPER_VOICE", "ICE_SHARD",
  "ICICLE_CRASH", "ICICLE_SPEAR", "IRON_HEAD", "NIGHT_SLASH", "POISON_JAB",
  "POWER_GEM", "POWER_WHIP", "ROCK_BLAST", "ROOST", "SCALD", "SEED_BOMB", "SHADOW_CLAW",
  "STONE_EDGE", "WATER_PULSE", "WILD_CHARGE", "X_SCISSOR", "ZEN_HEADBUTT",
}

-- name, type, power, accuracy, pp, effect, effectChance, category,
-- borrowAnim, description; then the record's extra fields, if any.
local function move(name, type_, power, accuracy, pp, effect, chance, category, anim, description, extra)
  local m = { name = name, type = type_, power = power, accuracy = accuracy, pp = pp,
    effect = effect, effectChance = chance, category = category, borrowAnim = anim,
    description = description }
  for key, value in pairs(extra or {}) do m[key] = value end
  return m
end
local HIGH_CRIT = { highCrit = true }

local MODERN = {
  AERIAL_ACE = move("AERIAL ACE", "FLYING", 60, 100, 20, "EFFECT_ALWAYS_HIT", 0, "physical",
    "WING_ATTACK", "A swift strike<NEXT>that never misses."),
  AIR_SLASH = move("AIR SLASH", "FLYING", 75, 95, 15, "EFFECT_FLINCH_HIT", 30, "special",
    "GUST", "A blade of air.<NEXT>May cause flinch."),
  AQUA_JET = move("AQUA JET", "WATER", 40, 100, 20, "EFFECT_PRIORITY_HIT", 0, "physical",
    "WATERFALL", "A watery dash that<NEXT>always goes first."),
  AQUA_TAIL = move("AQUA TAIL", "WATER", 90, 90, 10, "EFFECT_NORMAL_HIT", 0, "physical",
    "CRABHAMMER", "Swings a tail like<NEXT>a raging wave."),
  ASTONISH = move("ASTONISH", "GHOST", 30, 100, 15, "EFFECT_FLINCH_HIT", 30, "physical",
    "LICK", "A sudden scare.<NEXT>May cause flinch."),
  AURA_SPHERE = move("AURA SPHERE", "FIGHTING", 80, 100, 20, "EFFECT_ALWAYS_HIT", 0, "special",
    "ZAP_CANNON", "A blast of aura<NEXT>that never misses."),
  BRAVE_BIRD = move("BRAVE BIRD", "FLYING", 120, 100, 15, "EFFECT_RECOIL_HIT", 0, "physical",
    "DRILL_PECK", "A reckless dive<NEXT>that hurts user."),
  BUG_BUZZ = move("BUG BUZZ", "BUG", 90, 100, 10, "EFFECT_SP_DEF_DOWN_HIT", 10, "special",
    "SUPERSONIC", "A loud buzz. May<NEXT>lower SPCL.DEF."),
  BULLDOZE = move("BULLDOZE", "GROUND", 60, 100, 20, "EFFECT_SPEED_DOWN_HIT", 100, "physical",
    "MAGNITUDE", "Stomps the ground.<NEXT>Lowers SPEED."),
  BULLET_PUNCH = move("BULLET PUNCH", "STEEL", 40, 100, 30, "EFFECT_PRIORITY_HIT", 0, "physical",
    "MACH_PUNCH", "A steel jab that<NEXT>always goes first."),
  DARK_PULSE = move("DARK PULSE", "DARK", 80, 100, 15, "EFFECT_FLINCH_HIT", 20, "special",
    "NIGHT_SHADE", "A wave of malice.<NEXT>May cause flinch."),
  DRAGON_CLAW = move("DRAGON CLAW", "DRAGON", 80, 100, 15, "EFFECT_NORMAL_HIT", 0, "physical",
    "SLASH", "Rakes the foe with<NEXT>sharp claws."),
  DRAGON_PULSE = move("DRAGON PULSE", "DRAGON", 85, 100, 10, "EFFECT_NORMAL_HIT", 0, "special",
    "DRAGONBREATH", "A shock wave shot<NEXT>from the mouth."),
  DRAIN_PUNCH = move("DRAIN PUNCH", "FIGHTING", 75, 100, 10, "EFFECT_LEECH_HIT", 0, "physical",
    "MEGA_DRAIN", "Punches and drains<NEXT>half the damage."),
  EARTH_POWER = move("EARTH POWER", "GROUND", 90, 100, 10, "EFFECT_SP_DEF_DOWN_HIT", 10, "special",
    "EARTHQUAKE", "The ground erupts.<NEXT>May lower SPCL.DEF"),
  ENERGY_BALL = move("ENERGY BALL", "GRASS", 90, 100, 10, "EFFECT_SP_DEF_DOWN_HIT", 10, "special",
    "SHADOW_BALL", "A ball of energy.<NEXT>May lower SPCL.DEF"),
  EXTRASENSORY = move("EXTRASENSORY", "PSYCHIC_TYPE", 80, 100, 20, "EFFECT_FLINCH_HIT", 10, "special",
    "PSYCHIC_M", "An odd power hits.<NEXT>May cause flinch."),
  FLASH_CANNON = move("FLASH CANNON", "STEEL", 80, 100, 10, "EFFECT_SP_DEF_DOWN_HIT", 10, "special",
    "HYPER_BEAM", "A beam of light.<NEXT>May lower SPCL.DEF"),
  FOCUS_BLAST = move("FOCUS BLAST", "FIGHTING", 120, 70, 5, "EFFECT_SP_DEF_DOWN_HIT", 10, "special",
    "DYNAMICPUNCH", "All its power in<NEXT>one wild shot."),
  GIGA_IMPACT = move("GIGA IMPACT", "NORMAL", 150, 90, 5, "EFFECT_HYPER_BEAM", 0, "physical",
    "DOUBLE_EDGE", "A full-body ram.<NEXT>User must rest."),
  GUNK_SHOT = move("GUNK SHOT", "POISON", 120, 80, 5, "EFFECT_POISON_HIT", 30, "physical",
    "SLUDGE", "Hurls filthy junk.<NEXT>May poison."),
  HYPER_VOICE = move("HYPER VOICE", "NORMAL", 90, 100, 10, "EFFECT_NORMAL_HIT", 0, "special",
    "SCREECH", "A shout loud<NEXT>enough to hurt."),
  ICE_SHARD = move("ICE SHARD", "ICE", 40, 100, 30, "EFFECT_PRIORITY_HIT", 0, "physical",
    "POWDER_SNOW", "Flings ice that<NEXT>always goes first."),
  ICICLE_CRASH = move("ICICLE CRASH", "ICE", 85, 90, 10, "EFFECT_FLINCH_HIT", 30, "physical",
    "ICE_PUNCH", "Drops big icicles.<NEXT>May cause flinch."),
  ICICLE_SPEAR = move("ICICLE SPEAR", "ICE", 25, 100, 30, "EFFECT_MULTI_HIT", 0, "physical",
    "SPIKE_CANNON", "Fires icicles 2-5<NEXT>times in a row."),
  IRON_HEAD = move("IRON HEAD", "STEEL", 80, 100, 15, "EFFECT_FLINCH_HIT", 30, "physical",
    "IRON_TAIL", "A steel-hard head-<NEXT>butt. May flinch."),
  NIGHT_SLASH = move("NIGHT SLASH", "DARK", 70, 100, 15, "EFFECT_NORMAL_HIT", 0, "physical",
    "SLASH", "A sneaky slash.<NEXT>High critical hit.", HIGH_CRIT),
  POISON_JAB = move("POISON JAB", "POISON", 80, 100, 20, "EFFECT_POISON_HIT", 30, "physical",
    "POISON_STING", "A toxic stab.<NEXT>May poison."),
  POWER_GEM = move("POWER GEM", "ROCK", 80, 100, 20, "EFFECT_NORMAL_HIT", 0, "special",
    "ANCIENTPOWER", "A ray of light<NEXT>from shining gems."),
  POWER_WHIP = move("POWER WHIP", "GRASS", 120, 85, 10, "EFFECT_NORMAL_HIT", 0, "physical",
    "VINE_WHIP", "Lashes hard with<NEXT>vines or tentacles"),
  ROCK_BLAST = move("ROCK BLAST", "ROCK", 25, 90, 10, "EFFECT_MULTI_HIT", 0, "physical",
    "ROCK_THROW", "Hurls rocks 2-5<NEXT>times in a row."),
  ROOST = move("ROOST", "FLYING", 0, 100, 10, "EFFECT_HEAL", 0, "status",
    "RECOVER", "Lands to rest and<NEXT>heals half max HP."),
  SCALD = move("SCALD", "WATER", 80, 100, 15, "EFFECT_BURN_HIT", 30, "special",
    "WATER_GUN", "Boiling water.<NEXT>May cause a burn."),
  SEED_BOMB = move("SEED BOMB", "GRASS", 80, 100, 15, "EFFECT_NORMAL_HIT", 0, "physical",
    "EGG_BOMB", "Rains hard-shelled<NEXT>seeds on the foe."),
  SHADOW_CLAW = move("SHADOW CLAW", "GHOST", 70, 100, 15, "EFFECT_NORMAL_HIT", 0, "physical",
    "FURY_SWIPES", "A claw of shadow.<NEXT>High critical hit.", HIGH_CRIT),
  STONE_EDGE = move("STONE EDGE", "ROCK", 100, 80, 5, "EFFECT_NORMAL_HIT", 0, "physical",
    "ROCK_SLIDE", "Stabs with sharp<NEXT>stones. High crit.", HIGH_CRIT),
  WATER_PULSE = move("WATER PULSE", "WATER", 60, 100, 20, "EFFECT_CONFUSE_HIT", 20, "special",
    "BUBBLEBEAM", "A pulsing blast.<NEXT>May confuse."),
  WILD_CHARGE = move("WILD CHARGE", "ELECTRIC", 90, 100, 15, "EFFECT_RECOIL_HIT", 0, "physical",
    "SPARK", "An electric charge<NEXT>that hurts user."),
  X_SCISSOR = move("X-SCISSOR", "BUG", 80, 100, 15, "EFFECT_NORMAL_HIT", 0, "physical",
    "FURY_CUTTER", "Slashes in an X<NEXT>with scythes."),
  ZEN_HEADBUTT = move("ZEN HEADBUTT", "PSYCHIC_TYPE", 80, 90, 15, "EFFECT_FLINCH_HIT", 20, "physical",
    "HEADBUTT", "A mind-powered<NEXT>headbutt. Flinch."),
}

for _, id in ipairs(MODERN_ORDER) do
  Moves.ORDER[#Moves.ORDER + 1] = id
  Moves.LIST[id] = MODERN[id]
end

-- The fields only this mod reads.
Moves.OWN_FIELDS = { category = true, borrowAnim = true, chargeLine = true, everyKickRolls = true }

-- The record the `moves` registry is given: everything but OWN_FIELDS.
function Moves.record(id)
  local source = Moves.LIST[id]
  local out = { id = id }
  for key, value in pairs(source) do
    if not Moves.OWN_FIELDS[key] then out[key] = value end
  end
  return out
end

return Moves
