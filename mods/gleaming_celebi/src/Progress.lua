-- Where the player stands in Celebi's event (docs/dev/celebi-plan.md,
-- pull request 5): what the hints, the RECORDS mark and the debug rows read.
-- Pure: main.lua reads the save and hands the facts in.
--
-- The facts (all booleans but `trip`):
--   on         CELEBI EVENT is on
--   hof        the Hall of Fame entered
--   gotBall    the receptionist gave the GS Ball (Crystal's
--              EVENT_GOT_GS_BALL_FROM_GOLDENROD_POKEMON_CENTER)
--   ballInBag  the GS Ball is in the bag
--   restless   Kurt handed the ball back outside his house (Crystal's
--              ENGINE_FOREST_IS_RESTLESS, cleared again at the shrine)
--   seen       Celebi seen in the Pokedex (the shrine's battle shows it)
--   caught     a Celebi caught, at the shrine or traded in
--   trip       the trip to the past as the mod keeps it: nil (never won or
--              lost), "lost" or "won" (Progress.TRIP_KEY in the mod's save)
--
-- The stages, in order:
--   off        CELEBI EVENT off
--   wait       before the Hall of Fame
--   ball       the receptionist has the ball for you
--   kurt       the ball is yours: Kurt studies it for a day
--   shrine     Kurt gave it back: to the Ilex Forest shrine
--   gone       the shrine's Celebi met and not caught, and no other Celebi
--   again      a Celebi caught: the shrine again, with it leading
--   done       Giovanni beaten in the past
local Progress = {}

-- The mod's save key for the trip's outcome (written by pull request 4).
Progress.TRIP_KEY = "trip"

-- Crystal's flags (constants/event_flags.asm, constants/engine_flags.asm).
Progress.EVENT_GOT_BALL = "EVENT_GOT_GS_BALL_FROM_GOLDENROD_POKEMON_CENTER"
Progress.ENGINE_RESTLESS = "ENGINE_FOREST_IS_RESTLESS"
Progress.EVENT_GAVE_TO_KURT = "EVENT_GAVE_GS_BALL_TO_KURT"
Progress.EVENT_CAN_GIVE_TO_KURT = "EVENT_CAN_GIVE_GS_BALL_TO_KURT"
Progress.EVENT_FOREST_RESTLESS = "EVENT_FOREST_IS_RESTLESS"
Progress.ITEM = "GS_BALL"
Progress.SPECIES = "CELEBI"

Progress.ORDER = { "off", "wait", "ball", "kurt", "shrine", "gone", "again", "done" }

function Progress.stage(f)
  f = f or {}
  if not f.on then return "off" end
  if f.trip == "won" then return "done" end
  if not f.gotBall then
    -- A Celebi traded in before the ball: the trip still waits for the
    -- shrine's event, so the hints still start at the receptionist.
    return f.hof and "ball" or "wait"
  end
  if f.ballInBag then return f.restless and "shrine" or "kurt" end
  if f.caught then return "again" end
  if f.seen then return "gone" end
  return "kurt"
end

-- The stage's place in ORDER (1 for "off").
function Progress.rank(stage)
  for i, s in ipairs(Progress.ORDER) do if s == stage then return i end end
  return 0
end

-- `stage` reached or passed `at`.
function Progress.atLeast(stage, at)
  return Progress.rank(stage) >= Progress.rank(at)
end

-- What the debug menu shows for a stage.
Progress.TEXT = {
  off = "Off", wait = "Before HoF", ball = "Receptionist", kurt = "Kurt has it",
  shrine = "To the shrine", gone = "Celebi gone", again = "Shrine again", done = "Trip won",
}

return Progress
