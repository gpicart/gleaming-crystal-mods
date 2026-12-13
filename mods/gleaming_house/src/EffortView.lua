-- The trainer's EFFORT (docs/dev/house-plan.md, decision 3; pull request
-- 9): the EV editor, as a draw list in gleaming_ui's format.  Gleaming
-- Crystal's Mr. Efficient editor (cart/runtime/ui/EVEditor.lua), in the
-- house's look:
--
--   [*] Effort                  CYNDAQUIL Lv30   the bar
--   +--------------------------------------+
--   |           EV               Stat       |
--   |> HP       252 [========]   107 +31    |  six rows: the EVs, a bar
--   |  Attack     0 [        ]    54        |  of 252, the stat they give
--   |  ...                                  |  (green, with the gain, while
--   +--------------------------------------+  it differs from the mon's)
--   Total 510/510
--   Left/Right: 4 EVs   SELECT: to 0
--   A: done   B: quit
--
-- Up and down move the cursor (wrapping), left and right take or add 4
-- (EffortView.STEP), SELECT sets the stat to 0.  A stat never passes 252
-- nor the six 510.  Pure; the screen is src/Effort.lua.
local EffortView = {}

EffortView.STEP = 4
EffortView.MAX, EffortView.TOTAL = 252, 510
EffortView.TITLE = "Effort"
EffortView.HELP = { "Left/Right: 4 EVs   SELECT: to 0", "A: done   B: quit" }
EffortView.ORDER = { "hp", "attack", "defense", "specialAttack", "specialDefense", "speed" }
EffortView.NAMES = {
  hp = "HP", attack = "Attack", defense = "Defense",
  specialAttack = "Sp. Atk", specialDefense = "Sp. Def", speed = "Speed",
}
EffortView.CARD = { x = 4, y = 22, w = 152, h = 94 }
EffortView.ROW_Y, EffortView.ROW_H = 36, 12
EffortView.COLOURS = { bar = { 232, 112, 48 }, ev = { 232, 112, 48 } }
EffortView.ICON = {
  "..#..",
  ".###.",
  "#####",
  "..#..",
  "..#..",
  "..#..",
}

local function total(evs)
  local n = 0
  for _, k in ipairs(EffortView.ORDER) do n = n + (tonumber(evs[k]) or 0) end
  return n
end
EffortView.total = total

local function copy(evs)
  local out = {}
  for _, k in ipairs(EffortView.ORDER) do out[k] = tonumber(evs and evs[k]) or 0 end
  return out
end
EffortView.copy = copy

-- `evs` after a key on row `cursor` (1-6): left/right by STEP, "select"
-- to 0.  Never past 252 a stat, 510 the six.
function EffortView.change(evs, cursor, key)
  local out = copy(evs)
  local k = EffortView.ORDER[cursor]
  if not k then return out end
  if key == "select" then
    out[k] = 0
  elseif key == "left" then
    out[k] = math.max(0, out[k] - EffortView.STEP)
  elseif key == "right" then
    local room = EffortView.TOTAL - total(out)
    out[k] = math.min(EffortView.MAX, out[k] + math.min(EffortView.STEP, room))
  end
  return out
end

-- The cursor after up or down, wrapping.
function EffortView.move(cursor, key)
  local n = #EffortView.ORDER
  if key == "up" then return (cursor - 2) % n + 1 end
  if key == "down" then return cursor % n + 1 end
  return cursor
end

-- Whether two spreads differ.
function EffortView.differs(a, b)
  for _, k in ipairs(EffortView.ORDER) do
    if (tonumber(a and a[k]) or 0) ~= (tonumber(b and b[k]) or 0) then return true end
  end
  return false
end

-- `v` = { name, level, evs, stats (what `evs` give), base (the stats the
-- mon has now), cursor }.  `kit`: gleaming_ui's exports.
function EffortView.view(v, kit)
  local out = {}
  local C, P, Draw, Font = kit.Palette.COL, EffortView.COLOURS, kit.Draw, kit.SmallFont
  local evs, stats, base = v.evs or {}, v.stats or {}, v.base or v.stats or {}
  Draw.bar(out, EffortView.TITLE, P.bar, EffortView.ICON,
    ("%s Lv%d"):format(tostring(v.name or ""), tonumber(v.level) or 0))
  local L = EffortView.CARD
  Draw.card(out, L.x, L.y, L.w, L.h)
  out[#out + 1] = { small = "EV", x = 64 - Font.width("EV"), y = L.y + 4, colour = C.grey }
  out[#out + 1] = { small = "Stat", x = 124 - Font.width("Stat"), y = L.y + 4, colour = C.grey }
  for i, k in ipairs(EffortView.ORDER) do
    local y = EffortView.ROW_Y + (i - 1) * EffortView.ROW_H
    if i == v.cursor then
      out[#out + 1] = { rect = C.pickedOutline, x = 7, y = y - 2, w = 146, h = 11, r = 3 }
      out[#out + 1] = { rect = C.picked, x = 8, y = y - 1, w = 144, h = 9, r = 2 }
    end
    out[#out + 1] = { small = EffortView.NAMES[k], x = 11, y = y, colour = C.ink }
    local n = tostring(tonumber(evs[k]) or 0)
    out[#out + 1] = { small = n, x = 64 - Font.width(n), y = y, colour = C.ink }
    out[#out + 1] = { hp = (tonumber(evs[k]) or 0) / EffortView.MAX, x = 68, y = y + 1, w = 36, h = 5,
      colour = P.ev }
    local s, b = tonumber(stats[k]) or 0, tonumber(base[k]) or 0
    local text = tostring(s)
    out[#out + 1] = { small = text, x = 124 - Font.width(text), y = y, colour = s ~= b and C.green or C.ink }
    if s ~= b then
      local gain = (s > b and "+" or "") .. tostring(s - b)
      out[#out + 1] = { small = gain, x = 128, y = y, colour = s > b and C.green or C.red }
    end
  end
  local t = ("Total %d/%d"):format(total(evs), EffortView.TOTAL)
  out[#out + 1] = { rect = C.rule, x = 9, y = L.y + L.h - 13, w = 142, h = 1 }
  out[#out + 1] = { small = t, x = 11, y = L.y + L.h - 10,
    colour = total(evs) >= EffortView.TOTAL and C.green or C.ink }
  for i, line in ipairs(EffortView.HELP) do
    out[#out + 1] = { small = line, x = 80 - math.floor(Font.width(line) / 2), y = 120 + (i - 1) * 10,
      colour = C.grey }
  end
  return out
end

return EffortView
