-- LEVEL SCALING and SCALE FROM for Pokemon Crystal
-- (docs/dev/ai-scaling-difficulty-plan.md, gleaming_scaling PR 1).
--
-- Gleaming Crystal's rules, written again for the original game.  Nothing
-- is stored: every number is worked out when a trainer's team is built, so
-- an option changed in the middle of a game only changes the next battle.
--
-- The reference: the floor of the mean of the three highest levels in the
-- party (SCALE FROM PARTY+BOX: the party and the boxes), eggs left out,
-- fainted Pokemon counted; with fewer than three, the mean of those there
-- are.
--
-- LEVEL SCALING:
--   OFF     Crystal's levels.
--   BOSSES  a boss's team goes up by max(0, reference + 2 - its highest).
--   ALL     and an ordinary trainer's by max(0, reference - 5 - its highest).
-- Every Pokemon of a team goes up by the same amount, at most to 100,
-- never down.  A row the trainer was given moves for keeps them; any other
-- row takes the moves of its new level, as Crystal builds it.
--
-- Evolving on the way (PR 2), Gleaming Crystal's trainer rules:
--   * A level row evolves when the raised level reaches it, even if
--     Crystal's level was already past it (catch-up: a Pidgey 20 raised to
--     40 is a Pidgeot, by way of Pidgeotto).
--   * Any other row (stone, trade, happiness) counts from a fixed level,
--     Scaling.otherLevel: a baby 15, a stone or happiness 30, a trade 37;
--     never sooner than ten levels after the level the species itself was
--     reached at, so a chain never jumps two stages at once (Golbat,
--     reached at 22, is not a Crobat before 32).  Only when the species has
--     one possible target, or a fixed one (FIXED_TARGETS: Gloom Vileplume,
--     Poliwhirl Poliwrath, Eevee one of its five by a hash of the trainer,
--     the same every battle).  Slowpoke's level row (Slowbro, 37) comes
--     before its trade.  Tyrogue goes by its stats at the new level, as its
--     EVOLVE_STAT rows read.
--   * Never with an Everstone, and never Red's Pikachu or the Pokefans'.
--   * The evolved Pokemon takes its new species' moves for its new level,
--     unless the trainer was given moves: those stay.
local Scaling = {}

Scaling.BOSS_MARGIN = 2
Scaling.TRAINER_MARGIN = -5
Scaling.MAX_LEVEL = 100

-- The option values (mod.options).
Scaling.OFF, Scaling.BOSSES, Scaling.ALL = "off", "bosses", "all"
Scaling.PARTY, Scaling.BOXES = "party", "boxes"

-- The bosses: Crystal's trainer classes (constants/trainer_constants.asm)
-- of the Johto and Kanto leaders, the Elite Four, the Champion, Red, the
-- rival (both of his classes) and Team Rocket's executives.
Scaling.BOSS_CLASSES = {
  FALKNER = true, BUGSY = true, WHITNEY = true, MORTY = true,
  CHUCK = true, JASMINE = true, PRYCE = true, CLAIR = true,
  WILL = true, KOGA = true, BRUNO = true, KAREN = true, CHAMPION = true,
  BROCK = true, MISTY = true, LT_SURGE = true, ERIKA = true,
  JANINE = true, SABRINA = true, BLAINE = true, BLUE = true,
  RED = true,
  RIVAL1 = true, RIVAL2 = true,
  EXECUTIVEM = true, EXECUTIVEF = true,
}

-- Battles that never scale: the rival's first, in Cherrygrove, before the
-- player can have a second Pokemon (one member per starter he took).  The
-- catching tutorial is a wild battle and never reaches trainer.party.
Scaling.NO_RAISE_PREFIXES = { "RIVAL1_1_" }

-- Evolving on the way.
Scaling.EVOLVE_LEVEL = 34
Scaling.OTHER_LEVELS = { EVOLVE_ITEM = 30, EVOLVE_HAPPINESS = 30, EVOLVE_TRADE = 37 }
Scaling.BABY_LEVEL = 15
Scaling.BABIES = { PICHU = true, CLEFFA = true, IGGLYBUFF = true, TOGEPI = true }
Scaling.STAGE_GAP = 10
Scaling.FIXED_TARGETS = {
  GLOOM = "VILEPLUME",
  POLIWHIRL = "POLIWRATH",
  EEVEE = { "JOLTEON", "VAPOREON", "FLAREON", "ESPEON", "UMBREON" },
}
-- Pokemon a class keeps as they are, raised or not: Red's Pikachu, the
-- Pokefans' pampered Pikachu.
Scaling.NEVER_EVOLVE = {
  RED = { PIKACHU = true },
  POKEFANM = { PIKACHU = true },
  POKEFANF = { PIKACHU = true },
}

local floor = math.floor

function Scaling.isBoss(classId)
  return Scaling.BOSS_CLASSES[classId] == true
end

function Scaling.noRaise(memberId)
  if type(memberId) ~= "string" then return false end
  for _, prefix in ipairs(Scaling.NO_RAISE_PREFIXES) do
    if memberId:sub(1, #prefix) == prefix then return true end
  end
  return false
end

-- The reference from a list of Pokemon.
function Scaling.referenceOf(mons)
  local levels = {}
  for _, mon in ipairs(mons) do
    if type(mon) == "table" and not mon.isEgg and tonumber(mon.level) then
      levels[#levels + 1] = tonumber(mon.level)
    end
  end
  if #levels == 0 then return 0 end
  table.sort(levels, function(a, b) return a > b end)
  local n = math.min(3, #levels)
  local sum = 0
  for i = 1, n do sum = sum + levels[i] end
  return floor(sum / n)
end

-- The reference of a save: its party, and with SCALE FROM PARTY+BOX every
-- box too (save.boxes[i], lists of Pokemon).
function Scaling.reference(save, scaleFrom)
  if type(save) ~= "table" then return 0 end
  local mons = {}
  for _, mon in ipairs(save.party or {}) do mons[#mons + 1] = mon end
  if scaleFrom == Scaling.BOXES then
    for _, box in pairs(type(save.boxes) == "table" and save.boxes or {}) do
      for _, mon in pairs(type(box) == "table" and box or {}) do
        if type(mon) == "table" and mon.species then mons[#mons + 1] = mon end
      end
    end
  end
  return Scaling.referenceOf(mons)
end

function Scaling.shift(reference, highest, margin)
  return math.max(0, (reference or 0) + margin - (highest or 0))
end

-- How many levels a team goes up, or 0.
function Scaling.raiseOf(mode, boss, reference, party)
  local margin
  if boss and (mode == Scaling.BOSSES or mode == Scaling.ALL) then
    margin = Scaling.BOSS_MARGIN
  elseif not boss and mode == Scaling.ALL then
    margin = Scaling.TRAINER_MARGIN
  else
    return 0
  end
  local highest = 0
  for _, mon in ipairs(party or {}) do highest = math.max(highest, tonumber(mon.level) or 0) end
  return Scaling.shift(reference, highest, margin)
end

-- ------------------------------------------------------------ evolution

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
function Scaling.reachLevel(pokemon, species, depth)
  depth = depth or 0
  if not pokemon or depth > 3 then return nil end
  local best
  for _, pre in ipairs(preEvolutions(pokemon, species)) do
    local row = pre.row
    local level = rowLevel(row)
    if not level and row.method == "EVOLVE_STAT" then level = tonumber(row.level) end
    if not level then level = Scaling.otherLevel(pokemon, pre.species, row, depth + 1) end
    if level and (not best or level < best) then best = level end
  end
  return best
end

-- The level a row that is not a level row counts from.
function Scaling.otherLevel(pokemon, species, row, depth)
  local level = Scaling.BABIES[species] and Scaling.BABY_LEVEL
    or Scaling.OTHER_LEVELS[row and row.method] or Scaling.EVOLVE_LEVEL
  local reach = Scaling.reachLevel(pokemon, species, depth)
  if reach then level = math.max(level, reach + Scaling.STAGE_GAP) end
  return level
end

-- The fixed target of a species with several, for one trainer, or nil.
function Scaling.fixedTarget(species, seed)
  local t = Scaling.FIXED_TARGETS[species]
  if type(t) == "table" then
    if #t == 0 then return nil end
    return t[(math.abs(floor(tonumber(seed) or 0)) % #t) + 1]
  end
  return t
end

-- One number per trainer, for the fixed targets: the member's id hashed
-- (the same member, the same Eevee).
function Scaling.trainerSeed(classId, memberId)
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
  local fixed = Scaling.fixedTarget(species, seed)
  if fixed and targets[fixed] and (not pokemon or pokemon[fixed]) then return fixed end
  return nil
end

-- One step: the species `species` turns into at level `to`, or nil.
--   opts.seed     the trainer's number (fixed targets)
--   opts.stats    function(species) -> its stats at `to` (Tyrogue)
function Scaling.evolveStep(pokemon, species, to, opts)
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
      local l = Scaling.otherLevel(pokemon, species, row)
      if not level or l < level then level = l end
    end
  end
  if level and reached(level, to) then return only end
  return nil
end

-- The species a trainer's Pokemon is at level `to`, the whole chain
-- (Charmander to 40 is a Charizard).
--   opts.item      its held item (an Everstone stops it)
--   opts.classId   its trainer's class (Scaling.NEVER_EVOLVE)
function Scaling.evolve(pokemon, species, to, opts)
  opts = opts or {}
  if opts.item == "EVERSTONE" then return species end
  local keep = Scaling.NEVER_EVOLVE[opts.classId or ""]
  if keep and keep[species] then return species end
  local current = species
  for _ = 1, 3 do
    local nextSpecies = Scaling.evolveStep(pokemon, current, to, opts)
    if not nextSpecies or nextSpecies == current then break end
    current = nextSpecies
  end
  return current
end

-- The roster row a member id names in the game's trainer data
-- (data.trainers.classes[classId].trainers[i], whose `id` is the member's
-- constant), or nil.  Teams built outside that table (the Battle Tower's)
-- name no member there, and are left alone.
function Scaling.roster(data, classId, memberId)
  local classes = data and data.trainers and data.trainers.classes
  local class = classes and classes[classId]
  if type(class) ~= "table" or type(memberId) ~= "string" then return nil end
  for _, row in pairs(class.trainers or {}) do
    if type(row) == "table" and row.id == memberId then return row.party or {} end
  end
  return nil
end

-- The whole pass on a team as Crystal built it (a list of Pokemon).
--   env.mode, env.scaleFrom   the options
--   env.save                  the player's save
--   env.rows                  the roster rows (moves given or not)
--   env.pokemon               the species table (evolutions)
--   env.statsAt(mon, species, level)   stats a species would have (Tyrogue)
--   env.rebuild(mon, species, level, keepMoves)   the Pokemon at its new
--                                          species and level
-- Returns the raise.
function Scaling.trainerParty(classId, memberId, party, env)
  if type(party) ~= "table" or #party == 0 then return 0 end
  if Scaling.noRaise(memberId) then return 0 end
  local raise = Scaling.raiseOf(env.mode, Scaling.isBoss(classId),
    Scaling.reference(env.save, env.scaleFrom), party)
  if raise <= 0 then return 0 end
  local rows = env.rows or {}
  local seed = Scaling.trainerSeed(classId, memberId)
  for i, mon in ipairs(party) do
    local from = tonumber(mon.level) or 1
    local to = math.min(Scaling.MAX_LEVEL, from + raise)
    if to > from then
      local row = rows[i]
      local keepMoves = type(row) == "table" and type(row.moves) == "table" and #row.moves > 0
      local before = mon.species
      local species = Scaling.evolve(env.pokemon, before, to, {
        item = mon.item, classId = classId, seed = seed,
        stats = env.statsAt and function(s) return env.statsAt(mon, s, to) end,
      })
      env.rebuild(mon, species, to, keepMoves)
      mon.gleamingRaisedFrom = from
      if species ~= before then mon.gleamingEvolvedFrom = before end
    end
  end
  return raise
end

return Scaling
