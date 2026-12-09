-- The marks of each move that abilities read: contact (Static, Rough Skin,
-- Flame Body...), sound (Soundproof), punch (Iron Fist), bite (Strong Jaw),
-- pulse (Mega Launcher), powder (Overcoat) and ball (Bulletproof).
--
-- Crystal's moves carry no such marks, so they are typed here by hand, from
-- what the later games say about each move; nothing is read from a ROM.
-- Move ids are the engine's (gen1recomp's Crystal manifest, `moveOrder`).
--
-- Two tables, one list of moves per mark:
--   CRYSTAL  Crystal's own 251 moves;
--   MOVESET  the 94 moves Gleaming Moveset adds (same ids as its
--            src/Moves.lua).  They only ever come up when that mod is
--            installed: without it no battle uses those ids.
-- Another mod that adds moves gives them their marks with `add`
-- (exports.addFlags).
local Flags = {}

-- The marks, in the order the summary of a move would list them.
Flags.NAMES = { "contact", "sound", "punch", "bite", "pulse", "powder", "ball" }
Flags.KNOWN = {}
for _, f in ipairs(Flags.NAMES) do Flags.KNOWN[f] = true end

Flags.CRYSTAL = {
  -- Moves that touch the target.  Not listed: every move that throws,
  -- shoots, drains or blows (Sky Attack, Bone Club, Spike Cannon, Absorb,
  -- Explosion, Present, Beat Up, Fire Spin, Whirlpool, Sacred Fire...).
  contact = {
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
  },
  sound = {
    "GROWL", "ROAR", "SING", "SUPERSONIC", "SCREECH", "SNORE", "PERISH_SONG",
    "HEAL_BELL",
  },
  punch = {
    "COMET_PUNCH", "MEGA_PUNCH", "FIRE_PUNCH", "ICE_PUNCH", "THUNDERPUNCH",
    "DIZZY_PUNCH", "MACH_PUNCH", "DYNAMICPUNCH",
  },
  -- Super Fang is not a bite in the later games.
  bite = { "BITE", "HYPER_FANG", "CRUNCH" },
  -- Crystal has no pulse move.
  pulse = {},
  powder = { "POISONPOWDER", "STUN_SPORE", "SLEEP_POWDER", "SPORE", "COTTON_SPORE" },
  ball = { "EGG_BOMB", "BARRAGE", "SLUDGE_BOMB", "OCTAZOOKA", "ZAP_CANNON", "SHADOW_BALL" },
}

Flags.MOVESET = {
  -- Pixie Slap is Gleaming Crystal's own: a slap touches.  Wave Crash
  -- touches, as in Scarlet and Violet.
  contact = {
    "WAVE_CRASH", "LIQUIDATION", "POISON_FANG", "LEAF_BLADE", "SHADOW_SNEAK",
    "DUAL_CHOP", "TRIPLE_AXEL", "PHANTOM_FORCE", "FIRE_FANG", "ICE_FANG",
    "THUNDER_FANG", "CLOSE_COMBAT", "FLAME_CHARGE", "FLARE_BLITZ", "FOUL_PLAY",
    "ACROBATICS", "GYRO_BALL", "U_TURN", "KNOCK_OFF", "BUG_BITE",
    "SUCKER_PUNCH", "PLAY_ROUGH", "DRAINING_KISS", "SPIRIT_BREAK", "PIXIE_SLAP",
    "AERIAL_ACE", "AQUA_JET", "AQUA_TAIL", "ASTONISH", "BRAVE_BIRD",
    "BULLET_PUNCH", "DRAGON_CLAW", "DRAIN_PUNCH", "GIGA_IMPACT", "IRON_HEAD",
    "NIGHT_SLASH", "POISON_JAB", "POWER_WHIP", "SHADOW_CLAW", "WILD_CHARGE",
    "X_SCISSOR", "ZEN_HEADBUTT",
  },
  sound = { "SNARL", "DISARM_VOICE", "BUG_BUZZ", "HYPER_VOICE" },
  -- Vacuum Wave and Sucker Punch are not punches in the later games.
  punch = { "BULLET_PUNCH", "DRAIN_PUNCH" },
  bite = { "POISON_FANG", "FIRE_FANG", "ICE_FANG", "THUNDER_FANG" },
  pulse = { "AURA_SPHERE", "DARK_PULSE", "DRAGON_PULSE", "WATER_PULSE" },
  powder = {},
  ball = { "GYRO_BALL", "AURA_SPHERE", "ENERGY_BALL", "FOCUS_BLAST", "ROCK_BLAST", "SEED_BOMB" },
}

-- moveId -> { mark = true }, built from both tables and what `add` brings.
Flags.BY_MOVE = {}

-- Gives a move marks.  `marks` is a list ({ "contact", "punch" }) or a set
-- ({ contact = true }); a mark set to false in a set is taken off.  Unknown
-- marks are an error, so a typo does not pass silently.  Returns true.
function Flags.add(moveId, marks)
  assert(type(moveId) == "string" and moveId ~= "", "Flags.add: a move id")
  assert(type(marks) == "table", "Flags.add: a list or set of marks")
  local row = Flags.BY_MOVE[moveId]
  if not row then
    row = {}
    Flags.BY_MOVE[moveId] = row
  end
  for k, v in pairs(marks) do
    local mark, on = k, v
    if type(k) == "number" then mark, on = v, true end
    if not Flags.KNOWN[mark] then error("Flags.add: unknown mark " .. tostring(mark), 2) end
    row[mark] = on and true or nil
  end
  return true
end

local function load(tbl)
  for mark, ids in pairs(tbl) do
    for _, id in ipairs(ids) do Flags.add(id, { mark }) end
  end
end
load(Flags.CRYSTAL)
load(Flags.MOVESET)

-- A move's marks (by id, or a move record with an `id`) as a set ({ contact = true, punch = true }); an empty set
-- for a move with none or a move it does not know.  A copy: changing it
-- changes nothing.
function Flags.of(moveId)
  if type(moveId) == "table" then moveId = moveId.id end
  local row = Flags.BY_MOVE[moveId]
  if not row then return {} end
  local out = {}
  for k in pairs(row) do out[k] = true end
  return out
end

-- Whether a move has a mark.
function Flags.has(moveId, mark)
  if type(moveId) == "table" then moveId = moveId.id end
  local row = Flags.BY_MOVE[moveId]
  return row ~= nil and row[mark] == true
end

return Flags
