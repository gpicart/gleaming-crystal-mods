-- Gleaming Unlocks PR 2 (docs/dev/helpers-plan.md, section 5): the TM
-- Radar's sources read off stand-ins for Crystal's data, its rows, its
-- names, the cursor, and the draw list.  The real game is
-- tests/drivers/radar.lua's.
--
-- No ROM: the maps, scripts and marts are typed below.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Sources = require("mods.gleaming_unlocks.src.Sources")
local Radar = require("mods.gleaming_unlocks.src.Radar")

-- ------------------------------------------------------------ sources

local items = {
  TM_A = { index = 191, pocket = "TM_HM", tmNumber = 1, teaches = "DYNAMICPUNCH", price = 3000 },
  TM_B = { index = 192, pocket = "TM_HM", tmNumber = 2, teaches = "HEADBUTT", price = 2000 },
  TM_C = { index = 193, pocket = "TM_HM", tmNumber = 3, teaches = "CURSE" },
  TM_D = { index = 194, pocket = "TM_HM", tmNumber = 4, teaches = "ROLLOUT" },
  TM_E = { index = 195, pocket = "TM_HM", tmNumber = 5, teaches = "ROAR" },
  HM_CUT = { index = 243, pocket = "TM_HM", teaches = "CUT" },
  POTION = { index = 18, pocket = "ITEM" },
}
local maps = {
  ROUTE_32 = { landmark = 21, objects = { { itemball = { item = "TM_B" } }, { scriptKey = "r32" } } },
  AZALEA_GYM = { landmark = 9, objects = { { scriptKey = "bugsy" } } },
  GOLDENROD_GAME_CORNER = { landmark = 11, objects = { { scriptKey = "vendor" } } },
  GOLDENROD_DEPT_STORE_5F = { landmark = 11, objects = { { scriptKey = "clerk" } } },
  CELADON_CITY = { landmark = 60, objects = { { itemball = { item = "TM_C" } } } },
  DRAGONS_DEN_B1F = { landmark = 39, objects = { { scriptKey = "clair" } } },
  ROUTE_27 = { landmark = 92, objects = { { scriptKey = "r27" } } },
}
local scripts = {
  r32 = { { op = "faceplayer" }, { op = "scall", script = "r32gift" } },
  r32gift = { { op = "verbosegiveitem", item = "TM_A" }, { op = "verbosegiveitem", item = "POTION" } },
  bugsy = { { op = "verbosegiveitem", item = 193 } },
  vendor = { { op = "giveitem", item = "TM_D" } },
  clerk = { { op = "pokemart", args = { 0, 1, 0 } } },
  clair = { { op = "giveitem", item = "TM_E" }, { op = "giveitem", item = "HM_CUT" } },
  r27 = { { op = "verbosegiveitem", item = "TM_C" } },
  nobody = { { op = "verbosegiveitem", item = "TM_E" } },
}
local marts = { lists = { { "POTION" }, { "TM_A", "TM_B", "POTION" } } }
local all = Sources.build({ items = items, gen2Maps = maps, gen2Scripts = scripts, gen2Marts = marts })

local function kinds(id)
  local out = {}
  for _, s in ipairs(all[id] or {}) do out[#out + 1] = s.kind .. "@" .. s.map end
  return table.concat(out, " ")
end
T.eq(kinds("TM_A"), "Gift@ROUTE_32 Shop@GOLDENROD_DEPT_STORE_5F", "a gift reached through an scall, then the shop")
T.eq(all.TM_A[2].price, 3000, "the shop row carries the price")
T.eq(kinds("TM_B"), "Ball@ROUTE_32 Shop@GOLDENROD_DEPT_STORE_5F", "a ball first")
T.eq(kinds("TM_C"), "Ball@CELADON_CITY Gift@ROUTE_27 Leader@AZALEA_GYM", "by kind, item index read as the TM")
T.eq(all.TM_C[1].region, "kanto", "Celadon is Kanto")
T.eq(all.TM_C[2].region, "johto", "Route 27 is the road, not Kanto")
T.eq(kinds("TM_D"), "Prize@GOLDENROD_GAME_CORNER", "the Game Corner's TMs are prizes")
T.eq(kinds("TM_E"), "Leader@DRAGONS_DEN_B1F",
  "Clair's in the Dragon's Den is a leader's; a script no map reaches counts not")
T.eq(all.HM_CUT, nil, "HMs are left out")
T.eq(all.POTION, nil, "other items are left out")
local again = Sources.build({ items = items, gen2Maps = maps, gen2Scripts = scripts, gen2Marts = marts })
T.eq(kinds("TM_A"), (function()
  local out = {}
  for _, s in ipairs(again.TM_A) do out[#out + 1] = s.kind .. "@" .. s.map end
  return table.concat(out, " ")
end)(), "the same answer twice")
T.eq(next(Sources.build(nil)), nil, "no data: no sources")
T.eq(Sources.tail({ kind = "Shop", price = 10000 }), "\194\16510,000", "a price with its yen and comma")
T.eq(Sources.tail({ kind = "Gift" }), "Gift", "else the kind")
T.check(Sources.storyOrder(92) < Sources.storyOrder(47), "the road to the League before Kanto")
T.check(Sources.storyOrder(46) < Sources.storyOrder(88), "Johto before the road")
-- Gold and Silver: no Battle Tower landmark, so one lower from Route 40 on;
-- the ranges come off the maps.
local gs = Sources.bounds({ PALLET_TOWN = { landmark = 46 }, ROUTE_22 = { landmark = 86 },
  VICTORY_ROAD = { landmark = 87 }, ROUTE_28 = { landmark = 93 } })
T.eq(gs.kanto.first .. "-" .. gs.kanto.last .. " " .. gs.road.first .. "-" .. gs.road.last, "46-86 87-93",
  "Gold and Silver's ranges read off their maps")
T.eq(Sources.region(46, gs), "kanto", "Gold and Silver's Pallet Town is Kanto")
T.eq(Sources.region(87, gs), "johto", "and their Victory Road the road")
T.eq(Sources.region(87), "kanto", "which in Crystal is Route 22")
T.check(Sources.storyOrder(87, gs) < Sources.storyOrder(46, gs), "the road before Kanto on Gold and Silver")
T.eq(Sources.bounds(nil).kanto.first, 47, "no maps: Crystal's numbers")

-- ------------------------------------------------------------ names

T.eq(Radar.mixedCase("LAKE OF RAGE"), "Lake of Rage", "small words stay small")
T.eq(Radar.mixedCase("OF NOTE"), "Of Note", "but not the first")
T.eq(Radar.mixedCase("MT.MORTAR"), "Mt. Mortar", "a space after Mt.")
T.eq(Radar.mixedCase("SOLARBEAM"), "Solar Beam", "Crystal's joined move names split")
T.eq(Radar.mixedCase("THUNDERPUNCH"), "Thunder Punch", "Thunder Punch")
T.eq(Radar.mixedCase("TM05"), "Tm05", "every word in mixed case")

-- ------------------------------------------------------------ rows

local function placeName(map) return ({ ROUTE_32 = "ROUTE 32", CELADON_CITY = "CELADON CITY" })[map] end
local save = { inventory = { TM_B = 1 } }
local rows = Radar.missing(items, save, all, false, placeName)
local ids = {}
for _, r in ipairs(rows) do ids[#ids + 1] = r.id end
T.eq(table.concat(ids, " "), "TM_A TM_C TM_D TM_E", "the TMs not in the bag, in number order, no HM")
T.eq(rows[1].label, "TM01", "the label")
T.eq(rows[1].name, "Dynamic Punch", "the move's name")
T.eq(rows[1].line, "Route 32 - Gift", "the best place")
T.eq(rows[2].line, "Route 27 - Gift", "a Johto place before a hidden Kanto one")
T.eq(rows[2].lines[#rows[2].lines], "In Kanto - Ball", "Kanto told as In Kanto, last")
local open = Radar.missing(items, save, all, true, placeName)
T.eq(open[2].line, "Celadon City - Ball", "after the Hall of Fame, Kanto by name")
T.eq(Radar.lines({}, false)[1], Radar.NOWHERE, "no place: nowhere known")
local dup = Radar.lines({ { kind = "Ball", map = "X", region = "johto" },
  { kind = "Ball", map = "Y", region = "johto" } }, false, function() return "NATIONAL PARK" end)
T.eq(#dup, 1, "the same line once (two maps, one landmark)")
T.eq(#Radar.missing(items, { inventory = { TM_A = 1, TM_B = 1, TM_C = 1, TM_D = 1, TM_E = 1 } }, all, false), 0,
  "every TM held: no rows")

-- ------------------------------------------------------------ cursor

local c, s = Radar.move(1, 0, 1, 10)
T.eq(c .. "," .. s, "2,0", "down inside the page")
c, s = Radar.move(5, 0, 1, 10)
T.eq(c .. "," .. s, "6,1", "down past the page scrolls")
c, s = Radar.move(10, 5, 1, 10)
T.eq(c .. "," .. s, "10,5", "stops at the last")
c, s = Radar.move(6, 5, -1, 10)
T.eq(c .. "," .. s, "5,4", "up past the page scrolls back")
c, s = Radar.move(1, 0, 1, 0)
T.eq(c .. "," .. s, "1,0", "empty list")

-- ------------------------------------------------------------ drawing

local kit = {
  Palette = { COL = { paper = 1, ink = 2, grey = 3, rule = 4, picked = 5, pickedOutline = 6, blue = 7 } },
  SmallFont = { width = function(text) return #tostring(text) * 4 end },
  Draw = {
    fit = function(text) return text end,
    bar = function(out, label, _, _, note) out[#out + 1] = { bar = label, note = note } end,
    card = function(out, x, y, w, h) out[#out + 1] = { card = true, x = x, y = y, w = w, h = h } end,
  },
}
local function texts(list)
  local out = {}
  for _, e in ipairs(list) do if e.small then out[#out + 1] = e.small end end
  return table.concat(out, "|")
end
local view = { rows = rows, cursor = 1, scroll = 0, box = false }
local list = Radar.layout(kit, view)
local bar
for _, e in ipairs(list) do if e.bar then bar = e end end
T.eq(bar.bar .. " / " .. bar.note, "TM Radar / 4 missing", "the bar and the count")
T.check(texts(list):find("TM01|Dynamic Punch|Route 32 - Gift", 1, true) ~= nil, "a row: label, name, place")
T.check(texts(list):find("A Where   B Back", 1, true) ~= nil, "the foot")
local cards = 0
for _, e in ipairs(list) do if e.card then cards = cards + 1 end end
T.eq(cards, 0, "no box until A")
view.cursor, view.box = 2, true
list = Radar.layout(kit, view)
T.check(texts(list):find("TM03 Curse|Route 27 - Gift|Azalea Gym - Leader|In Kanto - Ball", 1, true) ~= nil,
  "the box: every place, a map with no landmark by its id")
cards = 0
for _, e in ipairs(list) do if e.card then cards = cards + 1 end end
T.eq(cards, 1, "one box")
local empty = Radar.layout(kit, { rows = {}, cursor = 1, scroll = 0 })
T.check(texts(empty):find(Radar.ALL_FOUND, 1, true) ~= nil, "every TM held: says so")
T.check(texts(empty):find("A Where", 1, true) == nil, "and A does nothing")

T.finish("gleaming_unlocks radar")
