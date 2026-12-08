-- Evolving a trainer's Pokemon by its level (docs/dev/ai-scaling-difficulty-
-- plan.md, gleaming_difficulty PR 2: "unevolved Pokemon evolved by level").
--
-- The same rules as gleaming_scaling's "evolving on the way" (its
-- src/Evolve.lua, kept in step with it), so a Pokemon is the same species
-- whichever of the two mods evolved it:
--   * a level row evolves when the level reaches it;
--   * any other row (stone, trade, happiness) counts from a fixed level: a
--     baby 15, a stone or happiness 30, a trade 37, never sooner than ten
--     levels after the species itself was reached; only when the species
--     has one target, or a fixed one (Gloom Vileplume, Poliwhirl Poliwrath,
--     Eevee one of five by the trainer);
--   * Tyrogue by its stats; never with an Everstone, never Red's or the
--     Pokefans' Pikachu.
-- This mod has its own copy because gleaming_scaling is optional.
local Evolve = {}

local floor = math.floor

Evolve.EVOLVE_LEVEL = 34
Evolve.OTHER_LEVELS = { EVOLVE_ITEM = 30, EVOLVE_HAPPINESS = 30, EVOLVE_TRADE = 37 }
Evolve.BABY_LEVEL = 15
Evolve.BABIES = { PICHU = true, CLEFFA = true, IGGLYBUFF = true, TOGEPI = true }
Evolve.STAGE_GAP = 10
Evolve.FIXED_TARGETS = {
  GLOOM = "VILEPLUME",
  POLIWHIRL = "POLIWRATH",
  EEVEE = { "JOLTEON", "VAPOREON", "FLAREON", "ESPEON", "UMBREON" },
}
-- Pokemon a class keeps as they are, raised or not: Red's Pikachu, the
-- Pokefans' pampered Pikachu.
Evolve.NEVER_EVOLVE = {
  RED = { PIKACHU = true },
  POKEFANM = { PIKACHU = true },
  POKEFANF = { PIKACHU = true },
}

local function rowLevel(row)
  if row.method == "EVOLVE_LEVEL" then return tonumber(row.level) end
  return nil
end

-- Does the raise reach `level`?  Catch-up: the final level counts, wherever
-- the Pokemon started.
local function reached(level, to)
  return to >= level
end

-- An EVOLVE_STAT row (Tyrogue) against the stats: Attack below, above or
-- equal to Defense.  Without stats, the equal row.
local function statMatches(row, stats)
  local a = stats and tonumber(stats.attack)
  local d = stats and tonumber(stats.defense)
  local c = row.comparison
  if not (a and d) then return c == "ATK_EQ_DEF" end
  if c == "ATK_LT_DEF" then return a < d end
  if c == "ATK_GT_DEF" then return a > d end
  if c == "ATK_EQ_DEF" then return a == d end
  return false
end

-- Every species that evolves into another, with the row: built once for
-- each species table.
local fromCache = setmetatable({}, { __mode = "k" })
local function preEvolutions(pokemon, species)
  local index = fromCache[pokemon]
  if not index then
    index = {}
    for name, def in pairs(pokemon) do
      for _, row in ipairs(type(def) == "table" and def.evolutions or {}) do
        if row.into and row.into ~= name then
          local list = index[row.into] or {}
          list[#list + 1] = { species = name, row = row }
          index[row.into] = list
        end
      end
    end
    fromCache[pokemon] = index
  end
  return index[species] or {}
end

-- The level a trainer's Pokemon reaches `species` at by these rules (the
-- lowest of its pre-evolutions' rows), or nil for a first stage.
function Evolve.reachLevel(pokemon, species, depth)
  depth = depth or 0
  if not pokemon or depth > 3 then return nil end
  local best
  for _, pre in ipairs(preEvolutions(pokemon, species)) do
    local row = pre.row
    local level = rowLevel(row)
    if not level and row.method == "EVOLVE_STAT" then level = tonumber(row.level) end
    if not level then level = Evolve.otherLevel(pokemon, pre.species, row, depth + 1) end
    if level and (not best or level < best) then best = level end
  end
  return best
end

-- The level a row that is not a level row counts from.
function Evolve.otherLevel(pokemon, species, row, depth)
  local level = Evolve.BABIES[species] and Evolve.BABY_LEVEL
    or Evolve.OTHER_LEVELS[row and row.method] or Evolve.EVOLVE_LEVEL
  local reach = Evolve.reachLevel(pokemon, species, depth)
  if reach then level = math.max(level, reach + Evolve.STAGE_GAP) end
  return level
end

-- The fixed target of a species with several, for one trainer, or nil.
function Evolve.fixedTarget(species, seed)
  local t = Evolve.FIXED_TARGETS[species]
  if type(t) == "table" then
    if #t == 0 then return nil end
    return t[(math.abs(floor(tonumber(seed) or 0)) % #t) + 1]
  end
  return t
end

-- One number per trainer, for the fixed targets: the member's id hashed
-- (the same member, the same Eevee).
function Evolve.trainerSeed(classId, memberId)
  local text = tostring(classId) .. "/" .. tostring(memberId)
  local h = 0
  for i = 1, #text do h = (h * 31 + text:byte(i)) % 1000003 end
  return h
end

-- The level row reached, or Tyrogue's stat row that matches.
local function levelTarget(rows, species, to, opts)
  for _, row in ipairs(rows) do
    local level = rowLevel(row)
    if level and reached(level, to) and row.into then return row.into end
  end
  for _, row in ipairs(rows) do
    if row.method == "EVOLVE_STAT" and tonumber(row.level) and row.into
      and reached(tonumber(row.level), to)
      and statMatches(row, opts.stats and opts.stats(species)) then
      return row.into
    end
  end
  return nil
end

-- The one target of the other rows (stone, trade, happiness), or the fixed
-- one of a species with several, or nil.
local function otherTarget(pokemon, rows, species, seed)
  local targets, n = {}, 0
  for _, row in ipairs(rows) do
    if row.into and row.method ~= "EVOLVE_STAT" and not targets[row.into] then
      targets[row.into] = true
      n = n + 1
    end
  end
  if n == 1 then return next(targets) end
  local fixed = Evolve.fixedTarget(species, seed)
  if fixed and targets[fixed] and (not pokemon or pokemon[fixed]) then return fixed end
  return nil
end

-- One step: the species `species` turns into at level `to`, or nil.
--   opts.seed     the trainer's number (fixed targets)
--   opts.stats    function(species) -> its stats at `to` (Tyrogue)
function Evolve.evolveStep(pokemon, species, to, opts)
  opts = opts or {}
  local def = pokemon and pokemon[species]
  local rows = def and def.evolutions or {}
  if #rows == 0 then return nil end
  local into = levelTarget(rows, species, to, opts)
  if into then return into end
  local only = otherTarget(pokemon, rows, species, opts.seed)
  if not only then return nil end
  -- Several rows to the target: the lowest of their levels.
  local level
  for _, row in ipairs(rows) do
    if row.into == only and not rowLevel(row) and row.method ~= "EVOLVE_STAT" then
      local l = Evolve.otherLevel(pokemon, species, row)
      if not level or l < level then level = l end
    end
  end
  if level and reached(level, to) then return only end
  return nil
end

-- The species a trainer's Pokemon is at level `to`, the whole chain
-- (Charmander to 40 is a Charizard).
--   opts.item      its held item (an Everstone stops it)
--   opts.classId   its trainer's class (Evolve.NEVER_EVOLVE)
function Evolve.evolve(pokemon, species, to, opts)
  opts = opts or {}
  if opts.item == "EVERSTONE" then return species end
  local keep = Evolve.NEVER_EVOLVE[opts.classId or ""]
  if keep and keep[species] then return species end
  local current = species
  for _ = 1, 3 do
    local nextSpecies = Evolve.evolveStep(pokemon, current, to, opts)
    if not nextSpecies or nextSpecies == current then break end
    current = nextSpecies
  end
  return current
end

-- The first stage of a species' line (a Quagsire's is Wooper): the
-- pre-evolution chain walked back, the first row found at each step.
function Evolve.base(pokemon, species)
  local current = species
  for _ = 1, 3 do
    local pre = preEvolutions(pokemon or {}, current)[1]
    if not pre then break end
    current = pre.species
  end
  return current
end

return Evolve
