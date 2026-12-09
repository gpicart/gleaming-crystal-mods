-- The Pokedex list's view (docs/dev/dex-dexnav-box-plan.md, gleaming_dex
-- PR 1): what src/ListView.lua draws, read off the engine's PokedexMenu,
-- which keeps the model (the rows in the mode's order, the cursor, the
-- scroll, the search's results, the mode).
--
--   Dex.listView(menu)  { mode, results, seen, owned, rows, cursor,
--                         offset, total, current }
--
-- Crystal's names are its ROM's capitals; here they are in mixed case
-- ("Mr.Mime", "Farfetch'd", "Ho-Oh").  The number is Crystal's own for the
-- mode: the Johto (NEW) number in NEW, the national one in OLD and A-Z and
-- on a search's results.
--
-- Pure: tested without LOVE.
local Dex = {}

-- The rows the list shows at once: the engine's own (VISIBLE_ROWS), so its
-- scroll is the list's.
Dex.ROWS = 7

-- Words that stay in capitals in a mixed-case name.
local KEEP = { HP = true, PP = true, TM = true, HM = true }

-- "BULBASAUR" -> "Bulbasaur", "MR.MIME" -> "Mr.Mime", "HO-OH" -> "Ho-Oh",
-- "FARFETCH'D" -> "Farfetch'd", "NIDORAN♀" -> "Nidoran♀".  A name that already
-- has lower case (but for the accent) is left as it is.
function Dex.mixedCase(text)
  text = tostring(text or "")
  if text:gsub("\195\169", ""):find("%l") then return text end
  return (text:gsub("[%a\128-\255']+", function(word)
    if KEEP[word] then return word end
    return word:sub(1, 1) .. word:sub(2):lower()
  end))
end

-- The mode as the pill names it.
Dex.MODE_LABEL = { NEW = "Johto", OLD = "National", ["A-Z"] = "A-Z" }

function Dex.modeOf(menu)
  local ok, mode = pcall(menu.mode, menu)
  return ok and mode or "NEW"
end

-- Whether the list on screen is a search's results.
function Dex.isResults(menu)
  return menu.searchResults ~= nil and menu.rows == menu.searchResults
end

-- species -> its Johto (NEW) number, built once per dex table.
local johtoCache = setmetatable({}, { __mode = "k" })
function Dex.johtoNumbers(dex)
  if not dex then return {} end
  local map = johtoCache[dex]
  if map then return map end
  map = {}
  for i, species in ipairs(dex.newOrder or {}) do map[species] = i end
  johtoCache[dex] = map
  return map
end

-- The number a species shows in this mode.
function Dex.number(menu, species, mode, results)
  local entry = menu.dex and menu.dex.entries and menu.dex.entries[species]
  if mode == "NEW" and not results then
    local n = Dex.johtoNumbers(menu.dex)[species]
    if n then return n end
  end
  return entry and entry.dex or 0
end

-- Seen and owned over the whole Pokedex (the search's results do not
-- change them).
function Dex.totals(menu)
  local pokedex = menu.save and menu.save.pokedex or {}
  local seen, caught = pokedex.seen or {}, pokedex.caught or {}
  local entries = menu.dex and menu.dex.entries or {}
  local s, o = 0, 0
  for species in pairs(entries) do
    if seen[species] == true then s = s + 1 end
    if caught[species] == true then o = o + 1 end
  end
  return s, o
end

-- Height as Crystal's dex stores it (feet and inches as one number, 204
-- for 2'04") -> "2'04\"".
function Dex.height(h)
  h = math.floor(tonumber(h) or 0)
  return ("%d'%02d\""):format(math.floor(h / 100), h % 100)
end

-- Weight in tenths of a pound -> "15.0 lb".
function Dex.weight(w)
  w = math.floor(tonumber(w) or 0)
  return ("%d.%d lb"):format(math.floor(w / 10), w % 10)
end

function Dex.name(menu, species)
  local def = menu.pokemon and menu.pokemon[species]
  return Dex.mixedCase(def and def.name or species)
end

-- One row: { species, number, name (nil when not seen), seen, caught }.
function Dex.rowView(menu, row, mode, results)
  return {
    species = row.species,
    number = Dex.number(menu, row.species, mode, results),
    name = row.seen and Dex.name(menu, row.species) or nil,
    seen = row.seen == true,
    caught = row.caught == true,
  }
end

-- The card of the row under the cursor: { species, number, name, seen,
-- caught, types, kind, height, weight }; types, kind and sizes only once
-- caught (Crystal shows the kind of a seen one, so the card does too).
function Dex.cardView(menu, row, mode, results)
  if not row then return nil end
  local card = Dex.rowView(menu, row, mode, results)
  if not card.seen then return card end
  local entry = menu.dex and menu.dex.entries and menu.dex.entries[row.species] or {}
  card.kind = entry.kind and Dex.mixedCase(entry.kind) or nil
  if card.caught then
    local def = menu.pokemon and menu.pokemon[row.species] or {}
    local types = {}
    for i, t in ipairs(def.types or {}) do
      if i == 1 or t ~= types[1] then types[#types + 1] = t end
    end
    card.types = types
    card.height = Dex.height(entry.height)
    card.weight = Dex.weight(entry.weight)
  end
  return card
end

function Dex.listView(menu)
  local mode = Dex.modeOf(menu)
  local results = Dex.isResults(menu)
  local seen, owned = Dex.totals(menu)
  local all = menu.rows or {}
  local offset = math.max(0, menu.scroll or 0)
  local rows = {}
  for i = 1, Dex.ROWS do
    local row = all[offset + i]
    if not row then break end
    rows[i] = Dex.rowView(menu, row, mode, results)
  end
  return {
    mode = mode,
    results = results and #all or nil,
    seen = seen, owned = owned,
    rows = rows,
    cursor = (menu.index or 1) - offset,
    offset = offset,
    total = #all,
    current = Dex.cardView(menu, all[menu.index or 1], mode, results),
  }
end

return Dex
