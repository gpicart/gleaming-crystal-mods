-- The Pokedex entry's view (docs/dev/dex-dexnav-box-plan.md, gleaming_dex
-- PR 2): what src/EntryView.lua draws, read off the engine's PokedexMenu
-- (its row under the cursor, its view "entry" or "area", the area's
-- region, the new entry after a catch).
--
--   Entry.view(menu, opts)  { page, tabs, species, name, number, newEntry,
--                             seen, caught, kind, types, height, weight,
--                             lines, region, otherRegion, nests }
--
-- The entry's text is Crystal's two pages joined and wrapped again in the
-- small font: it fits four lines for every species.
--
-- Pure: tested without LOVE.
local here = (...):gsub("Entry$", "")
local Dex = require(here .. "Dex")

local Entry = {}

-- The tabs, in their order on the bar, and the engine's view each is.
-- Stats, Bio and Moves come with their own pull requests.
Entry.TABS = {
  { page = "info", view = "entry" },
  { page = "area", view = "area" },
}

function Entry.pageOf(menu)
  for _, tab in ipairs(Entry.TABS) do
    if tab.view == menu.view then return tab.page end
  end
  return "info"
end

-- The tab `delta` away from `page`, round the bar.
function Entry.nextTab(page, delta)
  local at = 1
  for i, tab in ipairs(Entry.TABS) do if tab.page == page then at = i end end
  local n = #Entry.TABS
  return Entry.TABS[((at - 1 + delta) % n) + 1]
end

-- Crystal's two pages as one text: its <NEXT> line breaks and page break
-- become spaces.
function Entry.text(entry)
  local all = (tostring(entry.text or "") .. " " .. tostring(entry.text2 or ""))
  all = all:gsub("<NEXT>", " "):gsub("<PAGE>", " "):gsub("<LINE>", " "):gsub("[\n\v\f]", " ")
  return (all:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- `text` wrapped to lines of `max` pixels; `width(s)` is the small font's.
function Entry.wrap(text, max, width)
  local out, line = {}, ""
  for word in tostring(text or ""):gmatch("%S+") do
    local try = line == "" and word or (line .. " " .. word)
    if line ~= "" and width(try) > max then
      out[#out + 1] = line
      line = word
    else
      line = try
    end
  end
  if line ~= "" then out[#out + 1] = line end
  return out
end

-- opts: width (the small font's), textW (the lines' width), nests (a
-- function(species, region) answering the area's nests), canKanto (whether
-- Kanto's map opens: the Hall of Fame entered).
function Entry.view(menu, opts)
  opts = opts or {}
  local row = menu.rows and menu.rows[menu.index or 1]
  if not row then return nil end
  local mode = Dex.modeOf(menu)
  local card = Dex.cardView(menu, row, mode, Dex.isResults(menu))
  local page = Entry.pageOf(menu)
  local v = {
    page = page, tabs = Entry.TABS,
    species = card.species, name = card.name, number = card.number,
    newEntry = menu.newEntry == true,
    seen = card.seen, caught = card.caught,
    kind = card.kind, types = card.types, height = card.height, weight = card.weight,
  }
  if card.caught and opts.width then
    local entry = menu.dex and menu.dex.entries and menu.dex.entries[row.species] or {}
    v.lines = Entry.wrap(Entry.text(entry), opts.textW or 148, opts.width)
  end
  if page == "area" then
    v.region = menu.areaRegion or "johto"
    if opts.canKanto then v.otherRegion = v.region == "johto" and "kanto" or "johto" end
    v.nests = opts.nests and #(opts.nests(row.species, v.region) or {}) or 0
  end
  return v
end

return Entry
