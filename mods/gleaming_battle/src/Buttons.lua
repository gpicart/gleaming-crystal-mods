-- The battle menu as four coloured buttons in the 3D battle (gpicart
-- 2026-12-09, mock battle/botones), ported from Gleaming Crystal's own
-- (gpicart/gleaming-crystal, cart/runtime/ui/BattleCards.lua, buttons and
-- quickChip).  They stand in for the voxel mod's menu glass while the menu
-- is up; the engine keeps the cursor and the choice.  Left of them, the
-- "START Info" chip (src/Info.lua) on the top row and, with Gleaming
-- Comforts' LAST ITEM, SELECT's item on the bottom row.
--
-- Pure: draw lists in gleaming_ui's format.
local Buttons = {}
local here = (...):gsub("Buttons$", "")
local Names = require(here .. "Names")

-- Four buttons of 60x19, 4 px apart, Crystal's order (FIGHT, PKMN / PACK,
-- RUN), coloured as Gleaming's.
Buttons.W, Buttons.H, Buttons.GAP = 60, 19, 4
Buttons.ALL_W = 2 * Buttons.W + Buttons.GAP
Buttons.ALL_H = 2 * Buttons.H + Buttons.GAP
Buttons.COL = { { 216, 72, 64 }, { 56, 152, 96 }, { 216, 136, 40 }, { 72, 120, 200 } }
-- SELECT's chip: a card with the key cap and the count over the name.
Buttons.QUICK_KEY = "SELECT"
Buttons.QUICK_H = 21
Buttons.CHIP_GAP = 4

local function darker(c, f)
  return { math.floor(c[1] * f), math.floor(c[2] * f), math.floor(c[3] * f) }
end

-- The labels: the engine's (BattleState:menuLabels) in mixed case, PKMN as
-- "Pokémon", a Contest's "PARKBALL×20" as "Ball×20" (it would not fit).
function Buttons.labels(labels, contest)
  local out = {}
  for i = 1, 4 do out[i] = tostring(labels and labels[i] or "") end
  if contest then
    local n = out[3]:match("(%d+)$")
    if n then out[3] = "Ball\195\151" .. n end
  end
  for i = 1, 4 do
    if i == 2 then
      out[i] = "Pok\195\169mon"
    elseif not out[i]:find("\195\151", 1, true) then
      out[i] = Names.mixedCase(out[i])
    end
  end
  return out
end

-- The game's font: eight pixels a character.
local function measure(text)
  local n = 0
  for _ in tostring(text):gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
  return n * 8
end

-- The buttons at (x, y), `index` the picked one (a gold outline); `bw`
-- their size and `gap` the space between (default W, H and GAP: the flat
-- screen's are wider and lower, across its bottom under the chips).
function Buttons.list(kit, labels, index, x, y, bw, bh, gap)
  local out = {}
  local C = kit.Palette.COL
  bw, bh, gap = bw or Buttons.W, bh or Buttons.H, gap or Buttons.GAP
  for i = 1, 4 do
    local bx = x + ((i - 1) % 2) * (bw + gap)
    local by = y + math.floor((i - 1) / 2) * (bh + gap)
    local colour = Buttons.COL[i]
    if i == index then
      out[#out + 1] = { rect = C.gold, x = bx - 2, y = by - 2, w = bw + 4, h = bh + 4, r = 6, picked = i }
    else
      out[#out + 1] = { rect = C.shadow, x = bx + 1, y = by + 2, w = bw, h = bh, r = 4 }
    end
    out[#out + 1] = { rect = darker(colour, 0.7), x = bx, y = by, w = bw, h = bh, r = 4 }
    out[#out + 1] = { rect = colour, x = bx, y = by, w = bw, h = bh - 2, r = 4, button = i }
    local label = labels[i] or ""
    out[#out + 1] = { call = "text", text = label, x = bx + math.floor((bw - measure(label)) / 2),
      y = by + math.floor((bh - 2 - 8) / 2),
      paper = colour, ink = C.white, label = label }
  end
  return out
end

-- SELECT's item: { name, count } with Gleaming Comforts' LAST ITEM on and
-- some of it left, else nil.
function Buttons.quickHint(comforts, game)
  if not (comforts and comforts.lastItemOn and comforts.lastBattleItem) then return nil end
  if not comforts.lastItemOn() then return nil end
  local id = comforts.lastBattleItem()
  local inventory = game and game.save and game.save.inventory
  local count = tonumber(id and inventory and inventory[id]) or 0
  if count <= 0 then return nil end
  local def = game.data and game.data.items and game.data.items[id]
  return { name = Names.mixedCase(tostring(def and def.name or id)), count = count }
end

-- The chip's width for `hint`.
function Buttons.quickWidth(kit, hint)
  local keyW = kit.SmallFont.width(Buttons.QUICK_KEY) + 6
  local count = "\195\151" .. tostring(hint.count)
  return math.max(keyW + kit.SmallFont.width(count) + 8, kit.SmallFont.width(hint.name) + 9)
end

-- The chip at (x, y): a card, the navy key cap and the count on top, the
-- item's name under them.
-- `w` (optional) widens it, to line up with START's chip.
function Buttons.quickChip(kit, hint, x, y, w)
  local out = {}
  local C = kit.Palette.COL
  w = math.max(w or 0, Buttons.quickWidth(kit, hint))
  local keyW = kit.SmallFont.width(Buttons.QUICK_KEY) + 6
  local count = "\195\151" .. tostring(hint.count)
  kit.Draw.card(out, x, y, w, Buttons.QUICK_H)
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = keyW, h = 10, r = 4, key = true }
  out[#out + 1] = { small = Buttons.QUICK_KEY, x = x + 3, y = y + 2, colour = C.white }
  out[#out + 1] = { small = count, x = x + w - 4 - kit.SmallFont.width(count), y = y + 2, colour = C.grey,
    count = hint.count }
  out[#out + 1] = { small = hint.name, x = x + 5, y = y + 12, colour = C.ink, name = hint.name }
  return out, w
end

-- The flat screen's chip on one line, `h` 10: the key cap, the name and
-- the count on a small card.
Buttons.LINE_H = 10
function Buttons.lineWidth(kit, hint)
  local count = "\195\151" .. tostring(hint.count)
  return kit.SmallFont.width(Buttons.QUICK_KEY) + 6 + kit.SmallFont.width(hint.name) + 4
    + kit.SmallFont.width(count) + 6
end
function Buttons.quickLine(kit, hint, x, y, w)
  local out = {}
  local C = kit.Palette.COL
  w = math.max(w or 0, Buttons.lineWidth(kit, hint))
  local keyW = kit.SmallFont.width(Buttons.QUICK_KEY) + 6
  local count = "\195\151" .. tostring(hint.count)
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = w, h = Buttons.LINE_H, r = 4, line = true }
  out[#out + 1] = { rect = C.paper, x = x + keyW, y = y + 1, w = w - keyW - 1, h = Buttons.LINE_H - 2, r = 3 }
  out[#out + 1] = { small = Buttons.QUICK_KEY, x = x + 3, y = y + 2, colour = C.white }
  out[#out + 1] = { small = hint.name, x = x + keyW + 3, y = y + 2, colour = C.ink, name = hint.name }
  out[#out + 1] = { small = count, x = x + w - 4 - kit.SmallFont.width(count), y = y + 2, colour = C.grey,
    count = hint.count }
  return out, w
end

return Buttons
