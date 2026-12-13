-- The garden's own tiles (docs/dev/house-plan.md, decision 13; pull
-- request 5): Crystal has no tilled soil and no fruit tree drawn on a map,
-- so the yard's plots get tiles drawn here, in code, in Crystal's four
-- shades, and put in free slots of the Johto tileset's sheet.
--
--   Tiles.ART                  the pictures: a 16 by 16 cell each, a
--                              character a pixel (0 lightest .. 3 darkest)
--   Tiles.PALETTE_FROM         which Crystal tile lends each half its
--                              palette (the soil's brown, the flowers' red)
--   Tiles.ids(cell)            the four tile ids of a cell, TL TR BL BR
--   Tiles.install(ts)          their palettes in the tileset
--   Tiles.repaint(atlas, per)  the game's sheet with them drawn in (main.lua
--                              puts it where the game keeps the tileset's
--                              picture, World:atlasFor)
--
-- A tile has one palette, so a cell is two halves: the tree's crown in the
-- flowers' palette (pink blossom, red fruit), everything else in the
-- soil's.  Nothing of the ROM is here; the sheet is the player's own,
-- copied at run time.
local Tiles = {}

-- Free slots of the 256-tile sheet (bank 0 past what Crystal fills).
Tiles.FIRST = 0xe0
Tiles.CELLS = { "soil", "sprout", "tree", "ground" }

-- Which Crystal tile's palette each half wears: the soil's (0x48, the
-- mountains' brown) and the flowers' (0x03).
Tiles.PALETTE_FROM = { soil = 0x48, crown = 0x03 }

-- Two grounds: the plain earth you walk on between the plots (flat, light,
-- a pebble here and there) and a plot's bed (a dark rim round raised
-- furrows), so a plot never looks like the path beside it.
Tiles.ART = {}
Tiles.ART.ground = {
  "1111111111111111",
  "1111111101111111",
  "1121111111111111",
  "1111111111111211",
  "1111011111111111",
  "1111111111111111",
  "1111111112111111",
  "1111111111110111",
  "1111111111111111",
  "1011111111111111",
  "1111111211111111",
  "1111111111111111",
  "1111111111101111",
  "1112111111111111",
  "1111111111111121",
  "1111111111111111",
}
Tiles.ART.soil = {
  "1333333333333331",
  "3322222222222233",
  "3211111111111123",
  "3222222222222223",
  "3233333333333323",
  "3211111111111123",
  "3222222222222223",
  "3233333333333323",
  "3211111111111123",
  "3222222222222223",
  "3233333333333323",
  "3211111111111123",
  "3222222222222223",
  "3233333333333323",
  "3322222222222233",
  "1333333333333331",
}

-- A picture drawn over the bed, from its row `from` (1 when left out):
-- '.' keeps the bed's pixel.
local function onBed(over, from)
  local out = {}
  for y = 1, #over do
    local bed, row, line = Tiles.ART.soil[(from or 1) + y - 1], over[y], {}
    for x = 1, 16 do
      local c = row:sub(x, x)
      line[x] = c == "." and bed:sub(x, x) or c
    end
    out[y] = table.concat(line)
  end
  return out
end

Tiles.ART.sprout = onBed({
  "................",
  "................",
  "..........333...",
  ".........30003..",
  "..33311130000311",
  ".3000313000031..",
  ".3000033033333..",
  "..300003302.....",
  "....3333033.....",
  ".......33.......",
  ".......33.......",
  "......3333......",
  "................",
  "................",
  "................",
  "................",
})
-- The crown (top half) in the flowers' palette: 0 the light ground, 1
-- pink blossom, 2 red fruit, 3 the outline.  The trunk (bottom half) on
-- the bed.
Tiles.ART.tree = {
  "0000333333330000",
  "0033111111113300",
  "0311221111111130",
  "3111221111122113",
  "3111111211122113",
  "3112211111111113",
  "3112211112211113",
  "0311111112211130",
}
for y, row in ipairs(onBed({
  "......3333......",
  ".....333333.....",
  "......3333......",
  "......3333......",
  "......3333......",
  ".....333333.....",
  "....3332233.....",
  "................",
}, 9)) do Tiles.ART.tree[8 + y] = row end
-- Which half of each cell is the crown's (its top two tiles).
Tiles.CROWN = { tree = true }

-- The tile ids of a cell: TL, TR, BL, BR.
function Tiles.ids(cell)
  for k, name in ipairs(Tiles.CELLS) do
    if name == cell then
      local first = Tiles.FIRST + (k - 1) * 4
      return { first, first + 1, first + 2, first + 3 }
    end
  end
  return nil
end

-- The 8 by 8 pixels of one quarter of a cell (1 TL, 2 TR, 3 BL, 4 BR), a
-- shade a pixel.
function Tiles.quarter(cell, q)
  local art = Tiles.ART[cell]
  local x0, y0 = (q - 1) % 2 * 8, math.floor((q - 1) / 2) * 8
  local out = {}
  for y = 1, 8 do
    local row = art[y0 + y]
    local line = {}
    for x = 1, 8 do line[x] = tonumber(row:sub(x0 + x, x0 + x)) end
    out[y] = line
  end
  return out
end

-- The sheet's grey for a shade: 0 white .. 3 black, as the game's sheets
-- are drawn (the palette is put on when the map is baked).
function Tiles.grey(shade) return (3 - shade) * 85 / 255 end

-- Whether the tileset knows them (their palettes are in).
function Tiles.installed(ts) return type(ts) == "table" and ts.gleamingHouseTiles == true end

-- Their palettes in the tileset: the soil's half and the crown's half each
-- wear a Crystal tile's.  Again on every call.
function Tiles.install(ts)
  if type(ts) ~= "table" then return false end
  ts.tileAttrs = ts.tileAttrs or {}
  local function attr(from)
    local a = ts.tileAttrs[from + 1]
    local pal = (a and a.palette) or (ts.tilePalettes and ts.tilePalettes[from + 1]) or 1
    return { palette = pal, vramBank = 0, priority = false, xFlip = false, yFlip = false }
  end
  for _, cell in ipairs(Tiles.CELLS) do
    local ids = Tiles.ids(cell)
    for q = 1, 4 do
      local crown = Tiles.CROWN[cell] and q <= 2
      ts.tileAttrs[ids[q] + 1] = attr(crown and Tiles.PALETTE_FROM.crown or Tiles.PALETTE_FROM.soil)
    end
  end
  ts.gleamingHouseTiles = true
  return true
end

-- Draws them into a picture of the sheet (an ImageData, or anything with
-- setPixel(x, y, r, g, b, a)); `per` tiles a row.
function Tiles.paint(data, per)
  per = per or 16
  for _, cell in ipairs(Tiles.CELLS) do
    local ids = Tiles.ids(cell)
    for q = 1, 4 do
      local px = Tiles.quarter(cell, q)
      local tx, ty = (ids[q] % per) * 8, math.floor(ids[q] / per) * 8
      for y = 1, 8 do
        for x = 1, 8 do
          local g = Tiles.grey(px[y][x])
          data:setPixel(tx + x - 1, ty + y - 1, g, g, g, 1)
        end
      end
    end
  end
  return data
end

-- The game's sheet as drawn (a LOVE Image, roofs recoloured and all) with
-- them painted in: a new Image.  Needs LOVE's graphics.
function Tiles.repaint(atlas, per)
  local w, h = atlas:getDimensions()
  local canvas = love.graphics.newCanvas(w, h)
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setBlendMode("replace")
  love.graphics.draw(atlas, 0, 0)
  love.graphics.pop()
  local data = Tiles.paint(canvas:newImageData(), per)
  local image = love.graphics.newImage(data)
  image:setFilter("nearest", "nearest")
  return image
end

return Tiles
