-- Crystal's GS Ball, unlocked after the Hall of Fame (docs/dev/celebi-plan.md,
-- decision 2).
--
-- Crystal asks for the ball through `special BattleTowerAction` with
-- BATTLETOWERACTION_GSBALL in wScriptVar (pokecrystal's
-- maps/GoldenrodPokecenter1F.asm, the two coord events by the door).  The
-- answer GS_BALL_AVAILABLE ($0b) starts the receptionist's scene; anything
-- else ends it.  Outside Japan only a Mobile System GB or the 3DS Virtual
-- Console ever set that answer, so gen1recomp gives it only to a save
-- converted from one that had it.
--
-- This module only decides; main.lua puts the answer in the game.  Once the
-- ball is given, Crystal's own event flag (EVENT_GOT_GS_BALL_FROM_GOLDENROD_
-- POKEMON_CENTER) keeps the scene from running twice, and Kurt, Azalea and
-- the shrine follow from Crystal's own flags.
local GsBall = {}

-- pokecrystal constants/battle_tower_constants.asm: BATTLETOWERACTION_GSBALL
-- (the jumptable's eleventh arm, counted from 0) and GS_BALL_AVAILABLE.
-- gen1recomp names the same numbers BattleTower.ACTIONS.GSBALL and
-- BattleTower.GS_BALL_AVAILABLE; main.lua prefers those when present.
GsBall.ACTION = 0x0b
GsBall.AVAILABLE = 0x0b

-- The answer the mod gives to `special BattleTowerAction`, or nil to leave
-- the engine's own (every other action, the option off, or no Hall of Fame
-- yet: then Crystal's answer stands, which on a new game is "nothing").
--
--   GsBall.answer(action, { on = bool, hallOfFame = bool,
--                           ACTION = n?, AVAILABLE = n? })
function GsBall.answer(action, env)
  env = env or {}
  local id = math.floor(tonumber(action) or -1)
  if id ~= (env.ACTION or GsBall.ACTION) then return nil end
  if not env.on or not env.hallOfFame then return nil end
  return env.AVAILABLE or GsBall.AVAILABLE
end

return GsBall
