-- Gleaming UI's colours, one table for every screen of the five mods
-- (docs/dev/ui-plan.md): the card's own, the ink and greys of the text, the
-- dark top bar, the HP bar's three colours, the genders and the status
-- badges.  Values 0-255.  Gleaming Crystal's colours, typed by hand.
local Palette = {}

local C = {
  -- The card (Font.drawBox on FRAME GLEAMING).  The fill is pure white:
  -- the engine prints most boxes' text through the box palette, which
  -- paints its colour 0 (white) behind every string, so any other white
  -- would show each string as a rectangle.
  paper = { 255, 255, 255 }, outline = { 32, 36, 56 }, shadow = { 150, 156, 176 }, arrow = { 40, 80, 184 },
  -- Text and rules.
  ink = { 24, 24, 32 }, grey = { 120, 128, 144 }, rule = { 200, 208, 220 }, white = { 248, 248, 248 },
  faint = { 168, 172, 184 },
  -- Panels inside a screen, the picked row and its outline.
  panel = { 236, 240, 246 }, picked = { 255, 232, 160 }, pickedOutline = { 248, 128, 16 },
  moving = { 88, 160, 248 },
  -- The dark top bar, its bottom rule and its dim label.
  bar = { 32, 36, 56 }, barRule = { 72, 78, 104 }, barNote = { 176, 184, 208 },
  -- The HP bar: its track and its three fills; the experience bar.
  track = { 88, 92, 108 }, green = { 48, 184, 72 }, yellow = { 232, 184, 40 }, red = { 224, 72, 56 },
  exp = { 64, 144, 248 }, blue = { 64, 144, 248 },
  -- Marks.
  gold = { 255, 200, 64 }, male = { 64, 136, 232 }, female = { 232, 88, 112 },
}
Palette.COL = C

-- The status badges' colours (PSN, PAR...), and FNT.
Palette.STATUS = {
  PSN = { 216, 96, 216 }, TOX = { 168, 64, 168 }, PAR = { 216, 168, 32 }, SLP = { 136, 136, 144 },
  BRN = { 232, 96, 48 }, FRZ = { 72, 160, 224 }, FNT = { 96, 96, 96 },
}

-- The types' colours, for pills.  Crystal's seventeen types, plus FAIRY
-- for Gleaming Moveset; any other type is grey.
Palette.TYPES = {
  NORMAL = { 168, 168, 120 }, FIGHTING = { 192, 48, 40 }, FLYING = { 168, 144, 240 },
  POISON = { 160, 64, 160 }, GROUND = { 224, 192, 104 }, ROCK = { 184, 160, 56 },
  BUG = { 168, 184, 32 }, GHOST = { 112, 88, 152 }, STEEL = { 184, 184, 208 },
  FIRE = { 240, 128, 48 }, WATER = { 104, 144, 240 }, GRASS = { 120, 200, 80 },
  ELECTRIC = { 248, 208, 48 }, PSYCHIC_TYPE = { 248, 88, 136 }, ICE = { 152, 216, 216 },
  DRAGON = { 112, 56, 248 }, DARK = { 112, 88, 72 }, FAIRY = { 238, 153, 172 },
  CURSE_TYPE = { 104, 160, 144 },
}

-- A type constant's colour ("FIRE", "PSYCHIC_TYPE"; "PSYCHIC" reads as the
-- type too).
function Palette.type(t)
  t = tostring(t or "")
  return Palette.TYPES[t] or Palette.TYPES[t .. "_TYPE"] or C.grey
end

-- The HP bar's colour by how full it is, Crystal's thresholds (GetHPPal):
-- green from 25 of 48 pixels, yellow from 10, red below.  `frac` 0-1.
function Palette.hp(frac)
  local px = math.floor((tonumber(frac) or 0) * 48)
  if px >= 25 then return C.green end
  if px >= 10 then return C.yellow end
  return C.red
end

-- Dark ink on a light colour, white on a dark one.
function Palette.inkOn(c)
  local lum = 0.299 * c[1] + 0.587 * c[2] + 0.114 * c[3]
  return lum > 160 and C.ink or C.white
end

-- `c` mixed with white: `parts` of white to one of `c`.
function Palette.tint(c, parts)
  local function mix(v) return math.floor((v + 255 * parts) / (parts + 1)) end
  return { mix(c[1]), mix(c[2]), mix(c[3]) }
end

return Palette
