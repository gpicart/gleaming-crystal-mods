-- A third Pokemon for short teams on HARD and ULTRA (docs/dev/ai-scaling-
-- difficulty-plan.md, gleaming_difficulty PR 2), Gleaming Crystal's rule
-- for the original game.
--
-- Who: an ordinary trainer whose team has one or two Pokemon.  On HARD a
-- third of them, the ones whose class and trainer hash to 0 modulo 3, so it
-- is always the same third, on every save and every rematch (gpicart's
-- pick in Gleaming: a third, not all).  On ULTRA every one, up to three.
-- Never the Kimono Girls, each with her one Eevee evolution.
--
-- The species: from the wild table of the map the trainer stands on (grass
-- at any time of day, then water), at its stage for the level (src/
-- Evolve.lua), never one of a line the team already has, never a legendary
-- or an Unown.  A Team Rocket grunt or scientist takes one of the species
-- Team Rocket uses in Crystal instead, so a grunt in a cave does not bring
-- a Geodude.  On a map with no table (a gym, a building, a city), or when
-- the table has none left, a species of any wild table of the game that
-- shares the team's main type, which keeps a gym's trainers on the gym's
-- type.  A hash of the class, the trainer and the slot picks one.
--
-- The level: the team's lowest.  The new Pokemon goes first, so the
-- trainer's own stay last: the prize money (the last Pokemon's level) and
-- its ace do not change.
local Company = {}

Company.MOD = 3
Company.EXEMPT = { KIMONO_GIRL = true }
Company.ROCKET = { GRUNTM = true, GRUNTF = true, SCIENTIST = true }
Company.ROCKET_CLASSES = { "GRUNTM", "GRUNTF" }
Company.NEVER = {
  ARTICUNO = true, ZAPDOS = true, MOLTRES = true, MEWTWO = true, MEW = true,
  RAIKOU = true, ENTEI = true, SUICUNE = true, LUGIA = true, HO_OH = true, CELEBI = true,
  UNOWN = true,
}

function Company.hash(text)
  local h = 0
  text = tostring(text)
  for i = 1, #text do h = (h * 31 + text:byte(i)) % 1000003 end
  return h
end

-- How many Pokemon a team of `size` gets on `difficulty`.
function Company.count(size, difficulty)
  if size == 1 then return difficulty == "ultra" and 2 or 1 end
  if size == 2 then return 1 end
  return 0
end

function Company.picked(classId, memberId, difficulty)
  if Company.EXEMPT[classId] then return false end
  if difficulty == "ultra" then return true end
  return Company.hash(tostring(classId) .. "/" .. tostring(memberId)) % Company.MOD == 0
end

-- A map's species in table order, no repeats: grass (morning, day, night),
-- then water.
function Company.mapSpecies(encounters, mapId)
  local out, seen = {}, {}
  local function add(s)
    if type(s) == "string" and not seen[s] then seen[s] = true out[#out + 1] = s end
  end
  local grass = encounters and encounters.grass and encounters.grass[mapId]
  if grass and type(grass.slots) == "table" then
    for _, key in ipairs({ "MORN", "DAY", "NITE" }) do
      for _, slot in ipairs(grass.slots[key] or {}) do add(slot.species) end
    end
  end
  local water = encounters and encounters.water and encounters.water[mapId]
  for _, slot in ipairs(water and water.slots or {}) do add(slot.species) end
  return out
end

-- Every species of every grass and water table of the game, sorted.
local poolCache = setmetatable({}, { __mode = "k" })
function Company.gamePool(encounters)
  if type(encounters) ~= "table" then return {} end
  if poolCache[encounters] then return poolCache[encounters] end
  local seen, out = {}, {}
  for _, kind in ipairs({ "grass", "water" }) do
    for mapId in pairs(encounters[kind] or {}) do
      for _, s in ipairs(Company.mapSpecies({ [kind] = encounters[kind] }, mapId)) do
        if not seen[s] then seen[s] = true out[#out + 1] = s end
      end
    end
  end
  table.sort(out)
  poolCache[encounters] = out
  return out
end

-- The species Team Rocket's grunts use in Crystal, sorted.
function Company.rocketPool(trainers)
  local seen, out = {}, {}
  local classes = trainers and trainers.classes or {}
  for _, cid in ipairs(Company.ROCKET_CLASSES) do
    for _, t in pairs(classes[cid] and classes[cid].trainers or {}) do
      for _, row in ipairs(t.party or {}) do
        if row.species and not seen[row.species] then seen[row.species] = true out[#out + 1] = row.species end
      end
    end
  end
  table.sort(out)
  return out
end

-- The team's main types: the ones most of its Pokemon have; a tie goes to
-- the primary types (a Bug Catcher's Paras and Venonat answer Bug).
function Company.mainTypes(pokemon, team)
  local count, first, best = {}, {}, 0
  for _, mon in ipairs(team) do
    local def = pokemon[mon.species]
    local seen = {}
    for i, t in ipairs(def and def.types or {}) do
      if not seen[t] then
        seen[t] = true
        count[t] = (count[t] or 0) + 1
        if i == 1 then first[t] = (first[t] or 0) + 1 end
        if count[t] > best then best = count[t] end
      end
    end
  end
  local top = 0
  for t, n in pairs(count) do if n == best then top = math.max(top, first[t] or 0) end end
  local main = {}
  for t, n in pairs(count) do if n == best and (first[t] or 0) == top then main[t] = true end end
  return main
end

-- The species for added slot `k`, or nil.
--   env.pokemon, env.encounters, env.mapId, env.trainers, env.Evolve,
--   env.classId, env.memberId, env.level, env.team
function Company.pick(env, k)
  local pokemon, Evolve = env.pokemon or {}, env.Evolve
  local have = {}
  for _, mon in ipairs(env.team or {}) do have[Evolve.base(pokemon, mon.species)] = true end
  local h = Company.hash(tostring(env.classId) .. "/" .. tostring(env.memberId) .. "/" .. k)
  local seed = Company.hash(tostring(env.classId) .. "/" .. tostring(env.memberId))
  local function stage(species)
    local base = Evolve.base(pokemon, species)
    local def = pokemon[base]
    if type(def) ~= "table" or not def.baseStats or Company.NEVER[base] or have[base] then return nil end
    local id = Evolve.evolve(pokemon, base, env.level or 1, { classId = env.classId, seed = seed })
    if Company.NEVER[id] or not pokemon[id] then return nil end
    return id, base
  end
  local function choose(list, filter)
    local ok, bases = {}, {}
    for _, s in ipairs(list) do
      local id, base = stage(s)
      if id and not bases[base] and (not filter or filter(id)) then
        bases[base] = true
        ok[#ok + 1] = id
      end
    end
    if #ok == 0 then return nil end
    return ok[h % #ok + 1]
  end
  if Company.ROCKET[env.classId] then
    local id = choose(Company.rocketPool(env.trainers))
    if id then return id, "rocket" end
  end
  local id = choose(Company.mapSpecies(env.encounters, env.mapId))
  if id then return id, "map" end
  local main = Company.mainTypes(pokemon, env.team or {})
  id = choose(Company.gamePool(env.encounters), function(s)
    for _, t in ipairs(pokemon[s].types or {}) do if main[t] then return true end end
    return false
  end)
  if id then return id, "type" end
  return nil
end

-- Adds the company to `party` in place, first.  `env` as Company.pick,
-- plus difficulty and newMon(species, level).  Answers how many.
function Company.team(classId, memberId, party, env)
  local size, low = 0, math.huge
  for _, mon in ipairs(party) do
    if not mon.isEgg then
      size = size + 1
      low = math.min(low, tonumber(mon.level) or 1)
    end
  end
  local n = Company.count(size, env.difficulty)
  if n == 0 or not Company.picked(classId, memberId, env.difficulty) then return 0 end
  local team = {}
  for _, mon in ipairs(party) do team[#team + 1] = mon end
  local added = {}
  for k = 1, n do
    local species = Company.pick({
      pokemon = env.pokemon, encounters = env.encounters, mapId = env.mapId, trainers = env.trainers,
      Evolve = env.Evolve, classId = classId, memberId = memberId, level = low, team = team,
    }, k)
    if not species then break end
    local mon = env.newMon(species, low)
    if not mon then break end
    mon.gleamingCompany = true
    added[#added + 1] = mon
    team[#team + 1] = mon
  end
  for i = #added, 1, -1 do table.insert(party, 1, added[i]) end
  return #added
end

return Company
