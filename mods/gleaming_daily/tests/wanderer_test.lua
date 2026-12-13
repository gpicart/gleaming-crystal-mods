-- Gleaming Daily PR 5 (docs/dev/events-plan.md): the wandering trainer.
-- The rule (tier, level, pick, the save round trip, HARD's training) and
-- the written teams' shape, with Gleaming Abilities' species table for the
-- ability slots.
--
-- No ROM.  The real game, and every move against Crystal's records, is the
-- driver's (tests/drivers/wanderer.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Wanderer = require("mods.gleaming_daily.src.Wanderer")
local Teams = require("mods.gleaming_daily.src.WandererTeams")
local Species = require("mods.gleaming_abilities.src.Species").BY_SPECIES

-- ---------------------------------------------------------- tiers, level

T.eq(Wanderer.tier(1), 0, "one badge: no wanderer")
T.eq(Wanderer.tier(2), 1, "two badges: tier 1")
T.eq(Wanderer.tier(5), 2, "five badges: tier 2")
T.eq(Wanderer.tier(7), 3, "seven badges: tier 3")
T.eq(Wanderer.tier(16), 4, "sixteen badges: tier 4")
T.eq(Wanderer.level({ 9, 16 }), 18, "Falkner and Bugsy beaten: Bugsy's 16 + 2")
T.eq(Wanderer.level({ 40, 25, 50 }), 52, "the strongest beaten ace counts")
T.eq(Wanderer.level({}), 18, "no ace known: tier 1's lowest level")

-- ---------------------------------------------------------- the teams

T.eq(#Teams.CLASSES, 10, "ten classes")
local seenClass, rows = {}, 0
for _, c in ipairs(Teams.CLASSES) do
  T.check(not seenClass[c.class], c.class .. " once")
  seenClass[c.class] = true
  T.eq(#c.members, 6, c.class .. ": six members")
  for tier = 1, 4 do
    local team = Teams.team(c, tier, false)
    if #team ~= tier + 2 then T.check(false, ("%s tier %d: %d Pokemon"):format(c.class, tier, #team)) end
    local six = Teams.team(c, tier, true)
    if #six ~= (tier >= 3 and 6 or tier + 2) then
      T.check(false, ("%s tier %d ULTRA: %d Pokemon"):format(c.class, tier, #six))
    end
    local sleepers = 0
    for _, r in ipairs(six) do
      rows = rows + 1
      local list = Species[r.species]
      if not (list and list[r.slot]) then
        T.check(false, ("%s %s: ability slot %d"):format(c.class, r.species, r.slot))
      end
      if #r.moves ~= 4 then T.check(false, ("%s %s: four moves"):format(c.class, r.species)) end
      for _, mv in ipairs(r.moves) do
        if mv == "RETURN" or mv == "FRUSTRATION" or mv == "HIDDEN_POWER" or mv == "MEAN_LOOK" then
          T.check(false, ("%s %s: %s is left out"):format(c.class, r.species, mv))
        end
        if mv == "SLEEP_POWDER" or mv == "HYPNOSIS" or mv == "SING" or mv == "LOVELY_KISS" or mv == "SPORE" then
          sleepers = sleepers + 1
        end
      end
    end
    if sleepers > 1 then T.check(false, ("%s tier %d: one sleeper (%d)"):format(c.class, tier, sleepers)) end
  end
end
T.check(rows > 150, ("every team's rows checked (%d)"):format(rows))

-- ---------------------------------------------------------- the pick

local walked = { ROUTE_30 = true, ROUTE_31 = true }
local function env(day, avoid)
  return { routes = { "ROUTE_29", "ROUTE_30", "ROUTE_31" }, visited = function(m) return walked[m] == true end,
    avoid = avoid, cells = function() return { { x = 4, y = 5 }, { x = 7, y = 8 } } end,
    day = day, trainerId = 4242, items = { PP_UP = {}, NUGGET = {} } }
end
local classes, maps = {}, {}
for day = 1, 300 do
  local w = Wanderer.pick(env(day, "ROUTE_31"))
  if w.map ~= "ROUTE_30" then T.check(false, "day " .. day .. ": a walked route that is not the alpha's") end
  classes[w.classRow.class] = true
  if w.prize ~= "PP_UP" and w.prize ~= "NUGGET" then T.check(false, "a prize the game has") end
  local again = Wanderer.pick(env(day, "ROUTE_31"))
  if again.name ~= w.name or again.x ~= w.x or again.classRow ~= w.classRow then
    T.check(false, "day " .. day .. ": the same wanderer twice")
  end
  maps[Wanderer.pick(env(day)).map] = true
end
local n = 0
for _ in pairs(classes) do n = n + 1 end
T.check(n == 10, ("every class comes up (%d)"):format(n))
T.check(maps.ROUTE_30 and maps.ROUTE_31 and not maps.ROUTE_29, "only walked routes")
walked = {}
T.eq(Wanderer.pick(env(1)), nil, "no route walked: no wanderer")

local w = Wanderer.pick({ routes = { "ROUTE_30" }, visited = function() return true end,
  cells = function() return { { x = 1, y = 2 } } end, day = 9, trainerId = 1 })
local back = Wanderer.fromSave(Wanderer.toSave(w, 1))
T.check(back and back.classRow == w.classRow and back.name == w.name and back.x == 1, "kept in the save and back")
T.eq(Wanderer.fromSave({ class = "NOBODY" }), nil, "an unknown class reads as none")

-- ---------------------------------------------------------- HARD

local calls = {}
local Fake = {
  share = function(_, badges) return badges >= 2 and 2 or 0 end,
  side = function() return "physical" end,
  fullSpread = function() return { attack = 252 }, "attack" end,
  raiseDVs = function(dvs) dvs.attack = 15 end,
  atShare = function(full, share) return { attack = full.attack * share / 3 } end,
}
local party = { { species = "GROWLITHE", dvs = { attack = 9 } }, { species = "FLAAFFY", dvs = { attack = 9 } } }
local trained = Wanderer.train(party, Fake, 2, 2, {
  base = function() return {} end, categoryOf = function() end, moves = {},
  setEvs = function(mon, spread) calls[#calls + 1] = mon.species .. ":" .. spread.attack end,
})
T.eq(trained, 2, "HARD trains the whole team")
T.eq(table.concat(calls, ","), "GROWLITHE:168,FLAAFFY:168", "at the difficulty's share")
T.eq(party[1].dvs.attack, 15, "the DVs raised")
T.eq(Wanderer.train(party, Fake, 2, 0, { base = function() return {} end }), 0, "no share: nothing")

T.finish("gleaming_daily wanderer")
