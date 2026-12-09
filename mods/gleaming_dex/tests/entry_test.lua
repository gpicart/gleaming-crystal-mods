-- Gleaming Dex PR 2 (docs/dev/dex-dexnav-box-plan.md): the entry's view
-- read off the engine's PokedexMenu, its Info and Area draw lists, its keys
-- (tabs, cry, region, back) and the patch's dispatch.
--
-- gleaming_ui's kit is a small fake here (tests/FakeKit.lua).  The real kit
-- and the real screen are the driver's (tests/drivers/entry.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local kit = require("mods.gleaming_dex.tests.FakeKit")
local Entry = require("mods.gleaming_dex.src.Entry")
local EntryView = require("mods.gleaming_dex.src.EntryView")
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
local width = kit.SmallFont.width

-- ------------------------------------------------------------ text and tabs

T.eq(Entry.text({ text = "It loves to bask<NEXT>in the sunlight.", text2 = "on its head to<NEXT>seek." }),
  "It loves to bask in the sunlight. on its head to seek.", "the two pages as one text")
T.eq(Entry.text({ text = "One<NEXT>  two" }), "One two", "spaces squeezed, no second page")
local lines = Entry.wrap("aaaa bbbb cccc dddd", 36, width)
T.eq(table.concat(lines, "|"), "aaaa bbbb|cccc dddd", "wrapped to the width")
T.eq(#Entry.wrap("", 36, width), 0, "no text, no lines")

T.eq(Entry.nextTab("info", 1).page, "stats", "right from Info: Stats")
T.eq(Entry.nextTab("info", 1, false).page, "area", "not caught: right from Info skips to Area")
T.eq(Entry.nextTab("area", -1, false).page, "info", "not caught: left from Area skips to Info")
T.eq(Entry.nextTab("area", 1).page, "info", "right from the last tab wraps")
T.eq(Entry.nextTab("info", -1).page, "area", "left from the first tab wraps")
T.eq(Entry.pageOf({ view = "area" }) .. "/" .. Entry.pageOf({ view = "entry" }), "area/info",
  "the engine's view is the page")

-- ------------------------------------------------------------ the view

local DEX = {
  newOrder = { "CHIKORITA", "BAYLEEF", "PIDGEY" },
  entries = {
    CHIKORITA = { dex = 152, kind = "LEAF", height = 211, weight = 140, text = "It loves to bask<NEXT>in the sun.",
      text2 = "It seeks warm<NEXT>places." },
    BAYLEEF = { dex = 153, kind = "LEAF", height = 311, weight = 348, text = "Spicy.", text2 = "" },
    PIDGEY = { dex = 16, kind = "TINY BIRD", height = 100, weight = 40, text = "Flaps.", text2 = "" },
  },
}
local POKEMON = {
  CHIKORITA = { name = "CHIKORITA", types = { "GRASS", "GRASS" } },
  BAYLEEF = { name = "BAYLEEF", types = { "GRASS", "GRASS" } },
  PIDGEY = { name = "PIDGEY", types = { "NORMAL", "FLYING" } },
}
local SEEN = { CHIKORITA = true, BAYLEEF = true, PIDGEY = true }
local CAUGHT = { CHIKORITA = true, PIDGEY = true }

local function menuOf(index, view, extra)
  local rows = {}
  for _, s in ipairs(DEX.newOrder) do rows[#rows + 1] = { species = s, seen = SEEN[s], caught = CAUGHT[s] == true } end
  local m = { dex = DEX, pokemon = POKEMON, rows = rows, index = index, scroll = 0, view = view or "entry",
    save = { pokedex = { seen = SEEN, caught = CAUGHT } }, mode = function() return "NEW" end }
  for k, v in pairs(extra or {}) do m[k] = v end
  return m
end
local NESTS = { PIDGEY = { johto = { 1, 2, 3 }, kanto = { 4 } } }
local function opts(canKanto)
  return { width = width, textW = 148, canKanto = canKanto,
    nests = function(species, region) return (NESTS[species] or {})[region] or {} end }
end

do
  local v = Entry.view(menuOf(1), opts())
  T.eq(v.page .. "/" .. v.name .. "/" .. v.kind .. "/" .. v.number, "info/Chikorita/Leaf/1", "Info: the card's fields")
  T.eq(v.height .. " " .. v.weight, "2'11\" 14.0 lb", "the sizes once caught")
  T.check(v.lines and #v.lines >= 1, "the text once caught")
  T.eq(v.region, nil, "no region on Info")
  local seen = Entry.view(menuOf(2), opts())
  T.eq(tostring(seen.caught) .. "/" .. tostring(seen.lines) .. "/" .. tostring(seen.height), "false/nil/nil",
    "only seen: no text, no sizes")
  T.eq(seen.kind, "Leaf", "only seen: the kind, as Crystal")
  local fresh = Entry.view(menuOf(3, "entry", { newEntry = true }), opts())
  T.eq(fresh.newEntry, true, "the new entry after a catch")
end

do
  local v = Entry.view(menuOf(3, "area"), opts(false))
  T.eq(v.page .. "/" .. v.region .. "/" .. v.nests, "area/johto/3", "Area: Johto's nests")
  T.eq(v.otherRegion, nil, "no other region before the Hall of Fame")
  local k = Entry.view(menuOf(3, "area", { areaRegion = "kanto" }), opts(true))
  T.eq(k.region .. "/" .. k.otherRegion .. "/" .. k.nests, "kanto/johto/1", "Kanto, SEL Johto")
  local none = Entry.view(menuOf(1, "area"), opts(true))
  T.eq(none.nests, 0, "a starter has no nest")
end

-- ------------------------------------------------------------ the draw lists

do
  local list = EntryView.info(kit, Entry.view(menuOf(1), opts()))
  local tabs = {}
  for _, d in ipairs(list) do if d.tab then tabs[#tabs + 1] = d.tab .. (d.open and "*" or "") end end
  T.eq(table.concat(tabs, ","), "Info*,Stats,Bio,Moves,Area", "the tabs, Info open")
  T.check(find(list, function(d) return d.small == "Info" end) ~= nil, "the open tab's name")
  T.check(find(list, function(d) return d.small == "001" end) ~= nil, "the number on the bar")
  T.check(find(list, function(d) return d.call == "icon" and d.species == "CHIKORITA" end) ~= nil, "the icon")
  T.check(find(list, function(d) return d.call == "pic" end) ~= nil, "the picture")
  T.check(find(list, function(d) return d.call == "footprint" end) ~= nil, "the footprint")
  T.check(find(list, function(d) return d.small == "Leaf Pok\195\169mon" end) ~= nil, "the kind")
  T.check(find(list, function(d) return d.pill == "GRASS" end) ~= nil, "the type's pill")
  T.eq(count(list, function(d) return d.glyph == EntryView.BALL end), 1, "the ball once caught")
  T.check(find(list, function(d) return d.small == "2'11\"" end) ~= nil, "the height")
  T.check(find(list, function(d) return d.small == EntryView.LABELS.cry end) ~= nil, "A Cry")
  T.check(find(list, function(d) return d.small == EntryView.LABELS.back end) ~= nil, "B Back")
  local text = find(list, function(d) return d.y == EntryView.TEXT_Y end)
  T.check(text ~= nil and text.small:find("^It loves") ~= nil, "the text under the rule")
  local off = find(list, function(d)
    return d.x and (d.x < 0 or d.x >= EntryView.W or d.y < 0 or d.y >= EntryView.H)
  end)
  T.eq(off, nil, "nothing is drawn off the screen")
end

do
  local list = EntryView.info(kit, Entry.view(menuOf(2), opts()))
  T.eq(count(list, function(d) return d.small == EntryView.LABELS.unknown end), 2, "only seen: ????? twice")
  T.eq(count(list, function(d) return d.pill end), 0, "only seen: no types")
  T.eq(count(list, function(d) return d.glyph == EntryView.BALL end), 0, "only seen: no ball")
  local fresh = EntryView.info(kit, Entry.view(menuOf(3, "entry", { newEntry = true }), opts()))
  T.check(find(fresh, function(d) return d.small == EntryView.LABELS.new end) ~= nil, "the New pill")
  T.eq(find(fresh, function(d) return d.small == "016" end), nil, "no number on the new entry")
  T.eq(find(fresh, function(d) return d.small == EntryView.LABELS.back end), nil, "no B Back on the new entry")
  local two = EntryView.info(kit, Entry.view(menuOf(3), opts()))
  T.eq(count(two, function(d) return d.pill end), 2, "two types")
end

do
  local list = EntryView.area(kit, Entry.view(menuOf(3, "area"), opts(true)))
  local tabs = {}
  for _, d in ipairs(list) do if d.tab then tabs[#tabs + 1] = d.tab .. (d.open and "*" or "") end end
  T.eq(table.concat(tabs, ","), "Info,Stats,Bio,Moves,Area*", "Area open")
  T.check(find(list, function(d) return d.small == "Johto" end) ~= nil, "the region on its pill")
  T.check(find(list, function(d) return d.small == "SEL Kanto" end) ~= nil, "SEL Kanto after the Hall of Fame")
  T.eq(find(list, function(d) return d.small == EntryView.LABELS.unknownArea end), nil, "nests: no Area unknown")
  local none = EntryView.area(kit, Entry.view(menuOf(1, "area"), opts(false)))
  T.check(find(none, function(d) return d.small == EntryView.LABELS.unknownArea end) ~= nil, "no nest: Area unknown")
  T.eq(find(none, function(d) return d.small and d.small:find("^SEL") end), nil, "no SEL before the Hall of Fame")
end

-- ------------------------------------------------------------ the keys

do
  local pressed = {}
  local input = { wasPressed = function(_, b) return pressed[b] == true end }
  local cried
  local m = menuOf(3, "entry", { game = { input = input, save = {} },
    playCry = function(_, species) cried = species end })
  local function press(b)
    pressed = { [b] = true }
    local handled = Screen.update(m)
    pressed = {}
    return handled
  end
  T.eq(press("right"), true, "the entry's keys are the mod's")
  T.eq(m.view, "gleaming_stats", "right: Stats")
  press("left")
  press("left")
  T.eq(m.view, "area", "left from Info: Area")
  T.eq(m.areaRegion, nil, "Area opens on Johto")
  press("select")
  T.eq(m.areaRegion, nil, "SELECT: nothing before the Hall of Fame")
  m.game.save.hallOfFame = { entered = true }
  press("select")
  T.eq(m.areaRegion, "kanto", "SELECT: Kanto after the Hall of Fame")
  press("right")
  T.eq(m.view, "entry", "right from Area: Info")
  press("a")
  T.eq(cried, "PIDGEY", "A on Info: the cry")
  press("b")
  T.eq(m.view, "list", "B: back to the list")
  T.eq(press("down"), false, "the list keeps the engine's keys")
  m.view, m.newEntry = "entry", true
  T.eq(press("a"), false, "the new entry keeps the engine's keys")
end

-- ------------------------------------------------------------ the dispatch

do
  local PokedexMenu = setmetatable({}, { __index = require("src.ui.gen2.PokedexMenu") })
  local engine = 0
  PokedexMenu.drawPanel = function() engine = engine + 1 end
  local updated = 0
  PokedexMenu.update = function() updated = updated + 1 end
  local saved = { Screen.drawList, Screen.drawEntry, Screen.drawArea }
  local drew = {}
  Screen.drawList = function() drew[#drew + 1] = "list" end
  Screen.drawEntry = function() drew[#drew + 1] = "entry" end
  Screen.drawArea = function() drew[#drew + 1] = "area" end
  local on = true
  Screen.install(Patch, PokedexMenu, kit, function() return on end)
  local m = setmetatable({ view = "list" }, { __index = PokedexMenu })
  for _, v in ipairs({ "list", "entry", "area", "another_mods_view" }) do
    m.view = v
    m:drawPanel()
  end
  T.eq(table.concat(drew, ",") .. "/" .. engine, "list,entry,area/1", "list, entry and area are the mod's")
  m:update()
  T.eq(updated, 1, "an update the mod does not take goes to the engine")
  on = false
  m.view = "entry"
  m:drawPanel()
  T.eq(engine, 2, "CRYSTAL: the engine's entry")
  Screen.drawList, Screen.drawEntry, Screen.drawArea = saved[1], saved[2], saved[3]
end

T.finish("gleaming_dex entry")
