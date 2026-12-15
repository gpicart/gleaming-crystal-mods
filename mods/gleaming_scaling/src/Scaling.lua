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
-- never down.  A row the trainer was given moves for keeps them, with up
-- to two new ones (Scaling.addMoves, Gleaming Crystal's rule); any other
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

-- The stronger of two LEVEL SCALING modes (OFF < BOSSES < ALL): another
-- mod may ask for at least a mode (exports.request; gleaming_difficulty's
-- ULTRA asks for BOSSES).
local MODE_RANK = { [Scaling.OFF] = 0, [Scaling.BOSSES] = 1, [Scaling.ALL] = 2 }
function Scaling.strongerMode(a, b)
  if (MODE_RANK[b] or -1) > (MODE_RANK[a] or -1) then return b end
  return a
end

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

-- ------------------------------------------------------------ new moves
--
-- A row the trainer was given moves for keeps them when it goes up, but
-- learns on the way (Gleaming Crystal's rule, gpicart's playtest
-- 2026-11-16; for the original game 2026-12-15, a Psychic's Abra raised
-- into a Kadabra kept Teleport and Flash and had no attack): the new
-- species' level moves learned past its old level, newest first, at most
-- NEW_MOVES_MAX of them.  A free slot first; then an attack replaces the
-- row's weakest attack if it has more power.  A status move of the row is
-- never replaced, a status move learned only takes a free slot.
Scaling.NEW_MOVES_MAX = 2

-- Attacks whose damage does not come from their power (the move data gives
-- them 1): counted as status moves here.
Scaling.FIXED_DAMAGE = {
  EFFECT_STATIC_DAMAGE = true, EFFECT_LEVEL_DAMAGE = true, EFFECT_SUPER_FANG = true,
  EFFECT_PSYWAVE = true, EFFECT_COUNTER = true, EFFECT_MIRROR_COAT = true,
}

local function moveId(m)
  if type(m) == "table" then return m.id end
  return m
end

local function powerOf(moveDef, id)
  local m = moveDef and moveDef(id)
  if m and Scaling.FIXED_DAMAGE[m.effect] then return 0 end
  return tonumber(m and m.power) or 0
end

-- The level moves of `species` learned in (from, to], newest first.
function Scaling.levelCandidates(pokemon, species, from, to)
  local def = pokemon and pokemon[species]
  local rows = {}
  for _, row in ipairs(def and def.levelMoves or {}) do
    local l = tonumber(row.level)
    if l and l > from and l <= to and row.move then rows[#rows + 1] = row end
  end
  table.sort(rows, function(a, b) return a.level > b.level end)
  local out, seen = {}, {}
  for _, row in ipairs(rows) do
    if not seen[row.move] then seen[row.move] = true out[#out + 1] = row.move end
  end
  return out
end

-- At most `max` of `candidates` into `moves` (in place), by the rule
-- above.  `makeMove(id)` builds a slot ({ id, pp, maxPp }).  Returns the
-- number added.
function Scaling.addMoves(moves, candidates, moveDef, makeMove, max)
  max = max or Scaling.NEW_MOVES_MAX
  local known = {}
  for _, m in ipairs(moves) do known[moveId(m)] = true end
  local replaced = {}
  local added = 0
  for _, id in ipairs(candidates or {}) do
    if added >= max then break end
    if id and not known[id] then
      local power = powerOf(moveDef, id)
      local slot
      if #moves < 4 then
        slot = #moves + 1
      elseif power > 0 then
        local weakest, weakestPower
        for i, m in ipairs(moves) do
          local p = powerOf(moveDef, moveId(m))
          if p > 0 and not replaced[i] and (not weakestPower or p < weakestPower) then
            weakest, weakestPower = i, p
          end
        end
        if weakest and power > weakestPower then slot = weakest end
      end
      if slot then
        known[id] = true
        if moves[slot] then known[moveId(moves[slot])] = nil end
        moves[slot] = makeMove(id)
        replaced[slot] = true
        added = added + 1
      end
    end
  end
  return added
end

-- The whole pass on a team as Crystal built it (a list of Pokemon).
--   env.mode, env.scaleFrom   the options
--   env.save                  the player's save
--   env.rows                  the roster rows (moves given or not)
--   env.pokemon               the species table (evolutions)
--   env.statsAt(mon, species, level)   stats a species would have (Tyrogue)
--   env.rebuild(mon, species, level, keepMoves)   the Pokemon at its new
--                                          species and level
--   env.moveDef(id), env.makeMove(id)  a move's data and a new move slot
--                                     (new moves for a row with its own)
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
      if keepMoves and type(mon.moves) == "table" and env.moveDef and env.makeMove then
        local learned = Scaling.levelCandidates(env.pokemon, species, from, to)
        if Scaling.addMoves(mon.moves, learned, env.moveDef, env.makeMove) > 0 and env.restat then
          env.restat(mon)
        end
      end
      mon.item = Scaling.heldItem(mon.item, to)
      mon.gleamingRaisedFrom = from
      if species ~= before then mon.gleamingEvolvedFrom = before end
    end
  end
  return raise
end

-- ------------------------------------------------------------ bags (PR 4)
--
-- A trainer's bag follows a raised team (Gleaming Crystal's rule, for the
-- original game).  In Crystal only the bosses carry one: the two
-- TRNATTR_ITEM slots of data/trainers/attributes.asm that AI_TryItem
-- reaches for (Pryce a Hyper Potion, Will a Max Potion, Red two Full
-- Restores); no ordinary class has any.
--   * Only when LEVEL SCALING raised the team.  A team left at Crystal's
--     levels keeps Crystal's bag.
--   * A potion goes up to the step of the team's highest level: a Super
--     Potion from 20, a Hyper Potion from 40, a Max Potion from 55, a Full
--     Restore from 60.  Never down; Full Heal, Dire Hit and the rest stay.
--   * An empty bag stays empty (giving one is the difficulty mod's).
--   * A raised Pokemon's Berry (the Pokefans') is a Gold Berry from 30.
Scaling.POTIONS = { "POTION", "SUPER_POTION", "HYPER_POTION", "MAX_POTION", "FULL_RESTORE" }
local POTION_RANK = {}
for i, id in ipairs(Scaling.POTIONS) do POTION_RANK[id] = i end
Scaling.POTION_BANDS = {
  { level = 60, item = "FULL_RESTORE" },
  { level = 55, item = "MAX_POTION" },
  { level = 40, item = "HYPER_POTION" },
  { level = 20, item = "SUPER_POTION" },
}
Scaling.BERRY, Scaling.GOLD_BERRY, Scaling.GOLD_BERRY_LEVEL = "BERRY", "GOLD_BERRY", 30

-- The potion of a team topping out at `level`.
function Scaling.potionFor(level)
  level = tonumber(level) or 0
  for _, band in ipairs(Scaling.POTION_BANDS) do
    if level >= band.level then return band.item end
  end
  return "POTION"
end

-- An item of the bag for a team topping out at `level`: a potion lifted to
-- its step, never down; anything else as it is.
function Scaling.bagItem(id, level)
  local have = POTION_RANK[id]
  if not have then return id end
  local want = Scaling.potionFor(level)
  return POTION_RANK[want] > have and want or id
end

-- A raised Pokemon's held item at its new level.
function Scaling.heldItem(id, level)
  if id == Scaling.BERRY and (tonumber(level) or 0) >= Scaling.GOLD_BERRY_LEVEL then return Scaling.GOLD_BERRY end
  return id
end

-- Was the team raised?  (Scaling.trainerParty marks each Pokemon it raised.)
function Scaling.raised(party)
  for _, mon in ipairs(type(party) == "table" and party or {}) do
    if type(mon) == "table" and mon.gleamingRaisedFrom then return true end
  end
  return false
end

local function topLevel(party)
  local top = 0
  for _, mon in ipairs(party or {}) do
    if type(mon) == "table" then top = math.max(top, tonumber(mon.level) or 0) end
  end
  return top
end
Scaling.topLevel = topLevel

-- The bag of a battle's trainer (a list of item ids, the battle's own copy)
-- after a raised team: changed in place.  Answers how many items changed.
function Scaling.liftBag(items, party)
  if type(items) ~= "table" or not Scaling.raised(party) then return 0 end
  local top, n = topLevel(party), 0
  for i, id in ipairs(items) do
    local lifted = Scaling.bagItem(id, top)
    if lifted ~= id then items[i] = lifted; n = n + 1 end
  end
  return n
end

-- ------------------------------------------------------------ wild (PR 3)
--
-- WILD SCALING, Gleaming Crystal's rules:
--   * A table (a map's grass or cave list for the time of day, its water
--     list, a rod's list, a Headbutt tree's list, a Rock Smash rock's list)
--     goes up so that its highest level is at reference - 10; every slot by
--     the same amount, at most 100, never down; a slot already above the
--     table's highest stops at reference - 10 (never down either).
--   * The Bug-Catching Contest's Pokemon go up the same way, from the top
--     of the park's ranges, and never evolve.
--   * The scripted wild battles of Scaling.SCRIPTED (the Rocket Hideout's
--     traps, the red Gyarados, Sudowoodo, Lapras, Snorlax and the
--     legendaries) go up to reference - 10, never evolved.  The catching
--     tutorial's Rattata is not one; roamers and gifts are left alone.
--   * With a raise, a rare slot evolves as a trainer's Pokemon does
--     (Scaling.evolve, a map's number for the fixed targets).  Rare: grass
--     and cave slots 4 to 7 (10, 5, 4 and 1 percent), the third water slot
--     (10 percent), the last entry of a rod's list, of a tree's lists and
--     of a rock's.  Every other slot evolves the same way but each
--     evolution counts Scaling.COMMON_EVOLVE_DELAY levels later, so the
--     first stages still turn up in the middle of the game.
Scaling.WILD_MARGIN = -10
Scaling.COMMON_EVOLVE_DELAY = 10
Scaling.RARE_GRASS_FROM, Scaling.RARE_WATER_FROM = 4, 3

-- The scripted wild battles WILD SCALING raises: species -> the levels of
-- the `loadwildmon` rows in the game's map scripts (Crystal's, and Gold's
-- and Silver's where they differ: their Ho-Oh and Lugia are 40 and 70, not
-- 60).  Keyed by the level as well, so another `loadwildmon` of the same
-- species is not caught.
Scaling.SCRIPTED = {
  VOLTORB = { [23] = true },    -- the Rocket Hideout's traps (B1F)
  GEODUDE = { [21] = true },
  KOFFING = { [21] = true },
  ELECTRODE = { [23] = true },  -- the Hideout's generator room (B2F)
  GYARADOS = { [30] = true },   -- the Lake of Rage's red one
  SUDOWOODO = { [20] = true },  -- Route 36
  LAPRAS = { [20] = true },     -- Union Cave B2F, Fridays
  SNORLAX = { [50] = true },    -- Vermilion City
  SUICUNE = { [40] = true },    -- Tin Tower 1F
  HO_OH = { [60] = true, [40] = true, [70] = true },  -- Tin Tower's roof (Crystal 60; Gold/Silver 40, 70)
  LUGIA = { [60] = true, [40] = true, [70] = true },  -- Whirl Islands (Crystal 60; Gold/Silver 40, 70)
  CELEBI = { [30] = true },     -- Ilex Forest's shrine
}

-- The highest level of a list of slots ({ level }, or rows with day/nite
-- sub-slots as the rods' are).
function Scaling.highest(list)
  local top = 0
  for _, slot in pairs(type(list) == "table" and list or {}) do
    if type(slot) == "table" then
      top = math.max(top, tonumber(slot.level) or 0)
      for _, sub in ipairs({ slot.day, slot.nite }) do
        if type(sub) == "table" then top = math.max(top, tonumber(sub.level) or 0) end
      end
    end
  end
  return top
end

-- A wild level with WILD SCALING on: the table's raise, at most
-- reference - 10 (never down) and 100.
function Scaling.wildLevel(level, tableHighest, reference)
  level = tonumber(level)
  if not level then return level end
  local raise = Scaling.shift(reference, tableHighest, Scaling.WILD_MARGIN)
  if raise <= 0 then return level end
  local top = (reference or 0) + Scaling.WILD_MARGIN
  return math.min(Scaling.MAX_LEVEL, level + raise, math.max(level, top))
end

-- The slots a grass, cave or water roll read: `tables` are the ones the
-- engine rolled (a swarm's included).
function Scaling.rolledSlots(tables, mapId, terrain, daytime)
  if type(tables) ~= "table" or not mapId then return nil end
  if terrain == "water" then
    local entry = tables.water and tables.water[mapId]
    return entry and entry.slots
  end
  local entry = tables.grass and tables.grass[mapId]
  if not (entry and entry.slots) then return nil end
  local key = daytime == "DARK" and "NITE" or (daytime or "DAY")
  return entry.slots[key] or entry.slots.DAY
end

-- The Bug-Catching Contest's highest level: the top of its rows' ranges.
-- Crystal's table ends with an unused row (chance -1, a Venomoth at 30 to
-- 40) that is never rolled: left out.
function Scaling.contestTop(rows)
  local top = 0
  for _, row in ipairs(type(rows) == "table" and rows or {}) do
    if row.chance ~= 0xff and row.chance ~= -1 then
      top = math.max(top, tonumber(row.max) or tonumber(row.min) or 0)
    end
  end
  return top
end

-- Is slot `index` (1-based) of a grass/cave or water table a rare one?
function Scaling.isRareSlot(terrain, index)
  index = tonumber(index)
  if not index then return false end
  if terrain == "water" then return index >= Scaling.RARE_WATER_FROM end
  return index >= Scaling.RARE_GRASS_FROM
end

local function rowSpecies(row, night)
  if type(row) ~= "table" then return nil end
  local sub = row[night and "nite" or "day"]
  if type(sub) == "table" and sub.species then return sub.species end
  return row.species
end

-- Is `species` the last entry of `list`, and no earlier entry's?
function Scaling.isLastEntry(list, species, night)
  if type(list) ~= "table" or #list == 0 or not species then return false end
  if rowSpecies(list[#list], night) ~= species then return false end
  for i = 1, #list - 1 do
    if rowSpecies(list[i], night) == species then return false end
  end
  return true
end

-- A map's number for the fixed targets: the same map, the same one.
function Scaling.mapSeed(mapId)
  local h = 0
  for c in tostring(mapId or ""):gmatch(".") do h = (h * 31 + c:byte()) % 1000003 end
  return h
end

-- The species a wild slot shows at its raised level `to` (Crystal's level
-- `from`); `common`, a common slot: every evolution
-- Scaling.COMMON_EVOLVE_DELAY levels later.  No raise, no evolution.
function Scaling.wildEvolve(pokemon, species, from, to, mapId, common)
  from, to = tonumber(from), tonumber(to)
  if not (pokemon and species and from and to) or to <= from then return species end
  if common then to = to - Scaling.COMMON_EVOLVE_DELAY end
  return Scaling.evolve(pokemon, species, to, { seed = Scaling.mapSeed(mapId) })
end

-- Is a `loadwildmon` of `species` at `level` one WILD SCALING raises?
function Scaling.isScripted(species, level)
  local row = species and Scaling.SCRIPTED[species]
  return row ~= nil and row[tonumber(level)] == true
end

-- A roll ({ species, level }) raised and evolved in place.
--   top      its table's highest level
--   common   a common slot (nil: never evolves)
--   env.reference, env.pokemon, env.mapId
-- Returns true when the level changed.
function Scaling.raiseRoll(roll, top, common, env)
  if type(roll) ~= "table" or not env.reference then return false end
  local from = tonumber(roll.level)
  if not from then return false end
  local to = Scaling.wildLevel(from, top, env.reference)
  if to == from then return false end
  roll.level = to
  if common ~= nil then
    local species = Scaling.wildEvolve(env.pokemon, roll.species, from, to, env.mapId, common)
    if species and species ~= roll.species then roll.species = species end
  end
  return true
end

return Scaling
