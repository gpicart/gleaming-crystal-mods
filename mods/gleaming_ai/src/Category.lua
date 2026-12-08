-- Is a move physical or special?  Crystal decides by the move's TYPE
-- (Damage.isPhysical); with Gleaming Split installed and its option on,
-- each move has its own category, read through that mod's exports.
--
-- The damage the AI reads already follows the split (src/Hits.lua goes
-- through the public battle.damage hook, which Gleaming Split wraps); this
-- is for the rules that ask the kind of a move themselves: Counter and
-- Mirror Coat (src/Works.lua), Swagger, Reflect and Light Screen
-- (src/Value.lua).
local Category = {}

local Damage
-- main.lua sets this to the mod's `mod.find`, so the split is looked up
-- when a battle asks (it may load after this mod).
Category.find = nil

local function split()
  local find = Category.find
  if type(find) ~= "function" then return nil end
  local ok, entry = pcall(find, "gleaming_split")
  local exports = ok and type(entry) == "table" and entry.exports
  if type(exports) ~= "table" or type(exports.categoryOf) ~= "function" then return nil end
  if type(exports.enabled) == "function" and not exports.enabled() then return nil end
  return exports
end
Category.split = split

-- True for a physical move, false for a special one (and for a status
-- move, as Damage.isPhysical answers for its type).  `id` may be nil (an
-- assumed move of the player's: its type decides).
function Category.physical(b, id, def)
  Damage = Damage or require("src.battle.gen2.Damage")
  local types = b.data and b.data.type_chart and b.data.type_chart.types
  local exports = id and def and split()
  if exports then
    local ok, category = pcall(exports.categoryOf, id, def.type, types)
    if ok and (category == "physical" or category == "special") then return category == "physical" end
  end
  return Damage.isPhysical(def and def.type, types) and true or false
end

return Category
