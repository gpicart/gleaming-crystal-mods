-- Modern effort values: the numbers and the rules, no engine in sight.
--
-- A Pokemon's EVs live in its own `statExp` table, with six keys and no
-- `special`:
--
--   { hp, attack, defense, speed, specialAttack, specialDefense }
--
-- A table WITH a `special` key is Crystal's stat experience (five 16-bit
-- words, the Special one feeding both special stats) and keeps Crystal's
-- formula.  That is the whole rule: an enemy trainer's, a Battle Tower or a
-- link opponent's Pokemon carries Crystal's table and keeps Crystal's stats.
local Evs = {}

Evs.MAX = 252     -- a stat
Evs.TOTAL = 510   -- all six
Evs.ORDER = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }

local IS_KEY = {}
for _, key in ipairs(Evs.ORDER) do IS_KEY[key] = true end

local function int(v)
  v = tonumber(v) or 0
  if v ~= v then return 0 end  -- NaN
  return math.floor(v)
end

local function clampStat(v)
  return math.max(0, math.min(Evs.MAX, int(v)))
end

-- Six zeros.
function Evs.zero()
  local out = {}
  for _, key in ipairs(Evs.ORDER) do out[key] = 0 end
  return out
end

-- True for a table of EVs (no `special`, at least one special key), false for
-- Crystal's stat experience and for anything that is not a table.
function Evs.isEvs(statExp)
  return type(statExp) == "table" and statExp.special == nil
    and (statExp.specialAttack ~= nil or statExp.specialDefense ~= nil)
end

-- True for Crystal's stat experience: a table with its `special` word.
function Evs.isStatExp(statExp)
  return type(statExp) == "table" and statExp.special ~= nil
end

function Evs.total(evs)
  local sum = 0
  for _, key in ipairs(Evs.ORDER) do sum = sum + clampStat(evs and evs[key]) end
  return sum
end

-- A spread cut to 252 a stat and 510 in all.  The stats named in `first`
-- (a list of keys) keep what they ask for before the others; the rest go in
-- Evs.ORDER (HP, Attack, Defense, Speed, Special Attack, Special Defense).
-- A new table, always with all six keys.
function Evs.legal(evs, first)
  evs = type(evs) == "table" and evs or {}
  local order, seen = {}, {}
  for _, key in ipairs(type(first) == "table" and first or {}) do
    if IS_KEY[key] and not seen[key] then order[#order + 1] = key seen[key] = true end
  end
  for _, key in ipairs(Evs.ORDER) do
    if not seen[key] then order[#order + 1] = key end
  end
  local out, left = {}, Evs.TOTAL
  for _, key in ipairs(order) do
    local v = math.min(clampStat(evs[key]), left)
    out[key] = v
    left = left - v
  end
  return out
end

-- Cut a spread down to `total` in proportion: each stat gets its share,
-- floored, and the points the floors lost go one each to the largest
-- remainders (ties in Evs.ORDER), so the result adds up to exactly `total`.
-- A spread already within it comes back as it is.
function Evs.scaleTo(evs, total)
  local sum = 0
  for _, key in ipairs(Evs.ORDER) do sum = sum + evs[key] end
  if sum <= total then return evs end
  local out, rest, given = {}, {}, 0
  for i, key in ipairs(Evs.ORDER) do
    local scaled = evs[key] * total
    out[key] = math.floor(scaled / sum)
    given = given + out[key]
    rest[#rest + 1] = { key = key, rem = scaled % sum, i = i }
  end
  table.sort(rest, function(a, b)
    if a.rem ~= b.rem then return a.rem > b.rem end
    return a.i < b.i
  end)
  for n = 1, total - given do
    local key = rest[n].key
    out[key] = out[key] + 1
  end
  return out
end

-- Crystal's stat experience as EVs: each stat min(252, ceil(sqrt(exp))),
-- the term Crystal's formula takes before its quarter, so the stats do not
-- move; the Special word goes to both special stats; and if the six pass 510
-- they are cut down in proportion (Evs.scaleTo).
function Evs.fromStatExp(statExp)
  statExp = type(statExp) == "table" and statExp or {}
  local function ev(v)
    return math.min(Evs.MAX, math.ceil(math.sqrt(math.max(0, tonumber(v) or 0))))
  end
  local special = statExp.special
  local out = {
    hp = ev(statExp.hp), attack = ev(statExp.attack), defense = ev(statExp.defense),
    speed = ev(statExp.speed),
    specialAttack = ev(special or statExp.specialAttack),
    specialDefense = ev(special or statExp.specialDefense),
  }
  return Evs.scaleTo(out, Evs.TOTAL)
end

-- What Crystal's formula needs to give floor(EV / 4): the EV squared, since
-- floor(min(255, ceil(sqrt(ev * ev))) / 4) is floor(ev / 4) for ev <= 252.
-- No `special` key, so the formula reads each special stat's own word.
function Evs.forFormula(evs)
  local out = {}
  for _, key in ipairs(Evs.ORDER) do
    local v = clampStat(evs[key])
    out[key] = v * v
  end
  return out
end

-- EVs as Crystal's five words, for what leaves the game (a link battle, a
-- trade): each stat squared, which Crystal's formula reads as the same
-- stat, and the stronger special stat for the shared Special word.  A game
-- with this mod reads it back with Evs.fromStatExp to the same numbers, the
-- special stats both at the stronger one.
function Evs.toStatExp(evs)
  local f = Evs.forFormula(evs)
  return { hp = f.hp, attack = f.attack, defense = f.defense, speed = f.speed,
    special = math.max(f.specialAttack, f.specialDefense) }
end

-- Adds a yield (src/Yields.lua) to a table of EVs in place, `times` over
-- (2 with Pokerus), each stat stopped at 252 and the whole at 510: the stats
-- are taken in Evs.ORDER, so when 510 is reached mid-yield the earlier stats
-- get their part first.  Returns what each stat actually gained (six keys).
function Evs.add(evs, yield, times)
  times = math.max(1, math.floor(tonumber(times) or 1))
  local left = Evs.TOTAL - Evs.total(evs)
  local gains = {}
  for _, key in ipairs(Evs.ORDER) do
    local have = clampStat(evs[key])
    local want = math.max(0, int(yield and yield[key])) * times
    local gain = math.max(0, math.min(want, Evs.MAX - have, left))
    evs[key] = have + gain
    left = left - gain
    gains[key] = gain
  end
  return gains
end

function Evs.copy(evs)
  local out = {}
  for _, key in ipairs(Evs.ORDER) do out[key] = clampStat(evs and evs[key]) end
  return out
end

return Evs
