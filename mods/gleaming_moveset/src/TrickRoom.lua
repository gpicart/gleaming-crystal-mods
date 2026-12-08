-- Trick Room (plan PR 7), as in the later games.
--
--   * EFFECT_TRICK_ROOM twists the dimensions for five turns, the turn it
--     is used included: while it lasts, of two moves of the same priority
--     the slower mon's goes first.  Used again while it lasts, it ends it.
--   * The move itself has priority -7: it goes after everything else,
--     Counter, Mirror Coat, Roar and Whirlwind (-1) included.
--   * Quick Claw still lets its holder go first when it triggers.  Speed
--     ties are still a coin flip.
--   * Turn order is the battle.turn_order hook.  The count goes down at the
--     end of every turn, after Crystal's screens (Battle:tickScreens,
--     wrapped), and the end line is printed when it runs out.
--
-- The count lives in a table keyed by the battle object.
local TrickRoom = {}

TrickRoom.EFFECT = "EFFECT_TRICK_ROOM"
TrickRoom.TURNS = 5
TrickRoom.PRIORITY = -7

TrickRoom.TEXT = {
  GleamingTrickRoomText = "{USER}\ntwisted the\vdimensions!{PROMPT}",
  GleamingTrickRoomEndText = "The twisted\ndimensions are\vnormal again!{PROMPT}",
}

local turns = setmetatable({}, { __mode = "k" })

function TrickRoom.active(battle)
  return battle ~= nil and (turns[battle] or 0) > 0
end

function TrickRoom.turnsLeft(battle)
  return battle and turns[battle] or 0
end

local function finish(battle)
  turns[battle] = nil
  battle:emit({ kind = "message", text = battle:romText("GleamingTrickRoomEndText") })
end

function TrickRoom.effect()
  return { kind = "primary", run = function(battle, attacker)
    if TrickRoom.active(battle) then return finish(battle) end
    turns[battle] = TrickRoom.TURNS
    battle:moveText("GleamingTrickRoomText", attacker)
  end }
end

function TrickRoom.tick(battle)
  if not TrickRoom.active(battle) then return end
  turns[battle] = turns[battle] - 1
  if turns[battle] <= 0 then finish(battle) end
end

-- A move's priority with Trick Room's own -7 (Crystal reads priority off
-- the move's effect; this one is not in its table).
function TrickRoom.priority(battle, moveId)
  if moveId == nil then return 0 end
  local def = battle:moveDef(moveId)
  if def and def.effect == TrickRoom.EFFECT then return TrickRoom.PRIORITY end
  return battle:movePriority(moveId)
end

local function isTrickRoom(battle, moveId)
  local def = moveId and battle:moveDef(moveId)
  return def ~= nil and def.effect == TrickRoom.EFFECT
end

-- true when the player's move goes first.  `random` is the battle's 0..n-1
-- roller.  Same order as Crystal's DetermineMoveOrder: priority, then Quick
-- Claw (the enemy's roll first when both hold one, as the cart), then
-- Speed, reversed, then a coin flip.
function TrickRoom.playerFirst(battle, playerMove, enemyMove, random)
  local playerPriority = TrickRoom.priority(battle, playerMove)
  local enemyPriority = TrickRoom.priority(battle, enemyMove)
  if playerPriority ~= enemyPriority then return playerPriority > enemyPriority end
  local playerEffect, playerParam = battle:heldEffect(battle.player, "priority")
  local enemyEffect, enemyParam = battle:heldEffect(battle.enemy, "priority")
  local playerClaw = playerEffect == "HELD_QUICK_CLAW"
  local enemyClaw = enemyEffect == "HELD_QUICK_CLAW"
  if enemyClaw and random(256) < enemyParam then return false end
  if playerClaw and random(256) < playerParam then return true end
  local playerSpeed = battle:effectiveSpeed(battle.player)
  local enemySpeed = battle:effectiveSpeed(battle.enemy)
  if playerSpeed ~= enemySpeed then return playerSpeed < enemySpeed end
  return random(2) == 0
end

function TrickRoom.install(mod, Patch, Battle)
  mod.content.move_effects:register(TrickRoom.EFFECT, TrickRoom.effect())
  for label, line in pairs(TrickRoom.TEXT) do mod.content.rom_text:register(label, line) end
  mod.hooks:wrap("battle.turn_order", function(next, player, playerDef, enemy, enemyDef, c)
    local battle = c and c.battle
    if not battle or not (TrickRoom.active(battle) or isTrickRoom(battle, c.playerMove)
        or isTrickRoom(battle, c.enemyMove)) then
      return next(player, playerDef, enemy, enemyDef, c)
    end
    local playerPriority = TrickRoom.priority(battle, c.playerMove)
    local enemyPriority = TrickRoom.priority(battle, c.enemyMove)
    if not TrickRoom.active(battle) then
      if playerPriority ~= enemyPriority then return playerPriority > enemyPriority end
      return next(player, playerDef, enemy, enemyDef, c)
    end
    return TrickRoom.playerFirst(battle, c.playerMove, c.enemyMove, c.rng or battle:roller())
  end)
  Patch.wrap(Battle, "tickScreens", "gleaming_moveset.trick_room", function(original, self, ...)
    local results = { original(self, ...) }
    TrickRoom.tick(self)
    return unpack(results)
  end)
end

-- The trainer AI: twist the dimensions when the user is the slower one,
-- and untwist them when it is the faster; never the other way round.
function TrickRoom.score(view, def, score, battle)
  if def.effect ~= TrickRoom.EFFECT then return score end
  local mine, theirs
  if battle and battle.player and battle.enemy then
    mine, theirs = battle:effectiveSpeed(battle.enemy), battle:effectiveSpeed(battle.player)
  else
    mine = (view.attacker.stats or {}).speed or 0
    theirs = (view.defender.stats or {}).speed or 0
  end
  if mine == theirs then return score + 10 end
  local slower = mine < theirs
  local active = TrickRoom.active(battle)
  if slower ~= active then return score - 2 end
  return score + 10
end

return TrickRoom
