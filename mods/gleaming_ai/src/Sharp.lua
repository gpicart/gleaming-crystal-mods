-- SHARP (docs/dev/ai-baseline.md, "What PRs 2 to 4 fix", PR 4): the
-- Hard and Ultra trainer AI of Gleaming Crystal (AiSharp, AiValue),
-- written again over Crystal's AI.  On top of IMPROVED:
--
--   * Losing the race to a set-up (Gleaming #901): a move that stops the
--     boost (src/Value.lua's answers) is used from the first stage; when
--     the Pokemon has none, the switch hook (src/Switches.lua) sends in one
--     that wins the race or carries an answer and survives.
--   * Sucker Punch (Gleaming Moveset's) is not used again against a
--     Pokemon that made it fail, while another attack does damage.
--   * No coin flips where one branch plays better: every status and set-up
--     move Value.verdict judges is taken when it moves the race by more than
--     its turn and set aside when an attack plays better; among the
--     attacks, the ones worth the most this turn.  Crystal's own scoring
--     then picks among what is left, which is only moves of equal worth and
--     moves this does not judge (Protect, Substitute, Spikes...).
--   * The poison follow-up (docs/dev/ai-gaps-plan.md, PR 3): while the
--     player's Pokemon is poisoned or seeded, Protect, a healing move and
--     Substitute are "yes" by Value.follow's rules.
--
-- The hook runs inside PR 3's (src/Choices.lua): the knock-out in hand and
-- the clauses have had their say, and the list it reads is the one they
-- left.
local BASE = (...):gsub("%.Sharp$", "")
local Works = require(BASE .. ".Works")
local Record = require(BASE .. ".Record")
local Value = require(BASE .. ".Value")
local Moves = require(BASE .. ".Moves")
local Hits = require(BASE .. ".Hits")

local Sharp = {}

-- Inside Choices (50).
Sharp.PRIORITY = 25
-- Attacks within this share of the best attack's worth count as equal.
Sharp.EQUAL = 0.9

Sharp.stats = Moves.stats
Sharp.stats.sharp = { answer = 0, yes = 0, no = 0, attack = 0, sucker = 0, raceSwitch = 0,
  reasonSwitch = 0, stay = 0, threatSwitch = 0, noTouchSwitch = 0, follow_heal = 0, follow_protect = 0,
  follow_substitute = 0 }
local S = Sharp.stats.sharp

-- Narrows battle:usableMoves(enemy) to `list` for one call of `next`.
local function narrowed(next, battle, list)
  local enemy = battle.enemy
  local own = rawget(battle, "usableMoves")
  local method = battle.usableMoves
  battle.usableMoves = function(self, mon)
    if mon == enemy then return list end
    return method(self, mon)
  end
  local done, chosen = pcall(next, battle)
  battle.usableMoves = own
  if not done then error(chosen, 0) end
  return chosen
end

local function isAttack(b, m)
  local def = b:moveDef(m.id)
  return def ~= nil and Value.damaging(def)
end

-- Did the player's Pokemon use a status move last (Sucker Punch fails
-- into one)?  Gleaming Crystal's AiClause holds it back from then on,
-- before it ever failed too (docs/dev/ai-gaps-plan.md, PR 4).
function Sharp.statusLast(b)
  local last = b:volatile(b.player).lastMove
  local def = last and b:moveDef(last)
  return def ~= nil and not Value.damaging(def)
end

-- `moves` less Sucker Punch when the player's Pokemon made it fail before,
-- or used a status move last, and another attack does damage.
local function withoutSucker(b, moves)
  local r = Record.of(b)
  if not (Record.baited(b, r) or Sharp.statusLast(b)) then return moves end
  local attacks = 0
  for _, m in ipairs(moves) do if isAttack(b, m) then attacks = attacks + 1 end end
  local kept = {}
  for _, m in ipairs(moves) do
    local def = b:moveDef(m.id)
    if def and def.effect == "EFFECT_SUCKER_PUNCH" and attacks > 1 then
      S.sucker = S.sucker + 1
      attacks = attacks - 1
    else
      kept[#kept + 1] = m
    end
  end
  return kept
end

-- Losing the race: the first answer, when the trainer's Pokemon gets to
-- use it (it moves first or lives through the boosted hit).
local function answer(b, moves, v)
  if not Value.losingRace(b) or not (v.first or v.pHits >= 2) then return nil end
  local pick, rank
  for _, m in ipairs(moves) do
    local kind = Value.answer(b, b:moveDef(m.id), v)
    local k = kind and Value.ANSWER_ORDER[kind]
    if k and (not rank or k < rank) then pick, rank = m.id, k end
  end
  return pick
end

-- Sorts `moves` by the race: the status moves worth their turn (`yes`),
-- the attacks with their worth (`attacks`, and the best `top`), and the
-- moves this does not judge (`open`).  The ones an attack beats are
-- dropped.
local function sortOut(b, moves, v)
  local yes, open, attacks, top = {}, {}, {}, 0
  for _, m in ipairs(moves) do
    if isAttack(b, m) then
      local w = Value.attack(b, m)
      if w == nil then open[#open + 1] = m
      else
        attacks[#attacks + 1] = { m = m, w = w }
        if w > top then top = w end
      end
    else
      local verdict = (v.best > 0) and Value.verdict(b, v, m, moves) or nil
      if verdict == "yes" then yes[#yes + 1] = m
      elseif verdict == "no" then S.no = S.no + 1
      else open[#open + 1] = m end
    end
  end
  return yes, open, attacks, top
end

-- The SHARP choice for the list `moves` the earlier layers left: a move id
-- to use at once, or a narrower list for Crystal's scoring (nil: leave the
-- list as it is).  Also used by the tests.
function Sharp.decide(b, moves)
  moves = withoutSucker(b, moves)
  if #moves == 0 then return nil end
  local v = Value.race(b, moves)

  local pick = answer(b, moves, v)
  if pick then
    S.answer = S.answer + 1
    return pick
  end

  local yes, open, attacks, top = sortOut(b, moves, v)
  if #yes > 0 then
    table.sort(yes, function(a, c) return Value.yesRank(b, a) < Value.yesRank(b, c) end)
    S.yes = S.yes + 1
    local kind = Value.followKind(b, yes[1].id)
    if kind then S["follow_" .. kind] = S["follow_" .. kind] + 1 end
    return yes[1].id
  end

  -- The attacks worth the most, and the moves not judged.
  local list = {}
  for _, row in ipairs(attacks) do
    if top <= 0 or row.w >= top * Sharp.EQUAL then list[#list + 1] = row.m end
  end
  for _, m in ipairs(open) do list[#list + 1] = m end
  if #list == 0 then return nil end
  if #list == 1 then
    S.attack = S.attack + 1
    return list[1].id
  end
  if #list == #moves then return nil end
  return list
end

function Sharp.actionHook(enabled)
  return function(next, battle)
    if not enabled(battle) or Works.locked(battle) then return next(battle) end
    local moves = battle:usableMoves(battle.enemy)
    if #moves <= 1 then return next(battle) end
    local ok, choice = pcall(Sharp.decide, battle, moves)
    if not ok or choice == nil then return next(battle) end
    if type(choice) == "string" then return choice end
    return narrowed(next, battle, choice)
  end
end

-- ------------------------------------------------------------ switching
-- For src/Switches.lua, SHARP only.

local function rowFor(b, mon)
  local hp = mon.hp or 0
  local threat = Value.threat(b, mon)
  return { threat = threat, heavy = threat * 2 >= hp, dies = threat >= hp }
end

-- The bench Pokemon to send in when the one out is losing the race and
-- has no answer: one that takes the race over (Value.raceAnswer), the
-- one hurt least by the player's threat first.  nil for none.
-- `barred(index)` leaves a Pokemon out.
function Sharp.raceSwitch(b, barred)
  if not Value.losingRace(b) then return nil end
  local e = b.enemy
  if (e.hp or 0) * 3 <= (e.maxHp or (e.stats and e.stats.hp) or 1) then return nil end
  if Value.hasAnswer(b, e) then return nil end
  local best, bestThreat
  for index, mon in ipairs(b.enemyParty or {}) do
    if index ~= b.enemyIndex and (mon.hp or 0) > 0 and not mon.isEgg and not (barred and barred(index)) then
      local ok, yes = pcall(Value.raceAnswer, b, mon)
      if ok and yes then
        local share = Value.threat(b, mon) / math.max(1, mon.hp or 1)
        if not best or share < bestThreat then best, bestThreat = index, share end
      end
    end
  end
  if best then S.raceSwitch = S.raceSwitch + 1 end
  return best
end

-- Crystal's switch, with a reason: the incoming Pokemon keeps more than
-- half its HP against the player's threat and takes it better than the
-- one out (unless the one out falls to it anyway).  Crystal's own target
-- when it passes, else the passing bench Pokemon hurt least; nil (stay)
-- when none passes.
function Sharp.reasonedTarget(b, target, barred)
  local current = rowFor(b, b.enemy)
  local function passes(index)
    local mon = b.enemyParty[index]
    if not mon or (mon.hp or 0) <= 0 or mon.isEgg or index == b.enemyIndex then return false end
    if barred and barred(index) then return false end
    local row = rowFor(b, mon)
    if row.heavy then return false end
    if current.dies then return true end
    return row.threat / math.max(1, mon.hp) < current.threat / math.max(1, b.enemy.hp or 1)
  end
  if target and passes(target) then
    S.reasonSwitch = S.reasonSwitch + 1
    return target
  end
  local best, bestShare
  for index, mon in ipairs(b.enemyParty or {}) do
    if passes(index) then
      local share = Value.threat(b, mon) / math.max(1, mon.hp or 1)
      if not best or share < bestShare then best, bestShare = index, share end
    end
  end
  if best then S.reasonSwitch = S.reasonSwitch + 1 else S.stay = S.stay + 1 end
  return best
end

-- The bench Pokemon hurt least by the player's threat among those that
-- keep more than half their HP against it and pass `only(mon)`; nil for
-- none.
local function safest(b, barred, only)
  local best, bestShare
  for index, mon in ipairs(b.enemyParty or {}) do
    if index ~= b.enemyIndex and (mon.hp or 0) > 0 and not mon.isEgg
        and not (barred and barred(index)) and (not only or only(mon)) then
      local row = rowFor(b, mon)
      if not row.heavy then
        local share = row.threat / math.max(1, mon.hp or 1)
        if not best or share < bestShare then best, bestShare = index, share end
      end
    end
  end
  return best
end
Sharp.safest = safest

-- Does one of `moves` (the enemy's working moves) knock the player's
-- Pokemon out at the lowest roll with a higher priority than the player's
-- shown knock-out (`koPriority`)?
local function priorityFirst(b, moves, koPriority)
  for _, m in ipairs(moves or {}) do
    local def = b:moveDef(m.id)
    local pr = b.movePriority and b:movePriority(m.id) or 0
    if def and Value.damaging(def) and pr > (koPriority or 0) then
      local ok, d = pcall(Hits.damage, b, b.enemy, b.player, m.id, "min")
      if ok and d and d >= (b.player.hp or 0) and (b.player.hp or 0) > 0 then return true end
    end
  end
  return false
end

-- The threat (Gleaming Crystal's AiSharp.wantsSwitch): a move the player
-- has shown knocks the Pokemon out before it moves (`c.fallsFirst`), it has
-- no priority knock-out that goes first, and it is above a third of its HP
-- (lower, it falls soon and its replacement comes in for free).  The bench
-- Pokemon that keeps more than half its HP against the player's threat and
-- is hurt least comes in; nil (stay) for none.  `c` is Clauses.context.
function Sharp.threatSwitch(b, c, barred)
  if not c.fallsFirst then return nil end
  if c.hp * 3 <= c.max then return nil end
  if priorityFirst(b, c.moves, c.koPriority) then return nil end
  local index = safest(b, barred)
  if index then S.threatSwitch = S.threatSwitch + 1 end
  return index
end

-- How hard `def` (used by `mon`) hits the player's Pokemon by type, Crystal's
-- tenths: 10 neutral, 5 half, 2 a quarter.  Fixed damage and typeless
-- effects count as neutral.
Sharp.FIXED = { EFFECT_STATIC_DAMAGE = true, EFFECT_LEVEL_DAMAGE = true, EFFECT_PSYWAVE = true,
  EFFECT_SUPER_FANG = true, EFFECT_COUNTER = true, EFFECT_MIRROR_COAT = true }
function Sharp.hitMultiplier(b, mon, def)
  if Sharp.FIXED[def.effect] then return 10 end
  return Works.multiplier(b, mon, def)
end

-- Does one of `mon`'s working attacks hit the player's Pokemon better than
-- a quarter?  nil when it has no working attack at all.
function Sharp.touches(b, mon)
  local any = false
  local ok = Works.split(b, mon)
  for _, m in ipairs(ok) do
    local def = b:moveDef(m.id)
    if def and Value.damaging(def) then
      any = true
      if Sharp.hitMultiplier(b, mon, def) > Sharp.QUARTER then return true end
    end
  end
  if not any then return nil end
  return false
end
Sharp.QUARTER = 2

-- No attack touches (Gleaming Crystal's AiSharp.touches): every working
-- attack of the Pokemon out hits the player's at a quarter or less, and a
-- bench Pokemon with one that hits better keeps more than half its HP
-- against the player's threat: the one hurt least comes in.  An immunity
-- alone is src/Moves.lua's stuck switch (IMPROVED too).
function Sharp.noTouchSwitch(b, barred)
  if Sharp.touches(b, b.enemy) ~= false then return nil end
  local index = safest(b, barred, function(mon)
    local ok, yes = pcall(Sharp.touches, b, mon)
    return ok and yes == true
  end)
  if index then S.noTouchSwitch = S.noTouchSwitch + 1 end
  return index
end

-- Crystal's matchup switch with no coin (Gleaming Crystal's SWITCH_1..3
-- roll sites on HARD): a mild loss ($10) stays, $20 and $30 switch, for a
-- class with a switch style.
function Sharp.matchupSwitch(attributes, score)
  if (score or 0) < 0x20 then return false end
  local Ai = require("src.battle.gen2.Ai")
  if (Ai.switchFlagsOf(attributes) or 0) == 0 then return false end
  return true
end

return Sharp
