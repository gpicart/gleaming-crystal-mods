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
function Moves.tab(kit, info, x, y)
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

-- `rows` = { { name, type, pp, maxPp, grey, mark ("up", "down", "none" or
-- nil: Gleaming Comforts' EFFECTIVENESS) } } in order; `picked` the
-- cursor's row, `swap` the row held for a swap; `info` the tab's (nil: no
-- tab).  (x, y) is the card's top left; the tab rides TAB_LIFT over it, or
-- with `compact` is a band across its top.
-- The flat screen's card (`compact`): no room over it for a tab (the
-- player's card is there), so the tab's line is a navy band across the
-- card's top, and the rows are 9 pixels.
-- gpicart (2026-12-09): no taller than Crystal's six-row box (48), to
-- keep off the player's picture.
Moves.HEAD_H = 14
Moves.COMPACT_ROW_H = 8
function Moves.compactHeight(n)
  return Moves.HEAD_H + 1 + (n or 4) * Moves.COMPACT_ROW_H + 1
end

function Moves.list(kit, rows, picked, swap, info, x, y, compact)
  local out = {}
  local C = kit.Palette.COL
  local SmallFont = kit.SmallFont
  local rowH, top = Moves.ROW_H, y + 2
  if compact then
    rowH, top = Moves.COMPACT_ROW_H, y + Moves.HEAD_H + 1
    kit.Draw.card(out, x, y, Moves.W, Moves.compactHeight(4))
    out[#out + 1] = { rect = C.outline, x = x, y = y, w = Moves.W, h = Moves.HEAD_H, r = Moves.RADIUS, tab = true }
    out[#out + 1] = { rect = C.outline, x = x, y = y + Moves.HEAD_H - 5, w = Moves.W, h = 5 }
    if info then
      local tab = Moves.tab(kit, info, x, y)
      for k = 2, #tab do out[#out + 1] = tab[k] end
    end
  else
    -- The tab first: the card covers its rounded bottom.
    if info then
      local tab = Moves.tab(kit, info, x + 4, y - Moves.TAB_LIFT)
      for _, d in ipairs(tab) do out[#out + 1] = d end
    end
    kit.Draw.card(out, x, y, Moves.W, Moves.H)
  end
  for i, row in ipairs(rows) do
    local ry = top + (i - 1) * rowH
    local o = math.max(0, rowH - 9)
    local paper = C.paper
    if i == picked then
      paper = C.picked
      out[#out + 1] = { rect = paper, x = x + 1, y = ry, w = Moves.W - 2, h = rowH, row = i }
    end
    out[#out + 1] = { rect = kit.Palette.type(row.type), x = x + 3, y = ry + o, w = 3, h = 8, stripe = i }
    if i == picked then
      out[#out + 1] = { glyph = Moves.CURSOR, x = x + 8, y = ry + o, colour = C.ink, cursor = i }
    elseif i == swap then
      out[#out + 1] = { glyph = Moves.HOLLOW, x = x + 8, y = ry + o, colour = C.ink, held = i }
    end
    out[#out + 1] = { call = "text", text = tostring(row.name or "?"), x = x + 15, y = ry + o, paper = paper,
      ink = row.grey and C.grey or C.ink, grey = row.grey or nil }
    local pp = ("%d/%d"):format(math.floor(row.pp or 0), math.floor(row.maxPp or 0))
    local ppx = x + Moves.W - 5 - SmallFont.width(pp)
    out[#out + 1] = { small = pp, x = ppx, y = ry + o + 1,
      colour = (i == picked and not row.grey) and C.ink or C.grey, pp = pp }
    local glyph = row.mark and Moves.MARKS[row.mark]
    if glyph then
      out[#out + 1] = { glyph = glyph, x = ppx - 6, y = ry + o + 1 + math.floor((5 - #glyph) / 2),
        colour = Moves.MARK_COL[row.mark], effect = row.mark }
    end
  end
  return out
end

return Moves
