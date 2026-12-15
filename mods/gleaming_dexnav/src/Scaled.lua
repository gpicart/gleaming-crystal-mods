-- WILD SCALING's preview: what a row of the DexNav shows when Gleaming
-- Scaling raises the wild Pokemon.  Gleaming Scaling raises each roll as it
-- is rolled (mods/gleaming_scaling/main.lua); this asks the same rules,
-- through its exported Scaling module, what a table's entry turns into,
-- with no roll: the raise is the same for every slot of a table and the
-- evolution is seeded by the map, so the answer is the battle's.
--
-- Per way, as Gleaming Scaling judges a roll:
--   land, surf      the table's highest; a rare slot (grass 4 to 7, water
--                   3) evolves at its new level, a common one later
--   old/good/super  the rod's list's highest; its last entry is the rare one
--   headbutt        the highest of both lists; the last entry of either is
--                   rare
--   rocksmash       the list's highest; its last entry is rare
local Scaled = {}

local function lastOf(Scaling, list, species, night)
  return type(list) == "table" and Scaling.isLastEntry(list, species, night) or false
end

-- A `scale` function for Rows.forMap, or nil when nothing is raised.
-- `Scaling` is gleaming_scaling's exported module, `reference` the level
-- it scales to now, `pokemon` the game's species records.
function Scaled.new(Scaling, reference, pokemon)
  if type(Scaling) ~= "table" or not tonumber(reference) or tonumber(reference) <= 0 then return nil end
  return function(entry, ctx)
    if not entry.level then return nil end
    local way, list = ctx.way, entry.list or ctx.list
    local night = ctx.daytime == "NITE" or ctx.daytime == "DARK"
    local top, common
    if way == "land" or way == "surf" then
      top = Scaling.highest(list)
      common = not (entry.slot and Scaling.isRareSlot(way == "surf" and "water" or "grass", entry.slot))
    elseif way == "headbutt" then
      top = math.max(Scaling.highest(list and list.common), Scaling.highest(list and list.rare))
      common = not (lastOf(Scaling, list and list.rare, entry.species)
        or lastOf(Scaling, list and list.common, entry.species))
    elseif way == "rocksmash" then
      top = Scaling.highest(list and list.common)
      common = not lastOf(Scaling, list and list.common, entry.species)
    else
      top = Scaling.highest(list)
      common = not lastOf(Scaling, list, entry.species, night)
    end
    local roll = { species = entry.species, level = entry.level }
    Scaling.raiseRoll(roll, top, common, { reference = reference, pokemon = pokemon, mapId = ctx.mapId })
    return roll
  end
end

return Scaled
