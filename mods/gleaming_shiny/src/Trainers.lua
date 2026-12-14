-- SHINY TRAINERS: some trainers carry one shiny Pokemon
-- (docs/dev/casual-cup-shiny-plan.md, part 2).
--
-- Looks only: the Pokemon's `shiny` mark, which the battle screen reads for
-- its colours and its sparkle.  Its DVs are not touched, so no stat changes
-- on any difficulty.  Fixed, never rolled: the same trainer shows the same
-- shiny in every battle and every save.  One per team at most.
--
--   * The bosses (Trainers.BOSSES): every battle of the class shows the
--     named Pokemon shiny, or, without it, the last Pokemon of its line.
--     The rivals carry their starter's line from the first battle.
--   * Ordinary trainers: one in Trainers.RATE, by a hash of the class and
--     the trainer's name (so a trainer's phone rematches agree; a name that
--     many trainers of a class share, such as GRUNT, by the trainer's id),
--     show their last Pokemon shiny.
--   * Left out: every other boss class (Lance and Red stay as Crystal has
--     them), the Battle Tower (no member id), and every fighter another mod
--     builds with an id of its own ("GLEAMING_...": the frontier, the
--     wanderer, the challenger, the Rockets' squads).
local Trainers = {}

Trainers.RATE = 40

local STARTERS = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }

-- Class id -> the Pokemon that is shiny: { species, ... }.  The first named
-- species found wins; with none of them in the team, the last Pokemon of
-- the first one's line.
Trainers.BOSSES = {
  RIVAL1 = STARTERS,
  RIVAL2 = STARTERS,
  -- Gleaming Rivals' Kris (a boy player) and Chris (a girl).
  KRIS = STARTERS,
  CHRIS = STARTERS,
  -- Gleaming Rivals' Cap and Laser: their first Pokemon's line, as in
  -- Gleaming Crystal.
  CAP = { "SQUIRTLE" },
  LASER = { "CHARMANDER" },
  BUGSY = { "SCYTHER" },
  MORTY = { "GENGAR" },
  CLAIR = { "KINGDRA" },
  MISTY = { "STARMIE" },
  BLAINE = { "RAPIDASH" },
  SABRINA = { "ALAKAZAM" },
  KAREN = { "HOUNDOOM" },
  BLUE = { "ARCANINE" },
}

-- Boss classes that never get one, besides the ones above: the leaders,
-- the Elite Four, the Champion, Red and the Rocket executives.
Trainers.OTHER_BOSSES = {
  FALKNER = true, WHITNEY = true, CHUCK = true, JASMINE = true, PRYCE = true,
  WILL = true, KOGA = true, BRUNO = true, CHAMPION = true,
  BROCK = true, LT_SURGE = true, ERIKA = true, JANINE = true, RED = true,
  EXECUTIVEM = true, EXECUTIVEF = true,
}

-- The member ids other mods give their own fighters.
Trainers.MOD_PREFIX = "GLEAMING_"

-- A string hash, with arithmetic only (the same on LuaJIT and Lua 5.4).
local PRIME = 2147483629
function Trainers.hash(s)
  local h = 0
  for i = 1, #s do h = (h * 65599 + s:byte(i)) % PRIME end
  return (h * 40503 + 12345) % PRIME
end

-- Is the ordinary trainer `key` of class `classId` one of the one in RATE?
function Trainers.picked(classId, key)
  return Trainers.hash(tostring(classId) .. ":" .. tostring(key)) % Trainers.RATE == 0
end

-- A phone rematch chain is five battles at most; a name more trainers of a
-- class share is a generic one (Crystal's Rocket grunts are all GRUNT), and
-- those are drawn one by one, by id.
Trainers.GENERIC = 6
local nameCounts = setmetatable({}, { __mode = "k" })

-- The draw's key for a trainer: its name, or its id for a generic name.
-- `class` is data.trainers.classes[classId].
function Trainers.key(class, memberId)
  local rows = type(class) == "table" and type(class.trainers) == "table" and class.trainers or {}
  local counts = nameCounts[class]
  if not counts and type(class) == "table" then
    counts = {}
    for _, row in pairs(rows) do
      if type(row) == "table" and row.name then counts[row.name] = (counts[row.name] or 0) + 1 end
    end
    nameCounts[class] = counts
  end
  local name
  for _, row in pairs(rows) do
    if type(row) == "table" and row.id == memberId then name = row.name break end
  end
  if name == nil or ((counts or {})[name] or 0) >= Trainers.GENERIC then return "#" .. tostring(memberId) end
  return name
end

-- root(species) -> the first species of its line, from the species
-- table's `evolutions` (rows with `into`).
function Trainers.roots(pokemon)
  local prev = {}
  for id, def in pairs(pokemon or {}) do
    if type(def) == "table" then
      for _, evo in ipairs(def.evolutions or {}) do
        local into = type(evo) == "table" and evo.into or nil
        if into and prev[into] == nil then prev[into] = id end
      end
    end
  end
  local cache = {}
  return function(species)
    if species == nil then return nil end
    if cache[species] then return cache[species] end
    local s, seen = species, {}
    while prev[s] and not seen[s] do seen[s] = true s = prev[s] end
    cache[species] = s
    return s
  end
end

-- Does another mod's fighter or a facility stand here?
function Trainers.excluded(classId, memberId)
  if type(memberId) ~= "string" then return true end
  if memberId:sub(1, #Trainers.MOD_PREFIX) == Trainers.MOD_PREFIX then return true end
  return Trainers.OTHER_BOSSES[classId] == true
end

local function lastWith(party, test)
  for i = #party, 1, -1 do
    local mon = party[i]
    if type(mon) == "table" and not mon.isEgg and test(mon) then return i end
  end
  return nil
end

-- The party slot (1-based) to show shiny, or nil.
--   ctx.root     root(species) (Trainers.roots)
--   ctx.class    data.trainers.classes[classId], for an ordinary trainer's name
--   ctx.force    true: the last Pokemon, whoever the trainer is (debug)
function Trainers.slot(classId, memberId, party, ctx)
  ctx = ctx or {}
  if type(party) ~= "table" or #party == 0 then return nil end
  for _, mon in ipairs(party) do
    if type(mon) == "table" and mon.shiny then return nil end
  end
  if ctx.force then return lastWith(party, function() return true end) end
  if Trainers.excluded(classId, memberId) then return nil end
  local wanted = Trainers.BOSSES[classId]
  if wanted then
    for _, species in ipairs(wanted) do
      local at = lastWith(party, function(mon) return mon.species == species end)
      if at then return at end
    end
    local root = ctx.root or function(s) return s end
    local lines = {}
    for _, species in ipairs(wanted) do lines[root(species)] = true end
    return lastWith(party, function(mon) return lines[root(mon.species)] == true end)
  end
  if not Trainers.picked(classId, Trainers.key(ctx.class, memberId)) then return nil end
  return lastWith(party, function() return true end)
end

-- Marks the slot's Pokemon shiny (the mark only).  Answers the slot or nil.
function Trainers.apply(classId, memberId, party, ctx)
  local at = Trainers.slot(classId, memberId, party, ctx)
  if at then party[at].shiny = true end
  return at
end

return Trainers
