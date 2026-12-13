-- The Champion's challenger: once Red is beaten, one trainer a day waits
-- in the Indigo Plateau's Pokemon Center to take the player's title.  Talk
-- to fight; one fight a day.  The fight can be lost without a whiteout (no
-- money lost, the party healed after it, won or lost).
--
--   * the streak: every win adds one, a loss sets it back to 0, a day
--     without a fight leaves it as it is; the best streak is kept too;
--   * the team: one of the six written teams of the streak's tier
--     (src/ChallengerTeams.lua), always its written moves and items; HARD
--     and ULTRA add Gleaming Difficulty's training;
--   * the level: the higher of 70 and the player's strongest Pokemon, plus
--     one a defense, up to 100;
--   * the prize: Crystal's money for the class and a NUGGET a win; every
--     fifth win in a row a PP UP or a RARE CANDY too, in turn.
--
-- The trainer's class and name come from the wanderer's tables
-- (src/WandererTeams.lua, src/Wanderer.lua).  Chosen from the day and the
-- trainer ID like every daily event.
local Today = require((...):gsub("Challenger$", "Today"))
local Teams = require((...):gsub("Challenger$", "ChallengerTeams"))
local Wanderer = require((...):gsub("Challenger$", "Wanderer"))

local Challenger = {}

Challenger.SALT = "challenger"
Challenger.MEMBER = "GLEAMING_DAILY_CHALLENGER"
Challenger.MAP = "INDIGO_PLATEAU_POKECENTER_1F"
Challenger.RED = "RED"
Challenger.PRIZE = "NUGGET"
Challenger.BONUS_EVERY = 5
-- Battle Points a win pays with Gleaming Frontier: BP, one more every
-- BONUS_EVERY defenses, BP_MAX at most.
Challenger.BP, Challenger.BP_MAX = 3, 10
Challenger.BONUS = { "PP_UP", "RARE_CANDY" }
Challenger.Teams = Teams

-- 18 glyphs a line.
Challenger.GREETINGS = {
  "So you're the one\nwho beat RED.\fYour title ends\nhere. Let's go!",
  "I came all the\nway up here for\vthis battle.\fChampion, I\nchallenge you!",
  "They say no one\ncan beat you.\fI'll be the one\nwho does!",
}
Challenger.WIN = "You really are\nthe CHAMPION..."
Challenger.LOSS = "The title is mine\nnow! Come back\vtomorrow!"
Challenger.AFTER_WIN = "Take this. I'll\nbe back stronger."
Challenger.AFTER_LOSS = "Rest your team.\nI'll be waiting\vfor a rematch."

-- The class row of the wanderer's table for a class id (sprite, gender).
function Challenger.classRow(class)
  for _, row in ipairs(Wanderer.Teams.CLASSES) do
    if row.class == class then return row end
  end
  return nil
end

-- The day's challenger for a streak: { team, classRow, name, greeting,
-- tier, day }.
function Challenger.pick(streak, day, tid)
  local tier = Teams.tier(streak)
  local list = Teams.TEAMS[tier]
  local index = Today.roll(#list, day, tid, Challenger.SALT, "team", tier) + 1
  local team = list[index]
  local row = Challenger.classRow(team[1])
  if not row then return nil end
  return {
    team = team, classRow = row, tier = tier, index = index, day = day,
    name = Today.pick(Wanderer.NAMES[row.gender] or Wanderer.NAMES.m, day, tid, Challenger.SALT, "name"),
    greeting = Today.roll(#Challenger.GREETINGS, day, tid, Challenger.SALT, "greeting") + 1,
  }
end

-- The battle level: the higher of ChallengerTeams.LEVEL and the party's
-- strongest Pokemon, plus the streak, up to 100.
function Challenger.level(partyTop, streak)
  local base = math.max(Teams.LEVEL, tonumber(partyTop) or 0)
  return math.min(100, base + math.max(0, tonumber(streak) or 0))
end

-- The items a win pays when it makes the streak `streak` (the streak after
-- the win): the NUGGET, and every BONUS_EVERY-th win a bonus in turn.
function Challenger.prizes(streak)
  local out = { Challenger.PRIZE }
  streak = tonumber(streak) or 0
  if streak > 0 and streak % Challenger.BONUS_EVERY == 0 then
    local n = math.floor(streak / Challenger.BONUS_EVERY)
    out[2] = Challenger.BONUS[(n - 1) % #Challenger.BONUS + 1]
  end
  return out
end

-- The Battle Points of the win that makes `streak`.
function Challenger.bp(streak)
  streak = math.max(0, math.floor(tonumber(streak) or 0))
  return math.min(Challenger.BP_MAX, Challenger.BP + math.floor(streak / Challenger.BONUS_EVERY))
end

-- The record after a fight: { streak, best }.
function Challenger.after(record, won)
  local streak = tonumber(record and record.streak) or 0
  local best = tonumber(record and record.best) or 0
  if won then
    streak = streak + 1
  else
    streak = 0
  end
  return { streak = streak, best = math.max(best, streak) }
end

return Challenger
