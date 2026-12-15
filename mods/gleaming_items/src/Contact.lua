-- The moves that touch the target, for the Rocky Helmet: the later games'
-- contact mark.  With Gleaming Abilities installed its own marks are read
-- (exports.hasFlag), so a move another mod marks counts too; without it,
-- these lists, the same as Gleaming Abilities' src/Flags.lua: Crystal's
-- moves and the ones Gleaming Moveset adds.
local Contact = {}

Contact.CRYSTAL = {
  "POUND", "KARATE_CHOP", "DOUBLESLAP", "COMET_PUNCH", "MEGA_PUNCH",
  "FIRE_PUNCH", "ICE_PUNCH", "THUNDERPUNCH", "SCRATCH", "VICEGRIP",
  "GUILLOTINE", "CUT", "WING_ATTACK", "FLY", "BIND", "SLAM", "VINE_WHIP",
  "STOMP", "DOUBLE_KICK", "MEGA_KICK", "JUMP_KICK", "ROLLING_KICK",
  "HEADBUTT", "HORN_ATTACK", "FURY_ATTACK", "HORN_DRILL", "TACKLE",
  "BODY_SLAM", "WRAP", "TAKE_DOWN", "THRASH", "DOUBLE_EDGE", "BITE", "PECK",
  "DRILL_PECK", "SUBMISSION", "LOW_KICK", "COUNTER", "SEISMIC_TOSS",
  "STRENGTH", "PETAL_DANCE", "DIG", "QUICK_ATTACK", "RAGE", "BIDE", "LICK",
  "WATERFALL", "CLAMP", "SKULL_BASH", "CONSTRICT", "HI_JUMP_KICK",
  "LEECH_LIFE", "DIZZY_PUNCH", "CRABHAMMER", "FURY_SWIPES", "HYPER_FANG",
  "SUPER_FANG", "SLASH", "STRUGGLE", "TRIPLE_KICK", "THIEF", "FLAME_WHEEL",
  "FLAIL", "REVERSAL", "MACH_PUNCH", "FAINT_ATTACK", "OUTRAGE", "ROLLOUT",
  "FALSE_SWIPE", "SPARK", "FURY_CUTTER", "STEEL_WING", "RETURN",
  "FRUSTRATION", "DYNAMICPUNCH", "MEGAHORN", "PURSUIT", "RAPID_SPIN",
  "IRON_TAIL", "METAL_CLAW", "VITAL_THROW", "CROSS_CHOP", "CRUNCH",
  "EXTREMESPEED", "ROCK_SMASH",
}

Contact.MOVESET = {
  "WAVE_CRASH", "LIQUIDATION", "POISON_FANG", "LEAF_BLADE", "SHADOW_SNEAK",
  "DUAL_CHOP", "TRIPLE_AXEL", "PHANTOM_FORCE", "FIRE_FANG", "ICE_FANG",
  "THUNDER_FANG", "CLOSE_COMBAT", "FLAME_CHARGE", "FLARE_BLITZ", "FOUL_PLAY",
  "ACROBATICS", "GYRO_BALL", "U_TURN", "KNOCK_OFF", "BUG_BITE",
  "SUCKER_PUNCH", "PLAY_ROUGH", "DRAINING_KISS", "SPIRIT_BREAK", "PIXIE_SLAP",
  "AERIAL_ACE", "AQUA_JET", "AQUA_TAIL", "ASTONISH", "BRAVE_BIRD",
  "BULLET_PUNCH", "DRAGON_CLAW", "DRAIN_PUNCH", "GIGA_IMPACT", "IRON_HEAD",
  "NIGHT_SLASH", "POISON_JAB", "POWER_WHIP", "SHADOW_CLAW", "WILD_CHARGE",
  "X_SCISSOR", "ZEN_HEADBUTT",
}

Contact.SET = {}
for _, list in ipairs({ Contact.CRYSTAL, Contact.MOVESET }) do
  for _, id in ipairs(list) do Contact.SET[id] = true end
end

function Contact.has(moveId)
  return moveId ~= nil and Contact.SET[moveId] == true
end

return Contact
