-- EXECUTIVES on the map: each executive in a sprite of their own colour
-- (docs/dev/rocket-executives-plan.md, "Map sprites").
--
-- Crystal's Rocket sprites are black from the cap to the shoes, with only
-- the face and the hands in the skin colour, so an object palette alone
-- only tints the skin.  Each executive gets their own sprite instead:
--   * the sheet: Crystal's own (SPRITE_ROCKET, SPRITE_ROCKET_GIRL), read
--     from the player's ROM when the engine first asks for it
--     (Assets.compose), with the black inside the head's outline (the cap
--     and the hair) turned to the palette's third colour.  The outline,
--     the eyes and the suit stay black; the girl's grey trim goes black
--     too, so the colour is only the hair's;
--   * the record: a copy of Crystal's on that sheet, in the game's
--     `sprites`, on an object palette of its own;
--   * the palette: Crystal's PAL_OW_RED (white, skin, colour, black) for
--     every time of day, with the executive's hair colour
--     (Executives.PEOPLE) as the colour.  Ids 9 to 12: Gleaming Moveset's
--     tutors take 8;
--   * who wears it: the story's executives standing on the maps (STORY,
--     by trainer row, event flag or place) and the heists' executive
--     (src/Install.lua).  The fake director keeps his disguise.
-- With EXECUTIVES on CRYSTAL everyone is put back as Crystal has them.
--
-- Pure: the game's tables come in as arguments.
local Sprites = {}

Sprites.ORDER = { "ARCHER", "PROTON", "PETREL", "ARIANA" }
Sprites.BASE = { EXECUTIVEM = "SPRITE_ROCKET", EXECUTIVEF = "SPRITE_ROCKET_GIRL" }
Sprites.PALETTE_ID = { ARCHER = 9, PROTON = 10, PETREL = 11, ARIANA = 12 }
Sprites.FRAMES = 6
-- Rows above this one are the head (a walking frame is a row lower).
Sprites.HEAD_ROWS = 10

-- The story's executives on Crystal's maps (pret/pokecrystal maps/*.asm):
-- by their trainer row, by the event flag that shows them, or by where
-- they stand.
Sprites.BY_FLAG = {
  EVENT_TEAM_ROCKET_BASE_B2F_EXECUTIVE = "ARIANA", -- beside Lance
  EVENT_TEAM_ROCKET_BASE_B3F_EXECUTIVE = "PETREL", -- the password
}
Sprites.BY_PLACE = {
  -- The boss of the tower, waiting by the director's desk.
  { map = "RADIO_TOWER_5F", x = 13, y = 5, sprite = "SPRITE_ROCKET", person = "ARCHER" },
}

function Sprites.name(person) return "SPRITE_GLEAMING_" .. person end
function Sprites.image(person) return "gleaming_rockets/executives/sprite_" .. person:lower() .. ".png" end

-- "." white, "l" light (skin), "d" dark, "#" black: a pixel's shade.
local function shadeOf(v)
  if v > 0.9 then return "." elseif v > 0.5 then return "l" elseif v > 0.2 then return "d" end
  return "#"
end
Sprites.SHADES = { ["."] = 1, l = 2 / 3, d = 1 / 3, ["#"] = 0 }

-- One 16x16 frame as rows of shade letters, recoloured: every dark pixel
-- black, then every black pixel of the head with no white or skin beside
-- it (inside the outline, not an eye) dark.  `walking` frames sit a row
-- lower.
function Sprites.recolour(rows, walking)
  local split = Sprites.HEAD_ROWS + (walking and 1 or 0)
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
      if c == "#" and y <= split then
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
-- Frames 4 to 6 are the walking ones.
function Sprites.bake(src, newImageData)
  local out = newImageData(16, 16 * Sprites.FRAMES)
  for frame = 0, Sprites.FRAMES - 1 do
    local rows = {}
    for y = 0, 15 do
      local line = {}
      for x = 0, 15 do line[x + 1] = shadeOf((src:getPixel(x, frame * 16 + y))) end
      rows[y + 1] = table.concat(line)
    end
    for y, row in ipairs(Sprites.recolour(rows, frame >= 3)) do
      for x = 1, 16 do
        local v = Sprites.SHADES[row:sub(x, x)]
        out:setPixel(x - 1, frame * 16 + y - 1, v, v, v, 1)
      end
    end
  end
  return out
end

-- The record of `person`: a copy of Crystal's sprite for their picture,
-- on their sheet and palette.  Nil when the game has no such sprite.
function Sprites.record(sprites, person, pic)
  local base = sprites and sprites[Sprites.BASE[pic]]
  if type(base) ~= "table" then return nil end
  local def = {}
  for k, v in pairs(base) do def[k] = v end
  def.id, def.image = Sprites.name(person), Sprites.image(person)
  def.palette, def.paletteId = "PAL_OW_GLEAMING_" .. person, Sprites.PALETTE_ID[person]
  def.source = "gleaming_rockets"
  return def
end

-- The executives' palettes, every time of day: PAL_OW_RED's with the hair
-- colour.  Answers how many times of day got them.
function Sprites.addPalettes(palettes, people)
  local objects = palettes and palettes.objects
  if type(objects) ~= "table" then return 0 end
  local added = 0
  for _, set in pairs(objects) do
    local first = type(set) == "table" and set[1]
    if type(first) == "table" then
      for _, person in ipairs(Sprites.ORDER) do
        local slot = {}
        for i, colour in ipairs(first) do
          slot[i] = type(colour) == "table" and { unpack(colour) } or colour
        end
        slot[3] = { unpack(people[person].hair) }
        set[Sprites.PALETTE_ID[person] + 1] = slot
      end
      added = added + 1
    end
  end
  return added
end

-- The event flag named `name`'s number (its place in the game's order).
local function flagNumber(constants, name)
  for i, n in ipairs(constants and constants.eventFlagOrder or {}) do
    if n == name then return i - 1 end
  end
  return nil
end

-- Who `obj` (an object of map `mapId`) is, or nil.
function Sprites.who(obj, mapId, classes, flags, story)
  if type(obj) ~= "table" then return nil end
  local t = obj.trainer
  if type(t) == "table" then
    for _, id in ipairs({ "EXECUTIVEM", "EXECUTIVEF" }) do
      local class = classes and classes[id]
      if class and t.class == class.index then
        local row = class.trainers and class.trainers[t.member]
        local person = row and story[row.id]
        if person then return person end
      end
    end
  end
  -- Crystal's objects carry their flag as eventFlag.
  local flag = obj.eventFlag
  if flag ~= nil and flags[flag] then return flags[flag] end
  for _, p in ipairs(Sprites.BY_PLACE) do
    local worn = obj.sprite == p.sprite or obj.sprite == Sprites.name(p.person)
    if mapId == p.map and obj.x == p.x and obj.y == p.y and worn then return p.person end
  end
  return nil
end

-- An object in `person`'s sprite (nil: back to `kept`, Crystal's own).
-- The palette byte goes to 0 so the sprite's own palette is used.
function Sprites.dress(obj, person, kept)
  if person then
    if kept[obj] == nil then kept[obj] = { sprite = obj.sprite, palette = obj.palette } end
    obj.sprite, obj.spriteId, obj.palette = Sprites.name(person), nil, 0
  elseif kept[obj] then
    obj.sprite, obj.spriteId, obj.palette = kept[obj].sprite, nil, kept[obj].palette
  end
  return obj
end

-- Everything in place on the game's data: the records, the palettes, and
-- the story's executives dressed (`named`) or put back.  `kept` keeps
-- Crystal's own sprite and palette byte, by object.  Answers how many
-- objects are executives (nil when no record could be made).  Running it
-- again changes nothing more.
function Sprites.apply(data, people, story, named, kept)
  local sprites = data and data.gen2Sprites
  if type(sprites) ~= "table" then return nil end
  for _, person in ipairs(Sprites.ORDER) do
    local def = Sprites.record(sprites, person, people[person].pic)
    if not def then return nil end
    sprites[def.id] = def
  end
  Sprites.addPalettes(data.gen2Palettes, people)
  local flags = {}
  for name, person in pairs(Sprites.BY_FLAG) do
    local n = flagNumber(data.gen2Constants, name)
    if n then flags[n] = person end
  end
  local classes = data.trainers and data.trainers.classes
  local count = 0
  for mapId, map in pairs(data.gen2Maps or {}) do
    for _, obj in ipairs(type(map) == "table" and map.objects or {}) do
      local person = Sprites.who(obj, mapId, classes, flags, story)
      if person then
        Sprites.dress(obj, named and person or nil, kept)
        count = count + 1
      end
    end
  end
  return count
end

return Sprites
