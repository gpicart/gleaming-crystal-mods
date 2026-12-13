-- RELEARN: a Pokemon's menu in the party list offers the level-up moves it
-- has forgotten (or skipped), free, any time out of battle.
--
-- Gleaming Crystal's RELEARN row (its cart/runtime/Relearn.lua), for
-- Crystal: the list is GetForgottenMoves of the later Crystal hacks, the
-- level-up moves of the Pokemon's species at or below its level, in the
-- list's order, minus the moves it knows, each once.  It reads the game's
-- own list (data.pokemon[species].levelMoves), so with Gleaming Moveset's
-- MOVESETS GLEAMING it offers Gleaming's moves, with CRYSTAL Crystal's;
-- with Gleaming Moveset installed it reads that mod's `lineMoves`, so an
-- evolved Pokemon also gets back its pre-evolutions' moves.
--
-- The row goes right after MOVE, so the menu reads STATS, SWITCH, MOVE,
-- RELEARN, ITEM, CANCEL.  Crystal's menu holds eight rows at most
-- (NUM_MONMENU_ITEMS): with four field moves CANCEL gives way, as it does in
-- Crystal (B still backs out); with five there is no room and RELEARN is
-- left out.
local Relearn = {}

Relearn.ID = "RELEARN"
Relearn.LABEL = "RELEARN"
Relearn.MENU_ROWS = 8

local function isEgg(mon)
  return type(mon) == "table" and (mon.isEgg == true or mon.egg == true)
end
Relearn.isEgg = isEgg

-- GetForgottenMoves on a species record: `levelMoves` rows { level, move }.
function Relearn.forgotten(def, level, known)
  local have = {}
  for _, entry in ipairs(known or {}) do
    local id = type(entry) == "table" and entry.id or entry
    if id then have[id] = true end
  end
  local out, seen = {}, {}
  level = tonumber(level) or 1
  for _, row in ipairs((type(def) == "table" and def.levelMoves) or {}) do
    local move = row.move
    if move and move ~= "NO_MOVE" and (tonumber(row.level) or 1) <= level
        and not have[move] and not seen[move] then
      seen[move] = true
      out[#out + 1] = move
    end
  end
  return out
end

-- The list for a party Pokemon, from the game's data (`data.pokemon`).
-- `lineMoves(species)`, when given, is Gleaming Moveset's export of the
-- full list (its pre-evolutions' moves too, under MOVESETS GLEAMING); its
-- rows are read instead of the species' own.
function Relearn.movesFor(data, mon, lineMoves)
  if type(mon) ~= "table" or isEgg(mon) then return {} end
  local pokemon = data and data.pokemon
  local def = type(pokemon) == "table" and pokemon[mon.species] or nil
  if type(lineMoves) == "function" then
    local ok, rows = pcall(lineMoves, mon.species)
    if ok and type(rows) == "table" then def = { levelMoves = rows } end
  end
  return Relearn.forgotten(def, mon.level, mon.moves)
end

-- The menu's rows with RELEARN after MOVE (`onSelect(mon, game)` runs on A).
-- An Egg's menu has no MOVE row, so it gets none.
function Relearn.submenu(items, mon, onSelect)
  if type(items) ~= "table" or type(mon) ~= "table" or isEgg(mon) then return items end
  local at
  for i, row in ipairs(items) do
    if type(row) == "table" then
      if row.id == Relearn.ID then return items end
      if row.id == "MOVE" and not at then at = i + 1 end
    end
  end
  if not at then return items end
  local out = {}
  for i, row in ipairs(items) do out[i] = row end
  if #out >= Relearn.MENU_ROWS and type(out[#out]) == "table" and out[#out].id == "CANCEL" then
    out[#out] = nil
  end
  if #out >= Relearn.MENU_ROWS then return items end
  table.insert(out, at, { id = Relearn.ID, label = Relearn.LABEL, onSelect = onSelect })
  return out
end

-- The line when there is nothing to relearn (Crystal has none of its own).
function Relearn.noMovesText(name)
  return ("%s has no\nmoves to relearn."):format(tostring(name or "?"))
end

return Relearn
