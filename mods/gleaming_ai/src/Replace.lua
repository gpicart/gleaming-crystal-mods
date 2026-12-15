-- The Pokemon a trainer sends in after one of its own faints (PR 5).
--
-- gen1recomp sends the party's first able Pokemon (Battle.firstHealthy)
-- and has no hook for this choice, so the engine's Battle:forcedReplacement
-- is wrapped (src/Patch.lua, permission engine_internals) and, for the
-- enemy's side only, handed another party index:
--
--   IMPROVED  the bench Pokemon whose working attacks hit the player's
--             Pokemon hardest by type, then the one that takes the
--             player's types best (Works.bestBench, the pick PR 2 uses when
--             nothing works); the party's order on a tie.
--   SHARP     the damage race (src/Value.lua): against a player at +2 or
--             more, a Pokemon that takes the race over; otherwise one that
--             wins the race (knocks the player's out in fewer hits than it
--             takes, or as many and moving first), the quickest knock-out
--             first; with none, among those that get to act (live through
--             one of the player's hits, or move first) the one that comes
--             closest to winning it (fewest hits short), then the one hurt
--             least; when none gets to act, the least of them (lowest
--             level, then the party's order), so the ace is kept for later
--             and not thrown in for nothing (a Meganium into an Arcanine).
--
-- CRYSTAL, wild battles, the Battle Tower and link battles keep the
-- engine's pick, and so does the replacement after both Pokemon fainted
-- together: the trainer would be choosing after seeing the player's.
local BASE = (...):gsub("%.Replace$", "")
local Works = require(BASE .. ".Works")
local Value = require(BASE .. ".Value")
local Moves = require(BASE .. ".Moves")
local Log = require(BASE .. ".Log")

local Replace = {}

Replace.stats = Moves.stats
Replace.stats.replaced = { improved = 0, sharp = 0, changed = 0 }
local S = Replace.stats.replaced

local function alive(mon) return mon and not mon.isEgg and (mon.hp or 0) > 0 end

-- The race of each live bench Pokemon against the player's: { index, mon,
-- threat, share (of its HP), best, eHits, pHits, first }.
local function rows(b)
  local p = b.player
  local ok, theirs = pcall(b.effectiveSpeed, b, p)
  theirs = ok and theirs or 0
  local out = {}
  for index, mon in ipairs(b.enemyParty or {}) do
    if index ~= b.enemyIndex and alive(mon) then
      local c = { index = index, mon = mon }
      c.threat = Value.threat(b, mon)
      c.share = c.threat / math.max(1, mon.hp or 1)
      c.best = Value.asBench(b, mon, function() return Value.bestHit(b, mon) end)
      c.eHits = Value.hitsFor(p.hp, c.best)
      c.pHits = Value.hitsFor(mon.hp, c.threat)
      c.first = ((mon.stats and mon.stats.speed) or 0) > theirs
      out[#out + 1] = c
    end
  end
  return out
end

-- The row the player's threat hurts least among those `keep` keeps.
local function leastHurt(list, keep)
  local pick
  for _, c in ipairs(list) do
    if (not keep or keep(c)) and (not pick or c.share < pick.share) then pick = c end
  end
  return pick
end

local function wins(c) return c.best > 0 and (c.eHits < c.pHits or (c.eHits == c.pHits and c.first)) end

-- The quickest knock-out among the rows that win the race.
local function winner(list)
  local pick
  for _, c in ipairs(list) do
    if wins(c) and (not pick or c.eHits < pick.eHits or (c.eHits == pick.eHits and c.share < pick.share)) then
      pick = c
    end
  end
  return pick
end

-- How far a row is from winning the race: the hits it is short, half a
-- hit more when it moves second (wins() takes a tie moving first).
local function short(c) return c.eHits - c.pHits + (c.first and 0 or 0.5) end

-- Losing anyway, among the rows that get to act (live through one hit or
-- move first): the one closest to winning, then the one hurt least.
local function closest(list)
  local pick
  for _, c in ipairs(list) do
    if c.best > 0 and (c.pHits >= 2 or c.first) then
      if not pick or short(c) < short(pick) or (short(c) == short(pick) and c.share < pick.share) then
        pick = c
      end
    end
  end
  return pick
end

-- None gets to act: the least of them, lowest level first, then the
-- party's order (a trainer's ace is last and highest).
local function least(list)
  local pick
  for _, c in ipairs(list) do
    if not pick or (c.mon.level or 0) < (pick.mon.level or 0) then pick = c end
  end
  return pick
end

-- The bench Pokemon by the race, or nil for none that can be read.
function Replace.sharp(b)
  if not alive(b.player) then return nil end
  local list = rows(b)
  if #list == 0 then return nil end
  -- A boosted player: one that takes the race over.
  if Value.playerBoost(b) >= 2 then
    local pick = leastHurt(list, function(c)
      local ok, yes = pcall(Value.raceAnswer, b, c.mon)
      return ok and yes
    end)
    if pick then return pick.index end
  end
  -- One that wins the race; with none, the one closest to it among those
  -- that get to act; with none of those either, the least of them.
  local pick = winner(list) or closest(list) or least(list)
  return pick and pick.index or nil
end

-- The party index to send in and which rule chose it ("sharp" or
-- "improved"), or nil for the engine's own.  `sharp`: SHARP plays this
-- battle.
function Replace.pick(b, sharp)
  if b.wild or not b.trainer or b.linkBattle then return nil end
  if not alive(b.player) then return nil end
  if sharp then
    local ok, index = pcall(Replace.sharp, b)
    if ok and index then
      S.sharp = S.sharp + 1
      return index, "sharp"
    end
  end
  local ok, index = pcall(Works.bestBench, b)
  if ok and index then
    S.improved = S.improved + 1
    return index, "improved"
  end
  return nil
end

-- Wraps Battle:forcedReplacement.  `improved(b)` and `sharp(b)` say which
-- level plays the battle.
function Replace.install(Patch, Battle, improved, sharp)
  return Patch.wrap(Battle, "forcedReplacement", "gleaming_ai.replace",
    function(original, self, side, index, noOffer, ...)
      local why
      if side == "enemy" and not noOffer and type(self) == "table" and improved(self) then
        local ok, pick, rule = pcall(Replace.pick, self, sharp(self))
        if ok and pick then
          if pick ~= tonumber(index) then S.changed = S.changed + 1 end
          index = pick
          why = { Log.word("replaced." .. rule) }
        end
      end
      local out = original(self, side, index, noOffer, ...)
      if side == "enemy" and out and type(self) == "table" then
        Log.replaced(self, self.enemy, why or { "first able" })
      end
      return out
    end)
end

return Replace
