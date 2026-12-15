-- Gleaming House PR 11 (docs/dev/house-plan.md): the trophy case
-- (src/Trophies.lua, src/TrophyFigures.lua, src/TrophyCaseView.lua,
-- src/CaseArt.lua and the case's block in src/Tiles.lua).  Pure Lua, no
-- ROM.  The case in the room and its screen are the driver's
-- (tests/drivers/trophies.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Trophies = require("mods.gleaming_house.src.Trophies")
local Figures = require("mods.gleaming_house.src.TrophyFigures")
local View = require("mods.gleaming_house.src.TrophyCaseView")
local CaseArt = require("mods.gleaming_house.src.CaseArt")
local Tiles = require("mods.gleaming_house.src.Tiles")
local Decor = require("mods.gleaming_house.src.Decor")
local DecorPieces = require("mods.gleaming_house.src.DecorPieces")

-- ------------------------------------------------------------ the figures
for name, rows in pairs(Figures) do
  local okRows = #rows == 18
  for _, r in ipairs(rows) do
    if #r ~= 18 or r:find("[^%.123rwoy]") then okRows = false end
  end
  T.check(okRows, "figure " .. name .. " is 18 by 18 in its inks")
end

-- A game of 251 species: Mew and Celebi left out of the last tier.
local data = { pokemon = {} }
local names = {}
for i = 1, 249 do names[i] = "MON" .. i end
names[250], names[251] = "MEW", "CELEBI"
for _, n in ipairs(names) do data.pokemon[n] = { baseStats = {} } end
local function save(caught)
  local c = {}
  for i = 1, caught do c[names[i]] = true end
  return { pokedex = { caught = c } }
end

-- ------------------------------------------------------------ without Records
local st = Trophies.state({ save = save(120), data = data, hof = false, badges = 5 })
T.eq(#st, 3, "without Gleaming Records: three trophies")
T.eq(st[1].trophy.key, "champion", "Champion first")
T.eq(st[1].won, false, "no Hall of Fame: not won")
T.eq(st[2].won, false, "five badges: Badges not won (8 first)")
T.eq(st[2].nextAt, 8, "next at 8")
T.eq(st[3].colour, "silver", "120 species: silver")
T.eq(st[3].nextAt, 150, "next at 150")
local tiers = Trophies.tiersOf(Trophies.DEX, { save = save(0), data = data })
T.eq(tiers[5], 249, "the Pokedex's last tier: 249 species")
st = Trophies.state({ save = save(249), data = data, hof = true, badges = 16 })
T.eq(st[1].colour, "gold", "a mark won is gold")
T.eq(st[2].colour, "crystal", "16 badges: the last tier is crystal")
T.eq(st[3].colour, "crystal", "249 species: crystal")
T.eq(st[3].nextAt, nil, "nothing after the last tier")

-- ------------------------------------------------------------ with Records
local counts = { trainerWins = 137, wildKOs = 0, caught = 64, hatched = 3, steps = 52000, shiniesMet = 1 }
local records = {
  Achievements = { TIERS = {
    trainerWins = { { at = 10 }, { at = 50 }, { at = 100 }, { at = 250 }, { at = 500 } },
    wildKOs = { { at = 10 }, { at = 50 } },
    caught = { { at = 10 }, { at = 25 }, { at = 50 }, { at = 100 }, { at = 200 } },
    hatched = { { at = 1 }, { at = 5 } },
    steps = { { at = 1000 }, { at = 5000 }, { at = 10000 }, { at = 50000 }, { at = 100000 } },
  } },
  get = function(key) return counts[key] or 0 end,
  marks = function()
    return {
      { key = "champion", label = "Champion", met = true }, { key = "badges", label = "16 Badges", met = false },
      { key = "red", label = "Red", met = true }, { key = "dex", label = "Pokédex", met = false },
      { key = "unown", label = "Unown", met = false }, { key = "shiny", label = "Shiny", met = true },
      { key = "lugia", label = "Lugia", met = true }, { key = "nuzlocke", label = "Nuzlocke", met = false },
    }
  end,
}
st = Trophies.state({ save = save(120), data = data, hof = true, badges = 9, records = records })
local by, order = {}, {}
for i, s in ipairs(st) do by[s.trophy.key] = s order[i] = s.trophy.key end
T.eq(table.concat(order, ","),
  "champion,badges,red,dex,shiniesMet,trainerWins,wildKOs,caught,hatched,steps,unown,lugia,nuzlocke",
  "the case's order; marks the tiers tell are left out")
T.eq(by.red.won, true, "Red from RECORDS 2")
T.eq(by.trainerWins.colour, "gold", "137 trainers: gold (the achievements' tiers)")
T.eq(by.trainerWins.nextAt, 250, "next at 250")
T.eq(by.wildKOs.won, false, "no wild KOs")
T.eq(by.steps.colour, "platinum", "52,000 steps: platinum")
T.eq(by.shiniesMet.colour, "bronze", "one shiny: bronze")
T.eq(by.badges.colour, "bronze", "nine badges: bronze")
T.eq(by.nuzlocke.trophy.figure, "Mark", "another mod's mark: the plain figure")
T.eq(Trophies.wonCount(st), 10, "ten won")

-- ------------------------------------------------------------ the cursor
local p, i = Trophies.step(1, 4, "right", 20)
T.eq(p, 2, "page 2")
T.eq(i, 1, "its first")
p, i = Trophies.step(2, 5, "left", 20)
T.eq(p .. ":" .. i, "1:8", "left from page 2's second board: page 1's")
p, i = Trophies.step(2, 5, "down", 20)
T.eq(p .. ":" .. i, "2:5", "down past the last trophy stays")
T.eq(Trophies.number(52000), "52,000", "52,000")

-- ------------------------------------------------------------ the view
local kit = {
  Palette = { COL = { paper = { 1, 1, 1 }, ink = { 0, 0, 0 }, grey = { 2, 2, 2 }, rule = { 3, 3, 3 },
    pickedOutline = { 4, 4, 4 }, blue = { 5, 5, 5 }, white = { 6, 6, 6 }, barRule = { 7, 7, 7 } } },
  Draw = { bar = function(out, label, _, _, note) out[#out + 1] = { bar = label, note = note } end,
    fit = function(t) return t end },
  SmallFont = { width = function(t) return #t * 4 end },
}
local list = View.view({ states = st, page = 1, index = 6 }, kit)
local figures, bar, name = 0, nil, nil
for _, d in ipairs(list) do
  if d.glyph and d.figure then figures = figures + 1 end
  if d.bar then bar = d end
  if d.call == "text" then name = d.text end
end
T.eq(figures, 12, "twelve figures on page 1")
T.eq(bar and bar.note, "10/13", "the bar: won of all")
T.eq(name, "Trainers", "the footer names the trophy under the cursor")
list = View.view({ states = st, page = 2, index = 1 }, kit)
figures = 0
for _, d in ipairs(list) do if d.glyph and d.figure then figures = figures + 1 end end
T.eq(figures, 1, "one on page 2")

-- ------------------------------------------------------------ the case's block
T.eq(#CaseArt.ART, 32, "the case is 32 pixels tall")
local base = { blocks = { { 0, 1, 2, 3 } }, collision = {} }
for b = 1, 0x40 do base.blocks[b] = { b % 0x60 } end
local drawn = Tiles.caseTiles(base, 3)
T.eq(#drawn, 8, "eight drawn tiles")
local blk, coll = Tiles.caseBlock(drawn, { 7, 7, 0, 0 })
T.eq(#blk, 16, "a block of 16 tiles")
T.eq(blk[3], Tiles.WALL, "its right half's top: the wall")
T.eq(blk[15], Tiles.FLOOR, "its right half's bottom: the floor")
T.eq(table.concat(coll, ","), "7,7,7,0", "the case's two cells solid, the floor's walked on")
local reg = DecorPieces.registry({ case = 0x8b, coll = function() return { 7, 7, 7, 0 } end })
T.eq(reg.pieces["house:case"].opens, "trophies", "the case opens the trophies")
local keys = DecorPieces.keys(reg, "furniture", function() return true end)
T.eq(keys[#keys], "house:case", "it is in the furniture's list")
local layout = Decor.layout(nil, reg)
local reads = Decor.reads(layout, reg)
T.eq(#reads, 1, "a new house's case is read")
T.eq(reads[1].x .. "," .. reads[1].y, "4,1", "at its lower left cell")

-- ------------------------------------------------------------ the Champion Photo
local PhotoArt = require("mods.gleaming_house.src.PhotoArt")
T.eq(#PhotoArt.ART, 16, "the photo is 16 pixels tall")
T.eq(#PhotoArt.ART[1], 32, "and 32 wide")
T.eq(PhotoArt.tile(0, 0)[1][1], false, "its top row shows the wall")
T.eq(PhotoArt.tile(0, 0)[2][1], 2, "then the frame")
local photo = Tiles.photoTiles(base, 3 + #drawn, 6)
T.eq(#photo, 8, "eight drawn tiles, four by two")
T.check(photo[1].slot ~= drawn[#drawn].slot and photo[1].palette == 6, "after the case's, in the wall's palette")
local wallTiles = {}
for t = 1, 16 do wallTiles[t] = 100 + t end
local pblk, pcoll = Tiles.photoBlock(photo, wallTiles, { 7, 7, 0, 0 })
T.eq(pblk[1], photo[1].slot, "its top left: the photo")
T.eq(pblk[8], photo[8].slot, "its second row's end: the photo")
T.eq(pblk[9], 109, "its bottom half: the wall block's own")
T.eq(table.concat(pcoll, ","), "7,7,0,0", "the wall block's collision")
-- The sheet: "." copies the wall tile's pixel.
local px = {}
local img = {
  getPixel = function(_, x, y) return (px[x .. "," .. y] or { 0.5, 0.25, 0, 1 })[1], 0.25, 0, 1 end,
  setPixel = function(_, x, y, r, g, b, a) px[x .. "," .. y] = { r, g, b, a } end,
}
Tiles.paint(img, { photo[1] })
local x0, y0 = (photo[1].slot % 16) * 8, math.floor(photo[1].slot / 16) * 8
T.eq(px[x0 .. "," .. y0][1], 0.5, "the wall's pixel where the photo has none")
T.eq(px[x0 .. "," .. (y0 + 1)][1], Tiles.grey(2), "the frame's shade below it")
local preg = DecorPieces.registry({ case = 0x8b, photo = 0x8c, coll = function() return { 7, 7, 0, 0 } end })
T.eq(preg.pieces["house:photo"].opens, "photo", "the photo opens the Hall of Fame")
local none = DecorPieces.keys(preg, "furniture", function(k) return k ~= "house:photo" end)
T.eq(none[#none], "house:case", "not offered before the Hall of Fame")
local some = DecorPieces.keys(preg, "furniture", function() return true end)
T.eq(some[#some], "house:photo", "offered after it")
local playout = Decor.layout(nil, preg)
table.insert(playout.pieces, { key = "house:photo", x = 0, y = 0 })
local preads = Decor.reads(playout, preg)
T.eq(#preads, 3, "the case's cell and the photo's two")
T.eq(preads[2].x .. "," .. preads[2].y .. " " .. preads[3].x .. "," .. preads[3].y, "0,0 1,0",
  "the photo's wall cells, read from the floor below")

T.finish("gleaming_house trophies")
