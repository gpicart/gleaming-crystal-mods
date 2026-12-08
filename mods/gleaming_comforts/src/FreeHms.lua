-- FREE HMS: a field move works with its machine in the bag (and its badge,
-- which Crystal still asks for) even when nobody in the party knows it.
--
-- Two seams:
--   * fieldmove.eligibility, the engine's own "who in the party knows this
--     move": Crystal's answer first, and only when it is "nobody" does the
--     machine in the bag stand in, with the first Pokemon in the party (not an
--     Egg) as the one that uses it.  That covers every press on the map: a
--     tree, the water, a whirlpool, a waterfall, a boulder, a rock.
--   * ui.party.submenu: FLY and FLASH are only ever used from a Pokemon's
--     menu, so with the machine in the bag and the badge, every Pokemon's menu
--     offers them, among its own field moves.
--
-- Headbutt, Dig, Teleport and Sweet Scent still need a Pokemon that knows
-- them: no machine of theirs stands in.
local FreeHms = {}

-- The move, and the item in the bag that stands in for it.
FreeHms.ITEMS = {
  CUT = "HM_CUT",
  FLY = "HM_FLY",
  SURF = "HM_SURF",
  STRENGTH = "HM_STRENGTH",
  FLASH = "HM_FLASH",
  WHIRLPOOL = "HM_WHIRLPOOL",
  WATERFALL = "HM_WATERFALL",
  ROCK_SMASH = "TM_ROCK_SMASH",
}

-- The moves only a Pokemon's menu can use, in Crystal's menu order.
FreeHms.MENU_ONLY = { "FLY", "FLASH" }

-- The other mod that already does this on Crystal (rogazrok's Modern Field
-- Moves).  With it installed FREE HMS stays OFF.
FreeHms.OTHERS = { "surf_without_hm_red" }

-- data/mon_menu.asm's field moves, in Crystal's menu order.
local ORDER = {}
for i, id in ipairs({ "CUT", "FLY", "SURF", "STRENGTH", "FLASH", "WATERFALL", "WHIRLPOOL", "DIG", "TELEPORT",
  "SOFTBOILED", "HEADBUTT", "ROCK_SMASH", "MILK_DRINK", "SWEET_SCENT" }) do ORDER[id] = i end

-- Crystal's menu holds eight rows at most (NUM_MONMENU_ITEMS).
FreeHms.MENU_ROWS = 8

local function isEgg(mon)
  return type(mon) == "table" and (mon.isEgg or mon.egg) and true or false
end

local function normalize(moveId)
  return (tostring(moveId or ""):upper():gsub("^MOVE_", ""):gsub("%s+", "_"))
end

-- Whether the bag holds the move's machine.
function FreeHms.hasMachine(save, moveId)
  local item = FreeHms.ITEMS[normalize(moveId)]
  local inventory = save and save.inventory
  return item ~= nil and type(inventory) == "table" and (tonumber(inventory[item]) or 0) > 0
end

-- The Pokemon that uses the machine: the first in the party that is not an Egg.
function FreeHms.standIn(party)
  for _, mon in ipairs(party or {}) do
    if type(mon) == "table" and not isEgg(mon) then return mon end
  end
  return nil
end

-- fieldmove.eligibility's answer: Crystal's own (`known`) first.
function FreeHms.user(known, moveId, save, party)
  if known ~= nil then return known end
  if not FreeHms.hasMachine(save, moveId) then return nil end
  return FreeHms.standIn(party or (save and save.party))
end

local function knows(mon, moveId)
  for _, move in ipairs((mon and mon.moves) or {}) do
    local id = type(move) == "table" and move.id or move
    if normalize(id) == moveId then return true end
  end
  return false
end

-- The Pokemon menu's rows, with FLY and FLASH added where the machine and
-- the badge allow (`hasBadge(moveId)`).  They go after the Pokemon's own
-- field moves, in Crystal's order, before STATS; CANCEL gives way first
-- when the menu would grow past eight rows, and a row that still does not fit
-- is left out.
local function listed(items, id)
  for _, row in ipairs(items) do
    if type(row) == "table" and row.id == id then return true end
  end
  return false
end

-- Where a row goes: before the first row that comes later in Crystal's
-- order, a field move further down the list, or STATS and what follows it.
local function slot(out, id)
  local mine = ORDER[id]
  for i, other in ipairs(out) do
    if type(other) == "table" then
      local rank = ORDER[other.id]
      if (rank and rank > mine) or (not rank and not other.fieldMove) then return i end
    end
  end
  return #out + 1
end

function FreeHms.submenu(items, mon, save, hasBadge, moves)
  if type(items) ~= "table" or type(mon) ~= "table" or isEgg(mon) then return items end
  local out = {}
  for i, row in ipairs(items) do out[i] = row end
  for _, id in ipairs(FreeHms.MENU_ONLY) do
    local wanted = not knows(mon, id) and not listed(out, id) and FreeHms.hasMachine(save, id)
      and (hasBadge == nil or hasBadge(id))
    if wanted then
      if #out >= FreeHms.MENU_ROWS and out[#out].id == "CANCEL" then out[#out] = nil end
      if #out >= FreeHms.MENU_ROWS then break end
      local def = moves and moves[id]
      table.insert(out, slot(out, id), { id = id, label = (def and def.name) or id, fieldMove = true, freeHm = true })
    end
  end
  return out
end

return FreeHms
