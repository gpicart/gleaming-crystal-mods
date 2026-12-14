-- The debug menu's look: its colours, the text fitting, the picked row's
-- highlight and the drawing of a draw list.  The same look as Gleaming
-- Crystal's debug menu (its extras' screens), carried over in a few lines.
--
-- A draw list holds { rect = colour, x, y, w, h }, { small = text, x, y,
-- colour } (the small font) and { glyph = rows, x, y, colour } (pixel rows,
-- '#' ink).  Pure but for Look.draw.
local MODULE = ...
local BASE = (MODULE or "src.Look"):gsub("Look$", "")
local SmallFont = require(BASE .. "SmallFont")

local Look = {}

Look.COL = {
  paper = { 248, 248, 248 }, white = { 248, 248, 248 }, ink = { 24, 24, 32 },
  grey = { 120, 128, 144 }, rule = { 200, 208, 220 }, panel = { 236, 240, 246 },
  picked = { 255, 232, 160 }, bar = { 32, 36, 56 }, barRule = { 72, 78, 104 },
  outline = { 248, 128, 16 }, gold = { 232, 176, 48 }, green = { 40, 152, 96 },
  red = { 208, 56, 48 }, tab = { 232, 236, 244 },
}
local COL = Look.COL

Look.CURSOR = { "#...", "##..", "###.", "####", "###.", "##..", "#..." }
Look.DOWN = { "#######", ".#####.", "..###..", "...#..." }
Look.UP = { "...#...", "..###..", ".#####.", "#######" }
Look.LEFT = { "...#", "..##", ".###", "####", ".###", "..##", "...#" }
Look.RIGHT = { "#...", "##..", "###.", "####", "###.", "##..", "#..." }

-- `text` cut to `max` pixels of the small font, with ".." at its end when
-- it is cut.
function Look.fit(text, max)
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

-- The picked row: the highlight across the screen and the cursor.
function Look.hot(out, y, h, w)
  out[#out + 1] = { rect = COL.picked, x = 0, y = y, w = w or 160, h = h }
  out[#out + 1] = { glyph = Look.CURSOR, x = 1, y = y + math.floor((h - 7) / 2), colour = COL.ink }
end

local function setColour(G, c)
  G.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
end

-- Draws a list with `G` (love.graphics by default).
function Look.draw(list, G)
  G = G or love.graphics
  for _, d in ipairs(list) do
    if d.rect then
      setColour(G, d.rect)
      G.rectangle("fill", d.x, d.y, d.w, d.h)
    elseif d.small then
      SmallFont.print(d.small, d.x, d.y, d.colour or COL.ink)
    elseif d.glyph then
      setColour(G, d.colour or COL.ink)
      for r, line in ipairs(d.glyph) do
        for q = 1, #line do
          if line:sub(q, q) == "#" then G.rectangle("fill", d.x + q - 1, d.y + r - 1, 1, 1) end
        end
      end
    end
  end
  G.setColor(1, 1, 1, 1)
end

return Look
