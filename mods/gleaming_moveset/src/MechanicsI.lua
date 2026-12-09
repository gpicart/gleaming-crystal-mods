-- Mechanics I (docs/dev/moveset-plan.md, PR 6): the rules Crystal has no
-- effect for, behind U-turn, Volt Switch, Knock Off, Trick, Bug Bite and
-- Sucker Punch, and what the trainer AI makes of them.
--
-- Everything goes through gen1recomp's public surface; nothing of the
-- engine is patched:
--   move_effects   one "primary" record per effect.  A primary record runs
--                  in place of Crystal's damage path, after Protect and
--                  the semi-invulnerable turn of Fly and Dig have had their
--                  say; the four damaging ones hit through the battle's own
--                  hitOnce (critical hits, the split's category, type
--                  matchups, Substitute) and then do their part;
--   rom_text       this mod's lines, in Crystal's text shape;
--   ai_classes     one scoring layer for the six moves;
--   battle.turn_order (hook)   Sucker Punch's +1 priority;
--   battle.turn_started, battle.started, battle.ended (events)   what each
--                  side chose this turn, and the player's items handed back.
--
-- The rules are the later games', kept to what Crystal's battle has:
--   * U-turn and Volt Switch hit, then the user goes back if someone on
--     its bench can fight.  The player's next Pokemon is the first able one
--     in party order, the way gen1recomp's own Baton Pass picks it (the
--     battle runs a whole turn at once, so there is no menu mid-turn); a
--     trainer sends one that resists the player's Pokemon if it has one.
--     No switch when the target fainted (its replacement comes first), when
--     the hit missed or did not affect, or for a wild Pokemon.
--   * Knock Off hits 1.5 times as hard while the target holds an item it
--     can lose, and knocks that item away (not through a Substitute; Mail
--     stays).
--   * Trick swaps the two held items (not through a Substitute; Mail
--     stays; fails if neither holds anything).
--   * Bug Bite eats the target's Berry and the user gets what the Berry
--     does (HP, a cure, PP).  Berry Juice is not a Berry.
--   * Sucker Punch moves first (+1, as Quick Attack) and fails unless the
--     target chose a damaging move this turn and has not moved yet.
--   * An item the player's Pokemon lose to Knock Off or Trick is theirs
--     again when the battle ends; the player's own Trick on a wild Pokemon
--     is a real trade.  A Berry eaten by Bug Bite is gone, as one its
--     holder eats is in Crystal.
local MechanicsI = {}

local Damage = require("src.battle.gen2.Damage")
local Mail = require("src.core.gen2.Mail")
local Link = require((...):gsub("%.MechanicsI$", "") .. ".AbilitiesLink")

MechanicsI.EFFECTS = {
  SWITCH_HIT = "EFFECT_SWITCH_HIT",
  KNOCK_OFF = "EFFECT_KNOCK_OFF",
  TRICK = "EFFECT_TRICK",
  BUG_BITE = "EFFECT_BUG_BITE",
  SUCKER_PUNCH = "EFFECT_SUCKER_PUNCH",
}
local E = MechanicsI.EFFECTS

-- Sucker Punch's priority, Quick Attack's in Crystal.
MechanicsI.SUCKER_PUNCH_PRIORITY = 1
-- Where the battle.turn_order wrap sits in the chain (higher is outer).
MechanicsI.TURN_ORDER_PRIORITY = 100
-- Knock Off's power against a target holding an item it can lose: 65 x 1.5.
MechanicsI.KNOCK_OFF_POWER = { 3, 2 }

-- The lines, by rom_text label: \n starts the box's second line, \11 scrolls
-- a line on, {PROMPT} waits for the button, as in Crystal's own text.  No
-- line is longer than 18 characters once {USER} or {TARGET} (at most
-- "Enemy " and ten letters) and {STRBUF} (an item name, at most twelve) are
-- filled in.
MechanicsI.TEXT = {
  GleamingMoveset_CameBackText = "{USER}\ncame back!{PROMPT}",
  GleamingMoveset_KnockedOffText = "{TARGET}'s\n{STRBUF}\11was knocked off!{PROMPT}",
  GleamingMoveset_SwappedItemsText = "{USER}\nswitched items\11with its foe!{PROMPT}",
  GleamingMoveset_ObtainedText = "{USER}\nobtained\11{STRBUF}!{PROMPT}",
  GleamingMoveset_AteBerryText = "{USER}\nstole and ate\11{STRBUF}!{PROMPT}",
  GleamingMoveset_CuredText = "{USER}\nwas cured!{PROMPT}",
  GleamingMoveset_RestoredPPText = "{USER}'s\nPP was restored!{PROMPT}",
}

-- The held effects of Crystal's Berries (Berry Juice shares HELD_BERRY and
-- is left out by name).
MechanicsI.BERRY_EFFECTS = {
  HELD_BERRY = true, HELD_HEAL_POISON = true, HELD_HEAL_SLEEP = true,
  HELD_HEAL_BURN = true, HELD_HEAL_FREEZE = true, HELD_HEAL_PARALYZE = true,
  HELD_HEAL_STATUS = true, HELD_HEAL_CONFUSION = true, HELD_RESTORE_PP = true,
}
MechanicsI.NOT_BERRIES = { BERRY_JUICE = true }
local CURES = {
  HELD_HEAL_POISON = { poison = true, toxic = true }, HELD_HEAL_SLEEP = { sleep = true },
  HELD_HEAL_BURN = { burn = true }, HELD_HEAL_FREEZE = { freeze = true },
  HELD_HEAL_PARALYZE = { paralyze = true },
}

-- ------------------------------------------------------------ battle state
-- Per battle, weakly keyed so a finished battle is collected:
--   chosen   the move each side picked this turn, from battle.turn_started
--   lost     the player's Pokemon's items, as they were before the first
--            Knock Off or Trick touched them: { [mon] = item or false }
local states = setmetatable({}, { __mode = "k" })
local function stateOf(battle)
  local st = states[battle]
  if not st then
    st = { chosen = {}, lost = {} }
    states[battle] = st
  end
  return st
end
MechanicsI.stateOf = stateOf

-- The battle being fought, for the AI layer (Ai.choose hands a layer the
-- board, not the battle).  Weak, so it never keeps a battle alive.
local current = setmetatable({}, { __mode = "v" })
function MechanicsI.current() return current.battle end

local function say(battle, label, user, target, value)
  battle:moveText(label, user, target, value)
end

local function itemName(battle, item)
  local def = battle:itemDef(item)
  return (def and def.name) or tostring(item)
end

local function behindSubstitute(battle, mon)
  return (battle:volatile(mon).substitute or 0) > 0
end

-- An item that can change hands: anything but Mail.
function MechanicsI.canLose(mon)
  local item = mon and mon.item
  return item ~= nil and item ~= "" and not Mail.isMail(item)
end

function MechanicsI.isBerry(battle, item)
  if item == nil or MechanicsI.NOT_BERRIES[item] then return false end
  local def = battle:itemDef(item)
  return def ~= nil and MechanicsI.BERRY_EFFECTS[def.heldEffect] == true
end

-- Keep the player's item as it was before this battle first changed it.
local function remember(battle, mon)
  if battle:sideOf(mon) ~= "player" then return end
  local lost = stateOf(battle).lost
  if lost[mon] == nil then lost[mon] = mon.item or false end
end

-- The player's items back, when the battle ends.
function MechanicsI.restore(battle)
  local st = states[battle]
  if not st then return end
  for mon, item in pairs(st.lost) do mon.item = item or nil end
  st.lost = {}
end

-- One hit through the battle's own damage step: the accuracy roll, then
-- hitOnce.  Returns whether it landed, what it dealt, and whether the target
-- was behind a Substitute when it was hit.
function MechanicsI.hit(battle, attacker, defender, def, moveId, sureHit, power)
  if not sureHit and not battle:accuracyRoll(def, attacker, defender) then
    battle:markMissed()
    say(battle, "AttackMissedText", attacker, defender)
    return false, 0, false
  end
  local hadSubstitute = behindSubstitute(battle, defender)
  local dealt, info = battle:hitOnce(attacker, defender, def,
    { moveId = moveId, power = power })
  if info and info.effectiveness == 0 then return false, 0, hadSubstitute end
  return true, dealt or 0, hadSubstitute
end

-- ------------------------------------------------------------- switching

-- The trainer's pick: an able Pokemon that resists the player's first type,
-- else the first able one.
local function enemyPick(battle)
  local party = battle.enemyParty or {}
  local playerTypes = battle:battlerTypes(battle.player) or {}
  local matchups = battle.data.type_chart and battle.data.type_chart.matchups
  local first
  for index, mon in ipairs(party) do
    if index ~= battle.enemyIndex and (mon.hp or 0) > 0 and not mon.isEgg then
      first = first or index
      local def = battle:speciesDef(mon)
      local types = (def and def.types) or mon.types or {}
      local ok, mult = pcall(Damage.typeMultiplier, playerTypes[1], types, matchups)
      if ok and (mult or 10) < 10 then return index end
    end
  end
  return first
end

local function playerPick(battle)
  for index, mon in ipairs(battle.party or {}) do
    if index ~= battle.playerIndex and (mon.hp or 0) > 0 and not mon.isEgg then return index end
  end
end

-- Whether `mon`'s side has someone to send in.
function MechanicsI.canSwitch(battle, mon)
  local side = battle:sideOf(mon)
  if side == "enemy" then
    if battle.wild or not battle.trainer then return false end
    return enemyPick(battle) ~= nil
  end
  return playerPick(battle) ~= nil
end

function MechanicsI.switchOut(battle, attacker, defender)
  if battle.over or (attacker.hp or 0) <= 0 or (defender.hp or 0) <= 0 then return false end
  if not MechanicsI.canSwitch(battle, attacker) then return false end
  if battle:sideOf(attacker) == "player" then
    say(battle, "GleamingMoveset_CameBackText", attacker, defender)
    return battle:switch(playerPick(battle)) and true or false
  end
  -- switchEnemy prints the trainer's own "withdrew" line.
  return battle:switchEnemy(enemyPick(battle)) and true or false
end

-- ---------------------------------------------------------------- berries

local function cureStatus(battle, mon)
  mon.status, mon.statusTurns, mon.toxicCounter = nil, nil, nil
  local volatile = battle:volatile(mon)
  volatile.nightmare, volatile.toxicKept = nil, nil
  battle:emit({ kind = "status", side = battle:sideOf(mon), status = nil,
    text = battle:romText("GleamingMoveset_CuredText", mon, mon) })
end

local BERRY_DOES = {}

BERRY_DOES.HELD_BERRY = function(battle, user, parameter)
  if battle:heal(user, parameter) > 0 then say(battle, "RegainedHealthText", user, user) end
end

-- Miracleberry (status and confusion) and Bitter Berry (confusion).
local function cureAll(withStatus)
  return function(battle, user)
    local volatile = battle:volatile(user)
    local cured = false
    if withStatus and user.status then
      user.status, user.statusTurns, user.toxicCounter = nil, nil, nil
      volatile.nightmare, volatile.toxicKept = nil, nil
      cured = true
    end
    if volatile.confuseCount then
      volatile.confuseCount = nil
      cured = true
    end
    if cured then
      battle:emit({ kind = "status", side = battle:sideOf(user), status = user.status,
        text = battle:romText("GleamingMoveset_CuredText", user, user) })
    end
  end
end
BERRY_DOES.HELD_HEAL_STATUS = cureAll(true)
BERRY_DOES.HELD_HEAL_CONFUSION = cureAll(false)

for effect, statuses in pairs(CURES) do
  BERRY_DOES[effect] = function(battle, user)
    if user.status and statuses[user.status] then cureStatus(battle, user) end
  end
end

-- 5 PP to a move with none left, else to the first one short of its max.
BERRY_DOES.HELD_RESTORE_PP = function(battle, user)
  local moves = battle:partyMoves(user) or {}
  local pick
  for _, move in ipairs(moves) do
    if (move.pp or 0) == 0 and (move.maxPp or 0) > 0 then pick = move break end
  end
  if not pick then
    for _, move in ipairs(moves) do
      if (move.pp or 0) < (move.maxPp or move.pp or 0) then pick = move break end
    end
  end
  if pick then
    pick.pp = math.min(pick.maxPp or pick.pp, (pick.pp or 0) + 5)
    say(battle, "GleamingMoveset_RestoredPPText", user, user)
  end
end

-- What the Berry does for the one who ate it.
function MechanicsI.eatBerry(battle, user, item)
  local def = battle:itemDef(item) or {}
  local does = BERRY_DOES[def.heldEffect]
  if does then does(battle, user, def.heldParameter or 0) end
end


-- ------------------------------------------------------------ the effects

local run = {}

run[E.SWITCH_HIT] = function(battle, attacker, defender, def, moveId, sureHit)
  local landed = MechanicsI.hit(battle, attacker, defender, def, moveId, sureHit)
  if landed then MechanicsI.switchOut(battle, attacker, defender) end
end

run[E.KNOCK_OFF] = function(battle, attacker, defender, def, moveId, sureHit)
  local holds = MechanicsI.canLose(defender) and not behindSubstitute(battle, defender)
  local power
  if holds then
    local k = MechanicsI.KNOCK_OFF_POWER
    power = math.floor((def.power or 0) * k[1] / k[2])
  end
  local landed, _, hadSubstitute = MechanicsI.hit(battle, attacker, defender, def, moveId, sureHit, power)
  if not landed or hadSubstitute or not MechanicsI.canLose(defender) then return end
  -- Gleaming Abilities' Sticky Hold keeps the item (the hit was still harder).
  if Link.sticky(battle, defender) then return end
  local item = defender.item
  remember(battle, defender)
  defender.item = nil
  say(battle, "GleamingMoveset_KnockedOffText", attacker, defender, itemName(battle, item))
end

run[E.TRICK] = function(battle, attacker, defender, def, _, sureHit)
  if not sureHit and not battle:accuracyRoll(def, attacker, defender) then
    return battle:failText(attacker, defender, "AttackMissedText")
  end
  local function tradable(mon) return mon.item == nil or mon.item == "" or MechanicsI.canLose(mon) end
  if behindSubstitute(battle, defender) or not tradable(attacker) or not tradable(defender)
      or ((attacker.item or "") == "" and (defender.item or "") == "")
      or Link.sticky(battle, defender) then
    return battle:failText(attacker, defender, "ButItFailedText")
  end
  -- The player's own Trick on a wild Pokemon is a trade that stays.
  if not (battle.wild and battle:sideOf(attacker) == "player") then
    remember(battle, attacker)
    remember(battle, defender)
  end
  attacker.item, defender.item = defender.item, attacker.item
  say(battle, "GleamingMoveset_SwappedItemsText", attacker, defender)
  for _, mon in ipairs({ attacker, defender }) do
    if mon.item and mon.item ~= "" then
      say(battle, "GleamingMoveset_ObtainedText", mon, mon, itemName(battle, mon.item))
    end
  end
end

run[E.BUG_BITE] = function(battle, attacker, defender, def, moveId, sureHit)
  local landed, _, hadSubstitute = MechanicsI.hit(battle, attacker, defender, def, moveId, sureHit)
  if not landed or hadSubstitute or (attacker.hp or 0) <= 0 then return end
  local item = defender.item
  if not MechanicsI.isBerry(battle, item) or Link.sticky(battle, defender) then return end
  defender.item = nil
  say(battle, "GleamingMoveset_AteBerryText", attacker, defender, itemName(battle, item))
  MechanicsI.eatBerry(battle, attacker, item)
end

-- What `mon`'s side picked this turn, if it picked a move.
function MechanicsI.chosenMove(battle, mon)
  local st = states[battle]
  return st and st.chosen[battle:sideOf(mon)] or nil
end

function MechanicsI.isDamaging(battle, moveId, categoryOf)
  local def = moveId and battle:moveDef(moveId)
  if not def then return false end
  if categoryOf then
    local ok, category = pcall(categoryOf, moveId, def.type, battle.data.type_chart
      and battle.data.type_chart.types)
    if ok and (category == "physical" or category == "special") then return true end
    if ok and category == "status" then return false end
  end
  return (def.power or 0) > 0
end

function MechanicsI.suckerPunch(categoryOf)
  return function(battle, attacker, defender, def, moveId, sureHit)
    local picked = MechanicsI.chosenMove(battle, defender)
    if battle.firstMover ~= battle:sideOf(attacker) or not picked
        or not MechanicsI.isDamaging(battle, picked, categoryOf) then
      return battle:failText(attacker, defender, "ButItFailedText")
    end
    MechanicsI.hit(battle, attacker, defender, def, moveId, sureHit)
  end
end

-- --------------------------------------------------------------- priority

local function isSucker(battle, moveId)
  local def = moveId and battle:moveDef(moveId)
  return def ~= nil and def.effect == E.SUCKER_PUNCH
end

-- battle.turn_order: Sucker Punch at +1.  Only a turn where one side uses
-- it is touched; at equal priority the rest of the chain decides with both
-- moves read as equal (Quick Claw, Speed, a tie's coin), as Crystal does.
function MechanicsI.turnOrder(nextFn, player, playerDef, enemy, enemyDef, c)
  local battle = c and c.battle
  if not battle then return nextFn() end
  local ps, es = isSucker(battle, c.playerMove), isSucker(battle, c.enemyMove)
  if not ps and not es then return nextFn() end
  local pp = ps and MechanicsI.SUCKER_PUNCH_PRIORITY or battle:movePriority(c.playerMove)
  local ep = es and MechanicsI.SUCKER_PUNCH_PRIORITY or battle:movePriority(c.enemyMove)
  if pp ~= ep then return pp > ep end
  local tie = {}
  for k, v in pairs(c) do tie[k] = v end
  tie.playerMove, tie.enemyMove = nil, nil
  return nextFn(player, playerDef, enemy, enemyDef, tie)
end

-- ---------------------------------------------------------------- the AI
-- One layer, scored like Crystal's own (lower is better; +10 or more takes
-- a move off the table):
--   U-turn, Volt Switch   -1 when the player's moves are beating what is
--                         out and the bench has someone, which is when a
--                         switch is good (Crystal's own switch score);
--   Knock Off             -1 when the player's Pokemon holds an item it can lose;
--   Bug Bite              -1 when it holds a Berry;
--   Trick                 +10 when it would fail; +3 when it would only give
--                         the AI's own item away; -1 when it takes an item
--                         for nothing; +1 otherwise;
--   Sucker Punch          +2 when the player's last move did no damage (it
--                         may well fail), -1 when it did.
MechanicsI.AI_LAYER = "GLEAMING_MOVESET_MECHANICS_I"

local AI = {}

AI[E.SUCKER_PUNCH] = function(_, _, _, view)
  local last = view.context and view.context.playerLastPower
  if last == nil then return 0 end
  return last <= 0 and 2 or -1
end

AI[E.SWITCH_HIT] = function(battle, me)
  local ok, matchup = pcall(battle.playerMatchupScore, battle)
  -- Crystal's switch score starts at 10 (BASE_AI_SWITCH_SCORE) and walks
  -- down for every super-effective move the player has shown.
  if ok and type(matchup) == "number" and matchup < 10 and MechanicsI.canSwitch(battle, me) then
    return -1
  end
  return 0
end

AI[E.KNOCK_OFF] = function(battle, _, foe)
  return (MechanicsI.canLose(foe) and not behindSubstitute(battle, foe)) and -1 or 0
end

AI[E.BUG_BITE] = function(battle, _, foe)
  return (MechanicsI.isBerry(battle, foe.item) and not behindSubstitute(battle, foe)) and -1 or 0
end

AI[E.TRICK] = function(battle, me, foe)
  local mine, theirs = (me.item or "") ~= "", (foe.item or "") ~= ""
  if behindSubstitute(battle, foe) or (not mine and not theirs)
      or (mine and not MechanicsI.canLose(me)) or (theirs and not MechanicsI.canLose(foe)) then
    return 10
  end
  if mine and not theirs then return 3 end
  if theirs and not mine then return -1 end
  return 1
end

function MechanicsI.aiScore(view, def, score)
  local rule = def and AI[def.effect]
  if not rule then return score end
  local battle = current.battle
  if def.effect ~= E.SUCKER_PUNCH and not (battle and battle.enemy and battle.player) then
    return score
  end
  return score + rule(battle, battle and battle.enemy, battle and battle.player, view)
end

-- ------------------------------------------------------------- install

-- `split` is Gleaming Split's exports (categoryOf decides what counts as a
-- damaging move for Sucker Punch).  Returns the effect records, by id.
function MechanicsI.records(split)
  local categoryOf = split and split.categoryOf
  local out = {}
  for id, fn in pairs(run) do out[id] = { kind = "primary", run = fn } end
  out[E.SUCKER_PUNCH] = { kind = "primary", run = MechanicsI.suckerPunch(categoryOf) }
  return out
end

-- The effects and texts go in before the moves that name them.
function MechanicsI.registerContent(mod, split)
  local records = MechanicsI.records(split)
  local ids = {}
  for id in pairs(records) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do mod.content.move_effects:register(id, records[id]) end
  local labels = {}
  for label in pairs(MechanicsI.TEXT) do labels[#labels + 1] = label end
  table.sort(labels)
  for _, label in ipairs(labels) do mod.content.rom_text:register(label, MechanicsI.TEXT[label]) end
  mod.content.ai_classes:register(MechanicsI.AI_LAYER, { kind = "layer", score = MechanicsI.aiScore })
end

function MechanicsI.install(mod)
  -- Outside Trick Room's wrap (src/TrickRoom.lua): priority is settled
  -- here first, and Trick Room only ever sees moves of equal priority.
  mod.hooks:wrap("battle.turn_order", MechanicsI.turnOrder, MechanicsI.TURN_ORDER_PRIORITY)
  mod.events:on("battle.started", function(payload)
    local battle = payload and payload.battle
    if battle then
      current.battle = battle
      states[battle] = nil
    end
  end)
  mod.events:on("battle.turn_started", function(payload)
    local battle = payload and payload.battle
    if not battle then return end
    current.battle = battle
    local p, e = payload.playerAction, payload.enemyAction
    stateOf(battle).chosen = {
      player = p and p.kind == "move" and (p.move or p.id) or nil,
      enemy = e and e.kind == "move" and (e.move or e.id) or nil,
    }
  end)
  mod.events:on("battle.ended", function(payload)
    local battle = payload and payload.battle
    if battle then MechanicsI.restore(battle) end
  end)
end

return MechanicsI
