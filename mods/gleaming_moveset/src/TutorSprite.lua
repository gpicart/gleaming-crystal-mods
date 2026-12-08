-- The move tutors' sprite (docs/dev/moveset-plan.md, PR 13): every person
-- who teaches a move wears it, so a tutor is known from far away
-- (gpicart, 2026-12-08).  It is Gleaming Crystal's own drawing, carried
-- over as it is there: a mortarboard and a gown, with shoes, in purple.
--
--   * The sheet: six 16x16 frames in the four shades of every overworld
--     sheet (white is colour 0), in the engine's order: standing down, up
--     and left, then walking down, up and left (the engine flips the left
--     frames for right and the walking frames for the other step).  It is
--     drawn from the rows below when the engine first asks for it
--     (Assets.compose): no picture file is shipped.
--   * The record: a copy of Crystal's SPRITE_SAGE (a walking person) on
--     that sheet, in the game's `sprites`.
--   * The colour: Crystal's people have eight palettes and none is purple,
--     so a ninth is added to the game's object palettes, for every time of
--     day: the slot of PAL_OW_RED's white, skin and black, with a purple of
--     its own for the gown.
--   * Who wears it: the five new tutors (src/Places.lua) and every person
--     of Crystal's maps whose script reaches `special MoveTutor` (Goldenrod
--     City's tutor).
local TutorSprite = {}

TutorSprite.NAME = "SPRITE_GLEAMING_MOVE_TUTOR"
TutorSprite.BASE = "SPRITE_SAGE"
TutorSprite.IMAGE = "gleaming_moveset/move_tutor.png"
TutorSprite.FRAMES = 6
-- The ninth object palette (id 8; Crystal's are 0 to 7).
TutorSprite.PALETTE_ID = 8
TutorSprite.PALETTE_NAME = "PAL_OW_GLEAMING_PURPLE"
TutorSprite.PURPLE = { 140, 70, 200 }
TutorSprite.SPECIAL = "MoveTutor"

-- "." white, "l" light (skin), "d" dark (the gown), "#" black.
local FRONT = {
  "......####......",
  "...##########...",
  ".##############.",
  "...##########.#.",
  "...#dddddddd#.#.",
  "..############d.",
  ".#l#dllddlld#l#.",
  ".#llll#ll#llll#.",
  "..##ll#ll#ll##..",
  "..###llddll###..",
  ".#dd##llll##dd#.",
  ".#dd#d#ll#d#dd#.",
  "..###dd##dd###..",
  "...#dddddddd#...",
  "...#l######l#...",
  "....###..###....",
}
local BACK = {
  "......####......",
  "...##########...",
  ".##############.",
  ".#.##########...",
  ".#.#dddddddd#...",
  ".d############..",
  ".#l#dddddddd#l#.",
  ".#llddddddddll#.",
  "..##lddddddl##..",
  "..###llllll###..",
  ".#dd########dd#.",
  ".#dd#dddddd#dd#.",
  "..###dddddd###..",
  "...#dddddddd#...",
  "...#l######l#...",
  "....###..###....",
}
local LEFT = {
  "......####......",
  "...##########...",
  ".##############.",
  ".#.##########...",
  ".#.#dddddddd#...",
  ".d.##########...",
  "...#dllddddd#...",
  "...#l#lldddd#...",
  "...#l#lldlld#...",
  "....#ddllll#....",
  ".....#ldl##.....",
  "....##dddd##....",
  "....#dllddd#....",
  "....#dllddd#....",
  "....#######.....",
  "...#ll#####.....",
}

-- A walking frame: the standing one a pixel lower (its lowest rows dropped
-- for a gown's hem and one shoe; the other foot is up).
local function walking(stand, feet)
  local out = { ("."):rep(16) }
  for i = 1, 12 do out[#out + 1] = stand[i] end
  for _, row in ipairs(feet) do out[#out + 1] = row end
  return out
end

TutorSprite.FRAMES_ROWS = {
  FRONT, BACK, LEFT,
  walking(FRONT, { "...#dddddddd#...", "...#l#####.##...", "....###........." }),
  walking(BACK, { "...#dddddddd#...", "...#l#####.##...", "....###........." }),
  walking(LEFT, { "...#dlldddd##...", "..#ll#######....", "..####...###...." }),
}
TutorSprite.SHADES = { ["."] = 1, l = 2 / 3, d = 1 / 3, ["#"] = 0 }

-- The sheet: 16 x 96, the six frames.
function TutorSprite.bake(newImageData)
  local out = newImageData(16, 16 * TutorSprite.FRAMES)
  for frame, rows in ipairs(TutorSprite.FRAMES_ROWS) do
    for y, row in ipairs(rows) do
      for x = 1, 16 do
        local v = TutorSprite.SHADES[row:sub(x, x)] or 1
        out:setPixel(x - 1, (frame - 1) * 16 + y - 1, v, v, v, 1)
      end
    end
  end
  return out
end

-- The sheet is built the first time the engine loads it.
function TutorSprite.install(Assets, newImageData)
  Assets.compose(TutorSprite.IMAGE, function() return TutorSprite.bake(newImageData) end)
end

-- The record: SPRITE_SAGE's, on the sheet and the ninth palette.  Nil when
-- the game has no SPRITE_SAGE to copy.
function TutorSprite.record(sprites)
  local base = sprites and sprites[TutorSprite.BASE]
  if type(base) ~= "table" then return nil end
  local def = {}
  for k, v in pairs(base) do def[k] = v end
  def.id, def.image = TutorSprite.NAME, TutorSprite.IMAGE
  def.palette, def.paletteId = TutorSprite.PALETTE_NAME, TutorSprite.PALETTE_ID
  def.source = "gleaming_moveset"
  return def
end

-- The ninth palette of every time of day: a copy of the first (white, skin,
-- the clothes' colour, black) with the gown purple.
function TutorSprite.addPalette(palettes)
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
      slot[3] = { unpack(TutorSprite.PURPLE) }
      set[TutorSprite.PALETTE_ID + 1] = slot
      added = added + 1
    end
  end
  return added
end

-- An object in the tutors' clothes.  The palette byte goes to 0 so the
-- sprite's own (the ninth) is used: a non-zero byte only reaches eight.
function TutorSprite.dress(obj)
  obj.sprite = TutorSprite.NAME
  obj.spriteId = nil
  obj.palette = 0
  return obj
end

-- The script keys a script reaches: its own rows, and every row's
-- `script` (jumps, calls, the branches of a test), followed once each.
local function reaches(scripts, key, wanted)
  local seen, todo = {}, { key }
  while #todo > 0 do
    local k = table.remove(todo)
    if k and not seen[k] then
      seen[k] = true
      local rows = scripts[k]
      for _, row in ipairs(type(rows) == "table" and rows or {}) do
        if type(row) == "table" then
          if wanted(row) then return true end
          if type(row.script) == "string" then todo[#todo + 1] = row.script end
        end
      end
    end
  end
  return false
end

-- Does `obj` teach a move?  Its script reaches `special MoveTutor`.
function TutorSprite.isTutor(obj, scripts, specialId)
  if not (specialId and type(obj) == "table" and obj.scriptKey and scripts) then return false end
  return reaches(scripts, obj.scriptKey, function(row)
    return row.op == "special" and row.id == specialId
  end)
end

-- The game's number for `special MoveTutor`, from its order of specials.
function TutorSprite.specialId(constants)
  local order = constants and constants.specialOrder
  for i, name in ipairs(type(order) == "table" and order or {}) do
    if name == TutorSprite.SPECIAL then return i - 1 end
  end
  return nil
end

-- Everything in place on the game's data: the record, the palette, and
-- Crystal's tutors dressed.  Answers how many of Crystal's people were
-- dressed (nil when the record could not be made).  Running it twice
-- changes nothing more.
function TutorSprite.apply(data)
  local def = TutorSprite.record(data and data.gen2Sprites)
  if not def then return nil end
  data.gen2Sprites[TutorSprite.NAME] = def
  TutorSprite.addPalette(data.gen2Palettes)
  local id = TutorSprite.specialId(data.gen2Constants)
  local dressed = 0
  for _, map in pairs(data.gen2Maps or {}) do
    for _, obj in ipairs(type(map) == "table" and map.objects or {}) do
      if TutorSprite.isTutor(obj, data.gen2Scripts, id) then
        TutorSprite.dress(obj)
        dressed = dressed + 1
      end
    end
  end
  return dressed
end

return TutorSprite
