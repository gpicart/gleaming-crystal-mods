-- The Battle Hall's rules (docs/dev/frontier-plan.md, pull request 6).
-- Pure tables and functions over the Hall's state, a table this mod keeps
-- in its own save data; the scenes are src/annex/Scenes.lua's.
--
-- One Pokemon, copied at level 50.  A challenge is ten battles; before each
-- the player picks one of the types, and the opponent is one of Crystal's
-- Battle Tower trainers with one Pokemon of that type: a set of this mod's
-- own (src/annex/Sets.lua) of the type's rank's tiers, at level 45 + the
-- rank, its EVs by the rank, never a set of the last three battles.  A win
-- raises that type's rank (10 at most) and pays points by the new rank.
-- The ranks belong to the entered Pokemon: another sets them all back to 1.
local Hall = {}

-- Crystal's seventeen types in the order of its type chart; FAIRY comes
-- after them when Gleaming Moveset adds it (Hall.types).
Hall.CRYSTAL_TYPES = { "NORMAL", "FIGHTING", "FLYING", "POISON", "GROUND", "ROCK", "BUG", "GHOST", "STEEL",
  "FIRE", "WATER", "GRASS", "ELECTRIC", "PSYCHIC_TYPE", "ICE", "DRAGON", "DARK" }
Hall.FAIRY = "FAIRY"
Hall.BATTLES = 10
Hall.MAX_RANK = 10
Hall.BASE_LEVEL = 45
Hall.PLAYER_LEVEL = 50
Hall.LAST = 3
Hall.MAX_STREAK = 9999
Hall.MAX_EV = 252

-- The sets' tiers (0 weakest .. 3 strongest) by rank.
Hall.TIERS = {
  { 0, 1 }, { 0, 1 }, { 0, 1 },
  { 1, 2 }, { 1, 2 }, { 1, 2 },
  { 2, 3 }, { 2, 3 },
  { 3 }, { 3 },
}
-- The points a win pays, by the new rank: 25 for a first challenge won
-- (ten types at rank 2), more as the ranks grow.
Hall.POINTS = { 1, 2, 2, 3, 3, 4, 4, 5, 5, 6 }

-- The types of the game: Crystal's, and FAIRY when a species or a move has it.
function Hall.types(hasFairy)
  local out = {}
  for i, t in ipairs(Hall.CRYSTAL_TYPES) do out[i] = t end
  if hasFairy then out[#out + 1] = Hall.FAIRY end
  return out
end

function Hall.clampRank(rank)
  rank = math.floor(tonumber(rank) or 1)
  if rank < 1 then return 1 end
  if rank > Hall.MAX_RANK then return Hall.MAX_RANK end
  return rank
end

function Hall.level(rank) return Hall.BASE_LEVEL + Hall.clampRank(rank) end
function Hall.tiers(rank) return Hall.TIERS[Hall.clampRank(rank)] end
function Hall.points(rank) return Hall.POINTS[Hall.clampRank(rank)] end

-- How much of a set's spread the foe has, 0 to 1: (rank + the battle's
-- number, 0-based) sixteenths, all of it from 16 on (Crystal's Battle Tower
-- raises its trainers' stat experience the same way with the streak).
function Hall.share(rank, battle)
  local a = Hall.clampRank(rank) + (battle or 0)
  if a >= 16 then return 1 end
  return a / 16
end

-- ------------------------------------------------------------ the state

-- The state as kept: ranks by type, the streak and its record, the counts,
-- the challenge under way (`active`) and the entered Pokemon (`owner`).
function Hall.state(s)
  s = type(s) == "table" and s or {}
  s.ranks = type(s.ranks) == "table" and s.ranks or {}
  s.streak = tonumber(s.streak) or 0
  s.record = tonumber(s.record) or 0
  s.challenges = tonumber(s.challenges) or 0
  s.wins = tonumber(s.wins) or 0
  return s
end

function Hall.rank(s, typeId)
  return Hall.clampRank(s and s.ranks and s.ranks[typeId] or 1)
end

-- The DVs as a key, so a Pokemon read back from the file matches itself.
Hall.DV_KEYS = { "attack", "defense", "speed", "special" }
local function dvKey(dvs)
  if type(dvs) ~= "table" then return tostring(dvs) end
  local out = {}
  for i, k in ipairs(Hall.DV_KEYS) do out[i] = tostring(dvs[k]) end
  return table.concat(out, ",")
end

-- The entered Pokemon's identity: species, DVs and OT id.
function Hall.ownerOf(mon)
  if type(mon) ~= "table" then return nil end
  return { species = mon.species, dvs = dvKey(mon.dvs), otId = mon.otId }
end

function Hall.isOwner(s, mon)
  local o, m = s and s.owner, Hall.ownerOf(mon)
  return o ~= nil and m ~= nil and o.species == m.species and o.dvs == m.dvs
    and (o.otId == nil or m.otId == nil or o.otId == m.otId)
end

-- Some rank above 1.
function Hall.hasRanks(s)
  for _, r in pairs(s and s.ranks or {}) do if (tonumber(r) or 1) > 1 then return true end end
  return false
end

-- The Pokemon entered: its ranks kept, or every rank back to 1 for another.
-- True when they were reset.
function Hall.enter(s, mon)
  if Hall.isOwner(s, mon) then return false end
  local reset = s.owner ~= nil and Hall.hasRanks(s)
  s.owner = Hall.ownerOf(mon)
  s.ranks = {}
  return reset
end

-- The party slot of the owner, or nil.
function Hall.ownerSlot(s, party)
  for i, mon in ipairs(party or {}) do
    if not (type(mon) == "table" and mon.isEgg) and Hall.isOwner(s, mon) then return i end
  end
  return nil
end

-- A challenge begun: `slot` the entered Pokemon's party slot.  `where` is
-- "room" while it is played (a reset finds it there: void) and "saved"
-- when the player saved and left between two battles.
function Hall.start(s, slot)
  s.active = { battle = 0, points = 0, trainers = {}, last = {}, slot = slot, where = "room" }
  s.challenges = math.min(Hall.MAX_STREAK, s.challenges + 1)
  return s.active
end

-- A win on `typeId`: the rank up, the points by the new rank, the streak
-- and its record.  Returns the new rank, the points and true when the
-- challenge is won.
function Hall.win(s, typeId)
  local a = s.active
  local rank = math.min(Hall.MAX_RANK, Hall.rank(s, typeId) + 1)
  s.ranks[typeId] = rank
  local points = Hall.points(rank)
  s.streak = math.min(Hall.MAX_STREAK, s.streak + 1)
  if s.streak > s.record then s.record = s.streak end
  s.wins = math.min(Hall.MAX_STREAK, s.wins + 1)
  if a then
    a.battle = a.battle + 1
    a.points = a.points + points
  end
  return rank, points, a ~= nil and a.battle >= Hall.BATTLES
end

-- The challenge over ("won", "lost", "void"): the streak back to 0 unless
-- won.  Returns the points it earned (none when void).
function Hall.finish(s, how)
  local a = s.active
  local points = (how ~= "void" and a and a.points) or 0
  if how ~= "won" then s.streak = 0 end
  s.active = nil
  s.lastPoints = points
  return points
end

-- ------------------------------------------------------------ the sets

-- The sets by type: { [typeId] = { [tier] = { set index, ... } } }, a set
-- under both its species' types.  `typesOf(species)` -> { t1, t2 }.
function Hall.byType(sets, typesOf)
  local out = {}
  for i, set in ipairs(sets or {}) do
    local seen = {}
    for _, ty in ipairs(typesOf(set.species) or {}) do
      if ty and not seen[ty] then
        seen[ty] = true
        out[ty] = out[ty] or {}
        out[ty][set.tier] = out[ty][set.tier] or {}
        table.insert(out[ty][set.tier], i)
      end
    end
  end
  return out
end

local function inList(i, list)
  for _, j in ipairs(list or {}) do if j == i then return true end end
  return false
end

-- One set (its index) of `typeId` for `rank`: of the rank's tiers, not
-- among `last`; with none left, the type's other tiers (nearest first);
-- the last-three rule dropped only when the type has nothing else.
-- `random(n)` -> 0..n-1.  nil when the type has no set at all.
function Hall.pickSet(byType, typeId, rank, last, random)
  local tiersOf = byType and byType[typeId] or {}
  local function from(tierList, rule)
    local pool = {}
    for _, t in ipairs(tierList) do
      for _, i in ipairs(tiersOf[t] or {}) do
        if not (rule and inList(i, last)) then pool[#pool + 1] = i end
      end
    end
    if #pool == 0 then return nil end
    return pool[random(#pool) + 1]
  end
  local want = Hall.tiers(rank)
  local p = from(want, true)
  if p then return p end
  local others = {}
  for t = 0, 3 do
    if not inList(t, want) then others[#others + 1] = t end
  end
  local mid = (want[1] + want[#want]) / 2
  table.sort(others, function(a, b)
    if math.abs(a - mid) ~= math.abs(b - mid) then return math.abs(a - mid) < math.abs(b - mid) end
    return a < b
  end)
  for _, t in ipairs(others) do
    p = from({ t }, true)
    if p then return p end
  end
  return from({ 0, 1, 2, 3 }, false)
end

-- A trainer of `count` (0-based), not one this challenge met.
function Hall.pickTrainer(active, count, random)
  local met = {}
  for _, t in ipairs(active and active.trainers or {}) do met[t] = true end
  local free = {}
  for i = 0, count - 1 do if not met[i] then free[#free + 1] = i end end
  if #free == 0 then return random(count) end
  return free[random(#free) + 1]
end

-- The set fought, kept among the last three.
function Hall.remember(active, index)
  active.last = active.last or {}
  table.insert(active.last, index)
  while #active.last > Hall.LAST do table.remove(active.last, 1) end
end

return Hall
