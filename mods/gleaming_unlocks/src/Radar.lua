-- The TM Radar (docs/dev/helpers-plan.md, section 5, gleaming_unlocks PR
-- 2): the TMs you are missing and where they are.
--
--   Radar.missing(items, save, sources, kanto)
--                       the rows: every TM not in the bag, in number order,
--                       { id, label ("TM05"), name, line (best source) }
--   Radar.line(source, kanto, placeName)
--                       "Route 32 - Gift", "In Kanto - Ball" while Kanto is
--                       shut, "Goldenrod Dept. Store - ¥3,000"
--   Radar.layout(kit, view)
--                       the screen's draw list (160x144): the bar, five rows
--                       of two lines, the foot, and A's box of every source
--
-- HMs are left out.  Pure: tested without LOVE (tests/radar_test.lua).
local Sources = require((...):gsub("Radar$", "Sources"))

local Radar = {}

Radar.TITLE = "TM Radar"
Radar.HIDDEN = "In Kanto"
Radar.NOWHERE = "Nowhere known"
Radar.ALL_FOUND = "Every TM is yours!"
Radar.ROWS = 5
Radar.ROW_H = 20
Radar.TOP = 23
Radar.FOOT_Y = 131
Radar.BOX_ROWS = 7

-- Names in mixed case, as the other Gleaming screens print them
-- ("FIRE PUNCH" -> "Fire Punch", "TM05" kept).
-- Small words stay lower case inside a name ("Lake of Rage").
local SMALL = { OF = true, THE = true, AND = true }
-- Crystal's one-word move names that read better split.
local SPLIT = { SOLARBEAM = "Solar Beam", DRAGONBREATH = "Dragon Breath", DYNAMICPUNCH = "Dynamic Punch",
  THUNDERPUNCH = "Thunder Punch", THUNDERSHOCK = "Thunder Shock" }

function Radar.mixedCase(text)
  text = tostring(text or ""):gsub("(%u%u)%.(%a)", "%1. %2")
  local first = true
  return (text:gsub("(%a)([%w'\195\169]*)", function(a, b)
    local word = a .. b
    local up = word:upper()
    if SPLIT[up] then first = false return SPLIT[up] end
    if not first and SMALL[up] then return word:lower() end
    first = false
    return a:upper() .. b:lower()
  end))
end

-- A map's place in mixed case: its landmark's name ("Route 32"), else the
-- map id.
function Radar.place(source, placeName)
  local name = placeName and placeName(source.map) or tostring(source.map or ""):gsub("_", " ")
  return Radar.mixedCase(name)
end

function Radar.line(source, kanto, placeName)
  if type(source) ~= "table" then return Radar.NOWHERE end
  local place = (source.region == "kanto" and not kanto) and Radar.HIDDEN or Radar.place(source, placeName)
  return place .. " - " .. Sources.tail(source)
end

-- A TM's lines, best first, places you can already name before the
-- hidden Kanto ones, the same text only once.
function Radar.lines(list, kanto, placeName)
  local open, hidden, seen = {}, {}, {}
  for _, s in ipairs(list or {}) do
    local text = Radar.line(s, kanto, placeName)
    if not seen[text] then
      seen[text] = true
      local into = text:sub(1, #Radar.HIDDEN) == Radar.HIDDEN and hidden or open
      into[#into + 1] = text
    end
  end
  for _, text in ipairs(hidden) do open[#open + 1] = text end
  if #open == 0 then open[1] = Radar.NOWHERE end
  return open
end

-- The TMs in number order (TM01 first; HMs and items without a number
-- left out).
function Radar.machines(items)
  local out = {}
  for id, def in pairs(items or {}) do
    if type(def) == "table" and def.pocket == "TM_HM" and tonumber(def.tmNumber) and not tostring(id):match("^HM_") then
      out[#out + 1] = { id = id, number = tonumber(def.tmNumber), def = def }
    end
  end
  table.sort(out, function(a, b) return a.number < b.number end)
  return out
end

function Radar.missing(items, save, sources, kanto, placeName, moveName)
  local inv = type(save) == "table" and save.inventory or {}
  local out = {}
  for _, m in ipairs(Radar.machines(items)) do
    if (tonumber(inv[m.id]) or 0) <= 0 then
      local lines = Radar.lines(sources and sources[m.id], kanto, placeName)
      out[#out + 1] = {
        id = m.id, number = m.number, label = ("TM%02d"):format(m.number),
        name = Radar.mixedCase(moveName and moveName(m.def.teaches) or m.def.teaches or m.id),
        line = lines[1],
        lines = lines,
      }
    end
  end
  return out
end

-- The cursor and the first row shown after moving by `delta` over `count`
-- rows.
function Radar.move(cursor, scroll, delta, count)
  if count == 0 then return 1, 0 end
  cursor = math.max(1, math.min(count, cursor + delta))
  if cursor <= scroll then scroll = cursor - 1 end
  if cursor > scroll + Radar.ROWS then scroll = cursor - Radar.ROWS end
  return cursor, scroll
end

-- ------------------------------------------------------------ drawing

-- view: { rows, cursor, scroll, box (true: A's box open) }.
function Radar.layout(kit, view)
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local out = {}
  local rows = view.rows or {}
  out[#out + 1] = { rect = C.paper, x = 0, y = 0, w = 160, h = 144 }
  Draw.bar(out, Radar.TITLE, C.blue, nil, ("%d missing"):format(#rows))
  if #rows == 0 then
    local w = SmallFont.width(Radar.ALL_FOUND)
    out[#out + 1] = { small = Radar.ALL_FOUND, x = math.floor((160 - w) / 2), y = 66, colour = C.ink }
  end
  local scroll = view.scroll or 0
  for i = 1, Radar.ROWS do
    local row = rows[scroll + i]
    if not row then break end
    local y = Radar.TOP + (i - 1) * Radar.ROW_H
    if scroll + i == view.cursor then
      out[#out + 1] = { rect = C.pickedOutline, x = 3, y = y - 1, w = 154, h = Radar.ROW_H - 1, r = 3 }
      out[#out + 1] = { rect = C.picked, x = 4, y = y, w = 152, h = Radar.ROW_H - 3, r = 2 }
    end
    out[#out + 1] = { small = row.label, x = 7, y = y + 2, colour = C.grey }
    out[#out + 1] = { small = Draw.fit(row.name, 120), x = 32, y = y + 2, colour = C.ink }
    out[#out + 1] = { small = Draw.fit(row.line, 146), x = 7, y = y + 10, colour = C.grey }
  end
  if #rows > Radar.ROWS then
    local n = ("%d/%d"):format(view.cursor or 1, #rows)
    out[#out + 1] = { small = n, x = 155 - SmallFont.width(n), y = Radar.FOOT_Y, colour = C.grey }
  end
  out[#out + 1] = { rect = C.rule, x = 0, y = Radar.FOOT_Y - 4, w = 160, h = 1 }
  out[#out + 1] = { small = #rows > 0 and "A Where   B Back" or "B Back", x = 6, y = Radar.FOOT_Y, colour = C.grey }
  local picked = rows[view.cursor or 1]
  if view.box and picked then
    local lines = picked.lines
    local n = math.min(#lines, Radar.BOX_ROWS)
    local h = 20 + n * 9
    local y = math.floor((144 - h) / 2)
    Draw.card(out, 6, y, 148, h)
    out[#out + 1] = { small = picked.label .. " " .. picked.name, x = 12, y = y + 6, colour = C.ink }
    for j = 1, n do
      local text = lines[j]
      if j == Radar.BOX_ROWS and #lines > n then text = ("+%d more"):format(#lines - n + 1) end
      out[#out + 1] = { small = Draw.fit(text, 136), x = 12, y = y + 6 + j * 9 + 2, colour = C.grey }
    end
  end
  return out
end

return Radar
