-- The trophy case's screen (docs/dev/house-plan.md, pull request 11) as a
-- draw list in gleaming_ui's format.  Ported from Gleaming Crystal's own
-- (gpicart/gleaming-crystal, cart/runtime/ui/TrophyCase.lua, the look
-- gpicart approved there on 2026-11-26).
--
--   the bar     the cup, "Trophies", the pages as dots and the trophies won
--               out of all at the right
--   the case    a wooden back under the bar, three boards of four, each
--               trophy its own figure (src/TrophyFigures.lua) on a pedestal
--               in its colours: gold for a mark, bronze to crystal for a
--               tier; one not won yet is a dark silhouette
--   the cursor  a frame round the trophy
--   the footer  the trophy's name, its tier ("Won", "Gold", "Not yet"),
--               what it is for and, for a tiered one, "137/150" and a bar
--               to the next tier
--
-- Pure: game-font text is { call = "text" }; the screen (src/TrophyCase.lua)
-- draws it.
local base = (...):gsub("TrophyCaseView$", "")
local Trophies = require(base .. "Trophies")
local Figures = require(base .. "TrophyFigures")

local View = {}

View.TITLE = "Trophies"
View.CASE_Y, View.CASE_END = 20, 103
View.BOARD_Y, View.BOARD_GAP = 45, 28
View.COL_X, View.COL_GAP = 20, 40
View.FOOT_Y = 104
View.CHIP = { 176, 120, 24 }
View.ICON = {
  "#.###.#",
  "#.###.#",
  ".#####.",
  "..###..",
  "...#...",
  "..###..",
  ".#####.",
}

local WALL, WALL2 = { 92, 60, 40 }, { 80, 52, 34 }
local PLANK, PLANK2 = { 168, 112, 64 }, { 124, 80, 44 }
local SIL, SIL2 = { 54, 36, 26 }, { 66, 44, 32 }
View.PALETTES = {
  bronze = { { 120, 64, 24 }, { 196, 120, 56 }, { 236, 176, 112 } },
  silver = { { 80, 88, 104 }, { 150, 158, 174 }, { 220, 224, 232 } },
  gold = { { 150, 96, 0 }, { 232, 176, 32 }, { 255, 236, 140 } },
  platinum = { { 130, 120, 160 }, { 236, 232, 250 }, { 255, 255, 255 } },
  crystal = { { 40, 120, 200 }, { 120, 200, 255 }, { 232, 250, 255 } },
}
local FIXED = { r = { 208, 48, 48 }, w = { 248, 248, 248 }, o = { 240, 128, 32 }, y = { 255, 224, 96 } }
View.GOLD_TEXT = { 200, 140, 0 }

-- The inks of a figure in `colour` (nil: the silhouette).
function View.inks(colour)
  local p = colour and View.PALETTES[colour]
  if not p then return { ["1"] = SIL, ["2"] = SIL2, ["3"] = SIL2, r = SIL2, w = SIL2, o = SIL, y = SIL2 } end
  return { ["1"] = p[1], ["2"] = p[2], ["3"] = p[3], r = FIXED.r, w = FIXED.w, o = FIXED.o, y = FIXED.y }
end

-- Slot k of a page (1..12): the figure's centre x and its board's top y.
function View.slot(k)
  local col, row = (k - 1) % 4, math.floor((k - 1) / 4)
  return View.COL_X + col * View.COL_GAP, View.BOARD_Y + row * View.BOARD_GAP
end

-- The tier's word on the footer.
function View.tierLabel(s)
  if not s.won then return "Not yet" end
  if s.trophy.kind == "mark" then return "Won" end
  return Trophies.TIER_NAMES[s.colour] or "Won"
end

-- "137/150", or the value alone once the last tier is reached.
function View.progress(s)
  if s.trophy.kind ~= "tier" then return nil end
  local v = Trophies.number(s.value or 0)
  if s.nextAt then return v .. "/" .. Trophies.number(s.nextAt) end
  return v
end

local function meter(out, x, y, w, have, all, colour, C)
  out[#out + 1] = { rect = C.rule, x = x, y = y, w = w, h = 4, r = 2 }
  local fill = all > 0 and math.floor(w * math.max(0, math.min(1, have / all))) or 0
  if fill > 0 then out[#out + 1] = { rect = colour, x = x, y = y, w = fill, h = 4, r = 2 } end
end

-- v = { states (Trophies.state), page, index }; `kit` gleaming_ui's exports.
function View.view(v, kit)
  local out = {}
  local C, Draw, SmallFont = kit.Palette.COL, kit.Draw, kit.SmallFont
  local states = v.states or {}
  local page, index = v.page or 1, v.index or 1
  local pages = Trophies.pages(#states)
  -- The case.
  local h = View.CASE_END - View.CASE_Y + 1
  out[#out + 1] = { rect = WALL, x = 0, y = View.CASE_Y, w = 160, h = h }
  for x = 0, 159, 8 do out[#out + 1] = { rect = WALL2, x = x, y = View.CASE_Y, w = 1, h = h } end
  out[#out + 1] = { rect = PLANK2, x = 0, y = View.CASE_Y, w = 4, h = h }
  out[#out + 1] = { rect = PLANK2, x = 156, y = View.CASE_Y, w = 4, h = h }
  local first = (page - 1) * Trophies.PER_PAGE
  for k = 1, Trophies.PER_PAGE do
    local s = states[first + k]
    if not s then break end
    local cx, by = View.slot(k)
    local ped = s.won and PLANK2 or SIL
    out[#out + 1] = { rect = ped, x = cx - 6, y = by - 4, w = 12, h = 3 }
    out[#out + 1] = { rect = ped, x = cx - 4, y = by - 6, w = 8, h = 2 }
    local rows = Figures[s.trophy.figure] or Figures.Mark
    out[#out + 1] = { glyph = rows, x = cx - 9, y = by - 24, inks = View.inks(s.colour), figure = s.trophy.figure }
  end
  for row = 0, 2 do
    local y = View.BOARD_Y + row * View.BOARD_GAP - 1
    out[#out + 1] = { rect = PLANK, x = 0, y = y, w = 160, h = 3 }
    out[#out + 1] = { rect = PLANK2, x = 0, y = y + 3, w = 160, h = 1 }
  end
  local cx, by = View.slot(index)
  out[#out + 1] = { outline = C.pickedOutline, x = cx - 17, y = by - 25, w = 34, h = 27, cursor = true }
  out[#out + 1] = { outline = C.pickedOutline, x = cx - 16, y = by - 24, w = 32, h = 25 }
  -- The footer.
  out[#out + 1] = { rect = C.paper, x = 0, y = View.FOOT_Y, w = 160, h = 144 - View.FOOT_Y }
  out[#out + 1] = { rect = C.rule, x = 0, y = View.FOOT_Y, w = 160, h = 1 }
  local s = states[first + index]
  if s then
    out[#out + 1] = { call = "text", text = s.trophy.name, x = 6, y = View.FOOT_Y + 3, paper = C.paper, ink = C.ink }
    local label = View.tierLabel(s)
    out[#out + 1] = { small = label, x = 154 - SmallFont.width(label), y = View.FOOT_Y + 5,
      colour = s.won and View.GOLD_TEXT or C.grey }
    out[#out + 1] = { small = Draw.fit(s.trophy.what, 148), x = 6, y = View.FOOT_Y + 16, colour = C.grey }
    local p = View.progress(s)
    if p then
      out[#out + 1] = { small = p, x = 6, y = View.FOOT_Y + 27, colour = C.ink }
      if s.nextAt then
        local span = s.nextAt - (s.prevAt or 0)
        meter(out, 64, View.FOOT_Y + 29, 90, (s.value or 0) - (s.prevAt or 0), span, C.blue, C)
      end
    end
  end
  -- The bar last, over everything.
  Draw.bar(out, View.TITLE, View.CHIP, View.ICON, ("%d/%d"):format(Trophies.wonCount(states), #states))
  if pages > 1 then
    for p = 1, pages do
      out[#out + 1] = { rect = p == page and C.white or C.barRule, x = 84 + (p - 1) * 7, y = 8, w = 4, h = 4 }
    end
  end
  return out
end

return View
