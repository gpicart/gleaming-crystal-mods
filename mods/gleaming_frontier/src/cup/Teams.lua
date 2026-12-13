-- The weekly cup's teams (docs/dev/casual-cup-shiny-plan.md, part 1, pull
-- request 2): who the three trainers bring under the week's rule, the six
-- RENTAL Pokemon, and the rival's three.  Pure: `pokemon` is the game's
-- species table, `sets` the Hall's and the Arcade's pool (src/annex/Pool.lua,
-- each set with its `tier`), `rand(n)` a 0..n-1 roller (Rules.rng).
--
-- A team is a list of three picks, { set = <a set> } or, under LITTLE,
-- { species = id } (the Hall's sets are fully evolved: a LITTLE foe is a
-- first stage with the moves it knows at level 50).
local Cup = require((...):gsub("Teams$", "Cup"))

local Teams = {}

Teams.SIZE = 3
Teams.RENTALS = 6
-- The sets' tiers each fight draws from (0 weakest .. 3 strongest), and the
-- share of their training (src/annex/Copy.lua).
Teams.TIERS = { { 0, 1 }, { 1, 2 }, { 2, 3 } }
Teams.SHARE = { 0.5, 0.75, 1 }
Teams.RENTAL_TIERS = { 0, 1, 2 }
Teams.RENTAL_SHARE = 0.75
-- Never in a cup: Crystal's Battle Tower bans and the odd ones.
Teams.LEFT_OUT = { MEWTWO = true, MEW = true, LUGIA = true, HO_OH = true, CELEBI = true,
  UNOWN = true, DITTO = true, SMEARGLE = true, WOBBUFFET = true, WYNAUT = true }

local function shuffled(list, rand)
  local out = {}
  for i, v in ipairs(list) do out[i] = v end
  for i = #out, 2, -1 do
    local j = rand(i) + 1
    out[i], out[j] = out[j], out[i]
  end
  return out
end

local function hasType(pokemon, species, t)
  for _, ty in ipairs(Cup.typesOf(pokemon, species)) do if ty == t then return true end end
  return false
end

local function inTiers(set, tiers)
  for _, t in ipairs(tiers) do if set.tier == t then return true end end
  return false
end

-- Up to `n` picks of distinct species from `list` (sets), shuffled.
local function take(list, n, rand, seen)
  seen = seen or {}
  local out = {}
  for _, set in ipairs(shuffled(list, rand)) do
    if #out >= n then break end
    if not seen[set.species] and not Teams.LEFT_OUT[set.species] then
      seen[set.species] = true
      out[#out + 1] = { set = set }
    end
  end
  return out
end

-- LITTLE's species of the game, sorted.
function Teams.littleSpecies(pokemon)
  local out = {}
  for id in pairs(pokemon or {}) do
    if not Teams.LEFT_OUT[id] and Cup.little(pokemon, id) then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end

-- MONOTYPE's type for a foe: one of the game's types with at least three
-- sets, never one of `avoid` (the player's shared types).
function Teams.monoType(sets, pokemon, avoid, rand)
  local bad, count = {}, {}
  for _, t in ipairs(avoid or {}) do bad[t] = true end
  for _, set in ipairs(sets or {}) do
    if not Teams.LEFT_OUT[set.species] then
      for _, t in ipairs(Cup.typesOf(pokemon, set.species)) do
        if not bad[t] then count[t] = (count[t] or 0) + 1 end
      end
    end
  end
  local types = {}
  for t, n in pairs(count) do if n >= Teams.SIZE then types[#types + 1] = t end end
  table.sort(types)
  if #types == 0 then return nil end
  return types[rand(#types) + 1]
end

-- The foe's three of fight `n` (1..3) under `rule`.  `avoid`: the
-- player's shared types (MONOTYPE).  Answers the picks and the foe's type
-- (MONOTYPE).
function Teams.foe(rule, n, sets, pokemon, rand, avoid)
  if rule == "LITTLE" then
    local out = {}
    for _, id in ipairs(shuffled(Teams.littleSpecies(pokemon), rand)) do
      if #out >= Teams.SIZE then break end
      out[#out + 1] = { species = id }
    end
    return out
  end
  local tiers = Teams.TIERS[n] or Teams.TIERS[#Teams.TIERS]
  if rule == "MONOTYPE" then
    local t = Teams.monoType(sets, pokemon, avoid, rand)
    if t then
      local of, near = {}, {}
      for _, set in ipairs(sets) do
        if hasType(pokemon, set.species, t) then
          of[#of + 1] = set
          if inTiers(set, tiers) then near[#near + 1] = set end
        end
      end
      local picks = take(near, Teams.SIZE, rand)
      if #picks < Teams.SIZE then
        local seen = {}
        for _, p in ipairs(picks) do seen[p.set.species] = true end
        for _, p in ipairs(take(of, Teams.SIZE - #picks, rand, seen)) do picks[#picks + 1] = p end
      end
      return picks, t
    end
  end
  local near = {}
  for _, set in ipairs(sets or {}) do if inTiers(set, tiers) then near[#near + 1] = set end end
  local picks = take(near, Teams.SIZE, rand)
  if #picks < Teams.SIZE then
    local seen = {}
    for _, p in ipairs(picks) do seen[p.set.species] = true end
    for _, p in ipairs(take(sets or {}, Teams.SIZE - #picks, rand, seen)) do picks[#picks + 1] = p end
  end
  return picks
end

-- RENTAL's six: sets of the lower tiers, no species and no item twice (any
-- three of them pass the Item Clause).
function Teams.rentals(sets, rand)
  local near = {}
  for _, set in ipairs(sets or {}) do
    if inTiers(set, Teams.RENTAL_TIERS) then near[#near + 1] = set end
  end
  local out, species, items = {}, {}, {}
  for _, set in ipairs(shuffled(near, rand)) do
    if #out >= Teams.RENTALS then break end
    local item = set.item
    if not species[set.species] and not Teams.LEFT_OUT[set.species] and not (item and items[item]) then
      species[set.species] = true
      if item then items[item] = true end
      out[#out + 1] = { set = set }
    end
  end
  return out
end

-- The first stage of `id`'s line.
function Teams.base(pokemon, id)
  local pre = {}
  for from, def in pairs(pokemon or {}) do
    for _, e in ipairs(type(def) == "table" and def.evolutions or {}) do
      if type(e) == "table" and type(e.into) == "string" then pre[e.into] = from end
    end
  end
  local cur, guard = id, 0
  while pre[cur] and guard < 4 do cur, guard = pre[cur], guard + 1 end
  return cur
end

-- MONOTYPE's rival: the type most of `own` share (never `avoid`'s), their
-- species of it, then the pool's.  `add(id)` takes a species.
function Teams.rivalMono(own, sets, pokemon, rand, avoid, add)
  local bad, count = {}, {}
  for _, t in ipairs(avoid or {}) do bad[t] = true end
  for _, id in ipairs(own) do
    for _, t in ipairs(Cup.typesOf(pokemon, id)) do
      if not bad[t] then count[t] = (count[t] or 0) + 1 end
    end
  end
  local best
  for t, n in pairs(count) do
    if not best or n > count[best] or (n == count[best] and t < best) then best = t end
  end
  if not best then return nil end
  for _, id in ipairs(own) do if hasType(pokemon, id, best) then add(id) end end
  for _, set in ipairs(shuffled(sets or {}, rand)) do
    if hasType(pokemon, set.species, best) then add(set.species) end
  end
  return best
end

-- The rival's three under `rule`: their own species where the rule allows
-- (LITTLE: each one's first stage; MONOTYPE: those of the type most of
-- theirs share, never `avoid`'s), filled from the foe's draw.  A species of
-- theirs with a set in the pool fights with it.
function Teams.rival(rule, own, sets, pokemon, rand, avoid)
  local setOf = {}
  for _, set in ipairs(sets or {}) do setOf[set.species] = setOf[set.species] or set end
  local picks, seen = {}, {}
  local function add(id)
    if id and not seen[id] and not Teams.LEFT_OUT[id] and #picks < Teams.SIZE then
      seen[id] = true
      picks[#picks + 1] = (rule ~= "LITTLE" and setOf[id]) and { set = setOf[id] } or { species = id }
    end
  end
  local typeOf
  if rule == "LITTLE" then
    for _, id in ipairs(own) do
      local first = Teams.base(pokemon, id)
      if Cup.little(pokemon, first) then add(first) end
    end
  elseif rule == "MONOTYPE" then
    typeOf = Teams.rivalMono(own, sets, pokemon, rand, avoid, add)
  else
    for _, id in ipairs(own) do add(id) end
  end
  if #picks < Teams.SIZE then
    local fill, t = Teams.foe(rule, Teams.SIZE, sets, pokemon, rand, avoid)
    typeOf = typeOf or t
    for _, p in ipairs(fill) do add(p.set and p.set.species or p.species) end
  end
  return picks, typeOf
end

return Teams
