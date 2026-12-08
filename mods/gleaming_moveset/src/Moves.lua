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
local Moves = {}

-- In the order they were added; the registry gives each one a script index
-- above Crystal's 251 in this order.
Moves.ORDER = { "WAVE_CRASH" }

-- PR 7, Mechanics II: appended in their own block (PRs 2 to 8 each append
-- theirs; the order only sets the script index).
for _, id in ipairs({ "HAIL", "TOXIC_SPIKES", "TRICK_ROOM" }) do Moves.ORDER[#Moves.ORDER + 1] = id end

-- The effects this mod adds, by the module that runs each one.
Moves.OWN_EFFECTS = {
  EFFECT_HAIL = "Hail", EFFECT_TOXIC_SPIKES = "ToxicSpikes", EFFECT_TRICK_ROOM = "TrickRoom",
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
}

-- The fields only this mod reads.
Moves.OWN_FIELDS = { category = true, borrowAnim = true }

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
