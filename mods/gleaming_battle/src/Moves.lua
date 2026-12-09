-- The move box as a card (docs/dev/ui-plan.md, gleaming_battle PR 2),
-- ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/BattleCards.lua, moveList).
--
-- The four moves on one card: a stripe of the move's type, the cursor, the
-- name and the PP left.  A navy tab rides over the card's top left with the
-- picked move: its category (with gleaming_split), its type as a pill, its
-- power and accuracy; or "Disabled!" as Crystal says it.
--
-- Pure: the functions answer a draw list in GB pixels, in gleaming_ui's
-- format, built with its kit ({ Draw, Palette, SmallFont }).  The names are
-- the game's 8x8 font, a { call = "text", text, x, y, paper, ink } entry
-- the battle draws.
local Moves = {}

Moves.W, Moves.H, Moves.ROW_H = 150, 44, 10
Moves.TAB_H = 15
-- How far the tab rides over the card's top.
Moves.TAB_LIFT = 11
Moves.RADIUS = 4
Moves.TAB_LABEL = { 176, 184, 208 }

-- Gleaming Comforts' EFFECTIVENESS marks left of the PP: up (super
-- effective), down (not very), none (no effect).
Moves.MARKS = {
  up = { ".#.", "###", "#.#", ".#.", ".#." },
  down = { ".#.", ".#.", "#.#", "###", ".#." },
  none = { "#.#", ".#.", "#.#" },
}
Moves.MARK_COL = { up = { 0, 168, 0 }, down = { 216, 0, 0 }, none = { 120, 128, 144 } }

-- The cursor and the hollow one of a move held for a swap.
Moves.CURSOR = { "#...", "##..", "###.", "####", "###.", "##..", "#..." }
Moves.HOLLOW = { "#...", "##..", "#.#.", "#..#", "#.#.", "##..", "#..." }

-- The power as the tab prints it: "--" for none (status moves) and for
-- the moves whose power the effect sets (Crystal's 1).
function Moves.power(p)
  p = tonumber(p) or 0
  return p >= 2 and tostring(math.floor(p)) or "--"
end

-- The accuracy: "--" for a move that never misses.
function Moves.accuracy(a)
  if a == nil then return "--" end
  return tostring(math.floor(tonumber(a) or 0))
end

-- The tab at (x, y): `info` = { type, category (nil: no mark), mark =
-- { rows, inks } (the category's drawing, from gleaming_split), power,
-- accuracy (nil: never misses), disabled, label (Gleaming Comforts'
-- multiplier, "×2", or nil) }.  Returns the list and the
-- tab's width.
function Moves.tab(kit, info, x, y, compact)
  if compact then return Moves.compactTab(kit, info, x, y) end
  local out = {}
  local C = kit.Palette.COL
  local SmallFont = kit.SmallFont
  local parts = {}
  local px = x + 4
  if info.mark then
    parts[#parts + 1] = { glyph = info.mark.rows, x = px, y = y + 3, inks = info.mark.inks,
      category = info.category }
    px = px + #info.mark.rows[1] + 3
  end
  if info.disabled then
    parts[#parts + 1] = { small = "Disabled!", x = px, y = y + 4, colour = C.white, disabled = true }
    px = px + SmallFont.width("Disabled!")
  else
    local pill = {}
    local pw = kit.Draw.typePill(pill, info.type, px, y + 2)
    for _, d in ipairs(pill) do d.typePill = info.type; parts[#parts + 1] = d end
    px = px + pw + 5
    local function pair(label, value, key)
      parts[#parts + 1] = { small = label, x = px, y = y + 4, colour = Moves.TAB_LABEL }
      px = px + SmallFont.width(label) + 2
      local e = { small = value, x = px, y = y + 4, colour = C.white }
      e[key] = value
      parts[#parts + 1] = e
      px = px + SmallFont.width(value)
    end
    pair("Pow", Moves.power(info.power), "power")
    px = px + 5
    pair("Acc", Moves.accuracy(info.accuracy), "accuracy")
    if info.label then
      px = px + 5
      parts[#parts + 1] = { small = info.label, x = px, y = y + 4, colour = C.gold, label = info.label }
      px = px + SmallFont.width(info.label)
    end
  end
  local w = px + 4 - x
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = w, h = Moves.TAB_H, r = Moves.RADIUS, tab = true }
  for _, d in ipairs(parts) do out[#out + 1] = d end
  return out, w
end

-- The flat screen's tab: two lines, so it stays left of the player's HUD,
-- over the player's back picture as Crystal's TYPE/ box does.  The mark
-- and the type on the first, power and accuracy on the second.
Moves.COMPACT_H = 25
Moves.COMPACT_LIFT = 21
function Moves.compactTab(kit, info, x, y)
  local out = {}
  local C = kit.Palette.COL
  local SmallFont = kit.SmallFont
  local parts = {}
  local px = x + 4
  if info.mark then
    parts[#parts + 1] = { glyph = info.mark.rows, x = px, y = y + 3, inks = info.mark.inks,
      category = info.category }
    px = px + #info.mark.rows[1] + 3
  end
  local w
  if info.disabled then
    parts[#parts + 1] = { small = "Disabled!", x = x + 4, y = y + 13, colour = C.white, disabled = true }
    w = math.max(px, x + 4 + SmallFont.width("Disabled!")) + 4 - x
  else
    local pill = {}
    local pw = kit.Draw.typePill(pill, info.type, px, y + 2)
    for _, d in ipairs(pill) do d.typePill = info.type; parts[#parts + 1] = d end
    local qx = x + 4
    local function pair(label, value, key)
      parts[#parts + 1] = { small = label, x = qx, y = y + 14, colour = Moves.TAB_LABEL }
      qx = qx + SmallFont.width(label) + 2
      local e = { small = value, x = qx, y = y + 14, colour = C.white }
      e[key] = value
      parts[#parts + 1] = e
      qx = qx + SmallFont.width(value)
    end
    pair("Pow", Moves.power(info.power), "power")
    qx = qx + 4
    pair("Acc", Moves.accuracy(info.accuracy), "accuracy")
    -- No multiplier here: it would reach the player's HUD; the rows' marks
    -- say it.
    w = math.max(px + pw, qx) + 4 - x
  end
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = w, h = Moves.COMPACT_H, r = Moves.RADIUS, tab = true }
  for _, d in ipairs(parts) do out[#out + 1] = d end
  return out, w
end

-- `rows` = { { name, type, pp, maxPp, grey, mark ("up", "down", "none" or
-- nil: Gleaming Comforts' EFFECTIVENESS) } } in order; `picked` the
-- cursor's row, `swap` the row held for a swap; `info` the tab's (nil: no
-- tab).  (x, y) is the card's top left; the tab rides TAB_LIFT over it, or
-- COMPACT_LIFT for the flat screen's two-line tab (`compact`).
function Moves.list(kit, rows, picked, swap, info, x, y, compact)
  local out = {}
  local C = kit.Palette.COL
  local SmallFont = kit.SmallFont
  -- The tab first: the card covers its rounded bottom.
  if info then
    local tab = Moves.tab(kit, info, x + 4, y - (compact and Moves.COMPACT_LIFT or Moves.TAB_LIFT), compact)
    for _, d in ipairs(tab) do out[#out + 1] = d end
  end
  kit.Draw.card(out, x, y, Moves.W, Moves.H)
  for i, row in ipairs(rows) do
    local ry = y + 2 + (i - 1) * Moves.ROW_H
    local paper = C.paper
    if i == picked then
      paper = C.picked
      out[#out + 1] = { rect = paper, x = x + 1, y = ry, w = Moves.W - 2, h = Moves.ROW_H, row = i }
    end
    out[#out + 1] = { rect = kit.Palette.type(row.type), x = x + 3, y = ry + 1, w = 3, h = 8, stripe = i }
    if i == picked then
      out[#out + 1] = { glyph = Moves.CURSOR, x = x + 8, y = ry + 1, colour = C.ink, cursor = i }
    elseif i == swap then
      out[#out + 1] = { glyph = Moves.HOLLOW, x = x + 8, y = ry + 1, colour = C.ink, held = i }
    end
    out[#out + 1] = { call = "text", text = tostring(row.name or "?"), x = x + 15, y = ry + 1, paper = paper,
      ink = row.grey and C.grey or C.ink, grey = row.grey or nil }
    local pp = ("%d/%d"):format(math.floor(row.pp or 0), math.floor(row.maxPp or 0))
    local ppx = x + Moves.W - 5 - SmallFont.width(pp)
    out[#out + 1] = { small = pp, x = ppx, y = ry + 2,
      colour = (i == picked and not row.grey) and C.ink or C.grey, pp = pp }
    local glyph = row.mark and Moves.MARKS[row.mark]
    if glyph then
      out[#out + 1] = { glyph = glyph, x = ppx - 6, y = ry + 2 + math.floor((5 - #glyph) / 2),
        colour = Moves.MARK_COL[row.mark], effect = row.mark }
    end
  end
  return out
end

return Moves
