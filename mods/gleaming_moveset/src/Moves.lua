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
-- `effect` is one of Crystal's move effects (its moveEffectOrder), or one
-- of this mod's own (Moves.OWN_EFFECTS), registered in `move_effects`.
-- Two more fields of this mod's own carry the small rules a record cannot:
--   highCrit     the engine's own field (Gen 1 reads it, Gen 2 does not):
--                src/Rules.lua puts the move in Crystal's table of high
--                critical moves, beside Slash's;
--   chargeLine   for a move on a two-turn effect, the line its first turn
--                says after the user's name, in place of the one the effect
--                would pick (src/Rules.lua).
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
  -- Ice's spinning kicks: Triple Kick's effect, so in Crystal it lands one
  -- to three kicks after one accuracy roll, each harder (20, 40, 60).
  TRIPLE_AXEL = {
    name = "TRIPLE AXEL", type = "ICE", power = 20, accuracy = 90, pp = 10,
    effect = "EFFECT_TRIPLE_KICK", effectChance = 0,
    category = "physical", borrowAnim = "TRIPLE_KICK",
    description = "Spin kicks, each<NEXT>one harder.",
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
  -- Crystal's drain gives half the damage back, not three quarters.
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

-- The fields only this mod reads.
Moves.OWN_FIELDS = { category = true, borrowAnim = true, chargeLine = true }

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
