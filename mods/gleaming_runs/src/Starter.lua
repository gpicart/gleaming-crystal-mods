-- ANY STARTER (docs/dev/runs-plan.md, PR 5): which Pokemon may start a run,
-- and what the rival and the story make of the pick.
--
-- The list comes from the game's own species records (the ROM's base data,
-- `data.pokemon`, keyed by name), the same rules as Gleaming Crystal's
-- cart/runtime/Starter.lua:
--
--   * a baby is a species of the "no eggs" group (EGG_NONE) that evolves;
--     a legendary (or Unown) is one of that group that does not;
--   * a first stage is a species nothing evolves into, or whose only
--     pre-evolutions are babies (Pikachu, not Pichu);
--   * its line must evolve at least once (a baby's evolution counts, so
--     Hitmonlee is offered from Tyrogue's line).
--
-- In Elm's lab the three balls all hold the pick, at the ROM's level and
-- with the ROM's held Berry.  The rival takes the Johto starter whose type
-- beats the pick's first type (Totodile when none does), and every ball sets
-- the story's "got CYNDAQUIL/TOTODILE/CHIKORITA" event of the starter that
-- rival's pick implies, so the rival's later teams and every other script
-- (Gleaming Rivals' Kris included) see one of their three values.
-- Nothing here reads the engine, so the tests run it alone.
local Starter = {}

Starter.CLASSIC = { "CHIKORITA", "CYNDAQUIL", "TOTODILE" }
-- The rival's starter for the pick's first type.
Starter.COUNTER = { GRASS = "CYNDAQUIL", FIRE = "TOTODILE", WATER = "CHIKORITA" }
-- The starter the player "took" for the rival's: the one the rival's beats.
Starter.TAKEN_FOR_RIVAL = { CHIKORITA = "TOTODILE", CYNDAQUIL = "CHIKORITA", TOTODILE = "CYNDAQUIL" }

local function noEggs(def)
  for _, g in ipairs(type(def) == "table" and def.eggGroups or {}) do
    if tostring(g):match("NONE") then return true end
  end
  return false
end

local function evolutionsOf(def)
  local out = {}
  for _, e in ipairs(type(def) == "table" and def.evolutions or {}) do
    if type(e) == "table" and type(e.into) == "string" then out[#out + 1] = e.into end
  end
  return out
end

local function dex(def)
  return tonumber(def.index or def.dex) or 0
end

local cache = setmetatable({}, { __mode = "k" })

-- The species `pokemon` (the game's records, by name) offers: { name, ... }
-- in Pokedex order.  Kept per table.
function Starter.list(pokemon)
  pokemon = pokemon or {}
  if cache[pokemon] then return cache[pokemon] end
  local from = {}  -- species -> { pre-evolutions }
  for id, def in pairs(pokemon) do
    if type(def) == "table" and def.baseStats then
      for _, into in ipairs(evolutionsOf(def)) do
        from[into] = from[into] or {}
        from[into][#from[into] + 1] = id
      end
    end
  end
  local function isBaby(id)
    local def = pokemon[id]
    return noEggs(def) and #evolutionsOf(def) > 0
  end
  local out = {}
  for id, def in pairs(pokemon) do
    if type(def) == "table" and def.baseStats and id ~= "EGG" and not noEggs(def) then
      local first, babyLine = true, false
      for _, p in ipairs(from[id] or {}) do
        if isBaby(p) then babyLine = true else first = false end
      end
      if first and (#evolutionsOf(def) > 0 or babyLine) then out[#out + 1] = id end
    end
  end
  table.sort(out, function(a, b)
    local da, db = dex(pokemon[a]), dex(pokemon[b])
    if da ~= db then return da < db end
    return a < b
  end)
  cache[pokemon] = out
  return out
end

-- Whether `species` is on the list.
function Starter.offered(pokemon, species)
  for _, id in ipairs(Starter.list(pokemon)) do
    if id == species then return true end
  end
  return false
end

-- The species after `species` on the list, `dir` steps on, wrapping; the
-- first one when `species` is not on it.
function Starter.step(pokemon, species, dir)
  local list = Starter.list(pokemon)
  local n = #list
  if n == 0 then return nil end
  local at
  for i, id in ipairs(list) do
    if id == species then at = i break end
  end
  if not at then return list[1] end
  return list[((at - 1 + (dir or 1)) % n) + 1]
end

-- The rival's starter for the player's `species`.
function Starter.rival(pokemon, species)
  local def = pokemon and pokemon[species]
  local t = def and def.types and def.types[1]
  return Starter.COUNTER[t] or "TOTODILE"
end

-- The Johto starter whose "got it" event every ball sets for `species`.
function Starter.taken(pokemon, species)
  return Starter.TAKEN_FOR_RIVAL[Starter.rival(pokemon, species)]
end

-- The species' name as the game prints it.
function Starter.name(pokemon, species)
  local def = pokemon and pokemon[species]
  return (def and def.name) or species
end

-- The species' types as one word each ("GRASS/POISON").
function Starter.types(pokemon, species)
  local def = pokemon and pokemon[species]
  local t = def and def.types or {}
  if t[2] and t[2] ~= t[1] then return tostring(t[1]) .. "/" .. tostring(t[2]) end
  return tostring(t[1] or "?")
end

return Starter
