-- Trial Isle's run (docs/dev/frontier-plan.md, pull request 4): the state,
-- the doors, the levels, the points and the picks.  Plain table work, no
-- LOVE and no engine: src/Run.lua plays the maps, the scenes and the
-- battles on top of it.  Ported from Gleaming Crystal's rogue/Rules.lua,
-- with Crystal's items.
--
-- Every roll comes from the run's `seed` and the floor, so a run saved in a
-- hallway and resumed finds the same doors, and a room entered again holds
-- the same trainer, Pokemon or items.
local R = {}

R.FLOORS = 10
R.BOSS_FLOORS = { [5] = true, [10] = true }
-- A heal door always, before each boss.
R.HEAL_FLOORS = { [4] = true, [9] = true }
-- The hallway's open doors (x on the hallway's top row), and the boss
-- floor's one.
R.DOOR_X = { 5, 9, 13 }
R.BOSS_DOOR_X = 9
-- The door kinds by weight (Gleaming's): ??? is rolled again inside.
R.WEIGHTS = { { "trainer", 45 }, { "wild", 25 }, { "heal", 15 }, { "item", 15 }, { "mystery", 10 } }
-- What a ??? room holds, by weight: a BP vendor, a stronger trainer, a
-- stronger wild Pokemon, a trainee nurse who heals one Pokemon, nothing.
R.MYSTERY = { { "vendor", 25 }, { "hard", 25 }, { "strong", 20 }, { "trainee", 15 }, { "empty", 15 } }
-- The vendor's shelf: { item, BP }.
R.VENDOR = { { "GOLD_BERRY", 2 }, { "MIRACLEBERRY", 2 }, { "MYSTERYBERRY", 2 }, { "FULL_RESTORE", 4 },
  { "MAX_REVIVE", 5 }, { "MAX_ELIXER", 5 }, { "RARE_CANDY", 16 } }
-- A ??? room's trainer: one Pokemon more, trained as three floors up; its
-- wild Pokemon five levels up.
R.HARD_EXTRA, R.HARD_FLOORS, R.STRONG_LEVELS = 1, 3, 5
R.LABELS = { trainer = "TRAINER", wild = "WILD", heal = "HEAL", item = "ITEM", boss = "BOSS",
  mystery = "???" }
R.MAX_PARTY = 6
-- Battle Points per room won, doubled without the bag.
R.POINTS = { trainer = 2, wild = 1, hard = 4, strong = 2 }
R.BOSS_POINTS = { [5] = 5, [10] = 10 }
R.MAX_LEVEL = 100
R.MIN_LEVEL = 2
-- Crystal's stat experience tops at 65535; a floor's trainers have a tenth
-- of it more each floor.
R.MAX_STAT_EXP = 65535

-- No legendary in a wild room.
R.LEGENDARY = { ARTICUNO = true, ZAPDOS = true, MOLTRES = true, MEWTWO = true, MEW = true,
  RAIKOU = true, ENTEI = true, SUICUNE = true, LUGIA = true, HO_OH = true, CELEBI = true }

-- The item rooms' lists: the low floors, and from floor 6 the rarer ones.
R.ITEMS = {
  low = { "GOLD_BERRY", "MIRACLEBERRY", "MYSTERYBERRY", "HYPER_POTION", "REVIVE", "FULL_HEAL",
    "ELIXER", "PP_UP" },
  high = { "FULL_RESTORE", "MAX_REVIVE", "MAX_ELIXER", "RARE_CANDY", "PP_UP", "HP_UP", "PROTEIN",
    "IRON", "CARBOS", "CALCIUM" },
}
R.HIGH_FLOOR = 6

-- ------------------------------------------------------------ the rolls

local PRIME = 2147483647

-- A generator from the seed and any number of salts (the floor, the roll's
-- kind): Park-Miller, whose products stay inside a double's exact range.
-- Returns rand(n), 0..n-1.
function R.rng(seed, ...)
  local x = math.floor(tonumber(seed) or 1) % (PRIME - 1) + 1
  for _, salt in ipairs({ ... }) do
    x = (x * 16807 + (math.floor(salt) % 65536) * 7919) % PRIME
    if x == 0 then x = 1 end
  end
  return function(n)
    x = x * 16807 % PRIME
    if not n or n <= 0 then return 0 end
    return x % n
  end
end

-- One entry of a { { value, weight }, ... } list.
function R.pick(weights, rand)
  local total = 0
  for _, w in ipairs(weights) do total = total + w[2] end
  local r = rand(total)
  for _, w in ipairs(weights) do
    if r < w[2] then return w[1] end
    r = r - w[2]
  end
  return weights[#weights][1]
end

local function count(list, value)
  local n = 0
  for _, v in ipairs(list) do if v == value then n = n + 1 end end
  return n
end
R.count = count

-- The floor's doors: one boss on 5 and 10; else three by weight, never three
-- heals, and a heal on 4 and 9.
function R.rollDoors(seed, floor)
  if R.BOSS_FLOORS[floor] then return { "boss" } end
  local rand = R.rng(seed, floor, 1)
  local doors
  repeat
    doors = {}
    for i = 1, 3 do doors[i] = R.pick(R.WEIGHTS, rand) end
  until count(doors, "heal") < 3
  if R.HEAL_FLOORS[floor] and count(doors, "heal") == 0 then doors[rand(3) + 1] = "heal" end
  return doors
end

-- The door at hallway column x: its number and kind, or nil (shut).
function R.doorAt(state, x)
  local doors = state and state.doors or {}
  if #doors == 1 then
    if x == R.BOSS_DOOR_X then return 1, doors[1] end
    return nil
  end
  for i, dx in ipairs(R.DOOR_X) do
    if dx == x then return i, doors[i] end
  end
  return nil
end

-- ------------------------------------------------------------ the levels

local function clamp(level)
  return math.max(R.MIN_LEVEL, math.min(R.MAX_LEVEL, math.floor(level)))
end
R.clamp = clamp

-- The reference: the floor of the mean of the three highest levels in the
-- party, eggs left out.
function R.reference(party)
  local levels = {}
  for _, mon in ipairs(party or {}) do
    if type(mon) == "table" and not mon.isEgg and tonumber(mon.level) then levels[#levels + 1] = mon.level end
  end
  if #levels == 0 then return 0 end
  table.sort(levels, function(a, b) return a > b end)
  local n = math.min(3, #levels)
  local sum = 0
  for i = 1, n do sum = sum + levels[i] end
  return math.floor(sum / n)
end

function R.trainerLevel(ref, floor) return clamp(ref - 5 + floor) end
function R.wildLevel(ref, floor) return clamp(ref - 3 + math.floor(floor / 2)) end
function R.bossLevel(ref, floor) return clamp(ref + (floor >= 10 and 5 or 2)) end
function R.strongLevel(ref, floor) return clamp(R.wildLevel(ref, floor) + R.STRONG_LEVELS) end

-- A trainer's team: three Pokemon on floors 1-4, four on 6-9 (a ??? room's
-- one more).
function R.partySize(floor) return floor < 5 and 3 or 4 end
function R.hardSize(floor) return math.min(R.MAX_PARTY, R.partySize(floor) + R.HARD_EXTRA) end

-- A boss's levels: the ace (the highest) at `target`, the others moved by
-- as much.  Returns the new levels, slot by slot.  A team moved up evolves
-- (src/Run.lua asks); one moved down keeps what it is.
function R.shiftLevels(levels, target)
  local ace = 0
  for _, l in ipairs(levels) do ace = math.max(ace, tonumber(l) or 0) end
  local out = {}
  for i, l in ipairs(levels) do out[i] = clamp((tonumber(l) or ace) + target - ace) end
  return out
end
-- The stat experience of the floor's trainers: a tenth of the top a floor.
function R.statExp(floor) return math.min(R.MAX_STAT_EXP, math.floor(floor * R.MAX_STAT_EXP / 10)) end
function R.hardStatExp(floor) return R.statExp(floor + R.HARD_FLOORS) end

-- ------------------------------------------------------------ the points

-- What a room won pays: `kind` "trainer", "wild", "boss", "hard" or
-- "strong" (a ??? room's), doubled without the bag.
function R.points(kind, floor, bag)
  local base = kind == "boss" and (R.BOSS_POINTS[floor] or 0) or (R.POINTS[kind] or 0)
  return bag and base or base * 2
end

-- An outcome of the engine's battle: "lose", a win that pays ("win",
-- "caught"), or one that only clears the room (a wild Pokemon run from).
function R.outcome(result)
  if result == "lose" or result == nil then return "lose" end
  if result == "win" or result == "caught" then return "win" end
  return "cleared"
end

-- ------------------------------------------------------------ the picks

-- The wild pool: every species of the grass and water tables, no
-- legendary, with the lowest level it is met at.
function R.wildPool(encounters)
  local pool, at = {}, {}
  local function add(species, level)
    if type(species) ~= "string" or R.LEGENDARY[species] then return end
    level = tonumber(level) or 1
    if not at[species] then
      at[species] = { species = species, level = level }
      pool[#pool + 1] = at[species]
    elseif level < at[species].level then
      at[species].level = level
    end
  end
  local function walk(v, depth)
    if type(v) ~= "table" or depth > 4 then return end
    if type(v.species) == "string" then add(v.species, v.level) return end
    for _, sub in pairs(v) do walk(sub, depth + 1) end
  end
  for _, kind in ipairs({ "grass", "water" }) do
    for _, entry in pairs(encounters and encounters[kind] or {}) do
      walk(type(entry) == "table" and (entry.slots or entry) or nil, 0)
    end
  end
  table.sort(pool, function(a, b) return a.species < b.species end)
  return pool
end

function R.wildPick(pool, seed, floor)
  if #pool == 0 then return nil end
  local rand = R.rng(seed, floor, 2)
  return pool[rand(#pool) + 1]
end

-- The room's trainer (0-based, of `n`).
function R.trainerPick(seed, floor, n)
  return R.rng(seed, floor, 3)(n)
end

-- The team: `size` rows of `rows` (a Battle Tower level group), no two of
-- one species or one held item (the tower's clauses).  Returns the rows'
-- indexes (1-based).
function R.setPicks(rows, seed, floor, size)
  local rand = R.rng(seed, floor, 5)
  local picks, species, items = {}, {}, {}
  for _ = 1, 500 do
    if #picks >= size or #rows == 0 then break end
    local index = rand(#rows) + 1
    local set = rows[index] or {}
    if set.species and not species[set.species] and not (set.item and items[set.item]) then
      picks[#picks + 1] = index
      species[set.species] = true
      if set.item then items[set.item] = true end
    end
  end
  return picks
end

-- The Battle Tower's level group (1-10) whose sets fit `level`: its rows
-- are written for levels 10, 20, ... 100.
function R.levelGroup(level, groups)
  return math.max(1, math.min(groups or 10, math.ceil((tonumber(level) or 1) / 10)))
end

-- A ??? room's contents (door `index` of the floor).
function R.mysteryPick(seed, floor, index)
  return R.pick(R.MYSTERY, R.rng(seed, floor, 8, index or 1))
end

-- The boss of a floor: an index (1-based) of `n`.
function R.bossPick(seed, floor, n)
  if (n or 0) <= 0 then return nil end
  return R.rng(seed, floor, 9)(n) + 1
end

-- The tenth floor's prize: one of three at level 10, from Gleaming's list.
-- While the Pokedex lacks a starter, the third is one of those.
R.PRIZE_LEVEL = 10
R.PRIZES = { "DRATINI", "LARVITAR", "EEVEE", "PORYGON", "LAPRAS", "SNORLAX", "AERODACTYL", "OMANYTE",
  "KABUTO", "TOGEPI", "TYROGUE" }
R.STARTERS = { "BULBASAUR", "CHARMANDER", "SQUIRTLE", "CHIKORITA", "CYNDAQUIL", "TOTODILE" }

-- `caught(species)`: whether the Pokedex has it.  Three distinct species.
function R.prizeChoices(seed, caught)
  local rand = R.rng(seed, R.FLOORS, 10)
  local missing = {}
  for _, sp in ipairs(R.STARTERS) do
    if not (caught and caught(sp)) then missing[#missing + 1] = sp end
  end
  local pool = {}
  for _, sp in ipairs(R.PRIZES) do pool[#pool + 1] = sp end
  if #missing == 0 then
    for _, sp in ipairs(R.STARTERS) do pool[#pool + 1] = sp end
  end
  local out = {}
  for i = 1, #missing > 0 and 2 or 3 do out[i] = table.remove(pool, rand(#pool) + 1) end
  if #missing > 0 then out[3] = missing[rand(#missing) + 1] end
  return out
end

-- The item room's three, distinct.
function R.itemChoices(seed, floor)
  local list = floor >= R.HIGH_FLOOR and R.ITEMS.high or R.ITEMS.low
  local rand = R.rng(seed, floor, 6)
  local pool = {}
  for i, id in ipairs(list) do pool[i] = id end
  local out = {}
  for i = 1, 3 do
    local k = rand(#pool) + 1
    out[i] = table.remove(pool, k)
  end
  return out
end

-- ------------------------------------------------------------ the state

-- The save's "run": the run (`active`, `floor`, `doors`, `room`, `bag`,
-- `seed`, `bp`; the debug tab's `debugBoss` and `debugMystery`, picks that
-- stand in for the rolls), the records (`best`, `wins`, `runs`, `noBag`, `mostBp`) and
-- `last`, how the last run ended, for the lobby's line; `prize`, a
-- species won with no room for it, kept by the receptionist.  `store` is the
-- mod's save (get(key), set(key, value)), or a plain table in the tests.
R.KEY = "run"
local function load(store)
  if type(store) ~= "table" then return nil end
  if type(store.get) == "function" then return store:get(R.KEY) end
  return store[R.KEY]
end

function R.state(store)
  local s = load(store)
  if type(s) ~= "table" then
    s = {}
    if type(store.set) == "function" then store:set(R.KEY, s) else store[R.KEY] = s end
  end
  s.best, s.wins, s.runs = s.best or 0, s.wins or 0, s.runs or 0
  s.noBag, s.mostBp = s.noBag or 0, s.mostBp or 0
  return s
end

function R.active(store)
  local s = load(store)
  return type(s) == "table" and s.active and true or false
end

function R.start(store, bag, seed)
  local s = R.state(store)
  s.active, s.floor, s.bag, s.seed, s.bp, s.room = true, 1, bag and true or false, seed, 0, nil
  s.runs = s.runs + 1
  s.best = math.max(s.best, 1)
  s.doors = R.rollDoors(seed, 1)
  s.last = nil
  s.debugBoss, s.debugMystery = nil, nil
  return s
end

-- Through door `index`: the room the run is in, until it is cleared.
function R.enter(store, index)
  local s = R.state(store)
  s.room = { door = index, kind = s.doors[index] }
  return s.room
end

-- Points earned in the run (the count itself is src/Points.lua's).
function R.earned(store, points)
  if (points or 0) <= 0 then return 0 end
  local s = R.state(store)
  s.bp = (s.bp or 0) + points
  return points
end

-- The run over: "won", "lost" or "quit".
function R.finish(store, how)
  local s = R.state(store)
  if not s.active then return s end
  s.active, s.room = false, nil
  if how == "won" then
    s.wins = s.wins + 1
    if not s.bag then s.noBag = s.noBag + 1 end
  end
  s.mostBp = math.max(s.mostBp, s.bp or 0)
  s.last = { how = how, floor = s.floor, bp = s.bp or 0 }
  return s
end

-- A room cleared: "next" (the next floor's doors rolled) or "won".
function R.cleared(store)
  local s = R.state(store)
  s.room = nil
  if s.floor >= R.FLOORS then
    R.finish(store, "won")
    return "won"
  end
  s.floor = s.floor + 1
  s.best = math.max(s.best, s.floor)
  s.doors = R.rollDoors(s.seed, s.floor)
  return "next"
end

-- The bag in the tower: the Escape Rope never, anything else in a run only
-- when the run took the bag.  `running` is a run's hallway or room.
function R.itemRefused(itemId, running, bag)
  if itemId == "ESCAPE_ROPE" then return true end
  if running and not bag then return true end
  return false
end

return R
