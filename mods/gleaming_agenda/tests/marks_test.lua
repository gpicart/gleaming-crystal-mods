-- Gleaming Agenda PR 4 (docs/dev/events-plan.md): the day's marks on the
-- Pokegear's map (src/MapMarks.lua).  Pure Lua, no ROM; the real map is the
-- driver's (tests/drivers/card.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local MapMarks = require("mods.gleaming_agenda.src.MapMarks")
local Icons = require("mods.gleaming_agenda.src.Icons")

do
  for name, rows in pairs(MapMarks.ART) do
    local ok = #rows == 8
    for _, r in ipairs(rows) do ok = ok and #r == 8 end
    T.check(ok, "the " .. name .. " mark is eight of eight")
  end
  for name in pairs(Icons.ART) do
    T.check(MapMarks.ART[name] ~= nil, "a mark for the " .. name .. " icon")
  end
  local out = MapMarks.add({}, "nothing", 10, 20)
  T.eq(out[3].glyph, MapMarks.ART.note, "an unknown icon: the note")
  T.check(out[1].plate and out[1].x == 9 and out[1].w == 10, "on a plate a pixel wider each side")
end

do
  local list = MapMarks.collect({
    { title = "Bug Contest", icon = "contest", map = "NATIONAL_PARK", done = true },
    { title = "Tuscany", icon = "sibling", map = "ROUTE_29" },
    { title = "Lucky Number", icon = "lucky" },
    { title = "Tuscany again", icon = "sibling", map = "ROUTE_29" },
  }, { { map = "ROUTE_35", icon = "outbreak" }, { map = "ROUTE_29", icon = "sibling" } })
  T.eq(#list, 2, "done rows, rows with no place and repeats left out")
  T.eq(list[1].map .. list[2].map, "ROUTE_29ROUTE_35", "the rows first, then the other mods' marks")
end

do
  -- Three landmarks: a town at (40, 40), a route at (60, 40), a town at
  -- (44, 26) right where the first spot of the first town would go.
  local landmarks = {
    [1] = { x = 40, y = 40, name = "TOWN" },
    [2] = { x = 60, y = 40, name = "ROUTE 1" },
    [3] = { x = 48, y = 30, name = "OTHER" },
    [9] = { x = 40, y = 40, name = "KANTO TOWN" },
  }
  local where = { A = 1, B = 2, K = 9 }
  local function regionOf(i) return i >= 9 and "kanto" or "johto" end
  local list = { { map = "A", icon = "swarm" }, { map = "A", icon = "rain" }, { map = "A", icon = "sun" },
    { map = "B", icon = "sibling" }, { map = "K", icon = "ship" }, { map = "Z", icon = "note" } }
  local placed = MapMarks.place(list, where, landmarks, regionOf, "johto")
  T.eq(#placed, 3, "two at a landmark at most, Kanto's and unknown maps left out")
  T.check(not (placed[1].x == 44 and placed[1].y == 26), "above-right covers the other town: moved")
  T.check(placed[1].x ~= placed[2].x or placed[1].y ~= placed[2].y, "the second mark elsewhere")
  T.eq(placed[3].x .. "," .. placed[3].y, "64,26", "a route's mark above and to the right")
  local kanto = MapMarks.place(list, where, landmarks, regionOf, "kanto")
  T.eq(#kanto, 1, "Kanto's map: Kanto's marks only")
end

T.finish("gleaming_agenda marks")
