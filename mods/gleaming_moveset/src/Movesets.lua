-- MOVESETS: which lists the game reads, switched in the game's own data
-- (data.pokemon[species].levelMoves, what Mon.lua, Evolution.lua and
-- Breeding.lua read at the moment a move is learned).  Crystal's list of
-- every species touched is kept the first time, so CRYSTAL puts it back
-- and switching back and forth never loses a row.
local Movesets = {}

Movesets.GLEAMING, Movesets.CRYSTAL = "GLEAMING", "CRYSTAL"

local function copyRows(rows)
  local out = {}
  for i, row in ipairs(rows or {}) do out[i] = { level = row.level, move = row.move } end
  return out
end

-- Crystal's rows with `extra` added, sorted by level; a row of the same
-- level keeps Crystal's first (the cart learns them in list order).
local function withRows(crystal, extra)
  local out = copyRows(crystal)
  for _, row in ipairs(extra) do
    local at = #out + 1
    for i, have in ipairs(out) do
      if have.level > row.level then at = i break end
    end
    table.insert(out, at, { level = row.level, move = row.move })
  end
  return out
end

-- Lists' { level, move } rows as the game's records.
local function asRecords(rows)
  local out = {}
  for i, row in ipairs(rows) do out[i] = { level = row[1], move = row[2] } end
  return out
end

-- A switcher over `data` (the merged game data), with Lists' rows.
function Movesets.new(data, Lists)
  local self = { data = data, crystal = {}, mode = nil }

  function self.apply(mode)
    local pokemon = data and data.pokemon
    if type(pokemon) ~= "table" then return false end
    for species, rows in pairs(Lists.LEVEL) do
      local def = pokemon[species]
      if type(def) == "table" then
        if self.crystal[species] == nil then self.crystal[species] = copyRows(def.levelMoves) end
        if mode == Movesets.CRYSTAL then
          def.levelMoves = copyRows(self.crystal[species])
        else
          def.levelMoves = asRecords(rows)
        end
      end
    end
    for species, rows in pairs(Lists.LEVEL_ADD) do
      local def = pokemon[species]
      if type(def) == "table" then
        if self.crystal[species] == nil then self.crystal[species] = copyRows(def.levelMoves) end
        if mode == Movesets.CRYSTAL then
          def.levelMoves = copyRows(self.crystal[species])
        else
          def.levelMoves = withRows(self.crystal[species], rows)
        end
      end
    end
    self.mode = mode
    return true
  end

  return self
end

-- Evolution moves (Lists.EVOLVE): Crystal teaches on evolving only the rows
-- at the level the Pokemon has, so the level-1 moves of the new stage are
-- put first in that list (the engine's Evolution.learnedOnEvolve, what the
-- evolution screen teaches from), when `mode()` is GLEAMING.  A move the
-- Pokemon knows is skipped, as the engine does.
function Movesets.installEvolution(Patch, Evolution, Lists, mode)
  return Patch.wrap(Evolution, "learnedOnEvolve", "gleaming_moveset.evolve",
    function(original, data, species, level, mon)
      local out = original(data, species, level, mon) or {}
      local extra = mode() == Movesets.GLEAMING and Lists.EVOLVE[species]
      if not extra then return out end
      local seen = {}
      for _, move in ipairs((mon and mon.moves) or {}) do seen[move.id] = true end
      local first = {}
      for _, move in ipairs(extra) do
        if not seen[move] and data and data.moves and data.moves[move] then
          seen[move] = true
          first[#first + 1] = move
        end
      end
      for _, move in ipairs(out) do
        if not seen[move] then seen[move] = true first[#first + 1] = move end
      end
      return first
    end)
end

return Movesets
