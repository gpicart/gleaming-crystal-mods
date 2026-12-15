-- Gleaming Exp's Exp. Candies (docs/dev/candy-plan.md, pull request 1):
-- the sizes, the counts, how many fit before a level, and the mod's
-- exports, loaded by gen1recomp's own loader (tests/modkit).  The jar's
-- boxes in the real game are the driver's (tests/drivers/candy.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Mon = require("src.battle.gen2.Mon")
local Candy = require("mods.gleaming_exp.src.Candy")
local Jar = require("mods.gleaming_exp.src.Jar")
local ListBox = require("mods.gleaming_exp.src.ListBox")

-- ---------------------------------------------------------- the sizes

do
  local names, points, prices = {}, {}, {}
  for i, s in ipairs(Candy.SIZES) do
    names[i], points[i], prices[i] = s.name, s.points, s.price
  end
  T.eq(table.concat(names, ","), "EXP.CANDY XS,EXP.CANDY S,EXP.CANDY M,EXP.CANDY L,EXP.CANDY XL",
    "the five sizes, smallest first")
  T.eq(table.concat(points, ","), "100,800,3000,10000,30000", "Gleaming's points")
  T.eq(table.concat(prices, ","), "100,800,3000,10000,30000", "one yen a point")
  T.eq(Candy.size("EXP_CANDY_M").points, 3000, "a size by its id")
  T.eq(Candy.size("RARE_CANDY"), nil, "not a candy")
end

-- ---------------------------------------------------------- the counts

T.eq(table.concat(Candy.counts(nil), ","), "0,0,0,0,0", "no save data: none of any")
T.eq(table.concat(Candy.counts({ 3, "7", -2, 150, 1.6 }), ","), "3,7,0,99,1", "read back: 0 to 99, whole")
do
  local c = Candy.counts({ 0, 97 })
  T.eq(Candy.add(c, 2, 5), 2, "only two more fit under 99")
  T.eq(c[2], 99, "the size is full")
  T.eq(Candy.add(c, 2, 1), 0, "a full size takes none")
  T.eq(Candy.add(c, 1, 3), 3, "another size takes them")
  T.eq(Candy.add(c, 9, 3), 0, "no such size")
end
T.eq(Candy.first({ 0, 0, 4, 0, 1 }), 3, "the cursor starts on the first size the player has")
T.eq(Candy.first({ 0, 0, 0, 0, 0 }), 1, "or on XS")
T.eq(Candy.label(2, 5), "CANDY S   ×5", "the jar's row")
T.eq(Candy.label(5, 12), "CANDY XL  ×12", "the counts line up")
T.eq(ListBox.glyphs(Candy.label(2, 5)), 12, "× is one letter in the box's width")
T.eq(ListBox.layout({ "A", "B", "C", "D", "E" }, 5).rows, 5, "the jar shows its five rows at once")
T.eq(ListBox.layout({ "A", "B", "C", "D", "E" }).rows, 4, "a list without `visible`: four")

-- ---------------------------------------------------------- how many fit

T.eq(Candy.usable(1000, 5000, 800, 99), 5, "4,000 points to go: five S (the last one is cut)")
T.eq(Candy.usable(1000, 5000, 800, 3), 3, "but only what the jar has")
T.eq(Candy.usable(1000, 5000, 30000, 4), 1, "one XL goes all the way")
T.eq(Candy.usable(5000, 5000, 100, 9), 0, "at the ceiling: none")
T.eq(Candy.usable(0, 1e9, 100, 500), 99, "never more than 99 at once")
T.eq(Candy.after(1000, 5000, 800, 3), 3400, "three S")
T.eq(Candy.after(1000, 5000, 800, 6), 5000, "never past the ceiling")

-- The ceiling and the levels with the engine's own curves.
do
  local data = { pokemon = {
    growthRates = { GROWTH_MEDIUM_SLOW = { numerator = 6, denominator = 5, squared = -15, linear = 100,
      constant = -140 } },
    CYNDAQUIL = { id = "CYNDAQUIL", growthRate = "GROWTH_MEDIUM_SLOW" },
  } }
  local mon = { species = "CYNDAQUIL", level = 12 }
  local growth = Mon.growthFor(data, "GROWTH_MEDIUM_SLOW")
  mon.experience = Mon.experienceForLevel(growth, 12)
  local ceiling, top = Jar.ceiling(Mon, data, mon, nil)
  T.eq(top, 100, "no cap: Lv 100")
  T.eq(ceiling, Mon.experienceForLevel(growth, 100), "and its experience")
  local capped, capTop = Jar.ceiling(Mon, data, mon, 20)
  T.eq(capTop, 20, "LEVEL CAP 20")
  T.eq(capped, Mon.experienceForLevel(growth, 20), "stops at the cap's first point")
  local n = Candy.usable(mon.experience, capped, 800, 99)
  T.eq(Jar.levelAt(Mon, growth, Candy.after(mon.experience, capped, 800, n)), 20,
    "as many S as fit reach the cap, not past it")
  T.eq(Jar.levelAt(Mon, growth, Candy.after(mon.experience, capped, 800, n - 1)) < 20, true,
    "one fewer stops short of it")
end

-- ---------------------------------------------------------- the quantity box

do
  local q = Jar.Quantity.new(nil, { max = 25, line = function() return "", "" end })
  local function press(key) q:step(function(k) return k == key end) end
  press("up") T.eq(q.n, 2, "up: one more")
  press("right") T.eq(q.n, 12, "right: ten more")
  press("right") press("right") T.eq(q.n, 25, "never past the most")
  press("up") T.eq(q.n, 1, "up from the most: back to one")
  press("down") T.eq(q.n, 25, "down from one: the most")
  press("left") press("left") press("left") T.eq(q.n, 1, "left: ten fewer, never below one")
end

-- ---------------------------------------------------------- the mod

local data = {
  pokemon = {},
  moves = {},
  text = require("tests.gen2_battle_text_fixture")(),
  type_chart = { battleRules = require("tests.gen2_battle_rules_fixture")(),
    types = { NORMAL = { id = "NORMAL", index = 0, category = "physical" } }, matchups = {} },
  items = { PASS = { id = "PASS", name = "PASS", pocket = "KEY_ITEM", fieldMenu = "ITEMMENU_NOUSE" } },
}
local run = T.sdk.loadMods({ "mods/gleaming_exp" }, { data = data, generation = 2 })
local entry = run.mods.gleaming_exp
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local exports = run.loader.exports.gleaming_exp
T.eq(#exports.candies(), 5, "the export lists the five sizes")

do
  local save = { player = { name = "KRIS" }, inventory = { CANDY_JAR = 1 } }
  T.check(exports.hasJar(save), "the jar in the bag")
  local put, lines = exports.giveCandy("EXP_CANDY_S", 3, save)
  T.eq(put, 3, "three S")
  T.eq(exports.count("EXP_CANDY_S"), 3, "counted in the jar")
  T.eq(table.concat(lines, "|"), "KRIS received\n3 EXP.CANDY S.", "one line: the jar was there")
  local one, oneLines = exports.giveCandy("EXP_CANDY_L", 1, save)
  T.eq(one, 1, "one L")
  T.eq(oneLines[1], "KRIS received\nEXP.CANDY L.", "a single candy has no number")
  T.eq(exports.giveCandy("RARE_CANDY", 1, save), 0, "not a size: nothing")
  exports.giveCandy("EXP_CANDY_S", 200, save)
  T.eq(exports.count("EXP_CANDY_S"), 99, "never past 99")
  local _, fullLines = exports.giveCandy("EXP_CANDY_S", 1, save)
  T.eq(fullLines[1], Candy.TEXT.full, "a full size says so")
end

do
  local save = { player = { name = "KRIS" }, inventory = {} }
  T.check(not exports.hasJar(save), "no jar yet")
  local _, lines = exports.giveCandy("EXP_CANDY_M", 2, save)
  T.check(exports.hasJar(save), "a gift brings the jar")
  T.eq(lines[1], "KRIS received\nCANDY JAR.", "and says so first")
  T.eq(lines[2], "KRIS received\n2 EXP.CANDY M.", "then the candies")
end

-- Its scrolling menu is Gleaming UI's kit.ListBox when that mod is there
-- (docs/dev/screens-rest-plan.md, decision 5), its own copy when not.
do
  local Own = require("mods.gleaming_exp.src.ListBox")
  local saved = Own.kit
  local made = nil
  local Kit = { new = function(_, o) made = o return { kit = true } end }
  Own.kit = function() return Kit end
  local made_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(made_box.kit == true and made and made.labels[1] == "CANCEL", "kit.ListBox draws it with Gleaming UI")
  Own.kit = function() return nil end
  local own_box = Own.new(nil, { labels = { "CANCEL" } })
  T.check(rawget(own_box, "kit") == nil and own_box.list ~= nil, "its own copy without it")
  Own.kit = saved
end

-- The candy man's own sprite (src/CandySprite.lua): Crystal's Super Nerd's
-- black inside the outline turned to the colour, on a palette of his own.
do
  local CandySprite = require("mods.gleaming_exp.src.CandySprite")
  local rows = {}
  for y = 1, 16 do rows[y] = ("."):rep(16) end
  rows[3] = "....########...."
  rows[4] = "....#d####l#...."
  rows[5] = "....########...."
  local out = CandySprite.recolour(rows)
  T.eq(out[3], "....########....", "the outline stays black")
  T.eq(out[4], "....#dddd#l#....", "inside it the colour (its old colour too); beside the skin, black")
  T.eq(out[1], ("."):rep(16), "white stays white")
  local game = {
    gen2Sprites = {
      SPRITE_SUPER_NERD = { id = "SPRITE_SUPER_NERD", image = "super_nerd.png", paletteId = 1, walker = true },
    },
    gen2Palettes = { objects = { DAY = { { { 1, 1, 1 }, { 2, 2, 2 }, { 3, 3, 3 }, { 0, 0, 0 } } } } },
  }
  T.eq(CandySprite.apply(game), CandySprite.NAME, "his sprite's name")
  local def = game.gen2Sprites[CandySprite.NAME]
  T.check(def and def.walker and def.image == CandySprite.IMAGE and def.paletteId == 13,
    "a Super Nerd on his sheet and palette")
  local slot = game.gen2Palettes.objects.DAY[14]
  T.eq(slot and table.concat(slot[3], ","), table.concat(CandySprite.COLOUR, ","),
    "the palette's colour is the ice blue")
  T.eq(slot and slot[2][1], 2, "the skin is the first palette's")
  CandySprite.apply(game)
  local slots = 0
  for _ in pairs(game.gen2Palettes.objects.DAY) do slots = slots + 1 end
  T.eq(slots, 2, "twice changes nothing more")
  T.eq(CandySprite.apply({ gen2Sprites = {} }), "SPRITE_SUPER_NERD", "no Super Nerd: Crystal's own name")
end

-- The candies' drawings in Gleaming Menus' marts (src/ItemArt.lua there):
-- one each, 16x16 like every bag drawing.
do
  local ItemArt = require("mods.gleaming_menus.src.ItemArt")
  for _, s in ipairs(Candy.SIZES) do
    local art = ItemArt[s.id]
    local good = art and #art.rows == 16
    for _, row in ipairs(art and art.rows or {}) do
      good = good and #row == 16
      for ch in row:gmatch("[^.]") do good = good and art.palette[ch] ~= nil end
    end
    T.check(good, s.id .. " has a 16x16 drawing in the marts")
  end
  local JarScreen = require("mods.gleaming_exp.src.JarScreen")
  for i, s in ipairs(Candy.SIZES) do
    local rows, inks, good = JarScreen.ICONS[i], JarScreen.ICON_INKS[i], true
    for _, row in ipairs(rows or {}) do
      for ch in row:gmatch("[^ #]") do good = good and inks[ch] ~= nil end
    end
    local mart = 0
    for _, row in ipairs(ItemArt[s.id].rows) do
      for _ in row:gmatch("[^.]") do mart = mart + 1 end
    end
    local jar = 0
    for _, row in ipairs(rows or {}) do
      for _ in row:gmatch("[^ ]") do jar = jar + 1 end
    end
    T.check(good and #rows <= JarScreen.CARD_H - 1 and jar == mart, s.id .. ": the jar draws the mart's icon")
  end
end

run.release()
T.finish("gleaming_exp candies")
