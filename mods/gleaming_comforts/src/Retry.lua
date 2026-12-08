-- RETRY BOSSES: a lost battle against a boss asks "Try again?" once the
-- battle has faded out.  YES puts the game back as it was right before the
-- boss's scene started: the player on the same tile, the party's HP and PP,
-- the bag and the money as they were, the boss still unbeaten.  Nothing is
-- paid and nothing is healed.  NO is Crystal's loss, as always (the
-- whiteout, or the story going on for a battle it lets you lose).
--
-- The bosses: the sixteen Gym Leaders, the Elite Four, the Champion, the
-- rival and Red (Crystal's trainer classes, Retry.BOSSES).  Never in the
-- Battle Tower, the Bug-Catching Contest, a link battle or a wild battle.
--
-- The point to go back to is the last moment the world went from idle to
-- busy (a script, a text box, a screen, a battle starting) with the player
-- standing on a tile: the state right before whatever started.  It is the
-- save the engine's own SAVE would write (Game2:snapshotSave), kept as a
-- string in memory and taken only while the row is on; nothing is written
-- to the save file.  YES loads it the way CONTINUE does
-- (Game2:continueGame).
--
-- A scene started by a step (the rival walking up to the player) fires when
-- a step lands, and the point was taken with the player already on that
-- cell, so the first idle frame back there runs World:tryCoordScript once,
-- as the step did.
local Retry = {}

Retry.QUESTION = "Try again?"

Retry.BOSSES = {
  FALKNER = true, BUGSY = true, WHITNEY = true, MORTY = true, CHUCK = true, JASMINE = true,
  PRYCE = true, CLAIR = true,
  BROCK = true, MISTY = true, LT_SURGE = true, ERIKA = true, JANINE = true, SABRINA = true,
  BLAINE = true, BLUE = true,
  WILL = true, KOGA = true, BRUNO = true, KAREN = true, CHAMPION = true,
  RIVAL1 = true, RIVAL2 = true, RED = true,
}

-- Maps where no point is taken: the facilities decide their own losses.
Retry.EXCLUDED = { "BATTLE_TOWER" }

function Retry.excludedMap(mapId)
  if type(mapId) ~= "string" then return true end
  for _, pattern in ipairs(Retry.EXCLUDED) do
    if mapId:find(pattern) then return true end
  end
  return false
end

function Retry.isBoss(trainer)
  if type(trainer) ~= "table" then return false end
  local class = trainer.classId or trainer.class
  return type(class) == "string" and Retry.BOSSES[class] == true
end

-- Whether a lost battle (the BattleState `state`) offers the retry.
function Retry.eligible(state, save)
  local battle = type(state) == "table" and state.battle
  if type(battle) ~= "table" or battle.outcome ~= "lose" then return false end
  if battle.wild or battle.linkBattle or battle.inBattleTowerBattle or state.link or state.contest then
    return false
  end
  local ok, BugContest = pcall(require, "src.core.gen2.BugContest")
  if ok and BugContest.isActive and BugContest.isActive(save) then return false end
  return Retry.isBoss(battle.trainer)
end

-- Whether something holds the world (a screen, a battle, a script, a text
-- box, a warp).
function Retry.busy(game)
  if type(game) ~= "table" or game.phase ~= "play" then return true end
  local world = game.world
  if not (world and world.map and world.player) then return true end
  if game.stack and game.stack.top and game.stack:top() ~= nil then return true end
  if world.battleActive or world.pendingWarp ~= nil then return true end
  if world.busy and world:busy() then return true end
  return false
end

function Retry.encode(game)
  local SaveSerializer = require("src.core.SaveSerializer")
  local ok, text = pcall(function() return SaveSerializer.encode(game:snapshotSave()) end)
  return ok and text or nil
end

-- Loads a point the way CONTINUE loads a save read from disk.
function Retry.load(game, text)
  local SaveSerializer = require("src.core.SaveSerializer")
  local save = type(text) == "string" and SaveSerializer.decode(text)
  if type(save) ~= "table" then return false end
  local Save = require("src.core.gen2.Save")
  Save.migrate(save)
  Save.normalize(save)
  if game.world then game.world.battleActive = nil end
  game.stack:clear()
  game:continueGame(save)
  return true, save
end

Retry.state = { point = nil, pointMap = nil, wasIdle = false, recheck = nil }

function Retry.reset()
  Retry.state.point, Retry.state.pointMap, Retry.state.wasIdle, Retry.state.recheck = nil, nil, false, nil
end

-- After a Try again: the step the player stood on, asked again.
function Retry.recheck(game)
  local want = Retry.state.recheck
  if not want then return false end
  local world = game and game.world
  local player = world and world.player
  if Retry.busy(game) or not player or player.moving then return false end
  Retry.state.recheck = nil
  if world.map.id ~= want.map or player.cellX ~= want.x or player.cellY ~= want.y then return false end
  if not world.tryCoordScript then return false end
  return world:tryCoordScript() and true or false
end

-- Once per logic step (World:tickFrameClocks), with the row on.
function Retry.step(game, enabled)
  if not enabled then
    Retry.state.point, Retry.state.pointMap, Retry.state.wasIdle = nil, nil, false
    return
  end
  if Retry.state.recheck and Retry.recheck(game) then
    Retry.state.wasIdle = false
    return
  end
  local world = game.world
  local mapId = world and world.map and world.map.id
  local busy = Retry.busy(game)
  if Retry.state.wasIdle and busy and not Retry.excludedMap(mapId) then
    local player = world and world.player
    if player and not player.moving then
      local text = Retry.encode(game)
      if text then Retry.state.point, Retry.state.pointMap = text, mapId end
    end
  end
  Retry.state.wasIdle = not busy
end

-- The point for a loss on `mapId`, or nil.
function Retry.pointFor(mapId)
  if Retry.state.point and Retry.state.pointMap == mapId then return Retry.state.point end
  return nil
end

return Retry
