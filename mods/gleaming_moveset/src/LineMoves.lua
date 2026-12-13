-- The line's moves (docs/dev/helpers-plan.md, gleaming_moveset PR 1): an
-- evolved Pokemon of the player's can still learn the level-up moves of its
-- pre-evolutions, with either MOVESETS (the owner's pick: Gleaming's lists
-- were written stage by stage, so most of the gain is on Crystal's).
--
-- A species' full list is its own rows plus every row of its pre-evolutions
-- whose move it has no row of its own for, at the level of the nearest
-- pre-evolution that learns it (Victreebel gets Weepinbell's moves,
-- Clefable Clefairy's).  The pre-evolutions are read from the species'
-- evolution rows (`into`), ancestors only.  Their lists are the ones in
-- use, so an evolved Pokemon is offered a move at the level its
-- pre-evolution gets it under the same MOVESETS.
--
-- The full list is never put on `levelMoves`: that list is what a new wild,
-- trainer or gift Pokemon is built from (Mon.movesAtLevel, its last four
-- rows), and the inherited rows would push the evolved Pokemon's own moves
-- out.  Only the player's readers get it: the level-up offer
-- (Mon.gainExperience, which only the player's party goes through), the
-- Rare Candy (ItemEffects.useOnMon) and the Day-Care's levels
-- (Breeding.learnMovesFromDayCare), wrapped here, and the other mods
-- through the export `lineMoves(species)` (Gleaming Comforts' RELEARN,
-- Gleaming Dex's Moves tab).  While `active()` answers false every one of
-- them reads `levelMoves` as before: Crystal's rule.
--
-- Nothing is stored on the Pokemon or in the save: the line is the
-- species'.
local LineMoves = {}

-- ------------------------------------------------------------ the rule

-- The rows taken from the pre-evolutions: `own` is the species' list,
-- `ancestors` the pre-evolutions' lists, nearest first.  Each row whose move
-- is in neither `own` nor a nearer list (nor earlier in the same list) is
-- taken once, as { level, move, depth, index }.
function LineMoves.taken(own, ancestors)
  local have = {}
  for _, row in ipairs(own or {}) do
    if row.move then have[row.move] = true end
  end
  local out = {}
  for depth, rows in ipairs(ancestors or {}) do
    local mine = {}
    for i, row in ipairs(rows or {}) do
      if row.move and row.move ~= "NO_MOVE" and not have[row.move] and not mine[row.move] then
        mine[row.move] = true
        out[#out + 1] = { level = tonumber(row.level) or 1, move = row.move, depth = depth, index = i }
      end
    end
    for move in pairs(mine) do have[move] = true end
  end
  return out
end

-- The full list: new rows { level, move } sorted by level; on a tie the
-- species' own rows first, then the nearer pre-evolution's, each in its
-- list's order.  `own` and the other lists are not changed.
function LineMoves.rule(own, ancestors)
  local keyed = {}
  for i, row in ipairs(own or {}) do
    keyed[#keyed + 1] = { level = tonumber(row.level) or 1, depth = 0, index = i, move = row.move }
  end
  for _, row in ipairs(LineMoves.taken(own, ancestors)) do keyed[#keyed + 1] = row end
  table.sort(keyed, function(a, b)
    if a.level ~= b.level then return a.level < b.level end
    if a.depth ~= b.depth then return a.depth < b.depth end
    return a.index < b.index
  end)
  local out = {}
  for k, row in ipairs(keyed) do out[k] = { level = row.level, move = row.move } end
  return out
end

-- ------------------------------------------------------------ the line

-- species -> its pre-evolutions (the species that evolve into it), from the
-- species records' `evolutions` rows (`into`), in Pokedex order.
function LineMoves.parents(pokemon)
  local parents = {}
  for species, def in pairs(pokemon or {}) do
    if type(def) == "table" then
      for _, evo in ipairs(def.evolutions or {}) do
        local into = type(evo) == "table" and (evo.into or evo.species) or nil
        if into and into ~= species and type(pokemon[into]) == "table" then
          local list = parents[into] or {}
          parents[into] = list
          local dup = false
          for _, p in ipairs(list) do if p == species then dup = true end end
          if not dup then list[#list + 1] = species end
        end
      end
    end
  end
  for _, list in pairs(parents) do
    table.sort(list, function(a, b)
      local ia = tonumber(pokemon[a].index or pokemon[a].dex) or 0
      local ib = tonumber(pokemon[b].index or pokemon[b].dex) or 0
      if ia ~= ib then return ia < ib end
      return a < b
    end)
  end
  return parents
end

-- The pre-evolutions of `species`, nearest first (a loop in the rows ends
-- the walk).
function LineMoves.ancestors(parents, species)
  local out, seen = {}, { [species] = true }
  local frontier = { species }
  while #frontier > 0 do
    local nextFrontier = {}
    for _, s in ipairs(frontier) do
      for _, p in ipairs((parents and parents[s]) or {}) do
        if not seen[p] then
          seen[p] = true
          out[#out + 1] = p
          nextFrontier[#nextFrontier + 1] = p
        end
      end
    end
    frontier = nextFrontier
  end
  return out
end

-- ------------------------------------------------------------ the runtime

-- A reader over `getData()` (the game's data), adding the line's rows
-- while `active()` answers true (the mod: always).  The pre-evolutions are indexed once per species table; the
-- full lists are built again whenever one of the lists they come from is a
-- new table (MOVESETS puts new tables on every switch).
function LineMoves.new(getData, active)
  local self = {}
  local index = setmetatable({}, { __mode = "k" })  -- pokemon -> parents
  local full = setmetatable({}, { __mode = "k" })   -- def -> { lists, rows }

  local function parentsOf(pokemon)
    local p = index[pokemon]
    if not p then
      p = LineMoves.parents(pokemon)
      index[pokemon] = p
    end
    return p
  end

  -- The full list of `species` (nil when the game has no such species).
  function self.rows(species)
    local data = getData()
    local pokemon = data and data.pokemon
    local def = type(pokemon) == "table" and pokemon[species] or nil
    if type(def) ~= "table" then return nil end
    local own = def.levelMoves
    if not active() then return own end
    local lists = {}
    for _, a in ipairs(LineMoves.ancestors(parentsOf(pokemon), species)) do
      local rows = type(pokemon[a]) == "table" and pokemon[a].levelMoves
      if type(rows) == "table" then lists[#lists + 1] = rows end
    end
    if #lists == 0 then return own end
    local hit = full[def]
    if hit and hit.own == own and #hit.lists == #lists then
      local same = true
      for i, rows in ipairs(lists) do if hit.lists[i] ~= rows then same = false break end end
      if same then return hit.rows end
    end
    local rows = LineMoves.rule(own, lists)
    full[def] = { own = own, lists = lists, rows = rows }
    return rows
  end

  -- `data` with `species` answered by a record whose `levelMoves` is the
  -- full list (every other field read through to the species'), for an
  -- engine reader that takes the game's data; `data` itself when nothing
  -- changes.
  function self.dataFor(data, species)
    if not (type(data) == "table" and type(data.pokemon) == "table" and species and active()) then
      return data
    end
    local base = data.pokemon[species]
    if type(base) ~= "table" then return data end
    local rows = self.rows(species)
    if rows == nil or rows == base.levelMoves then return data end
    local def = setmetatable({ levelMoves = rows }, { __index = base })
    local pokemon = setmetatable({ [species] = def }, { __index = data.pokemon })
    return setmetatable({ pokemon = pokemon }, { __index = data })
  end

  return self
end

-- The three engine readers of the player's levels: the level-up offer, the
-- Rare Candy and the Day-Care's levels.  `speciesOf(mon)` is the engine's
-- Mon.partySpecies.
function LineMoves.install(Patch, engine, reader)
  local Mon, ItemEffects, Breeding = engine.Mon, engine.ItemEffects, engine.Breeding
  local speciesOf = function(mon)
    if type(mon) ~= "table" then return nil end
    return Mon.partySpecies and Mon.partySpecies(mon) or mon.species
  end
  Patch.wrap(Mon, "gainExperience", "gleaming_moveset.line_moves",
    function(original, mon, amount, data, ...)
      return original(mon, amount, reader.dataFor(data, speciesOf(mon)), ...)
    end)
  Patch.wrap(ItemEffects, "useOnMon", "gleaming_moveset.line_moves",
    function(original, itemId, mon, data, ...)
      if itemId == "RARE_CANDY" then data = reader.dataFor(data, speciesOf(mon)) end
      return original(itemId, mon, data, ...)
    end)
  Patch.wrap(Breeding, "learnMovesFromDayCare", "gleaming_moveset.line_moves",
    function(original, data, mon, ...)
      return original(reader.dataFor(data, speciesOf(mon)), mon, ...)
    end)
end

return LineMoves
