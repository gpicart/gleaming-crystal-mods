-- The bosses' own teams on Hard and Ultra (docs/dev/ai-scaling-difficulty-plan.md,
-- gleaming_difficulty PRs 3 and 4): hand-written rows that replace a boss's
-- Pokemon, its moves and its held item.  One data file a wave in
-- src/teams/, keyed by Crystal's member id, rows in slot order:
--   { species = "PIDGEOTTO", moves = { ... }, item = "BERRY", evs = { ... } }
-- The level is the one the battle built (Crystal's, or gleaming_scaling's
-- raise); the DVs and the share stay src/Difficulty.lua's.
local Teams = {}

Teams.WAVES = {}

function Teams.register(rows)
  Teams.WAVES[#Teams.WAVES + 1] = rows
end

-- The early bosses' stage (gpicart): the player's badges when they are met
-- and the most power a move of their written team may have (60 until
-- Bugsy, 65 for Whitney, 80 for Morty, free from Chuck on).  A key is a
-- member id, or the prefix of the rival's three teams.  tools/boss_audit.lua
-- builds these teams at these badges and fails a move over the cap.
Teams.STAGES = {
  FALKNER1 = { badges = 0, cap = 60 },
  RIVAL1_2_ = { badges = 1, cap = 60 },
  BUGSY1 = { badges = 1, cap = 60 },
  WHITNEY1 = { badges = 2, cap = 65 },
  RIVAL1_3_ = { badges = 3, cap = 80 },
  MORTY1 = { badges = 3, cap = 80 },
}

function Teams.stage(memberId)
  if type(memberId) ~= "string" then return nil end
  for key, stage in pairs(Teams.STAGES) do
    if memberId == key or (key:sub(-1) == "_" and memberId:sub(1, #key) == key) then return stage end
  end
  return nil
end

-- ULTRA's extra Pokemon (PR 5, src/teams/ultra.lua): keyed like
-- Teams.STAGES, a member id or the prefix of the rival's teams.
Teams.EXTRAS = {}
Teams.SIX = 6

function Teams.registerExtras(rows)
  for key, list in pairs(rows) do Teams.EXTRAS[key] = list end
end

function Teams.extrasOf(memberId)
  if type(memberId) ~= "string" then return nil end
  if Teams.EXTRAS[memberId] then return Teams.EXTRAS[memberId] end
  for key, list in pairs(Teams.EXTRAS) do
    if key:sub(-1) == "_" and memberId:sub(1, #key) == key then return list end
  end
  return nil
end

function Teams.of(memberId)
  for i = #Teams.WAVES, 1, -1 do
    local rows = Teams.WAVES[i][memberId]
    if rows then return rows end
  end
  return nil
end

-- Is `species` the same as `wanted` or an evolution of it?  (A boss's
-- Pokemon gleaming_scaling already evolved keeps its new species.)
local function evolvedFrom(pokemon, wanted, species, depth)
  if wanted == species then return true end
  if (depth or 0) > 4 then return false end
  local def = pokemon and pokemon[wanted]
  for _, row in ipairs(type(def) == "table" and def.evolutions or {}) do
    local into = row.into or row.species
    if into and evolvedFrom(pokemon, into, species, (depth or 0) + 1) then return true end
  end
  return false
end
Teams.evolvedFrom = evolvedFrom

-- Replaces the team (in place) with its written rows.
--   env.pokemon            the game's species records
--   env.build(species, level, moves, item)   a new party Pokemon
-- Returns how many Pokemon were written.
function Teams.apply(memberId, party, env)
  local rows = type(memberId) == "string" and Teams.of(memberId)
  if not rows or type(party) ~= "table" then return 0 end
  local lastLevel = 5
  for i, row in ipairs(rows) do
    local mon = party[i]
    local level = mon and tonumber(mon.level) or lastLevel
    lastLevel = level
    local species = row.species
    if mon and evolvedFrom(env.pokemon, row.species, mon.species) then species = mon.species end
    local built = not (mon and mon.isEgg) and env.build(species, level, row.moves, row.item)
    if built then
      if mon then
        built.gleamingRaisedFrom = mon.gleamingRaisedFrom
        built.gleamingEvolvedFrom = mon.gleamingEvolvedFrom
      end
      built.gleamingTeamRow = row
      party[i] = built
    end
  end
  for i = #party, #rows + 1, -1 do party[i] = nil end
  return #rows
end

-- ULTRA: fills the team up to six (in place) with its extra rows, before
-- its last Pokemon, at its lowest level.  Same `env` as Teams.apply.
-- Returns how many Pokemon were added.
function Teams.fill(memberId, party, env)
  local extras = Teams.extrasOf(memberId)
  if not extras or type(party) ~= "table" or #party == 0 or #party >= Teams.SIX then return 0 end
  local lowest
  for _, mon in ipairs(party) do
    local level = tonumber(mon.level)
    if level and (not lowest or level < lowest) then lowest = level end
  end
  local last = table.remove(party)
  local added = 0
  for _, row in ipairs(extras) do
    if #party + 1 >= Teams.SIX then break end
    local built = env.build(row.species, lowest or 5, row.moves, row.item)
    if built then
      built.gleamingTeamRow = row
      built.gleamingUltraExtra = true
      party[#party + 1] = built
      added = added + 1
    end
  end
  party[#party + 1] = last
  return added
end

return Teams
