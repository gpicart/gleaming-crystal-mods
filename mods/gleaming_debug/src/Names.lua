-- Names as the debug menu prints them.  The player's import keeps the
-- ROM's capitals ("MASTER BALL", "MR.MIME", "DOUBLE-EDGE"); the menu
-- prints them in mixed case, as its mock-up does ("Master Ball",
-- "Mr.Mime", "Double-Edge"), keeping short abbreviations whole (HP, PP,
-- TM01, HM05).  Pure.
local Names = {}

Names.KEEP = { HP = true, PP = true, X = true, TM = true, HM = true, EXP = true, SS = true, PKMN = true }

local function word(w)
  if Names.KEEP[w] or w:match("^[TH]M%d+$") or not w:match("%a") then return w end
  -- A capital after a stop or a dash too ("MR.MIME", "HO-OH"), not after
  -- an apostrophe ("FARFETCH'D").
  local out = w:sub(1, 1):upper() .. w:sub(2):lower()
  out = out:gsub("([%.%-])(%l)", function(sep, c) return sep .. c:upper() end)
  return out
end

-- "MASTER BALL" -> "Master Ball".  Accents and other bytes stay as they are.
function Names.pretty(text)
  text = tostring(text or "")
  return (text:gsub("[^%s]+", word))
end

-- A record's name ({ name = ... }), or the id read as words.
function Names.of(def, id)
  local name = type(def) == "table" and def.name
  if type(name) ~= "string" or name == "" then name = tostring(id or "?"):gsub("_", " ") end
  return Names.pretty(name)
end

function Names.species(data, species)
  return Names.of(data and data.pokemon and data.pokemon[species], species)
end

function Names.move(data, id)
  if not id then return "-" end
  return Names.of(data and data.moves and data.moves[id], id)
end

-- A TM shows its move too: "TM26 Earthquake".
function Names.item(data, id)
  if not id then return "None" end
  local def = data and data.items and data.items[id]
  local name = Names.of(def, id)
  if type(def) == "table" and def.teaches then name = name .. " " .. Names.move(data, def.teaches) end
  return name
end

return Names
