-- The 25 natures, where they are kept and what they do to the stats, no
-- engine in sight (docs/dev/natures-plan.md).
--
-- A nature raises one of the five stats that are not HP by a tenth and
-- lowers another by a tenth.  The 25 make a 5 x 5 grid in the modern
-- games' order: the row is the stat raised, the column the stat lowered,
-- and the diagonal holds the five neutral ones, which change nothing.
--
-- It is kept INSIDE the Pokemon's own `dvs` table, as two keys of the
-- mod's own, each a whole number from 0 to 4 (an index into STATS):
--
--   natUp     the stat the nature raises;
--   natDown   the stat it lowers.
--
-- The save reader clamps every value of that table to 0-15 but keeps every
-- key, and every routine of the engine that matters (the stats formula,
-- the Day-Care, the boxes, evolution, hatching) is handed that table, so
-- the nature travels with the Pokemon.  A table without the keys has no
-- nature and is read as neutral.  Nothing outside this file reads the keys.
local Natures = {}

-- The five stats a nature can move, in the modern games' order.
Natures.STATS = { "attack", "defense", "speed", "specialAttack", "specialDefense" }

-- The 25 names, row by row: row r raises STATS[r], column c lowers STATS[c].
Natures.NAMES = {
  "Hardy", "Lonely", "Brave", "Adamant", "Naughty",
  "Bold", "Docile", "Relaxed", "Impish", "Lax",
  "Timid", "Hasty", "Serious", "Jolly", "Naive",
  "Modest", "Mild", "Quiet", "Bashful", "Rash",
  "Calm", "Gentle", "Sassy", "Careful", "Quirky",
}

Natures.KEY = { up = "natUp", down = "natDown" }

local COUNT = #Natures.STATS

local BY_NAME, STAT_INDEX = {}, {}
for i, name in ipairs(Natures.NAMES) do BY_NAME[name:upper()] = i - 1 end
for i, stat in ipairs(Natures.STATS) do STAT_INDEX[stat] = i - 1 end

local function index(v)
  if type(v) ~= "number" or v ~= v or v % 1 ~= 0 or v < 0 or v >= COUNT then return nil end
  return v
end

-- A stat key ("speed") or its index (2): the index, or nil.
local function statIndex(v)
  if type(v) == "string" then return STAT_INDEX[v] end
  return index(v)
end

-- True when a `dvs` table carries a nature.
function Natures.has(dvs)
  return type(dvs) == "table" and index(dvs[Natures.KEY.up]) ~= nil and index(dvs[Natures.KEY.down]) ~= nil
end

-- The two indexes a table holds (up, down), or nil.
function Natures.read(dvs)
  if not Natures.has(dvs) then return nil end
  return dvs[Natures.KEY.up], dvs[Natures.KEY.down]
end

-- Writes a nature (two indexes 0-4) into a `dvs` table; every other key is
-- kept.  Returns the table, or nil when the indexes are not two of 0-4.
function Natures.write(dvs, up, down)
  up, down = index(up), index(down)
  if type(dvs) ~= "table" or up == nil or down == nil then return nil end
  dvs[Natures.KEY.up], dvs[Natures.KEY.down] = up, down
  return dvs
end

-- The name of a pair of indexes.
function Natures.nameOf(up, down)
  up, down = index(up), index(down)
  if up == nil or down == nil then return nil end
  return Natures.NAMES[up * COUNT + down + 1]
end

-- The name a table holds, or nil.
function Natures.name(dvs)
  return Natures.nameOf(Natures.read(dvs))
end

-- The indexes of a name, any case ("adamant"): up, down, or nil.
function Natures.indexes(name)
  local n = type(name) == "string" and BY_NAME[name:upper()]
  if not n then return nil end
  return math.floor(n / COUNT), n % COUNT
end

-- The stat a nature raises and the stat it lowers, as STATS keys.  nil, nil
-- for a neutral one, or a name that is not a nature.
function Natures.effect(name)
  local up, down = Natures.indexes(name)
  if up == nil or up == down then return nil, nil end
  return Natures.STATS[up + 1], Natures.STATS[down + 1]
end

-- The name that raises `up` and lowers `down` (STATS keys or indexes); the
-- same stat twice is the neutral nature on that row.  nil for anything else.
function Natures.pick(up, down)
  return Natures.nameOf(statIndex(up), statIndex(down))
end

-- A nature at random, every one of the 25 the same odds.  `random(a, b)`
-- answers a..b.  Returns up, down.
function Natures.roll(random)
  local n = random(0, COUNT * COUNT - 1)
  return math.floor(n / COUNT), n % COUNT
end

local function nibble(v)
  v = tonumber(v) or 0
  if v ~= v then return 0 end
  return math.max(0, math.min(15, math.floor(v)))
end

-- The nature of a Pokemon from before the mod: a sum over Crystal's four
-- DVs (as one 16-bit word, the way the cartridge stores them) and its
-- original trainer's ID, so the same Pokemon always gets the same one,
-- whenever and however often the save is loaded.  Only Crystal's four keys
-- are read: they stay the same when Gleaming IVs converts a Pokemon.
-- Returns up, down.
function Natures.fromSum(dvs, otId)
  dvs = type(dvs) == "table" and dvs or {}
  local word = nibble(dvs.attack) * 4096 + nibble(dvs.defense) * 256
    + nibble(dvs.speed) * 16 + nibble(dvs.special)
  local id = math.floor(tonumber(otId) or 0)
  if id ~= id then id = 0 end
  local n = (word + id) % (COUNT * COUNT)
  return math.floor(n / COUNT), n % COUNT
end

-- The stats with the nature of `dvs`: the raised stat x 1.1 and the lowered
-- one x 0.9, rounded down, after the rest of the formula (the modern
-- games' rule).  HP is never moved.  A table with no nature, or a neutral
-- one, gives the stats back as they are; otherwise a new table.
function Natures.apply(stats, dvs)
  local up, down = Natures.read(dvs)
  if type(stats) ~= "table" or up == nil or up == down then return stats end
  local out = {}
  for k, v in pairs(stats) do out[k] = v end
  local raised, lowered = Natures.STATS[up + 1], Natures.STATS[down + 1]
  if type(out[raised]) == "number" then out[raised] = math.floor(out[raised] * 11 / 10) end
  if type(out[lowered]) == "number" then out[lowered] = math.floor(out[lowered] * 9 / 10) end
  return out
end

return Natures
