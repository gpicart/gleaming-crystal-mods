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

-- Moves a boss may have over its stage's cap, as gpicart chose them:
-- { [member id] = { [species] = { [move] = true } } }.
Teams.CAP_EXCEPTIONS = {
  -- Gleaming Moveset's Miltank keeps Play Rough (90) at Whitney (2026-12-08).
  WHITNEY1 = { MILTANK = { PLAY_ROUGH = true } },
}

function Teams.overCapAllowed(memberId, species, move)
  local byBoss = Teams.CAP_EXCEPTIONS[memberId]
  local bySpecies = byBoss and byBoss[species]
  return bySpecies and bySpecies[move] == true or false
end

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

-- The moves with gleaming_moveset's lists (PR 6, src/teams/moveset.lua):
-- keyed like Teams.EXTRAS, then by a row's species (a list of lists when a
-- species is in the team more than once, in slot order).
Teams.MOVESET = {}

function Teams.registerMoveset(rows)
  for key, list in pairs(rows) do Teams.MOVESET[key] = list end
end

-- The bosses' abilities (src/teams/abilities.lua, gleaming_abilities PR
-- 13): { [species] = ability id }.
Teams.ABILITIES = {}

function Teams.registerAbilities(rows)
  for species, id in pairs(rows) do Teams.ABILITIES[species] = id end
end

-- Writes each written Pokemon's slot (Teams.apply's and Teams.fill's, the
-- ones with gleamingTeamRow) through Gleaming Abilities' exports `ab`
-- (list, setSlot).  Returns how many it wrote.
function Teams.giveAbilities(party, ab)
  if type(party) ~= "table" or type(ab) ~= "table" or not (ab.list and ab.setSlot) then return 0 end
  local n = 0
  for _, mon in ipairs(party) do
    local id = type(mon) == "table" and mon.gleamingTeamRow and Teams.ABILITIES[mon.species]
    local list = id and ab.list(mon.species)
    if list then
      for slot = 1, 3 do
        if list[slot] == id then
          if ab.setSlot(mon, slot) then n = n + 1 end
          break
        end
      end
    end
  end
  return n
end

local function movesetOf(memberId)
  if type(memberId) ~= "string" then return nil end
  if Teams.MOVESET[memberId] then return Teams.MOVESET[memberId] end
  for key, list in pairs(Teams.MOVESET) do
    if key:sub(-1) == "_" and memberId:sub(1, #key) == key then return list end
  end
  return nil
end
Teams.movesetOf = movesetOf

-- A written row's moves: its own, or Moveset's when `moveset` is on.
-- `seen` counts the species met so far in the team (shared by Teams.apply
-- and Teams.fill), for a species that is there twice.
function Teams.movesFor(memberId, row, moveset, seen)
  if not moveset then return row.moves end
  local entry = movesetOf(memberId)
  entry = entry and entry[row.species]
  if type(entry) ~= "table" then return row.moves end
  if type(entry[1]) == "table" then
    local n = 1
    if seen then
      n = (seen[row.species] or 0) + 1
      seen[row.species] = n
    end
    return entry[n] or row.moves
  end
  return entry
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
--   env.moveset            true: gleaming_moveset's moves (src/teams/moveset.lua)
--   env.seen               {} shared with Teams.fill (a species twice)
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
    local moves = Teams.movesFor(memberId, row, env.moveset, env.seen)
    local built = not (mon and mon.isEgg) and env.build(species, level, moves, row.item)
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
-- its last Pokemon, at its lowest level.  HARD (`hardOnly`): only the rows
-- marked `hard`, Polished's team size (src/teams/ultra.lua).  Same `env` as
-- Teams.apply.  Returns how many Pokemon were added.
function Teams.fill(memberId, party, env, hardOnly)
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
    if hardOnly and not row.hard then break end
    local moves = Teams.movesFor(memberId, row, env.moveset, env.seen)
    local built = env.build(row.species, lowest or 5, moves, row.item)
    if built then
      built.gleamingTeamRow = row
      built.gleamingUltraExtra = not hardOnly
      built.gleamingHardExtra = hardOnly or nil
      party[#party + 1] = built
      added = added + 1
    end
  end
  party[#party + 1] = last
  return added
end

return Teams
