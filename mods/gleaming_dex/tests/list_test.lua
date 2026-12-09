-- Gleaming Dex PR 1 (docs/dev/dex-dexnav-box-plan.md): the Pokedex list's
-- view read off the engine's PokedexMenu, its draw list, and the patch (the
-- list drawn by the mod, the other screens and POKEDEX CRYSTAL left to the
-- engine, an error falling back to Crystal's screen).
--
-- gleaming_ui's kit is a small fake here (tests/FakeKit.lua): a mod's tests
-- use only its own folder and the engine.  The real kit and the real screen
-- are the driver's (tests/drivers/list.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_dex.tests.FakeKit")
local Dex = require("mods.gleaming_dex.src.Dex")
local ListView = require("mods.gleaming_dex.src.ListView")
local Screen = require("mods.gleaming_dex.src.Screen")
local Patch = require("mods.gleaming_dex.src.Patch")

local function find(list, pred)
  for _, d in ipairs(list) do if pred(d) then return d end end
  return nil
end
local function count(list, pred)
  local n = 0
  for _, d in ipairs(list) do if pred(d) then n = n + 1 end end
  return n
end

-- ------------------------------------------------------------ names and sizes

T.eq(Dex.mixedCase("BULBASAUR"), "Bulbasaur", "a name in mixed case")
T.eq(Dex.mixedCase("MR.MIME"), "Mr.Mime", "each part after a period")
T.eq(Dex.mixedCase("HO-OH"), "Ho-Oh", "each part of a hyphenated name")
T.eq(Dex.mixedCase("FARFETCH'D"), "Farfetch'd", "an apostrophe stays inside the word")
T.eq(Dex.mixedCase("NIDORAN\226\153\128"), "Nidoran\226\153\128", "the female sign stays")
T.eq(Dex.mixedCase("PORYGON2"), "Porygon2", "a digit stays")
T.eq(Dex.mixedCase("Typed"), "Typed", "a name with lower case is left alone")
T.eq(Dex.height(204), "2'04\"", "height in feet and inches as Crystal stores it")
T.eq(Dex.height(1108), "11'08\"", "two-digit feet")
T.eq(Dex.weight(150), "15.0 lb", "weight in tenths of a pound")
T.eq(Dex.weight(4600), "460.0 lb", "a heavy one")

-- ------------------------------------------------------------ the view

-- A dex menu as the engine leaves it: rows in the mode's order, the cursor,
-- the scroll.
local DEX = {
  newOrder = { "CHIKORITA", "BAYLEEF", "MEGANIUM", "PIDGEY", "MR__MIME", "SPEAROW", "HO_OH", "ZUBAT", "ONIX" },
  entries = {
    CHIKORITA = { dex = 152, kind = "LEAF", height = 211, weight = 140 },
    BAYLEEF = { dex = 153, kind = "LEAF", height = 311, weight = 348 },
    MEGANIUM = { dex = 154, kind = "HERB", height = 511, weight = 2222 },
    PIDGEY = { dex = 16, kind = "TINY BIRD", height = 100, weight = 40 },
    MR__MIME = { dex = 122, kind = "BARRIER", height = 403, weight = 1201 },
    SPEAROW = { dex = 21, kind = "TINY BIRD", height = 100, weight = 44 },
    HO_OH = { dex = 250, kind = "RAINBOW", height = 1206, weight = 4387 },
    ZUBAT = { dex = 41, kind = "BAT", height = 207, weight = 165 },
    ONIX = { dex = 95, kind = "ROCK SNAKE", height = 2810, weight = 4630 },
  },
}
local POKEMON = {
  CHIKORITA = { name = "CHIKORITA", types = { "GRASS", "GRASS" } },
  BAYLEEF = { name = "BAYLEEF", types = { "GRASS", "GRASS" } },
  MEGANIUM = { name = "MEGANIUM", types = { "GRASS", "GRASS" } },
  PIDGEY = { name = "PIDGEY", types = { "NORMAL", "FLYING" } },
  MR__MIME = { name = "MR.MIME", types = { "PSYCHIC_TYPE", "PSYCHIC_TYPE" } },
  SPEAROW = { name = "SPEAROW", types = { "NORMAL", "FLYING" } },
  HO_OH = { name = "HO-OH", types = { "FIRE", "FLYING" } },
  ZUBAT = { name = "ZUBAT", types = { "POISON", "FLYING" } },
  ONIX = { name = "ONIX", types = { "ROCK", "GROUND" } },
}
local SEEN = { CHIKORITA = true, BAYLEEF = true, MEGANIUM = true, PIDGEY = true, HO_OH = true, ONIX = true,
  SNORLAX = true }
local CAUGHT = { CHIKORITA = true, PIDGEY = true, HO_OH = true }

local function menuOf(mode, order, opts)
  opts = opts or {}
  local rows = {}
  for _, s in ipairs(order) do rows[#rows + 1] = { species = s, seen = SEEN[s] == true, caught = CAUGHT[s] == true } end
  local m = {
    dex = DEX, pokemon = POKEMON, rows = rows, index = opts.index or 1, scroll = opts.scroll or 0,
    save = { pokedex = { seen = SEEN, caught = CAUGHT } },
    mode = function() return mode end,
  }
  if opts.results then m.searchResults = rows end
  return m
end

do
  local v = Dex.listView(menuOf("NEW", DEX.newOrder))
  T.eq(v.mode, "NEW", "the engine's mode")
  T.eq(#v.rows, 7, "seven rows at once (the engine's scroll)")
  T.eq(v.total, 9, "the whole list's length")
  T.eq(v.seen .. "/" .. v.owned, "6/3", "Seen and Own over the dex's species only (no Snorlax here)")
  T.eq(v.rows[1].number .. " " .. v.rows[1].name, "1 Chikorita", "Johto: the NEW number and the name")
  T.eq(v.rows[5].name, nil, "Mr. Mime not seen: no name")
  T.eq(v.rows[5].number, 5, "not seen: the number still shows")
  T.eq(v.rows[7].name, "Ho-Oh", "a hyphenated name")
  local c = v.current
  T.eq(c.name .. "/" .. c.kind .. "/" .. c.height .. "/" .. c.weight, "Chikorita/Leaf/2'11\"/14.0 lb",
    "the caught card: name, kind, height, weight")
  T.eq(#c.types, 1, "a single type once (Crystal repeats it)")
  T.eq(v.cursor, 1, "the cursor's row")
end

do
  local v = Dex.listView(menuOf("NEW", DEX.newOrder, { index = 3 }))
  local c = v.current
  T.eq(tostring(c.seen) .. "/" .. tostring(c.caught), "true/false", "Meganium: seen, not caught")
  T.eq(c.kind, "Herb", "a seen one shows its kind, as Crystal")
  T.eq(tostring(c.types) .. tostring(c.height) .. tostring(c.weight), "nilnilnil", "no types or sizes until caught")
end

do
  local v = Dex.listView(menuOf("NEW", DEX.newOrder, { index = 9, scroll = 2 }))
  T.eq(v.offset .. "/" .. v.cursor, "2/7", "scrolled: the cursor on the last row shown")
  T.eq(v.rows[1].species, "MEGANIUM", "scrolled: the rows from the scroll")
  T.eq(v.current.name, "Onix", "the card follows the cursor")
end

do
  local order = { "PIDGEY", "SPEAROW", "ZUBAT", "ONIX", "CHIKORITA" }
  local v = Dex.listView(menuOf("OLD", order))
  T.eq(v.rows[1].number .. "/" .. v.rows[4].number, "16/95", "National: the national numbers")
  T.eq(ListView.modeLabel(v), "National", "the pill says National")
  local a = Dex.listView(menuOf("A-Z", { "CHIKORITA", "HO_OH", "ONIX" }))
  T.eq(a.rows[2].number, 250, "A-Z: the national numbers")
  T.eq(ListView.modeLabel(a), "A-Z", "the pill says A-Z")
  local r = Dex.listView(menuOf("NEW", { "HO_OH", "PIDGEY" }, { results = true }))
  T.eq(r.results, 2, "a search's results")
  T.eq(r.rows[1].number, 250, "results: the national number, even in NEW")
  T.eq(ListView.modeLabel(r), "Search 2", "the pill says Search 2")
  T.eq(r.seen, 6, "results: Seen still over the whole dex")
end

-- ------------------------------------------------------------ the draw list

do
  kit.drawn = {}
  local v = Dex.listView(menuOf("NEW", DEX.newOrder, { index = 2 }))
  local list = ListView.layout(kit, v)
  T.check(find(list, function(d) return d.bar == ListView.CHIP end) ~= nil, "the bar's Pokédex chip")
  T.check(find(list, function(d) return d.pill == "Johto" end) ~= nil, "the mode's pill")
  T.check(find(list, function(d) return d.small == "Seen 6" end) ~= nil, "Seen on the bar")
  T.check(find(list, function(d) return d.small == "Own 3" end) ~= nil, "Own on the bar")
  T.eq(count(list, function(d) return d.call == "icon" end), 5, "an icon per seen row (5 of 7)")
  T.eq(count(list, function(d) return d.small == ListView.UNSEEN end), 2, "a dash line per row not seen")
  T.eq(count(list, function(d) return d.glyph == ListView.BALL end), 3,
    "a ball per caught row (Chikorita, Pidgey, Ho-Oh)")
  local picked = find(list, function(d) return d.rect and d.y == ListView.rowY(2) and d.w == ListView.ROW_W end)
  T.check(picked ~= nil, "the picked row is lit")
  local icon = find(list, function(d) return d.call == "icon" and d.picked end)
  T.eq(icon and icon.species, "BAYLEEF", "the picked row's icon moves")
  T.check(find(list, function(d) return d.small == "002" end) ~= nil, "the row's number in three digits")
  local pic = find(list, function(d) return d.call == "pic" end)
  T.eq(pic and (pic.x .. "," .. pic.y), "100,34", "the card's picture")
  T.check(find(list, function(d) return d.small == "Ht ?????" end) ~= nil, "Bayleef only seen: Ht ?????")
  T.eq(count(list, function(d) return d.pill == "GRASS" end), 0, "no types while only seen")
  T.check(find(list, function(d) return d.small == ListView.ENTRY_HINT end) ~= nil, "A Entry")
  -- Every entry stays on the screen.
  local out = find(list, function(d)
    return d.x and (d.x < 0 or d.x >= ListView.W or d.y < 0 or d.y >= ListView.H)
  end)
  T.eq(out, nil, "nothing is drawn off the screen")
end

do
  local list = ListView.layout(kit, Dex.listView(menuOf("NEW", DEX.newOrder, { index = 4 })))
  T.check(find(list, function(d) return d.pill == "NORMAL" end) ~= nil, "Pidgey caught: its types")
  T.eq(count(list, function(d) return d.glyph == ListView.BALL end), 4, "the card's ball too")
  T.check(find(list, function(d) return d.small == "Wt 4.0 lb" end) ~= nil, "Pidgey's weight")
  local unseen = ListView.layout(kit, Dex.listView(menuOf("NEW", DEX.newOrder, { index = 5 })))
  T.check(find(unseen, function(d) return d.small == ListView.UNKNOWN end) ~= nil, "not seen: ????? on the card")
  T.eq(count(unseen, function(d) return d.small == "Ht ?????" end), 0, "not seen: no lines under the picture")
  local pic = find(unseen, function(d) return d.call == "pic" end)
  T.eq(pic and tostring(pic.seen), "false", "not seen: the question mark")
end

do
  T.eq(ListView.markY({ total = 5, offset = 0 }), nil, "no scroll mark when the list fits")
  T.eq(ListView.markY({ total = 251, offset = 0 }), ListView.ROW_Y, "the mark at the top")
  local bottom = ListView.ROW_Y + ListView.ROWS * ListView.ROW_H - 2 - ListView.MARK_H
  T.eq(ListView.markY({ total = 251, offset = 244 }), bottom, "the mark at the bottom")
end

-- ------------------------------------------------------------ the patch

do
  local PokedexMenu = setmetatable({}, { __index = require("src.ui.gen2.PokedexMenu") })
  local drawnByEngine = 0
  PokedexMenu.drawPanel = function() drawnByEngine = drawnByEngine + 1 end
  local on = true
  local drew = 0
  local drawList = Screen.drawList
  Screen.drawList = function() drew = drew + 1 end
  Screen.install(Patch, PokedexMenu, kit, function() return on end)
  local m = setmetatable({ view = "list" }, { __index = PokedexMenu })
  m:drawPanel()
  T.eq(drew .. "/" .. drawnByEngine, "1/0", "GLEAMING: the mod draws the list")
  m.view = "another_mods_view"
  m:drawPanel()
  T.eq(drew .. "/" .. drawnByEngine, "1/1", "a view this mod does not know stays the engine's")
  m.view = "list"
  on = false
  m:drawPanel()
  T.eq(drew .. "/" .. drawnByEngine, "1/2", "CRYSTAL: Crystal's screen")
  on = true
  Screen.drawList = function() error("boom") end
  m:drawPanel()
  T.eq(drawnByEngine, 3, "an error falls back to Crystal's screen")
  Screen.drawList = function() drew = drew + 1 end
  m:drawPanel()
  T.eq(drew .. "/" .. drawnByEngine, "1/4", "and stays Crystal's after an error")
  T.eq(Screen.install(Patch, PokedexMenu, kit, function() return on end), nil, "installing twice stacks nothing")
  Screen.drawList = drawList
end

T.finish("gleaming_dex")
