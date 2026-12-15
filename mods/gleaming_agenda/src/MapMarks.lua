-- The day's marks on the Pokegear's map (docs/dev/events-plan.md,
-- gleaming_agenda PR 4; Gleaming Crystal's DayIcons, cart/runtime/ui).
-- Small 8x8 drawings at the landmarks that have something on today: the
-- Today page's rows with a place, not done yet, and other mods' `mark`
-- entries of the registry.
--
--   MapMarks.collect(rows, marks)    what has a mark: { { map, icon } },
--                                    the rows first, one of a kind a map
--   MapMarks.place(list, where, landmarks, regionOf, region)
--                                    the marks of `region` in screen
--                                    pixels: { { x, y, icon, landmark } }
--   MapMarks.add(out, icon, x, y)    an 8x8 drawing on a plate, in a draw
--                                    list
--
-- Each mark sits above and to the right of its landmark, unless that spot
-- covers another place's square or a mark already placed; then the first
-- free one of right, above-left and left (OFFSETS).  Two at most at one
-- landmark, sixteen in all.  `where[map]` is the map's landmark index,
-- `landmarks[index]` its entry ({ x, y, name }), `regionOf(index)` its
-- region.
--
-- Pure.
local base = tostring(...):gsub("MapMarks$", "")
local Icons = require(base .. "Icons")

local MapMarks = {}

MapMarks.OFFSETS = { { 4, -14 }, { 4, -4 }, { -12, -14 }, { -12, -4 } }
MapMarks.LANDMARK_HALF = 4
MapMarks.PER_LANDMARK, MapMarks.MAX = 2, 16

-- 8x8: '#' black, '+' the icon's colour, '.' white, ' ' clear.
MapMarks.ART = {
  book = { "########", "#..#...#", "#++#++.#", "#..#...#", "#++#++.#", "#..#...#", "########", "        " },
  note = { " ###### ", " #....# ", " #.++.# ", " #....# ", " #.++.# ", " #....# ", " ###### ", "        " },
  contest = { " ####   ", "#+.+.#  ", "#.+.+#  ", "#+.+.#  ", " #####  ", "     #  ", "      # ", "       #" },
  sibling = { "  ###   ", " #+++#  ", " #+++#  ", "  ###   ", " #+++#  ", "#+#+#+# ", "  # #   ", " ## ##  " },
  wave = { "        ", "  ###   ", " #+++#  ", "#++#++# ", "#+# #+##", "## ##+++", "#+++++++", "########" },
  moon = { "  ####  ", " #++#   ", "#++#    ", "#++#    ", "#++#    ", "#+++#  #", " #++++# ", "  ####  " },
  market = { "  ####  ", " #    # ", "########", "#++++++#", "#+.##.+#", "#+.##.+#", "#++++++#", "########" },
  scissors = { "##    ##", "#.#  #.#", " ##  ## ", "  #..#  ", "   ##   ", "  #++#  ", " #+##+# ", " ##  ## " },
  present = { " ## ##  ", "#..#..# ", "########", "#++.+++#", "########", " #+.++# ", " #+.++# ", " ###### " },
  swords = { "#      #", "##    ##", " ##  ## ", "  ####  ", "   ##   ", "  #++#  ", " ##  ## ", "##    ##" },
  ship = { "   #    ", "   ##   ", "   #+#  ", "   ###  ", "########", "#++++++#", " #++++# ", "  ####  " },
  swarm = { "        ", " ##  ## ", "#++##++#", "#+#..#+#", " #+..+# ", "  #++#  ", "   ##   ", "        " },
  outbreak = { "  ####  ", "  #++#  ", "  #++#  ", "  #++#  ", "   ##   ", "  ####  ", "  #++#  ", "  ####  " },
  lucky = { " ## ##  ", "#++#++# ", "#+++++# ", " #+++#  ", "#++#++# ", "#++#++# ", " ## ##  ", "   #    " },
  radio = { "     ## ", "   ##   ", "########", "#+.+.++#", "#.+.+..#", "#+.+.++#", "########", "        " },
  ball = { "  ####  ", " #++++# ", "#++++++#", "###..###", "#..##..#", "#......#", " #....# ", "  ####  " },
  egg = { "   ##   ", "  #..#  ", " #....# ", " #.++.# ", "#..++..#", "#......#", " #....# ", "  ####  " },
  star = { "   ##   ", "   ##   ", "########", " #++++# ", "  #++#  ", " #+##+# ", " ##  ## ", "        " },
  rain = { "   ##   ", "   ##   ", "  #++#  ", "  #++#  ", " #+.++# ", " #+.++# ", "  #++#  ", "   ##   " },
  sun = { "#  ##  #", " # ## # ", "  #++#  ", "##+..+##", "##+..+##", "  #++#  ", " # ## # ", "#  ##  #" },
  snow = { "   ##   ", "#  ++  #", " #+..+# ", "#+.##.+#", "#+.##.+#", " #+..+# ", "#  ++  #", "   ##   " },
  sandstorm = { "        ", "######  ", "     ## ", "#######+", "      # ", " ++++## ", "       #", " #####  " },
  mist = { "        ", " ###### ", "        ", "########", "        ", "  ######", "        ", "####### " },
  rocket = { "####### ", "#+++++##", "#++##++#", "#+++++##", "#++++## ", "#++#++# ", "#++##++#", "####### " },
  alpha = { "        ", "#  ##  #", "##+..+##", "#+#..#+#", "#++++++#", "#+.++.+#", "########", "        " },
  wanderer = { "  ###   ", "  #.#   ", "  ###   ", " #+++#  ", "# +++ # ", "  +++   ", " ## ##  ", " #   #  " },
}
MapMarks.INK = { 24, 24, 32 }
MapMarks.WHITE = { 255, 255, 255 }

-- On a white plate with a dark rim, so it reads over any ground.
function MapMarks.add(out, icon, x, y)
  local art = MapMarks.ART[icon] or MapMarks.ART.note
  local colour = (Icons.ART[icon] or Icons.ART.note)[1]
  out[#out + 1] = { rect = MapMarks.INK, x = x - 1, y = y - 1, w = 10, h = 10, r = 2, plate = icon }
  out[#out + 1] = { rect = MapMarks.WHITE, x = x, y = y, w = 8, h = 8, r = 1 }
  out[#out + 1] = { glyph = art, x = x, y = y, colour = MapMarks.INK,
    inks = { ["+"] = colour, ["."] = MapMarks.WHITE, [" "] = false }, mark = icon }
  return out
end

-- The rows with a place and not done, then the other mods' marks; one of
-- a kind a map.
function MapMarks.collect(rows, marks)
  local out, seen = {}, {}
  local function push(map, icon, title)
    if type(map) ~= "string" then return end
    icon = icon or "note"
    local key = map .. ":" .. icon
    if seen[key] then return end
    seen[key] = true
    out[#out + 1] = { map = map, icon = icon, title = title }
  end
  for _, r in ipairs(rows or {}) do
    if not r.done then push(r.map, r.icon, r.title) end
  end
  for _, m in ipairs(marks or {}) do push(m.map, m.icon, m.title) end
  return out
end

local function overlaps(a, b)
  return a[1] <= b[3] and b[1] <= a[3] and a[2] <= b[4] and b[2] <= a[4]
end

-- A landmark with its own square on the map (a town, a cave), not a route,
-- which is only a point on its road.
function MapMarks.blocks(entry)
  local name = type(entry.name) == "string" and entry.name:upper() or ""
  return not name:match("^ROUTE")
end

function MapMarks.spot(entry, index, landmarks, regionOf, region, taken)
  local half = MapMarks.LANDMARK_HALF
  for _, o in ipairs(MapMarks.OFFSETS) do
    local box = { entry.x + o[1], entry.y + o[2], entry.x + o[1] + 7, entry.y + o[2] + 7 }
    local free = true
    for _, t in ipairs(taken) do
      if overlaps(box, t) then free = false break end
    end
    if free then
      for i, other in pairs(landmarks) do
        if i ~= index and type(other) == "table" and other.x and other.y and other.x > 0
          and (other.x ~= entry.x or other.y ~= entry.y) and MapMarks.blocks(other) and regionOf(i) == region
          and overlaps(box, { other.x - half, other.y - half, other.x + half - 1, other.y + half - 1 }) then
          free = false
          break
        end
      end
    end
    if free then return o end
  end
  return MapMarks.OFFSETS[1]
end

function MapMarks.place(list, where, landmarks, regionOf, region)
  local out, at, taken = {}, {}, {}
  for _, row in ipairs(list or {}) do
    local index = where and where[row.map]
    local entry = index ~= nil and landmarks and landmarks[index]
    if entry and entry.x and entry.y and regionOf(index) == region then
      local n = (at[index] or 0) + 1
      if n <= MapMarks.PER_LANDMARK and #out < MapMarks.MAX then
        at[index] = n
        local o = MapMarks.spot(entry, index, landmarks, regionOf, region, taken)
        local x, y = entry.x + o[1], entry.y + o[2]
        taken[#taken + 1] = { x, y, x + 7, y + 7 }
        out[#out + 1] = { x = x, y = y, icon = row.icon, landmark = index, map = row.map }
      end
    end
  end
  return out
end

return MapMarks
