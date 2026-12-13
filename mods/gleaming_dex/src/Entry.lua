-- The Pokedex entry's view (docs/dev/dex-dexnav-box-plan.md, gleaming_dex
-- PR 2): what src/EntryView.lua draws, read off the engine's PokedexMenu
-- (its row under the cursor, its view "entry" or "area", the area's
-- region, the new entry after a catch).
--
--   Entry.view(menu, opts)  { page, tabs, locked, species, name, number,
--                             newEntry, seen, caught, kind, types, height,
--                             weight, lines, region, otherRegion, nests }
--                             and on Stats { stats, total, evs, abilities,
--                             ability, abilityLines }, on Bio { catchRate,
--                             baseExp, growth, eggGroups, hatch, female,
--                             evolution, evoPage, evoPages, wildItems }, on
--                             Moves { moveList, moves, moveFirst, moveCount,
--                             movePages, movePage }
--
-- The entry's text is Crystal's two pages joined and wrapped again in the
-- small font: it fits four lines for every species.
--
-- Pure: tested without LOVE.
local here = (...):gsub("Entry$", "")
local Dex = require(here .. "Dex")
local Facts = require(here .. "Facts")
local Moves = require(here .. "Moves")

local Entry = {}

-- The tabs, in their order on the bar, and the engine's view each is.
-- Stats, Bio and Moves open only once the species is caught (`caught`).
-- Their views are this mod's own names on the engine's menu (it draws and
-- handles only "entry" and "area").
Entry.TABS = {
  { page = "info", view = "entry" },
  { page = "stats", view = "gleaming_stats", caught = true },
  { page = "bio", view = "gleaming_bio", caught = true },
  { page = "moves", view = "gleaming_moves", caught = true },
  { page = "area", view = "area" },
}

-- The views that are this mod's own (the engine knows none of them).
Entry.OWN = { gleaming_stats = true, gleaming_bio = true, gleaming_moves = true }

-- What a kept-back evolution condition reads (Gleaming Unlocks' EVO CHIP).
Entry.UNKNOWN = "???"

-- Evolution links a Bio page shows; A shows the next ones.
Entry.EVO_ROWS = 4

function Entry.pageOf(menu)
  for _, tab in ipairs(Entry.TABS) do
    if tab.view == menu.view then return tab.page end
  end
  return "info"
end

-- The tab `delta` (1 or -1) away from `page`, round the bar, skipping the
-- ones that need a caught species when `caught` is false.
function Entry.nextTab(page, delta, caught)
  local at = 1
  for i, tab in ipairs(Entry.TABS) do if tab.page == page then at = i end end
  local n = #Entry.TABS
  for step = 1, n do
    local tab = Entry.TABS[((at - 1 + delta * step) % n) + 1]
    if caught ~= false or not tab.caught then return tab end
  end
  return Entry.TABS[at]
end

-- The tabs a species not caught cannot open: { page = true }.
function Entry.locked(caught)
  local out = {}
  if caught then return out end
  for _, tab in ipairs(Entry.TABS) do if tab.caught then out[tab.page] = true end end
  return out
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

-- The Stats tab's facts.  opts.evYield(species) is Gleaming EVs' yield
-- (nil without it), opts.abilities(species) Gleaming Abilities' list of
-- { name, text, hidden } (nil without it or with ABILITIES off).
function Entry.statsView(v, def, menu, opts)
  v.stats, v.total = Facts.stats(def)
  v.evs = opts.evYield and opts.evYield(v.species) or nil
  v.abilities = opts.abilities and opts.abilities(v.species) or nil
  if v.abilities and #v.abilities > 0 then
    local pick = ((tonumber(menu.gleamingAbility) or 0) % #v.abilities) + 1
    v.ability = pick
    -- The small font has no semicolon.
    local text = v.abilities[pick].text and v.abilities[pick].text:gsub(";", ",")
    v.abilityLines = (text and opts.width) and Entry.wrap(text, opts.textW or 148, opts.width) or {}
  else
    v.abilities = nil
  end
end

-- The Bio tab's facts and the evolution line (its links paged by A).
function Entry.bioView(v, def, menu, opts)
  v.catchRate = tonumber(def.catchRate) or 0
  v.baseExp = tonumber(def.baseExp) or 0
  v.growth = Facts.growth(def.growthRate)
  v.eggGroups = Facts.eggGroups(def.eggGroups)
  v.hatch = Facts.hatch(def)
  v.female = Facts.femaleShare(def.genderRatio)
  if v.female then
    v.maleText = Facts.percent(1 - v.female) .. " \226\153\130"
    v.femaleText = Facts.percent(v.female) .. " \226\153\128"
  end
  v.wildItems = Facts.wildItems(def, opts.itemName)
  local evo = Facts.line(menu.pokemon or {}, v.species, opts.seen, opts.itemName)
  local function name(sp) return Dex.name(menu, sp) end
  for _, st in ipairs(evo.stages or {}) do st.name = name(st.species) end
  for _, link in ipairs(evo.links or {}) do
    link.fromName = link.fromSeen and name(link.from) or nil
    link.intoName = link.intoSeen and name(link.into) or nil
  end
  -- Without Gleaming Unlocks' EVO CHIP the conditions read ???.
  if opts.has and not opts.has("EVO_CHIP") then
    for _, st in ipairs(evo.stages or {}) do if st.how then st.how = Entry.UNKNOWN end end
    for _, link in ipairs(evo.links or {}) do link.how = Entry.UNKNOWN end
  end
  if evo.links then
    local pages = math.max(1, math.ceil(#evo.links / Entry.EVO_ROWS))
    local page = (tonumber(menu.gleamingEvoPage) or 0) % pages
    local shown = {}
    for i = page * Entry.EVO_ROWS + 1, math.min(#evo.links, (page + 1) * Entry.EVO_ROWS) do
      shown[#shown + 1] = evo.links[i]
    end
    evo.shown = shown
    v.evoPage, v.evoPages = page, pages
  end
  v.evolution = evo
end

-- The Moves tab: the level-up list or the TMs (SELECT), eleven a page (A).
function Entry.movesView(v, def, menu, opts)
  local data = opts.data or {}
  local list = menu.gleamingMoveList == "tm" and "tm" or "level"
  -- The level-up list: Gleaming Moveset's full list (its pre-evolutions'
  -- moves too) when that mod answers, else the species' own.
  local levelDef = def
  if list ~= "tm" and opts.lineMoves then
    local ok, rows = pcall(opts.lineMoves, v.species)
    if ok and type(rows) == "table" then levelDef = { levelMoves = rows } end
  end
  local all = list == "tm" and Moves.machines(def, data, opts) or Moves.level(levelDef, data, opts)
  -- Without Gleaming Unlocks' MOVE CHIP the level-up list stops at the
  -- party's highest level.
  if list == "level" and opts.has and not opts.has("MOVE_CHIP") then
    v.moveCap = opts.partyLevel or 1
    all = Moves.upTo(all, v.moveCap)
  end
  local rows, first, pages, page = Moves.page(all, menu.gleamingMovePage, Moves.PER)
  v.moveList, v.moves, v.moveFirst, v.moveCount, v.movePages, v.movePage = list, rows, first, #all, pages, page
end

Entry.PAGE_VIEWS = { stats = "statsView", bio = "bioView", moves = "movesView" }

-- opts: width (the small font's), textW (the lines' width), nests (a
-- function(species, region) answering the area's nests), canKanto (whether
-- Kanto's map opens: the Hall of Fame entered), seen(species), itemName(id),
-- evYield(species), abilities(species), data (the game's), categoryOf(move,
-- type) (Gleaming Split's, when it is on), lineMoves(species) (Gleaming
-- Moveset's full level-up list, when installed).
function Entry.view(menu, opts)
  opts = opts or {}
  local row = menu.rows and menu.rows[menu.index or 1]
  if not row then return nil end
  local mode = Dex.modeOf(menu)
  local card = Dex.cardView(menu, row, mode, Dex.isResults(menu))
  local page = Entry.pageOf(menu)
  local v = {
    page = page, tabs = Entry.TABS, locked = Entry.locked(card.caught),
    species = card.species, name = card.name, number = card.number,
    newEntry = menu.newEntry == true,
    seen = card.seen, caught = card.caught,
    kind = card.kind, types = card.types, height = card.height, weight = card.weight,
  }
  if card.caught and opts.width then
    local entry = menu.dex and menu.dex.entries and menu.dex.entries[row.species] or {}
    v.lines = Entry.wrap(Entry.text(entry), opts.textW or 148, opts.width)
  end
  local def = menu.pokemon and menu.pokemon[row.species] or {}
  local pageView = Entry.PAGE_VIEWS[page]
  if pageView and card.caught then Entry[pageView](v, def, menu, opts) end
  if page == "area" then
    v.region = menu.areaRegion or "johto"
    if opts.canKanto then v.otherRegion = v.region == "johto" and "kanto" or "johto" end
    v.nests = opts.nests and #(opts.nests(row.species, v.region) or {}) or 0
  end
  return v
end

return Entry
