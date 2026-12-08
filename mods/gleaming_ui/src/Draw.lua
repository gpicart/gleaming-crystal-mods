-- The draw list (docs/dev/ui-plan.md): how every Gleaming UI screen is
-- drawn.  A screen's view is pure Lua that answers a list of entries in
-- pixels, tested without LOVE; Draw.list draws it.  The other UI mods and
-- the marks of gleaming_comforts, gleaming_evs and gleaming_split build
-- their lists with the pieces below, so they match.
--
-- Entries:
--   { rect = colour, x, y, w, h, r }     a filled rectangle, `r` rounds it
--   { outline = colour, x, y, w, h }     a one-pixel frame
--   { small = text, x, y, colour }       text in the small font
--   { glyph = rows, x, y, colour, inks } a drawing as rows: '#' in
--                                        `colour`, any other letter in
--                                        inks[letter]
--   { hp = 0-1, x, y, w, h, colour }     a bar: dark track, `colour` fill
--   { card = true, x, y, w, h, fill, outline, shadow }
--                                        a card as Font.drawBox draws it
--   { call = name, ... }                 drawn by ctx[name](entry): what a
--                                        screen draws itself (a picture)
--
-- Ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/MonCard.lua, MomentView.lua, BattleCards.lua).  Pure but
-- for Draw.list.
local base = tostring(...):gsub("Draw$", "")
local SmallFont = require(base .. "SmallFont")
local Palette = require(base .. "Palette")
local Card = require(base .. "Card")

local Draw = {}
local C = Palette.COL

Draw.W, Draw.H = 160, 144

-- ------------------------------------------------------------ text

-- `text` cut to `max` pixels of the small font with ".." at its end.
function Draw.fit(text, max)
  text = tostring(text or "")
  if SmallFont.width(text) <= max then return text end
  local out = {}
  for c in SmallFont.chars(text) do
    out[#out + 1] = c
    if SmallFont.width(table.concat(out) .. "..") > max then
      out[#out] = nil
      break
    end
  end
  return (table.concat(out):gsub("%s+$", "")) .. ".."
end

-- "FIRE" -> "Fire", "PSYCHIC_TYPE" -> "Psychic", "CURSE_TYPE" -> "???".
function Draw.typeName(t)
  if t == "CURSE_TYPE" or t == "UNKNOWN_T" then return "???" end
  t = tostring(t or ""):gsub("_TYPE$", ""):gsub("_T$", "")
  return t:sub(1, 1):upper() .. t:sub(2):lower()
end

-- ------------------------------------------------------------ pieces

Draw.PILL_H = 11
Draw.BADGE_H = 9
Draw.BAR_H = 20

function Draw.pillWidth(label)
  return SmallFont.width(label) + 8
end

-- A pill at (x, y): `label` on `colour`, dark or white ink by the colour.
-- Returns its width.
function Draw.pill(out, label, x, y, colour)
  colour = colour or C.grey
  local w = Draw.pillWidth(label)
  out[#out + 1] = { rect = colour, x = x, y = y, w = w, h = Draw.PILL_H, r = 4 }
  out[#out + 1] = { small = label, x = x + 4, y = y + 2, colour = Palette.inkOn(colour) }
  return w
end

-- A type's pill.  Returns its width.
function Draw.typePill(out, t, x, y)
  return Draw.pill(out, Draw.typeName(t), x, y, Palette.type(t))
end

-- The gender's mark and colour, or nil.
function Draw.gender(gender)
  if gender == "male" then return "♂", C.male end
  if gender == "female" then return "♀", C.female end
  return nil
end

-- The engine's status names to the badge's three letters.
local STATUS_KEY = {
  psn = "PSN", poison = "PSN", brn = "BRN", burn = "BRN", frz = "FRZ", freeze = "FRZ",
  par = "PAR", paralysis = "PAR", paralyze = "PAR", slp = "SLP", sleep = "SLP",
  tox = "TOX", toxic = "TOX",
}
-- The badge for a status and the HP: FNT at 0 HP, else the status's, or nil.
function Draw.statusKey(status, hp)
  if hp ~= nil and hp <= 0 then return "FNT" end
  if not status then return nil end
  return STATUS_KEY[tostring(status):lower()]
end

function Draw.badgeWidth(key)
  return SmallFont.width(key) + 4
end

-- A badge with its right edge at `right`: white letters on `colour` (the
-- status's by default).  Returns its left x.
function Draw.badge(out, key, right, y, colour)
  local w = Draw.badgeWidth(key)
  local x = right - w
  out[#out + 1] = { rect = colour or Palette.STATUS[key] or C.grey, x = x, y = y, w = w, h = Draw.BADGE_H, r = 3 }
  out[#out + 1] = { small = key, x = x + 2, y = y + 1, colour = C.white }
  return x
end

-- The HP bar: its fill is hp/maxHp, its colour Crystal's for that much.
function Draw.hpBar(out, x, y, w, hp, maxHp)
  local frac = (maxHp and maxHp > 0) and math.max(0, math.min(1, (hp or 0) / maxHp)) or 0
  out[#out + 1] = { hp = frac, x = x, y = y, w = w, h = 5, colour = Palette.hp(frac) }
end

-- A card at pixel rectangle (x, y, w, h); `fill` and `outline` replace the
-- card's white and navy.
function Draw.card(out, x, y, w, h, fill, outline, shadow)
  out[#out + 1] = { card = true, x = x, y = y, w = w, h = h, fill = fill, outline = outline, shadow = shadow }
end

-- The dark top bar of a screen, 20 pixels: a chip of `colour` holding
-- `icon` (rows, white) and `label`, and `note` at the right in the bar's
-- dim ink ("B Back", "1/6").
function Draw.bar(out, label, colour, icon, note)
  out[#out + 1] = { rect = C.bar, x = 0, y = 0, w = Draw.W, h = Draw.BAR_H }
  out[#out + 1] = { rect = C.barRule, x = 0, y = Draw.BAR_H - 1, w = Draw.W, h = 1 }
  label = tostring(label or "")
  local iconW = icon and #icon[1] + 3 or 0
  local w = SmallFont.width(label) + iconW + 8
  out[#out + 1] = { rect = colour or C.blue, x = 3, y = 3, w = w, h = 13, r = 4 }
  if icon then
    out[#out + 1] = { glyph = icon, x = 7, y = 3 + math.floor((13 - #icon) / 2), colour = C.white }
  end
  out[#out + 1] = { small = label, x = 7 + iconW, y = 6, colour = Palette.inkOn(colour or C.blue) }
  if note and note ~= "" then
    note = Draw.fit(note, Draw.W - w - 12)
    out[#out + 1] = { small = note, x = Draw.W - 5 - SmallFont.width(note), y = 6, colour = C.barNote }
  end
end

-- A button: a panel with its label centred in the small font; `lit` is the
-- picked one (the highlight and the orange outline).
function Draw.button(out, x, y, w, h, label, lit)
  out[#out + 1] = { rect = lit and C.pickedOutline or C.rule, x = x, y = y, w = w, h = h, r = 3 }
  out[#out + 1] = { rect = lit and C.picked or C.panel, x = x + 1, y = y + 1, w = w - 2, h = h - 2, r = 2 }
  local text = Draw.fit(label, w - 6)
  out[#out + 1] = { small = text, x = x + math.floor((w - SmallFont.width(text)) / 2),
    y = y + math.floor((h - SmallFont.HEIGHT) / 2), colour = C.ink }
end

-- ------------------------------------------------------------ drawing

local function setColour(c)
  love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
end

-- '#' in `colour`, any other letter in `inks[letter]` (when given).
local function pixels(rows, x, y, colour, inks)
  for r, line in ipairs(rows) do
    for q = 1, #line do
      local ch = line:sub(q, q)
      local ink = (ch == "#" and colour) or (inks and inks[ch])
      if ink then
        setColour(ink)
        love.graphics.rectangle("fill", x + q - 1, y + r - 1, 1, 1)
      end
    end
  end
end

-- Draws a list.  `ctx[name](entry)` draws a { call = name } entry.
function Draw.list(list, ctx)
  ctx = ctx or {}
  local G = love.graphics
  for _, d in ipairs(list) do
    if d.rect then
      setColour(d.rect)
      if d.r then G.rectangle("fill", d.x, d.y, d.w, d.h, d.r, d.r)
      else G.rectangle("fill", d.x, d.y, d.w, d.h) end
    elseif d.small then
      SmallFont.print(d.small, d.x, d.y, d.colour or C.ink)
    elseif d.glyph then
      pixels(d.glyph, d.x, d.y, d.colour or C.ink, d.inks)
    elseif d.outline then
      setColour(d.outline)
      G.rectangle("fill", d.x, d.y, d.w, 1)
      G.rectangle("fill", d.x, d.y + d.h - 1, d.w, 1)
      G.rectangle("fill", d.x, d.y, 1, d.h)
      G.rectangle("fill", d.x + d.w - 1, d.y, 1, d.h)
    elseif d.hp then
      setColour(C.ink)
      G.rectangle("fill", d.x, d.y, d.w, d.h, 2, 2)
      setColour(C.track)
      G.rectangle("fill", d.x + 1, d.y + 1, d.w - 2, d.h - 2)
      local fill = math.floor((d.w - 2) * math.max(0, math.min(1, d.hp)) + 0.5)
      if d.hp > 0 and fill < 1 then fill = 1 end
      if fill > 0 then
        setColour(d.colour or C.green)
        G.rectangle("fill", d.x + 1, d.y + 1, fill, d.h - 2)
      end
    elseif d.card then
      Card.drawPixels(d.x, d.y, d.w, d.h, { fill = d.fill, outline = d.outline, shadow = d.shadow })
    elseif d.call then
      if ctx[d.call] then ctx[d.call](d) end
    end
  end
  G.setColor(1, 1, 1, 1)
end

return Draw
