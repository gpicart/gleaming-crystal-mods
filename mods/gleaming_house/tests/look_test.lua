-- Gleaming House as Gleaming Crystal looks (2026-12-20): Nora's and the
-- advisor's Lady (src/LadySprite.lua), the desk's top arm (src/DeskArt.lua,
-- src/Desk.lua) and the basements' posters, plants, crib and rug
-- (src/BasementDecor.lua), checked on stand-in data.
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local LadySprite = require("mods.gleaming_house.src.LadySprite")
local DeskArt = require("mods.gleaming_house.src.DeskArt")
local Desk = require("mods.gleaming_house.src.Desk")
local BasementDecor = require("mods.gleaming_house.src.BasementDecor")
local Nora = require("mods.gleaming_house.src.Nora")

-- A picture stand-in: setPixel / getPixel on a table.
local function picture()
  local px = {}
  return {
    px = px,
    setPixel = function(_, x, y, r, g, b, a) px[x .. "," .. y] = { r, g, b, a } end,
    getPixel = function(_, x, y) local p = px[x .. "," .. y] or { 1, 1, 1, 1 } return p[1], p[2], p[3], p[4] end,
  }
end

-- ------------------------------------------------------------ the Lady
do
  T.eq(#LadySprite.FRAMES_ROWS, 6, "six frames")
  for f, rows in ipairs(LadySprite.FRAMES_ROWS) do
    T.eq(#rows, 16, "frame " .. f .. ": 16 rows")
    for _, row in ipairs(rows) do
      T.check(#row == 16 and not row:find("[^.ld#]"), "frame " .. f .. ": 16 known pixels a row")
    end
  end
  local sheet = picture()
  local made = LadySprite.bake(function(w, h)
    sheet.w, sheet.h = w, h
    return sheet
  end)
  T.check(made == sheet and sheet.w == 16 and sheet.h == 96, "the sheet: 16 x 96")
  local data = {
    gen2Sprites = { SPRITE_TEACHER = { id = "SPRITE_TEACHER", image = "teacher.png", walking = true, paletteId = 1 } },
    gen2Palettes = { objects = { day = { { "w", "s", "c", "b" } }, nite = { { "w", "s", "c", "b" } } } },
  }
  local names = LadySprite.apply(data)
  T.same(names, { nora = "SPRITE_GLEAMING_NORA", advisor = "SPRITE_GLEAMING_ADVISOR" }, "two records")
  local nora = data.gen2Sprites.SPRITE_GLEAMING_NORA
  T.check(nora.image == LadySprite.IMAGE and nora.paletteId == 15 and nora.walking == true,
    "Nora: the Teacher's record on the Lady's sheet, palette 15")
  T.eq(data.gen2Sprites.SPRITE_GLEAMING_ADVISOR.paletteId, 16, "the advisor: palette 16")
  local day = data.gen2Palettes.objects.day
  T.same(day[16], { "w", "s", { 148, 33, 148 }, "b" }, "purple: Polished's 18,4,18")
  T.same(day[17], { "w", "s", { 25, 189, 173 }, "b" }, "teal: Polished's 3,23,21")
  T.check(data.gen2Palettes.objects.nite[16] ~= nil, "every time of day")
  T.eq(LadySprite.apply({ gen2Sprites = {}, gen2Palettes = {} }), nil, "no Teacher: nothing")
  T.eq(Nora.PEOPLE.nora.sprite, "SPRITE_GLEAMING_NORA", "Nora wears it")
  T.eq(Nora.PEOPLE.advisor.palette, 0, "the sprite's own palette")
end

-- ------------------------------------------------------------ the desk
do
  local ids = DeskArt.ids()
  T.same(ids, { top = 0x60, arm = 0x61, arm_end = 0x62 }, "three tiles from $60")
  local ts = { tileAttrs = { [0x3e + 1] = { palette = 5 } } }
  DeskArt.install(ts)
  T.eq(ts.tileAttrs[0x61 + 1].palette, 5, "the counter's palette")
  local sheet = DeskArt.paint(picture(), 16)
  local r = sheet:getPixel((0x61 % 16) * 8, math.floor(0x61 / 16) * 8)
  T.eq(r, 0, "the arm's top edge is black")
  r = sheet:getPixel((0x61 % 16) * 8, math.floor(0x61 / 16) * 8 + 3)
  T.eq(r, 1, "its middle the counter's white")
  local top = Desk.BLOCKS[1]
  T.same({ top.tiles[9], top.tiles[10], top.tiles[11], top.tiles[12] }, { 0x2a, 0x60, 0x61, 0x62 },
    "the bar's top corner, then the arm into the wall")
  T.same(top.collision, { 0x00, 0x00, 0x90, 0x90 }, "the arm a counter, the floor above free (no plant)")
end

-- ------------------------------------------------------------ the basements
do
  local plan = BasementDecor.plan()
  T.eq(#plan.copies, 27, "27 bedroom tiles copied")
  local slots = {}
  for _, c in ipairs(plan.copies) do
    T.check(c.slot >= 0x60 and c.slot < 0x80 and not slots[c.slot], "a free slot of its own")
    slots[c.slot] = true
  end
  local ph = { blocks = {}, collision = {} }
  for i = 1, 128 do ph.blocks[i], ph.collision[i] = {}, {} end
  local room = { tileAttrs = {} }
  local TA = { forTile = function(_, t) return { palette = t == 0x4e and 6 or 2 } end,
    sheetTileId = function(t) return t end }
  local ids = BasementDecor.register(ph, room, TA)
  T.eq(ids.pikachu, 128, "the blocks past the tileset's 128")
  T.eq(#ph.blocks, 128 + #BasementDecor.PIECES, "one block a piece")
  T.check(BasementDecor.register(ph, room, TA) == ids and #ph.blocks == 128 + #BasementDecor.PIECES, "once")
  local first = plan.copies[1]
  T.eq(ph.tileAttrs[first.slot + 1].palette, 6, "a copied tile keeps its bedroom palette")
  T.same(ph.collision[ids.plant + 1], { 0, 7, 0, 0 }, "the plant: its top cell solid")
  local def = { id = "GLEAMING_HOUSE_B2F", width = 6, blocks = {} }
  for i = 1, 24 do def.blocks[i] = 3 end
  T.eq(BasementDecor.paint(def, ids), 5, "five blocks in the Day-Care's basement")
  T.eq(def.blocks[1 * 6 + 5 + 1], ids.crib, "the crib against the east wall")
  T.eq(BasementDecor.paint(def, ids), 0, "again: nothing more")
  T.eq(BasementDecor.paint({ id = "ELSEWHERE", width = 6, blocks = {} }, ids), 0, "other maps untouched")
  local roomData = picture()
  roomData:setPixel((0x4e % 16) * 8, math.floor(0x4e / 16) * 8, 0.25, 0.25, 0.25, 1)
  local out = BasementDecor.copyInto(picture(), roomData, plan.copies, 16)
  local s = plan.copies[1].slot
  T.eq(out:getPixel((s % 16) * 8, math.floor(s / 16) * 8), 0.25, "the bedroom's pixels into the slot")
end

T.finish("gleaming_house look")
