-- START's BOX row (the START BOX option): Bill's PC from anywhere, as in
-- Gleaming Crystal, where BOX sits under POKeGEAR.  Pure: the list in,
-- where the row goes out; main.lua adds it through `ui.start_menu.items`.
--
-- The row goes under POKeGEAR, else under POKeMON; with no POKeMON row
-- (no Pokemon yet) or in the Bug-Catching Contest there is no row.  With
-- Gleaming Menus' phone it wears the phone's violet box icon.
local Start = {}

Start.LABEL = "BOX"
Start.MIXED = "Box"
Start.ICON = "box"
Start.DESC = { "Stored", "POK\195\169MON" }  -- Crystal's box: 8 letters a line

-- Where the row goes in `items` (an index for table.insert), or nil.
function Start.place(items)
  local gear, mons
  for i, item in ipairs(items or {}) do
    if item.value == "quitContest" or item.gleamingBox then return nil end
    if item.value == "pokegear" then gear = i end
    if item.value == "pokemon" then mons = i end
  end
  if not mons then return nil end
  return (gear or mons) + 1
end

-- The row; `open(game)` opens the boxes.
function Start.row(open)
  return {
    label = Start.LABEL, mixedLabel = Start.MIXED, icon = Start.ICON, desc = Start.DESC,
    gleamingBox = true,
    onSelect = function(game) open(game) end,
  }
end

-- Adds the row to `items` when it has a place; returns `items`.
function Start.add(items, open)
  local at = Start.place(items)
  if at then table.insert(items, at, Start.row(open)) end
  return items
end

return Start
