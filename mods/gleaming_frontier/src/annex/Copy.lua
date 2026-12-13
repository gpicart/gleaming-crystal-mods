-- The Pokemon of the annex's battles (docs/dev/frontier-plan.md, pull
-- request 6): the player's copied at level 50 (the party itself is never
-- touched: no experience, no damage, no money), and the foe's built from a
-- set of src/annex/Sets.lua.
--
-- `env` = { data, Mon (src.battle.gen2.Mon), evs (Gleaming EVs' exports or
-- nil), abilities (Gleaming Abilities' exports or nil) }.
local Copy = {}

Copy.LEVEL = 50
-- What a battle leaves on a Pokemon, never copied.
Copy.BATTLE_FIELDS = { "stages", "volatile", "battleStats", "substitute", "disabled", "lastMove",
  "confused", "toxicCount", "transformed", "participated", "status" }
Copy.STATS = { "hp", "attack", "defense", "speed", "specialAttack", "specialDefense" }

local function deep(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = deep(x) end
  return out
end
Copy.deep = deep

-- The player's Pokemon at `level`, healed, its moves' PP full.  Everything
-- else is its own (moves, item, DVs, stat experience or EVs, ability).
function Copy.entrant(mon, level, env)
  if type(mon) ~= "table" or mon.isEgg then return nil end
  local out = deep(mon)
  for _, k in ipairs(Copy.BATTLE_FIELDS) do out[k] = nil end
  out.level = level or Copy.LEVEL
  local def = env.data.pokemon and env.data.pokemon[out.species]
  local Mon = env.Mon
  if def and Mon.growthFor and Mon.experienceForLevel then
    out.experience = Mon.experienceForLevel(Mon.growthFor(env.data, def.growthRate), out.level)
  end
  out.hp = nil
  Mon.refreshStats(out, env.data)
  out.hp = out.maxHp
  if Mon.restoreAllPp then Mon.restoreAllPp(out, env.data) end
  out.gleamingFrontierCopy = true
  return out
end

-- Crystal's stat experience worth the same stats as `ev` EVs: the stat
-- formula adds floor(ceil(sqrt(statExp)) / 4), EVs add floor(ev / 4).
function Copy.statExpFor(ev)
  ev = math.max(0, math.min(252, math.floor(tonumber(ev) or 0)))
  return math.min(65535, ev * ev)
end

-- A set's spread at `share` (0 to 1), whole numbers.
function Copy.spread(evs, share)
  local out = {}
  for _, k in ipairs(Copy.STATS) do out[k] = math.floor((evs and evs[k] or 0) * share) end
  return out
end

-- The DVs by share: 8 at the start, 15 from the full share on (the HP DV
-- follows from the others).
function Copy.dvs(share)
  local v = math.min(15, 8 + math.floor(7 * share + 0.5))
  return { attack = v, defense = v, speed = v, special = v }
end

-- The foe's Pokemon of `set` at `level`, its spread at `share`.
function Copy.foe(set, level, share, env)
  local data, Mon = env.data, env.Mon
  local moves = {}
  for slot, id in ipairs(set.moves or {}) do
    local def = data.moves and data.moves[id]
    local max = def and def.pp or 0
    moves[slot] = { id = id, pp = max, maxPp = max }
  end
  local spread = Copy.spread(set.evs, share)
  local statExp = {
    hp = Copy.statExpFor(spread.hp), attack = Copy.statExpFor(spread.attack),
    defense = Copy.statExpFor(spread.defense), speed = Copy.statExpFor(spread.speed),
    special = Copy.statExpFor(math.max(spread.specialAttack, spread.specialDefense)),
  }
  local mon = Mon.new(data, set.species, level, {
    moves = moves, item = set.item, dvs = Copy.dvs(share), statExp = statExp, happiness = 255,
  })
  if not mon then return nil end
  if env.evs and env.evs.set then
    local first = {}
    for _, k in ipairs(Copy.STATS) do if (spread[k] or 0) > 0 then first[#first + 1] = k end end
    table.sort(first, function(a, b)
      if spread[a] ~= spread[b] then return spread[a] > spread[b] end
      return a < b
    end)
    mon.hp = nil
    env.evs.set(mon, spread, first, data)
    mon.hp = mon.maxHp
  end
  if env.abilities and env.abilities.list and env.abilities.setSlot and set.ability then
    local list = env.abilities.list(set.species) or {}
    for slot = 1, 3 do
      if list[slot] == set.ability then env.abilities.setSlot(mon, slot) break end
    end
  end
  mon.gleamingFrontierSet = true
  return mon
end

return Copy
