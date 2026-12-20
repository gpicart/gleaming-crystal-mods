-- Nora's and the advisor's sprite, as Gleaming Crystal's (gpicart,
-- 2026-12-20: the house's people as in Gleaming): Polished Crystal's Lady
-- (gfx/sprites/lady.png, Polished Crystal 3.2.3, carried pixel by pixel),
-- Nora in purple and the advisor in teal, Polished's own two colours for
-- them (gfx/overworld/npc_sprites.pal: purple 18,4,18 and teal 3,23,21).
--
--   * The sheet: six 16x16 frames in the four shades of every overworld
--     sheet, in the engine's order (standing down, up, left, then walking
--     down, up, left), drawn from the rows below the first time the engine
--     asks for it (Assets.compose): no picture file is shipped.
--   * The records: copies of Crystal's SPRITE_TEACHER (a standing person)
--     on that sheet, one per colour.
--   * The colours: Crystal's people have eight palettes and none is purple
--     or teal, so two are added to the game's object palettes, for every
--     time of day: the first one's white, skin and black with the clothes'
--     colour of their own.  Ids 15 and 16: 8 is Gleaming Moveset's tutors,
--     9-12 Gleaming Rockets', 13 Gleaming Exp's, 14 Gleaming Wild's.
local LadySprite = {}

LadySprite.BASE = "SPRITE_TEACHER"
LadySprite.IMAGE = "gleaming_house/lady.png"
LadySprite.FRAMES = 6
-- Polished's RGB (0-31) times 255/31.
local function rgb(r, g, b) return { math.floor(r * 255 / 31 + 0.5), math.floor(g * 255 / 31 + 0.5),
  math.floor(b * 255 / 31 + 0.5) } end
LadySprite.PEOPLE = {
  nora = { name = "SPRITE_GLEAMING_NORA", paletteId = 15, paletteName = "PAL_OW_GLEAMING_NORA",
    colour = rgb(18, 4, 18) },
  advisor = { name = "SPRITE_GLEAMING_ADVISOR", paletteId = 16, paletteName = "PAL_OW_GLEAMING_ADVISOR",
    colour = rgb(3, 23, 21) },
}

-- "." white, "l" light, "d" dark (the clothes' colour), "#" black.
LadySprite.FRAMES_ROWS = {
  { -- standing down
    ".....######.....",
    "....#llllll#....",
    "...#llllllll#...",
    ".###dddddddd###.",
    "#lllddddddddlll#",
    ".##llllllllll##.",
    "..############..",
    "..#dll#ll#lld#..",
    "..#dll#ll#lld#..",
    "..###llddll###..",
    "..#ll######ll#..",
    "..#ll#lddl#ll#..",
    "...##llllll##...",
    "...#llllllll#...",
    "....#llllll#....",
    ".....######.....",
  },
  { -- standing up
    ".....######.....",
    "....#llllll#....",
    "...#llllllll#...",
    ".###dddddddd###.",
    "#lllddddddddlll#",
    ".##llllllllll##.",
    "..############..",
    "..#dddddddddd#..",
    "..#dddddddddd#..",
    "..#dddddddddd#..",
    "..#dddddddddd#..",
    "..##dddddddd##..",
    "...###dddd###...",
    "...#ll####ll#...",
    "....#llllll#....",
    ".....######.....",
  },
  { -- standing left
    "....######......",
    "...#llllll#.....",
    "..#ddddllll#....",
    ".##dddddddd#....",
    "#llllldddddd##..",
    ".#####llllllll#.",
    "..#l#l########..",
    "..#l#lldd#dd#...",
    "..#lllldd#dd#...",
    "...#dlld#ddd#...",
    "....#####ddd#...",
    "....#l#ll#d#....",
    "...#ll#ll#d#....",
    "..#llll##l#.....",
    "...#llllll#.....",
    "....######......",
  },
  { -- walking down
    "................",
    ".....######.....",
    "....#llllll#....",
    "...#llllllll#...",
    ".###dddddddd###.",
    "#lllddddddddlll#",
    ".##llllllllll##.",
    "..############..",
    "..#dll#ll#lld#..",
    "..#dll#ll#lld#..",
    ".##l#llddl##d#..",
    ".#dll#####ll##..",
    ".#dd##ldl#ll#...",
    "..##llllll##....",
    "....#lll###.....",
    ".....###........",
  },
  { -- walking up
    "................",
    ".....######.....",
    "....#llllll#....",
    "...#llllllll#...",
    ".###dddddddd###.",
    "#lllddddddddlll#",
    ".##llllllllll##.",
    "..############..",
    "..#dddddddddd#..",
    "..#dddddddddd#..",
    ".#dddddddddd#...",
    ".#ddddddddd##...",
    ".#dddddddd#l#...",
    "..##ddd#####....",
    "....###l###.....",
    ".....###........",
  },
  { -- walking left
    "................",
    "....######......",
    "...#llllll#.....",
    "..#ddddllll#....",
    ".##dddddddd#....",
    "#lllllddddd###..",
    ".#####llllllll#.",
    "..#l#l########..",
    "..#l#lldd#ddd#..",
    "..#lllldd#ddd#..",
    "...#dlld#dddd#..",
    "....#####dddd#..",
    "..##ll#ll#dd#...",
    ".#llll#ll#dd#...",
    "..#llll####d#...",
    "...######..#....",
  },
}
LadySprite.SHADES = { ["."] = 1, l = 2 / 3, d = 1 / 3, ["#"] = 0 }

-- The sheet: 16 x 96, the six frames.
function LadySprite.bake(newImageData)
  local out = newImageData(16, 16 * LadySprite.FRAMES)
  for frame, rows in ipairs(LadySprite.FRAMES_ROWS) do
    for y, row in ipairs(rows) do
      for x = 1, 16 do
        local v = LadySprite.SHADES[row:sub(x, x)] or 1
        out:setPixel(x - 1, (frame - 1) * 16 + y - 1, v, v, v, 1)
      end
    end
  end
  return out
end

-- The sheet is built the first time the engine loads it.
function LadySprite.install(Assets, newImageData)
  Assets.compose(LadySprite.IMAGE, function() return LadySprite.bake(newImageData) end)
end

-- A person's record: SPRITE_TEACHER's, on the sheet and the person's
-- palette.  Nil when the game has no SPRITE_TEACHER to copy.
function LadySprite.record(sprites, who)
  local p = LadySprite.PEOPLE[who]
  local base = sprites and sprites[LadySprite.BASE]
  if not p or type(base) ~= "table" then return nil end
  local def = {}
  for k, v in pairs(base) do def[k] = v end
  def.id, def.image = p.name, LadySprite.IMAGE
  def.palette, def.paletteId = p.paletteName, p.paletteId
  def.source = "gleaming_house"
  return def
end

-- The two palettes for every time of day: a copy of the first (white,
-- skin, the clothes, black) with the clothes in the person's colour.
function LadySprite.addPalettes(palettes)
  local objects = palettes and palettes.objects
  if type(objects) ~= "table" then return 0 end
  local added = 0
  for _, set in pairs(objects) do
    local first = type(set) == "table" and set[1]
    if type(first) == "table" then
      for _, p in pairs(LadySprite.PEOPLE) do
        local slot = {}
        for i, colour in ipairs(first) do
          slot[i] = type(colour) == "table" and { unpack(colour) } or colour
        end
        slot[3] = { unpack(p.colour) }
        set[p.paletteId + 1] = slot
        added = added + 1
      end
    end
  end
  return added
end

-- The records and the palettes on the game's data: answers the sprite
-- names by person ({ nora, advisor }), or nil when they could not be made.
function LadySprite.apply(data)
  local sprites = data and data.gen2Sprites
  local out = {}
  for who, p in pairs(LadySprite.PEOPLE) do
    local def = LadySprite.record(sprites, who)
    if not def then return nil end
    sprites[p.name] = def
    out[who] = p.name
  end
  LadySprite.addPalettes(data.gen2Palettes)
  return out
end

return LadySprite
