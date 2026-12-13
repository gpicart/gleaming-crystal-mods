-- Gleaming Daily PR 6 (docs/dev/events-plan.md): the Champion's challenger.
-- The rule (tier by streak, level, pick, prizes, the record) and the
-- written teams' shape, with Gleaming Abilities' species table for the
-- ability slots.
--
-- No ROM.  The real game, and every move against Crystal's records, is the
-- driver's (tests/drivers/challenger.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Challenger = require("mods.gleaming_daily.src.Challenger")
local Teams = require("mods.gleaming_daily.src.ChallengerTeams")
local Species = require("mods.gleaming_abilities.src.Species").BY_SPECIES

-- ---------------------------------------------------------- tier, level

T.eq(Teams.tier(0), 1, "no defense: tier 1")
T.eq(Teams.tier(4), 1, "four defenses: tier 1")
T.eq(Teams.tier(5), 2, "five: tier 2")
T.eq(Teams.tier(19), 3, "nineteen: tier 3")
T.eq(Teams.tier(20), 4, "twenty: tier 4")
T.eq(Teams.tier(300), 4, "and on")
T.eq(Challenger.level(50, 0), 70, "a weak party: 70")
T.eq(Challenger.level(80, 3), 83, "a strong party: its top + the streak")
T.eq(Challenger.level(70, 50), 100, "never past 100")

-- ---------------------------------------------------------- prizes, record

T.eq(table.concat(Challenger.prizes(1), ","), "NUGGET", "a win: a NUGGET")
T.eq(table.concat(Challenger.prizes(5), ","), "NUGGET,PP_UP", "the fifth: a PP UP too")
T.eq(table.concat(Challenger.prizes(10), ","), "NUGGET,RARE_CANDY", "the tenth: a RARE CANDY")
T.eq(table.concat(Challenger.prizes(15), ","), "NUGGET,PP_UP", "in turn")
local r = Challenger.after(nil, true)
T.eq(r.streak .. "/" .. r.best, "1/1", "a first win")
r = Challenger.after({ streak = 7, best = 9 }, true)
T.eq(r.streak .. "/" .. r.best, "8/9", "a win under the best")
r = Challenger.after({ streak = 12, best = 12 }, false)
T.eq(r.streak .. "/" .. r.best, "0/12", "a loss: back to 0, the best kept")

-- ---------------------------------------------------------- the teams

T.eq(#Teams.TEAMS, 4, "four tiers")
local LEGEND = { ARTICUNO = true, ZAPDOS = true, MOLTRES = true, RAIKOU = true, ENTEI = true, SUICUNE = true,
  MEWTWO = true }
local PSEUDO = { DRAGONITE = true, TYRANITAR = true }
local used = {}
for tier, list in ipairs(Teams.TEAMS) do
  T.eq(#list, 6, ("tier %d: six teams"):format(tier))
  for i, team in ipairs(list) do
    local name = ("tier %d team %d"):format(tier, i)
    T.check(Challenger.classRow(team[1]) ~= nil, name .. ": a wanderer class")
    T.eq(#team[2], 6, name .. ": six Pokemon")
    local seen, sleepers, legends, pseudos = {}, 0, 0, 0
    for _, sp in ipairs(team[2]) do
      used[sp] = true
      if seen[sp] then T.check(false, name .. ": " .. sp .. " twice") end
      seen[sp] = true
      if LEGEND[sp] then legends = legends + 1 end
      if PSEUDO[sp] then pseudos = pseudos + 1 end
      local set = Teams.SETS[sp]
      if set then
        for _, mv in ipairs(set.moves) do
          if mv == "SLEEP_POWDER" or mv == "HYPNOSIS" or mv == "SING" or mv == "LOVELY_KISS" or mv == "SPORE" then
            sleepers = sleepers + 1
          end
        end
      end
    end
    if sleepers > 1 then T.check(false, ("%s: one sleeper (%d)"):format(name, sleepers)) end
    T.eq(legends, tier == 4 and 1 or 0, name .. ": legendaries")
    if tier >= 3 then T.check(pseudos >= 1, name .. ": a pseudo-legendary") end
  end
end
for sp, set in pairs(Teams.SETS) do
  T.check(used[sp], sp .. ": in a team")
  T.eq(#set.moves, 4, sp .. ": four moves")
  local seen = {}
  for _, mv in ipairs(set.moves) do
    if seen[mv] then T.check(false, sp .. ": " .. mv .. " twice") end
    seen[mv] = true
    if mv == "RETURN" or mv == "FRUSTRATION" or mv == "HIDDEN_POWER" or mv == "MEAN_LOOK" then
      T.check(false, sp .. ": " .. mv)
    end
  end
  T.check(set.item ~= "BRIGHTPOWDER" and set.item ~= "QUICK_CLAW" and set.item ~= "KINGS_ROCK", sp .. ": no luck item")
  local abilities = Species[sp]
  T.check(abilities ~= nil and abilities[set.slot] ~= nil, ("%s: ability slot %d"):format(sp, set.slot))
  T.check(sp ~= "HO_OH" and sp ~= "LUGIA", sp .. ": never Ho-Oh or Lugia")
end

-- ---------------------------------------------------------- the pick

local seenTeam = {}
for day = 1, 60 do
  local c = Challenger.pick(0, day, 12345)
  T.check(c ~= nil and c.tier == 1, "day " .. day .. ": a tier-1 challenger")
  seenTeam[c.index] = true
  local again = Challenger.pick(0, day, 12345)
  if again.index ~= c.index or again.name ~= c.name then T.check(false, "the same day, the same one") end
end
local n = 0
for _ in pairs(seenTeam) do n = n + 1 end
T.check(n >= 4, "sixty days show most teams (" .. n .. ")")
T.eq(Challenger.pick(25, 3, 1).tier, 4, "a long streak: tier 4")

-- Battle Points with Gleaming Frontier: 3, one more every five, 10 at most.
T.eq(Challenger.bp(1), 3, "a first win: 3 BP")
T.eq(Challenger.bp(4), 3, "four: 3 BP")
T.eq(Challenger.bp(5), 4, "five: 4 BP")
T.eq(Challenger.bp(19), 6, "nineteen: 6 BP")
T.eq(Challenger.bp(35), 10, "thirty-five: 10 BP")
T.eq(Challenger.bp(200), 10, "never above 10")

T.finish("gleaming_daily challenger")
