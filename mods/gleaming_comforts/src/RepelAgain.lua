-- REPEL AGAIN: when a Repel wears off and the bag still holds one, the
-- game asks whether to use another.
--
-- Which one: the kind used last (remembered by the mod, in the save, on
-- every Repel the engine's World:useRepel takes from the bag) while the bag
-- still holds one; otherwise the weakest kind the bag holds (REPEL, then
-- SUPER REPEL, then MAX REPEL).  The question names it, so a Max Repel is
-- never spent without the player seeing it.  With no Repel of any kind in
-- the bag nothing is asked: Crystal's one line, as before.
local RepelAgain = {}

-- Weakest first: the order the fallback reads.
RepelAgain.KINDS = { "REPEL", "SUPER_REPEL", "MAX_REPEL" }

-- The question, under Crystal's "REPEL's effect wore off.".
RepelAgain.ASK = "Use another\n%s?"

local function count(save, id)
  local inv = type(save) == "table" and save.inventory
  return type(inv) == "table" and (tonumber(inv[id]) or 0) or 0
end

function RepelAgain.isKind(id)
  for _, k in ipairs(RepelAgain.KINDS) do
    if k == id then return true end
  end
  return false
end

-- The Repel to offer, or nil: `last` while the bag holds one, else the
-- weakest kind it holds.
function RepelAgain.pick(save, last)
  if type(save) ~= "table" then return nil end
  if RepelAgain.isKind(last) and count(save, last) > 0 then return last end
  for _, id in ipairs(RepelAgain.KINDS) do
    if count(save, id) > 0 then return id end
  end
  return nil
end

-- The item's name as the bag shows it.
function RepelAgain.name(data, id)
  local items = type(data) == "table" and data.items
  local def = type(items) == "table" and items[id]
  return (type(def) == "table" and def.name) or (tostring(id):gsub("_", " "))
end

function RepelAgain.question(data, id)
  return RepelAgain.ASK:format(RepelAgain.name(data, id))
end

return RepelAgain
