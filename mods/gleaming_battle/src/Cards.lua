-- The battle's HUD as cards (docs/dev/ui-plan.md, gleaming_battle PR 1),
-- ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/BattleCards.lua).
--
-- A card for each Pokemon: a navy bar with the name, the gender and the
-- shiny star; under it the level and the HP bar, and on the player's card
-- the HP numbers and a thin line of experience.  The status is a badge
-- hanging over the card's top right corner.  Before a trainer's first
-- send-out a short card holds the six balls.
--
-- Pure: every function answers a draw list in GB pixels, in gleaming_ui's
-- format (its Draw.list draws it), built with gleaming_ui's pieces handed in
-- as `kit` ({ Draw, Palette, SmallFont }).  Three entries are drawn by the
-- battle itself, as { call = ... } entries:
--   { call = "text", text, x, y, ink }   the game's 8x8 font, `ink` on the
--                                        bar's navy (the name, the gender)
--   { call = "balls", side, x, y }       a trainer's six balls, in the
--                                        game's own ball tiles
local Cards = {}
local here = (...):gsub("Cards$", "")
local Moves = require(here .. "Moves")

Cards.W = 104
Cards.ENEMY_H = 24
Cards.PLAYER_H = 32
Cards.BALLS_H = 14
Cards.BAR_H = 12
Cards.RADIUS = 4
-- Crystal's HP bar is 48 pixels long (HpBar.LENGTH_PX).
Cards.HP_PX = 48
-- How far the status badge rises over the card's top edge.
Cards.BADGE_RISE = 8
-- The frame's side margin and the gap over the bottom zone (the menu and
-- the message box, 48 pixels), in GB pixels.
Cards.MARGIN = 4
Cards.GAP = 6
Cards.BOTTOM_H = 48
-- Where a card is drawn on its own canvas: room for the badge over its top
-- and the shadow under it.
Cards.CAPTURE_X, Cards.CAPTURE_Y = 8, 12
-- How far the weather square tucks under the foe's card.
Cards.WEATHER_TUCK = 3
-- A stat tag's pill (gleaming_ui's Draw.PILL_H).
Cards.TAG_H = 11

local STAR = { "...#...", "..###..", "#######", ".#####.", "..###..", ".##.##.", "##...##" }
local BALL = { ".#####.", "#rrrrr#", "#rrrrr#", "#######", "#wwwww#", "#wwwww#", ".#####." }
Cards.STAR, Cards.BALL = STAR, BALL
-- The stat arrows by a name (PR 3): up green, down red.
Cards.ARROWS = {
  up = { "..#..", ".###.", "#####", ".###.", ".###.", ".###." },
  down = { ".###.", ".###.", ".###.", "#####", ".###.", "..#.." },
}
Cards.ARROW_COL = { up = { 56, 200, 88 }, down = { 240, 80, 64 } }

-- The game's font is eight pixels a character.
function Cards.measure(text)
  local n = 0
  for _ in tostring(text or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 end
  return n * 8
end

local function body(kit, out, x, y, h)
  local C = kit.Palette.COL
  kit.Draw.card(out, x, y, Cards.W, h)
  -- The bar: rounded on top, square where it meets the body.
  out[#out + 1] = { rect = C.outline, x = x, y = y, w = Cards.W, h = Cards.BAR_H, r = Cards.RADIUS }
  out[#out + 1] = { rect = C.outline, x = x, y = y + Cards.BAR_H - 5, w = Cards.W, h = 5 }
end

-- The name, gender and star on the bar.
local function title(kit, out, m, x, y)
  local C = kit.Palette.COL
  local name = tostring(m.name or "?")
  local mark, colour = kit.Draw.gender(m.gender)
  -- A long name (ten letters and a gender, on the flat screen's narrower
  -- card) starts nearer the left edge to stay on the bar.
  local arrows = (m.up and 6 or 0) + (m.down and 6 or 0)
  local total = Cards.measure(name) + (mark and 8 or 0) + (m.shiny and 9 or 0) + (arrows > 0 and arrows + 1 or 0)
  local tx = math.max(x + 2, math.min(x + 5, x + Cards.W - 2 - total))
  out[#out + 1] = { call = "text", text = name, x = tx, y = y + 2, ink = C.white }
  local nx = tx + Cards.measure(name)
  if mark then
    out[#out + 1] = { call = "text", text = mark, x = nx, y = y + 2, ink = colour, gender = m.gender }
    nx = nx + 8
  end
  if m.shiny then
    out[#out + 1] = { glyph = STAR, x = nx + 1, y = y + 2, colour = C.gold, star = true }
    nx = nx + 9
  end
  -- gpicart (2026-12-09): a green arrow when a stat is up, a red one when
  -- one is down; START's INFO panel tells which.
  nx = nx + 2
  for _, k in ipairs({ "up", "down" }) do
    if m[k] then
      out[#out + 1] = { glyph = Cards.ARROWS[k], x = nx, y = y + 2, colour = Cards.ARROW_COL[k], arrow = k }
      nx = nx + 6
    end
  end
end

-- The status badge over the card's top right corner, with a rim of the
-- card's white round it; nothing for no status.
function Cards.badge(kit, out, key, x, y)
  if not key then return out end
  local C = kit.Palette.COL
  local right = x + Cards.W - 4
  local by = y - Cards.BADGE_RISE
  local w = kit.Draw.badgeWidth(key)
  out[#out + 1] = { rect = C.paper, x = right - w - 1, y = by - 1, w = w + 2, h = kit.Draw.BADGE_H + 2, r = 4,
    rim = key }
  kit.Draw.badge(out, key, right, by)
  return out
end

local function level(kit, out, m, x, y)
  if m.showLevel == false then return x end
  local text = "Lv" .. tostring(math.floor(tonumber(m.level) or 1))
  out[#out + 1] = { small = text, x = x, y = y, colour = kit.Palette.COL.ink }
  return x + kit.SmallFont.width(text) + 4
end

-- `m` = { name, level, gender ("male", "female" or nil), shiny, status (the
-- badge's key: "PSN", "FNT"...), caught, pixels (the HP bar's fill, of
-- Crystal's 48, as the battle animates it), showLevel }.  (x, y) is
-- the card's top left.
function Cards.enemy(kit, m, x, y)
  local out = {}
  body(kit, out, x, y, Cards.ENEMY_H)
  title(kit, out, m, x, y)
  local by = y + 15
  local lx = x + 5
  if m.caught then
    local C = kit.Palette.COL
    out[#out + 1] = { glyph = BALL, x = lx, y = by - 1, colour = C.ink, inks = { r = C.red, w = C.white },
      caught = true }
    lx = lx + 10
  end
  lx = level(kit, out, m, lx, by - 1)
  kit.Draw.hpBar(out, lx, by, x + Cards.W - 6 - lx, m.pixels or 0, Cards.HP_PX)
  Cards.badge(kit, out, m.status, x, y)
  return out
end

-- `m` adds hp and maxHp (the numbers) and exp (0-1, the line's fill).
function Cards.player(kit, m, x, y)
  local out = {}
  local C = kit.Palette.COL
  local h = Cards.PLAYER_H
  body(kit, out, x, y, h)
  title(kit, out, m, x, y)
  local by = y + 15
  local lx = level(kit, out, m, x + 5, by - 1)
  local nums = ("%d/%d"):format(math.floor(m.hp or 0), math.floor(m.maxHp or 0))
  local nw = kit.SmallFont.width(nums)
  kit.Draw.hpBar(out, lx, by, x + Cards.W - 5 - nw - 4 - lx, m.pixels or 0, Cards.HP_PX)
  out[#out + 1] = { small = nums, x = x + Cards.W - 5 - nw, y = by - 1, colour = C.ink, nums = true }
  -- The experience along the bottom.
  local ew = Cards.W - 11
  out[#out + 1] = { rect = C.rule, x = x + 5, y = y + h - 8, w = ew, h = 2 }
  local fill = math.floor(ew * math.max(0, math.min(1, m.exp or 0)) + 0.5)
  if fill > 0 then out[#out + 1] = { rect = C.exp, x = x + 5, y = y + h - 8, w = fill, h = 2, exp = fill } end
  Cards.badge(kit, out, m.status, x, y)
  return out
end

-- A trainer's party before the first send-out: a short card with the six
-- balls, centred.
function Cards.balls(kit, side, x, y)
  local out = {}
  kit.Draw.card(out, x, y, Cards.W, Cards.BALLS_H)
  out[#out + 1] = { call = "balls", side = side, x = x + math.floor((Cards.W - 48) / 2), y = y + 3 }
  return out
end

-- Runs `fn` with the cards `w` wide (the flat screen's are narrower, to
-- keep off the Pokemon's pictures) and answers what it answers.
function Cards.withWidth(w, fn, ...)
  local was = Cards.W
  Cards.W = w
  local ok, a = pcall(fn, ...)
  Cards.W = was
  if not ok then error(a, 0) end
  return a
end

-- Gleaming Comforts' STAT TAGS as pills in a row from (x, y): `tags` =
-- { { label = "ATK", stage = 2 } } (its StatTags.list).  "Atk+2" on green
-- for a rise, "Spd-1" on red for a fall.
function Cards.tags(kit, tags, x, y, maxW)
  local out = {}
  local C = kit.Palette.COL
  local x0, px, width = x, x, 0
  for _, tag in ipairs(tags or {}) do
    local stage = tonumber(tag.stage) or 0
    if stage ~= 0 then
      local label = tostring(tag.label or "?")
      label = label:sub(1, 1) .. label:sub(2):lower() .. (stage > 0 and "+" or "-") .. tostring(math.abs(stage))
      local pill = {}
      local w = kit.Draw.pill(pill, label, 0, 0, stage > 0 and C.green or C.red)
      -- With `maxW` the pills wrap to a new row past that width.
      if maxW and px > x0 and px - x0 + w > maxW then
        px, y = x0, y + Cards.TAG_H + 2
      end
      for _, d in ipairs(pill) do
        d.x, d.y = d.x + px, d.y + y
        out[#out + 1] = d
      end
      out[#out].tag = label
      width = math.max(width, px - x0 + w)
      px = px + w + 2
    end
  end
  return out, width
end

-- Where the cards go in the voxel mod's HUD frame, `w` x `h` GB pixels
-- (its layout's rectangle, which already keeps a margin over and under):
-- the enemy's at the top left, its badge with room above it; the player's
-- at the right, just over the bottom zone (the menu and the messages),
-- away from the enemy Pokemon.  While the move box is open (PR 2) it sits at
-- the bottom right and the player's card rises over its tab.  The weather
-- square hangs on the enemy's card's right side.
function Cards.layout(w, h)
  local m = Cards.MARGIN
  local movesY = h - Moves.H
  return {
    enemy = { x = m, y = Cards.BADGE_RISE },
    player = { x = w - m - Cards.W, y = h - Cards.BOTTOM_H - Cards.GAP - Cards.PLAYER_H },
    playerMoves = { x = w - m - Cards.W, y = movesY - Moves.TAB_LIFT - Cards.GAP - Cards.PLAYER_H },
    moves = { x = w - m - Moves.W, y = movesY },
    -- The coloured buttons at the bottom right (in place of the menu glass).
    buttons = { x = w - m - 124, y = h - m - 42 },
    -- The INFO chip (PR 3) on the voxel mod's menu's top edge, at its right.
    chip = { x = w - m - 10 - 46, y = h - Cards.BOTTOM_H - 5 },
    -- gpicart (2026-12-09): a square on the foe's card's right side, beside
    -- its status, off the top middle (drawn under the card, which covers
    -- its left edge).
    weather = { x = m + Cards.W - Cards.WEATHER_TUCK, y = Cards.BADGE_RISE },
  }
end

-- The engine's status ids (Battle.STATUSES) to the badge's keys, FNT at 0
-- HP.  `label` is the HUD's own tag for a status a mod added (three
-- letters at most), used when the id is not one of Crystal's.
function Cards.statusKey(kit, status, hp, label)
  local key = kit.Draw.statusKey(status, hp)
  if key then return key end
  if status and type(label) == "string" then
    label = label:gsub("%s+", ""):upper()
    if label ~= "" and #label <= 3 then return label end
  end
  return nil
end

return Cards
