-- Gleaming Rockets, executives' map sprites (docs/dev/rocket-executives-plan.md):
-- each executive in a sprite of their own colour on the maps.  Checks the
-- recolouring on Crystal's Rocket frame, the sheet on a stand-in for
-- LOVE's ImageData, the records and palettes, who is dressed on Crystal's
-- maps (by trainer row, flag and place) and the way back with CRYSTAL.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Sprites = require("mods.gleaming_rockets.src.Sprites")
local Executives = require("mods.gleaming_rockets.src.Executives")

-- Crystal's SPRITE_ROCKET, standing down, as shade letters.
local FRONT = {
  "...##########...",
  "..############..",
  ".##############.",
  ".##############.",
  "..############..",
  "..##l######l##..",
  ".#l#llllllll#l#.",
  ".#lll##ll##lll#.",
  "..##ll#ll#ll##..",
  "..###llddll###..",
  ".#ll########ll#.",
  ".#ll########ll#.",
  "..############..",
  "...##########...",
  "...##########...",
  "....###..###....",
}

-- ------------------------------------------------------------ recolour

local out = Sprites.recolour(FRONT, false)
local function at(rows, x, y) return rows[y]:sub(x, x) end
T.eq(at(out, 8, 2), "d", "the cap takes the colour")
T.eq(at(out, 4, 1), "#", "the head's outline stays black")
T.eq(at(out, 6, 8), "#", "an eye stays black")
T.eq(at(out, 5, 7), "l", "the face stays skin")
T.eq(at(out, 8, 10), "#", "the mouth's grey goes black")
T.eq(at(out, 8, 12), "#", "the suit stays black")
local dark = 0
for y = 11, 16 do for x = 1, 16 do if at(out, x, y) == "d" then dark = dark + 1 end end end
T.eq(dark, 0, "nothing below the head takes the colour")
local walk = Sprites.recolour({ ("."):rep(16), unpack(FRONT, 1, 15) }, true)
T.eq(at(walk, 8, 3), "d", "a walking frame is a row lower")

-- ---------------------------------------------------------- the sheet

-- A stand-in for LOVE's ImageData.
local function image(w, h)
  local px = {}
  return {
    getWidth = function() return w end, getHeight = function() return h end,
    getPixel = function(_, x, y) local p = px[y * w + x] or { 1, 1, 1, 1 } return p[1], p[2], p[3], p[4] end,
    setPixel = function(_, x, y, r, g, b, a) px[y * w + x] = { r, g, b, a } end,
  }
end
local src = image(16, 96)
for frame = 0, 5 do
  for y, row in ipairs(FRONT) do
    for x = 1, 16 do
      local v = Sprites.SHADES[row:sub(x, x)]
      src:setPixel(x - 1, frame * 16 + y - 1, v, v, v, 1)
    end
  end
end
local sheet = Sprites.bake(src, image)
T.eq(sheet:getHeight(), 96, "six frames")
T.eq((sheet:getPixel(7, 1)), 1 / 3, "the cap in the palette's third colour")
T.eq((sheet:getPixel(7, 11)), 0, "the suit black")
T.eq((sheet:getPixel(0, 0)), 1, "the background white")

-- ------------------------------------------------- records and palettes

local function data()
  local order = {}
  for i = 1, 100 do order[i] = "EVENT_" .. i end
  order[51] = "EVENT_TEAM_ROCKET_BASE_B2F_EXECUTIVE"
  order[61] = "EVENT_TEAM_ROCKET_BASE_B3F_EXECUTIVE"
  local function rows(prefix, n)
    local t = {}
    for i = 1, n do t[i] = { id = prefix .. "_" .. i, name = "EXECUTIVE" } end
    return t
  end
  local red = { { 222, 255, 222 }, { 255, 156, 82 }, { 255, 58, 8 }, { 0, 0, 0 } }
  return {
    gen2Sprites = {
      SPRITE_ROCKET = { id = "SPRITE_ROCKET", image = "rocket.png", frames = 6, walker = true, paletteId = 3 },
      SPRITE_ROCKET_GIRL = { id = "SPRITE_ROCKET_GIRL", image = "rocket_girl.png", frames = 6, paletteId = 3 },
    },
    gen2Palettes = { objects = { DAY = { red }, NITE = { red } } },
    gen2Constants = { eventFlagOrder = order },
    trainers = { classes = {
      EXECUTIVEM = { index = 51, trainers = rows("EXECUTIVEM", 4) },
      EXECUTIVEF = { index = 55, trainers = rows("EXECUTIVEF", 2) },
    } },
    gen2Maps = {
      RADIO_TOWER_4F = { objects = {
        { sprite = "SPRITE_ROCKET", palette = 0, x = 14, y = 1, trainer = { class = 51, member = 2 } },
        { sprite = "SPRITE_ROCKET", palette = 0, x = 5, y = 6, trainer = { class = 31, member = 2 } },
      } },
      RADIO_TOWER_5F = { objects = {
        { sprite = "SPRITE_ROCKET", palette = 0, x = 13, y = 5, eventFlag = 70 },
        { sprite = "SPRITE_ROCKET_GIRL", palette = 8, x = 17, y = 2, trainer = { class = 55, member = 1 } },
        { sprite = "SPRITE_GENTLEMAN", palette = 0, x = 3, y = 6 },
      } },
      TEAM_ROCKET_BASE_B2F = { objects = {
        { sprite = "SPRITE_ROCKET", palette = 0, x = 20, y = 16, eventFlag = 51 },
        { sprite = "SPRITE_ROCKET_GIRL", palette = 8, x = 20, y = 16, eventFlag = 50 },
      } },
      TEAM_ROCKET_BASE_B3F = { objects = {
        { sprite = "SPRITE_ROCKET", palette = 0, x = 8, y = 3, eventFlag = 60 },
      } },
    },
  }
end

-- The flag numbers above count from 0: EVENT_..._B2F_EXECUTIVE is 50.
local d = data()
local kept = {}
T.eq(Sprites.apply(d, Executives.PEOPLE, Executives.STORY, true, kept), 5, "five executives on the maps")
for _, person in ipairs(Sprites.ORDER) do
  local def = d.gen2Sprites[Sprites.name(person)]
  T.check(def ~= nil, person .. "'s record")
  T.eq(def.image, Sprites.image(person), person .. "'s sheet")
  T.eq(def.paletteId, Sprites.PALETTE_ID[person], person .. "'s palette")
  T.check(def.paletteId > 8, person .. "'s palette past Gleaming Moveset's tutors (8)")
  T.eq(d.gen2Palettes.objects.NITE[def.paletteId + 1][3][1], Executives.PEOPLE[person].hair[1],
    person .. "'s hair colour at night too")
end
T.eq(d.gen2Sprites.SPRITE_GLEAMING_ARIANA.walker, nil, "Ariana copies the Rocket girl")
T.eq(d.gen2Sprites.SPRITE_GLEAMING_ARCHER.walker, true, "Archer copies the Rocket")
local m = d.gen2Maps
T.eq(m.RADIO_TOWER_4F.objects[1].sprite, "SPRITE_GLEAMING_PROTON", "the tower's 4F: Proton, by his row")
T.eq(m.RADIO_TOWER_4F.objects[2].sprite, "SPRITE_ROCKET", "a grunt untouched")
T.eq(m.RADIO_TOWER_5F.objects[1].sprite, "SPRITE_GLEAMING_ARCHER", "the boss by the desk: Archer")
T.eq(m.RADIO_TOWER_5F.objects[2].sprite, "SPRITE_GLEAMING_ARIANA", "the tower's 5F: Ariana")
T.eq(m.RADIO_TOWER_5F.objects[2].palette, 0, "her red palette byte off: her own palette counts")
T.eq(m.RADIO_TOWER_5F.objects[3].sprite, "SPRITE_GENTLEMAN", "the fake director keeps his disguise")
T.eq(m.TEAM_ROCKET_BASE_B2F.objects[2].sprite, "SPRITE_GLEAMING_ARIANA", "the hideout's B2F: Ariana, by her flag")
T.eq(m.TEAM_ROCKET_BASE_B2F.objects[1].sprite, "SPRITE_ROCKET", "the grunt beside her untouched")
T.eq(m.TEAM_ROCKET_BASE_B3F.objects[1].sprite, "SPRITE_GLEAMING_PETREL", "the hideout's B3F: Petrel")
T.eq(Sprites.apply(d, Executives.PEOPLE, Executives.STORY, true, kept), 5, "again: the same five")

Sprites.apply(d, Executives.PEOPLE, Executives.STORY, false, kept)
T.eq(m.RADIO_TOWER_5F.objects[2].sprite, "SPRITE_ROCKET_GIRL", "CRYSTAL: Crystal's Rocket girl back")
T.eq(m.RADIO_TOWER_5F.objects[2].palette, 8, "CRYSTAL: and her red palette byte")
T.eq(m.RADIO_TOWER_5F.objects[1].sprite, "SPRITE_ROCKET", "CRYSTAL: Crystal's Rocket back")

T.eq(Sprites.apply({}, Executives.PEOPLE, Executives.STORY, true, {}), nil, "no sprites in the game: nothing")

T.finish("gleaming_rockets sprites")
