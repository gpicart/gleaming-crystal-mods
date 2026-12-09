-- Every bordered box as a card (docs/dev/ui-plan.md, gleaming_ui PR 1).
--
-- Every bordered box Crystal draws (the dialogue box, YES/NO, START, the
-- lists, the marts, the battle's boxes) goes through one engine function,
-- Font.drawBox, straight or through Chrome.paletteBox.  With FRAME on
-- GLEAMING (the default) that function draws a card instead of the frame's
-- tiles: white, rounded corners, a thin navy outline and a soft shadow, all
-- inside the box's tile rectangle, with the world showing at the corners.
-- FRAME CRYSTAL draws Crystal's frame, whichever the OPTION screen's FRAME
-- picked.
--
-- The dialogue box's "more" arrow is the card's blue triangle.
--
-- Ported from Gleaming Crystal's own (gpicart/gleaming-crystal,
-- cart/runtime/ui/BoxCard.lua).  Pure but for the LOVE section.
local Palette = require((tostring(...):gsub("Card$", "Palette")))

local Card = {}

-- The rounded corner, radius 4, row by row from the card's edge: how many
-- pixels are clear before the outline starts (OUTER) and before the fill
-- starts inside the outline (INNER, counted from the outline's inside).
Card.OUTER = { 3, 1, 1 }
Card.INNER = { 2, 1 }

-- The card in a box's tile rectangle, in pixels: inset 2 from the top and
-- left, 4 from the right and bottom (1 of them is the shadow).
function Card.rect(tx, ty, tw, th)
  return tx * 8 + 2, ty * 8 + 2, tw * 8 - 5, th * 8 - 5
end

-- The rows of a rounded shape (x, y, w, h) as rectangles {x, y, w, h}:
-- `insets` says how far in each corner row starts.
function Card.rows(x, y, w, h, insets)
  local out = {}
  local n = #insets
  if w <= 2 * n or h <= 2 * n then
    out[1] = { x, y, w, h }
    return out
  end
  for r = 1, n do
    local i = insets[r]
    out[#out + 1] = { x + i, y + r - 1, w - 2 * i, 1 }
    out[#out + 1] = { x + i, y + h - r, w - 2 * i, 1 }
  end
  out[#out + 1] = { x, y + n, w, h - 2 * n }
  return out
end

local function same(a, b)
  return type(a) == "table" and type(b) == "table" and a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
end

-- The colours of a card drawn over `palette` (a box's GBC palette: colour
-- 1 the paper, 4 the ink) or `fill` (Font.drawBox's own fill), in COLOR
-- mode `mode`: the card's white and navy unless the screen tints its boxes
-- (the Pokegear's cream paper stays cream), and the screen's own four
-- shades in the grey and custom modes (`resolved`).
function Card.colours(palette, fill, mode, resolved)
  local C = Palette.COL
  if mode and mode ~= "gbc" and type(resolved) == "table" and resolved[4] then
    return { fill = resolved[1], outline = resolved[4], shadow = resolved[2] }
  end
  local paper = (type(palette) == "table" and palette[1]) or (type(fill) == "table" and fill) or nil
  local ink = type(palette) == "table" and palette[4] or nil
  local out = { fill = C.paper, outline = C.outline, shadow = C.shadow }
  if paper and paper[1] and not same(paper, { 255, 255, 255 }) then out.fill = paper end
  if ink and ink[1] and not same(ink, { 0, 0, 0 }) then out.outline = ink end
  return out
end

-- The card's rectangles in pixels (x, y, w, h), in drawing order: the
-- shadow, the outline, the fill.  Each is { colour key, rects }.
function Card.layers(x, y, w, h)
  return {
    { "shadow", Card.rows(x + 1, y + 1, w, h, Card.OUTER) },
    { "outline", Card.rows(x, y, w, h, Card.OUTER) },
    { "fill", Card.rows(x + 1, y + 1, w - 2, h - 2, Card.INNER) },
  }
end

-- The "more" arrow at the engine's arrow cell (ax, ay): a 7x4 triangle,
-- as rectangles.
function Card.arrowRows(ax, ay)
  local x, y = ax + 2, ay - 1
  local out = {}
  for row = 0, 3 do out[#out + 1] = { x + row, y + row, 7 - 2 * row, 1 } end
  return out
end

-- ------------------------------------------------------------ LOVE

local function setColour(c)
  love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
end

local function paint(rects)
  for _, r in ipairs(rects) do love.graphics.rectangle("fill", r[1], r[2], r[3], r[4]) end
end

-- A card at pixel rectangle (x, y, w, h) in colours `c` ({ fill, outline,
-- shadow }; the shadow is skipped when `c.shadow` is false).  The other
-- mods draw their own cards with this.
function Card.drawPixels(x, y, w, h, c)
  c = c or {}
  local C = Palette.COL
  if w < 3 or h < 3 then return end
  for _, layer in ipairs(Card.layers(x, y, w, h)) do
    local colour = c[layer[1]]
    if colour == nil then colour = C[layer[1] == "fill" and "paper" or layer[1]] end
    if colour then
      setColour(colour)
      paint(layer[2])
    end
  end
end

-- The card in tile rectangle (tx, ty, tw, th), in colours `c`.
function Card.drawTiles(tx, ty, tw, th, c)
  local x, y, w, h = Card.rect(tx, ty, tw, th)
  Card.drawPixels(x, y, w, h, c)
end

-- The arrow at the engine's arrow cell.
function Card.drawArrow(ax, ay)
  setColour(Palette.COL.arrow)
  paint(Card.arrowRows(ax, ay))
  love.graphics.setColor(1, 1, 1, 1)
end

-- ------------------------------------------------------------ the patches

-- `on()` says whether FRAME is GLEAMING now.  `engine` carries the engine's
-- modules: Font, Chrome, TextBox, GbcPalette, UIVisibility.
function Card.install(Patch, engine, on)
  local Font, Chrome, TextBox = engine.Font, engine.Chrome, engine.TextBox
  local GbcPalette, UIVisibility = engine.GbcPalette, engine.UIVisibility
  -- The palette the box is drawn in, set by Chrome.paletteBox around its
  -- call to Font.drawBox (whose shader the card puts aside).
  local current = nil

  Patch.wrap(Font, "drawBox", "gleaming_ui.card", function(drawBox, tx, ty, tw, th, fill, ...)
    if not on() then return drawBox(tx, ty, tw, th, fill, ...) end
    local G = love.graphics
    local r, g, b, a = G.getColor()
    local shader = G.getShader and G.getShader() or nil
    if shader then G.setShader() end
    local palette = current
    local resolved = GbcPalette and GbcPalette.resolve
      and GbcPalette.resolve(palette or Chrome.DEFAULT_BOX_PALETTE) or nil
    local mode = GbcPalette and (GbcPalette.customRamp and "custom" or GbcPalette.mode) or "gbc"
    Card.drawTiles(tx, ty, tw, th, Card.colours(palette, fill, mode, resolved))
    if shader then G.setShader(shader) end
    G.setColor(r, g, b, a)
  end)

  Patch.wrap(Chrome, "paletteBox", "gleaming_ui.card", function(paletteBox, tx, ty, tw, th, palette, ...)
    local outer = current
    current = palette or Chrome.DEFAULT_BOX_PALETTE
    local ok, err = pcall(paletteBox, tx, ty, tw, th, palette, ...)
    current = outer
    if not ok then error(err, 0) end
  end)

  -- The "more" arrow: Crystal's black arrow sits on the box's bottom edge,
  -- over the card's outline; the card's is a blue triangle inside it,
  -- blinking as Crystal's does.
  Patch.wrap(TextBox, "draw", "gleaming_ui.card", function(draw, self, ...)
    if not on() then return draw(self, ...) end
    local own = rawget(self, "arrowVisible")
    local shows = self:arrowVisible()
    self.arrowVisible = function() return false end
    local ok, a, b = pcall(draw, self, ...)
    self.arrowVisible = own
    if not ok then error(a, 0) end
    if shows and (self.blink or 0) % 32 < 16
      and (not UIVisibility or UIVisibility.bottomVisible(self, true)) then
      Card.drawArrow(self:arrowPos())
    end
    return a, b
  end)
end

return Card
