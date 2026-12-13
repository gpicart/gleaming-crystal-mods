-- The Hall's and the Arcade's pool of sets, as the game sees it: each set
-- of src/annex/Sets.lua with its tier from its species' base stats, and with
-- Gleaming Moveset's moves (src/annex/SetsMoveset.lua) when its lists are
-- on.  Pure: `pokemon` is the game's species table.
local Sets = require((...):gsub("Pool$", "Sets"))
local Moveset = require((...):gsub("Pool$", "SetsMoveset"))

local Pool = {}

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end

function Pool.bst(def)
  local b = def and def.baseStats or {}
  return (b.hp or 0) + (b.attack or 0) + (b.defense or 0) + (b.speed or 0)
    + (b.specialAttack or 0) + (b.specialDefense or 0)
end

-- The sets, each a copy with `tier` and, when `movesetOn`, Moveset's
-- moves.  A species the game does not have is left out.
function Pool.sets(pokemon, movesetOn, list, moveset)
  list = list or Sets.LIST
  moveset = moveset or Moveset
  local out, nth = {}, {}
  for _, set in ipairs(list) do
    local def = pokemon and pokemon[set.species]
    nth[set.species] = (nth[set.species] or 0) + 1
    if def then
      local s = copy(set)
      s.tier = Sets.tier(Pool.bst(def))
      local alt = movesetOn and moveset[set.species] and moveset[set.species][nth[set.species]]
      if alt then s.moves = copy(alt) end
      out[#out + 1] = s
    end
  end
  return out
end

return Pool
