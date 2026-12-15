-- The candy man's own sprite: Crystal's Super Nerd dressed in ice blue, the
-- colour of the candies, hair to trousers, so he is told apart from the haircut brothers
-- and the three Super Nerd trainers who share the Underground with him
-- (gpicart, 2026-12-15).
--
-- Crystal's Super Nerd is black from the hair to the shoes (only a few
-- pixels take the palette's colour), so an object palette alone hardly
-- shows.  As Gleaming Rockets' executives (src/Sprites.lua there):
--   * the sheet: Crystal's own SPRITE_SUPER_NERD, read from the player's
--     ROM when the engine first asks for it (Assets.compose), its few
--     coloured pixels black, then every black pixel with no white or skin
--     beside it (inside the outline) in the colour: the hair, the shirt and
--     the trousers.  The outline, the eyes and the shoes stay black (only
--     the shirt was not enough: facing left it is a strip of two pixels);
--   * the record: a copy of Crystal's on that sheet, in the game's
--     `sprites`, on an object palette of its own;
--   * the palette: the first of every time of day (white, skin, colour,
--     black) with the ice blue as the colour.  Id 13: Gleaming Moveset's
--     tutors take 8, Gleaming Rockets' executives 9 to 12.
--
-- Pure: the game's tables come in as arguments.
local CandySprite = {}

CandySprite.NAME = "SPRITE_GLEAMING_CANDY_MAN"
CandySprite.BASE = "SPRITE_SUPER_NERD"
CandySprite.IMAGE = "gleaming_exp/candy_man.png"
CandySprite.FRAMES = 6
CandySprite.PALETTE_ID = 13
CandySprite.PALETTE_NAME = "PAL_OW_GLEAMING_CANDY"
-- The candies' ice blue (src/JarScreen.lua, the darker face).
CandySprite.COLOUR = { 0, 168, 200 }
-- "." white, "l" light (skin), "d" the colour, "#" black: a pixel's shade.
local function shadeOf(v)
  if v > 0.9 then return "." elseif v > 0.5 then return "l" elseif v > 0.2 then return "d" end
  return "#"
end
CandySprite.SHADES = { ["."] = 1, l = 2 / 3, d = 1 / 3, ["#"] = 0 }

-- One 16x16 frame as rows of shade letters, recoloured: every coloured
-- pixel black, then every black pixel with no white or skin beside it in
-- the colour.
function CandySprite.recolour(rows)
  local function at(x, y)
    local row = rows[y]
    return row and x >= 1 and x <= 16 and row:sub(x, x) or "."
  end
  local out = {}
  for y = 1, 16 do
    local line = {}
    for x = 1, 16 do
      local c = at(x, y)
      if c == "d" then c = "#" end
      if c == "#" then
        local inside = true
        for _, n in ipairs({ at(x, y - 1), at(x, y + 1), at(x - 1, y), at(x + 1, y) }) do
          if n == "." or n == "l" then inside = false end
        end
        if inside then c = "d" end
      end
      line[x] = c
    end
    out[y] = table.concat(line)
  end
  return out
end

-- The sheet (16 x 96, six frames) from Crystal's, `src` an ImageData.
function CandySprite.bake(src, newImageData)
  local out = newImageData(16, 16 * CandySprite.FRAMES)
  for frame = 0, CandySprite.FRAMES - 1 do
    local rows = {}
    for y = 0, 15 do
      local line = {}
      for x = 0, 15 do line[x + 1] = shadeOf((src:getPixel(x, frame * 16 + y))) end
      rows[y + 1] = table.concat(line)
    end
    for y, row in ipairs(CandySprite.recolour(rows)) do
      for x = 1, 16 do
        local v = CandySprite.SHADES[row:sub(x, x)]
        out:setPixel(x - 1, frame * 16 + y - 1, v, v, v, 1)
      end
    end
  end
  return out
end

-- The record: a copy of Crystal's Super Nerd on the sheet and palette.  Nil
-- when the game has no Super Nerd.
function CandySprite.record(sprites)
  local base = sprites and sprites[CandySprite.BASE]
  if type(base) ~= "table" then return nil end
  local def = {}
  for k, v in pairs(base) do def[k] = v end
  def.id, def.image = CandySprite.NAME, CandySprite.IMAGE
  def.palette, def.paletteId = CandySprite.PALETTE_NAME, CandySprite.PALETTE_ID
  def.source = "gleaming_exp"
  return def
end

-- The palette of every time of day: a copy of the first with the ice blue.
-- Answers how many times of day got it.
function CandySprite.addPalette(palettes)
  local objects = palettes and palettes.objects
  if type(objects) ~= "table" then return 0 end
  local added = 0
  for _, set in pairs(objects) do
    local first = type(set) == "table" and set[1]
    if type(first) == "table" then
      local slot = {}
      for i, colour in ipairs(first) do
        slot[i] = type(colour) == "table" and { unpack(colour) } or colour
      end
      slot[3] = { unpack(CandySprite.COLOUR) }
      set[CandySprite.PALETTE_ID + 1] = slot
      added = added + 1
    end
  end
  return added
end

-- The record and the palette in the game's data; the sprite's name, or the
-- Super Nerd's own when the game has none to copy.  Running it twice
-- changes nothing more.
function CandySprite.apply(data)
  local sprites = data and data.gen2Sprites
  if type(sprites) ~= "table" then return CandySprite.BASE end
  if not sprites[CandySprite.NAME] then
    local def = CandySprite.record(sprites)
    if not def then return CandySprite.BASE end
    sprites[CandySprite.NAME] = def
  end
  CandySprite.addPalette(data.gen2Palettes)
  return CandySprite.NAME
end

return CandySprite
