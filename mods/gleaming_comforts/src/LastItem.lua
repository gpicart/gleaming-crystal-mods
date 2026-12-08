-- LAST ITEM: SELECT on the battle menu uses again the last item used from
-- the bag in a battle.  The rules, apart from the engine, so the tests can
-- read them alone; main.lua puts them on the battle screen.
local LastItem = {}

-- Whether choosing this item in a battle's PACK makes it the one SELECT
-- repeats: an item of the ITEM or BALL pocket that does something in a
-- battle.  A key item, a machine and an item Professor Oak refuses there
-- ("this isn't the time") are never remembered.
function LastItem.remembers(data, id)
  local def = data and data.items and data.items[id]
  if not def then return false end
  if def.pocket ~= "ITEM" and def.pocket ~= "BALL" then return false end
  return def.battleMenu ~= "ITEMMENU_NOUSE"
end

-- How many the bag holds.
function LastItem.count(save, id)
  local inventory = save and save.inventory
  return tonumber(inventory and id and inventory[id]) or 0
end

-- What SELECT does now: "use" the remembered item, or "pack" (none was
-- used yet in a battle, or none is left: the PACK opens, as ITEM would).
function LastItem.action(save, id)
  if id and LastItem.count(save, id) > 0 then return "use" end
  return "pack"
end

return LastItem
