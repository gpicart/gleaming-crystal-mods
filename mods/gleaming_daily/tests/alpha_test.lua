-- Gleaming Daily PR 4 (docs/dev/events-plan.md): the day's alpha.  The
-- rule (routes walked, species grown, level, item) and the free cells
-- (src/Spots.lua) on synthetic maps.
--
-- No ROM.  The real game is the driver's (tests/drivers/alpha.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Alpha = require("mods.gleaming_daily.src.Alpha")
local Spots = require("mods.gleaming_daily.src.Spots")

local function slots(list)
  local seven = {}
  for i = 1, 7 do seven[i] = list[(i - 1) % #list + 1] end
  return seven
end
local function same(species, level)
  local s = slots({ { species = species, level = level } })
  return { MORN = s, DAY = s, NITE = s }
end
local encounters = { grass = {
  ROUTE_29 = { slots = { MORN = slots({ { species = "PIDGEY", level = 2 }, { species = "SENTRET", level = 3 } }),
    DAY = slots({ { species = "PIDGEY", level = 2 } }), NITE = slots({ { species = "HOOTHOOT", level = 4 } }) } },
  ROUTE_30 = { slots = same("CATERPIE", 4) },
  ROUTE_1 = { slots = same("RATTATA", 5) },
} }
local pokemon = {
  PIDGEY = { types = { "NORMAL", "FLYING" },
    evolutions = { { method = "EVOLVE_LEVEL", into = "PIDGEOTTO", level = 18 } } },
  PIDGEOTTO = { types = { "NORMAL", "FLYING" },
    evolutions = { { method = "EVOLVE_LEVEL", into = "PIDGEOT", level = 36 } } },
  PIDGEOT = { types = { "NORMAL", "FLYING" } },
  SENTRET = { types = { "NORMAL" }, evolutions = { { method = "EVOLVE_LEVEL", into = "FURRET", level = 15 } } },
  FURRET = { types = { "NORMAL" } },
  HOOTHOOT = { types = { "NORMAL", "FLYING" } },
  CATERPIE = { types = { "BUG" }, evolutions = { { method = "EVOLVE_LEVEL", into = "METAPOD", level = 7 } } },
  METAPOD = { types = { "BUG" },
    evolutions = { { method = "EVOLVE_LEVEL", into = "BUTTERFREE", level = 10 } } },
  BUTTERFREE = { types = { "BUG", "FLYING" } },
  RATTATA = { types = { "NORMAL" } },
  EEVEE = { types = { "NORMAL" },
    evolutions = { { method = "EVOLVE_ITEM", into = "VAPOREON", item = "WATER_STONE" } } },
  VAPOREON = { types = { "WATER" } },
}
local items = { LEFTOVERS = {}, PINK_BOW = {}, SILVERPOWDER = {}, MIRACLEBERRY = {}, GOLD_BERRY = {} }
local pools = { johto = { "ROUTE_29", "ROUTE_30" }, kanto = { "ROUTE_1" } }

-- ---------------------------------------------------------- the tables

local t = Alpha.build(encounters, { "ROUTE_29", "ROUTE_30", "ROUTE_1" })
T.eq(t.top.ROUTE_29, 4, "Route 29's highest grass level, any time of day")
T.eq(table.concat(t.species.ROUTE_29, ","), "HOOTHOOT,PIDGEY,SENTRET", "Route 29's species, sorted")
T.eq(Alpha.grow(pokemon, "CATERPIE", 12), "BUTTERFREE", "grown through two level-ups")
T.eq(Alpha.grow(pokemon, "PIDGEY", 12), "PIDGEY", "not before its level")
T.eq(Alpha.grow(pokemon, "EEVEE", 50), "EEVEE", "stones do not count")
T.eq(Alpha.itemFor(pokemon, items, "BUTTERFREE", 1), "SILVERPOWDER", "the type's item")
T.eq(Alpha.itemFor(pokemon, items, "VAPOREON", 1), "LEFTOVERS", "LEFTOVERS when the game lacks the type's item")
T.eq(Alpha.itemFor(pokemon, items, "PIDGEY", 0), "LEFTOVERS", "the first of the list")

-- ---------------------------------------------------------- the pick

local walked = {}
local function env(day, kanto)
  return { pools = pools, alpha = t, visited = function(m) return walked[m] == true end, kanto = kanto,
    cells = function(m) return m == "ROUTE_29" and { { x = 4, y = 5 }, { x = 6, y = 7 } } or { { x = 3, y = 3 } } end,
    pokemon = pokemon, items = items, day = day, trainerId = 777 }
end
T.eq(Alpha.pick(env(1, false)), nil, "no alpha before a route is walked")
walked.ROUTE_30 = true
local a = Alpha.pick(env(1, false))
T.check(a and a.map == "ROUTE_30", "the one walked route")
T.eq(a and a.level, 12, "level = highest + 8")
T.eq(a and a.species, "BUTTERFREE", "Caterpie grown to Lv12's stage")
T.check(a and a.x == 3 and a.y == 3, "on a free cell")
local raised = env(1, false)
raised.raise = function(top) return top + 20 end
T.eq(Alpha.pick(raised).level, 32, "Gleaming Scaling's raise comes before the + 8")
walked.ROUTE_29, walked.ROUTE_1 = true, true
local seen, kanto = {}, 0
for day = 1, 200 do
  local p = Alpha.pick(env(day, false))
  seen[p.map] = true
  if p.map == "ROUTE_1" then T.check(false, "no Kanto before the Hall of Fame") end
  if Alpha.pick(env(day, true)).map == "ROUTE_1" then kanto = kanto + 1 end
  local again = Alpha.pick(env(day, false))
  if again.map ~= p.map or again.species ~= p.species or again.x ~= p.x or again.item ~= p.item then
    T.check(false, "day " .. day .. ": the same pick twice")
  end
end
T.check(seen.ROUTE_29 and seen.ROUTE_30, "both Johto routes come up")
T.check(kanto > 30, ("Kanto after the Hall of Fame (%d of 200 days)"):format(kanto))
local noCells = env(5, false)
noCells.cells = function(m) return m == "ROUTE_30" and { { x = 9, y = 9 } } or {} end
for day = 1, 30 do
  noCells.day = day
  T.eq(Alpha.pick(noCells).map, "ROUTE_30", "a route with no free cell is skipped (day " .. day .. ")")
end
T.check(#Alpha.line("BUTTERFREE"):match("^[^\n]*\n([^\v]*)") <= 18, "the name line fits Crystal's box")

-- ---------------------------------------------------------- free cells

-- A 12x10 field: '.' ground, 'g' grass, '#' wall; a fence row cuts the
-- bottom-right corner off from the rest.
local rows = {
  "############",
  "#..........#",
  "#.gggggg...#",
  "#.gggggg...#",
  "#.gggggg...#",
  "#.gggggg...#",
  "#......####",
  "#......#ggg#",
  "#......#ggg#",
  "############",
}
local function fakeMap(extra)
  local def = { warps = { { x = 1, y = 1 } }, objects = {}, bgEvents = {}, coordEvents = {} }
  for k, v in pairs(extra or {}) do def[k] = v end
  local m = { widthCells = 12, heightCells = 10, def = def }
  local function at(x, y) local r = rows[y + 1] return r and r:sub(x + 1, x + 1) or "#" end
  function m.isWalkableCell(_, x, y) local c = at(x, y) return c == "." or c == "g" end
  function m.isGrassCell(_, x, y) return at(x, y) == "g" end
  return m
end
local cells = Spots.tiles(fakeMap(), true)
local inside = {}
for _, c in ipairs(cells) do inside[c.y * 1024 + c.x] = true end
T.check(#cells > 0, ("free grass cells (%d)"):format(#cells))
T.check(inside[3 * 1024 + 4], "a grass cell in the middle of the grass")
local m0 = fakeMap()
for _, c in ipairs(cells) do
  for dy = -1, 1 do
    for dx = -1, 1 do
      if not m0:isWalkableCell(c.x + dx, c.y + dy) then T.check(false, "a free cell by a wall") end
    end
  end
end
local withObject = Spots.tiles(fakeMap({ objects = { { x = 5, y = 4, radius = { x = 0, y = 0 } } } }), true)
for _, c in ipairs(withObject) do
  if math.abs(c.x - 5) <= 1 and math.abs(c.y - 4) <= 1 then T.check(false, "next to an object") end
end
T.check(#withObject < #cells, "an object takes its neighbours away")
local ground = Spots.tiles(fakeMap(), false)
for _, c in ipairs(ground) do
  if c.x >= 2 and c.x <= 7 and c.y >= 2 and c.y <= 5 then T.check(false, "ground cells are not grass") end
end
T.check(#ground > 0, "free ground cells too")

T.finish("gleaming_daily alpha")
