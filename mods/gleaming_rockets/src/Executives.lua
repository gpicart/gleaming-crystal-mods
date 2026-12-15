-- EXECUTIVES: Crystal's four Rocket executives with their names
-- (docs/dev/rocket-executives-plan.md, pull request 1).
--
-- Crystal's executives are "ROCKET EXECUTIVE": two shared pictures (a man
-- and a woman) and no names.  With EXECUTIVES on NAMES:
--   * the class reads EXECUTIVE and each row its executive's name, so the
--     battle says "EXECUTIVE ARCHER wants to battle!" and Gleaming UI's
--     speaker tab shows it for the trainer's lines;
--   * the lines of the four scenes that open their battle from a script
--     (the fake director, the boss of the tower, the hideout's B2F and B3F)
--     carry the same name on the tab (SPEAKERS, by Crystal 1.1's text);
--   * the portrait is Crystal's own picture, read from the player's ROM,
--     with each one's hair colour; Archer's and Ariana's suits light as in
--     the later games, Proton's and Petrel's dark (`paint`).
-- CRYSTAL leaves all of it as Crystal has it.
--
-- Pure: the game's tables come in as arguments.
local Executives = {}

Executives.NAMES = "names"
Executives.CRYSTAL = "crystal"

-- Crystal's own words, put back with CRYSTAL.
Executives.CLASS_NAME = "EXECUTIVE"
Executives.CRYSTAL_CLASS_NAME = "ROCKET"
Executives.CRYSTAL_NAME = "EXECUTIVE"
Executives.CLASSES = { "EXECUTIVEM", "EXECUTIVEF" }

-- The four, by name: the picture they use and their colours.
local LIGHT, DARK = { 216, 216, 224 }, { 64, 56, 72 }
Executives.PEOPLE = {
  ARCHER = { pic = "EXECUTIVEM", hair = { 96, 176, 216 }, suit = LIGHT },
  PROTON = { pic = "EXECUTIVEM", hair = { 72, 168, 96 }, suit = DARK },
  PETREL = { pic = "EXECUTIVEM", hair = { 144, 88, 184 }, suit = DARK },
  ARIANA = { pic = "EXECUTIVEF", hair = { 216, 56, 48 }, suit = LIGHT },
}
Executives.ORDER = { "ARCHER", "PROTON", "PETREL", "ARIANA" }

-- In the heists (pull request 2): the ace's line (src/Teams.lua).
Executives.SIGNATURE = { ARCHER = "houndour", PROTON = "zubat", PETREL = "koffing", ARIANA = "ekans" }

-- Crystal's six executive rows (pret/pokecrystal maps/*.asm), and who each
-- one is (Gleaming Crystal's naming, after the later games).
Executives.STORY = {
  EXECUTIVEF_2 = "ARIANA", -- the hideout's B2F, beside Lance
  EXECUTIVEM_4 = "PETREL", -- the hideout's B3F, the password
  EXECUTIVEM_2 = "PROTON", -- the Radio Tower's 4F
  EXECUTIVEM_3 = "PETREL", -- the Radio Tower's 5F, the fake director
  EXECUTIVEF_1 = "ARIANA", -- the Radio Tower's 5F
  EXECUTIVEM_1 = "ARCHER", -- the Radio Tower's 5F, the boss
}

-- The lines of the scripted scenes (Crystal 1.1's texts, by bank:address)
-- and who says them.  Lance's lines and the real director's are left out.
Executives.SPEAKERS = {
  -- The fake director (RadioTower5F).
  ["18:4128"] = "PETREL", ["18:4147"] = "PETREL", ["18:4246"] = "PETREL",
  -- The boss of the tower (RadioTower5F).
  ["18:43d1"] = "ARCHER", ["18:450e"] = "ARCHER",
  -- The hideout's B2F, with Lance.
  ["1b:52ad"] = "ARIANA", ["1b:52c3"] = "ARIANA", ["1b:53bd"] = "ARIANA", ["1b:54c6"] = "ARIANA",
  -- The hideout's B3F, before Giovanni's office.
  ["1b:6400"] = "PETREL", ["1b:6548"] = "PETREL",
}

-- What the tab says for `person`: "EXECUTIVE ARCHER".
function Executives.label(person)
  return person and (Executives.CLASS_NAME .. " " .. person) or nil
end

-- The class names and the story rows' names for `named` (true: NAMES).
-- `classes` is data.trainers.classes.  The heists' rows are named by
-- Install (their executive changes with the period).
function Executives.apply(classes, named)
  if type(classes) ~= "table" then return end
  for _, id in ipairs(Executives.CLASSES) do
    local class = classes[id]
    if type(class) == "table" then
      class.name = named and Executives.CLASS_NAME or Executives.CRYSTAL_CLASS_NAME
      for _, row in pairs(class.trainers or {}) do
        local person = type(row) == "table" and Executives.STORY[row.id]
        if person then row.name = named and person or Executives.CRYSTAL_NAME end
      end
    end
  end
end

-- The name a heist's executive row carries: the person, or Crystal's.
function Executives.heistName(person, named)
  return (named and person) or Executives.CRYSTAL_NAME
end

-- Who the row `row` is (its name, once named), or nil.
function Executives.of(row)
  local name = type(row) == "table" and row.name
  return name and Executives.PEOPLE[name] and name or nil
end

-- The row with id `memberId` in `class`, or nil.
function Executives.row(class, memberId)
  for _, row in pairs(type(class) == "table" and class.trainers or {}) do
    if type(row) == "table" and row.id == memberId then return row end
  end
  return nil
end

-- The shade (0 white .. 3 black) of a grey pixel of Crystal's picture.
function Executives.shade(r, g, b)
  local v = (r + g + b) / 3
  if v > 0.84 then return 0 end
  if v > 0.5 then return 1 end
  if v > 0.17 then return 2 end
  return 3
end

-- Where the hair is: the picture's dark shade at (x, y), counted from 0.
-- `head` is how far down the head goes (the rest is the suit).
local AREAS = {
  EXECUTIVEM = { head = 14, hair = function(x, y) return y <= 6 or (y <= 10 and (x <= 21 or x >= 35)) end },
  EXECUTIVEF = { head = 16, hair = function(x, y) return y <= 4 or (y <= 16 and x <= 25) or (y <= 9 and x >= 33) end },
}
local SKIN_SHADOW = { 168, 88, 48 }
local WHITE, BLACK = { 255, 255, 255 }, { 0, 0, 0 }

-- The colour (0-255 each) of pixel (x, y) of `person`'s portrait, whose
-- Crystal shade is `shade`; `skin` is the class palette's light colour.
function Executives.paint(person, x, y, shade, skin)
  local p = Executives.PEOPLE[person]
  if shade == 0 then return WHITE end
  if shade == 3 then return BLACK end
  if shade == 1 then return skin end
  local area = AREAS[p.pic]
  if area.hair(x, y) then return p.hair end
  if y <= area.head then return SKIN_SHADOW end
  return p.suit
end

-- The portrait's path (an Assets.compose image).
function Executives.picPath(person)
  return "gleaming_rockets/executives/" .. person:lower() .. ".png"
end

-- `person`'s portrait as an ImageData: `src` is Crystal's grey picture
-- (an ImageData), `skin` the light colour, `newImageData` LOVE's.
function Executives.portrait(person, src, skin, newImageData)
  local w, h = src:getWidth(), src:getHeight()
  local out = newImageData(w, h)
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local r, g, b, a = src:getPixel(x, y)
      local c = Executives.paint(person, x, y, Executives.shade(r, g, b), skin)
      out:setPixel(x, y, c[1] / 255, c[2] / 255, c[3] / 255, a)
    end
  end
  return out
end

-- The class's pic and trueColor for a battle with `person` (nil: Crystal's).
function Executives.dress(class, person)
  if type(class) ~= "table" then return end
  if person then
    class.pic, class.trueColor = Executives.picPath(person), true
  else
    class.pic, class.trueColor = nil, nil
  end
end

return Executives
