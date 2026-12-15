-- Gleaming Comforts: the STONE SHOP (Gleaming Crystal's stone clerk on
-- Goldenrod Dept. Store 4F: the six evolution stones at ¥3,000).  His
-- object and script, then the engine's own MartMenu on his list with his
-- prices.  The real floor is the driver's (tests/drivers/stone_shop.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local StoneShop = require("mods.gleaming_comforts.src.StoneShop")

-- Crystal's prices (data/items/attributes.asm): MOON_STONE has none.
local function items()
  return {
    PROTEIN = { name = "PROTEIN", price = 9800 },
    FIRE_STONE = { name = "FIRE STONE", price = 2100 }, WATER_STONE = { name = "WATER STONE", price = 2100 },
    THUNDERSTONE = { name = "THUNDERSTONE", price = 2100 }, LEAF_STONE = { name = "LEAF STONE", price = 2100 },
    SUN_STONE = { name = "SUN STONE", price = 2100 }, MOON_STONE = { name = "MOON STONE", price = 0 },
  }
end

-- ------------------------------------------------------------------ pure

do
  local list = StoneShop.stock(items())
  T.eq(table.concat(list, " "), "FIRE_STONE WATER_STONE THUNDERSTONE LEAF_STONE SUN_STONE MOON_STONE",
    "the six stones Crystal has, in order")
  local some = items()
  some.SUN_STONE = nil
  T.eq(#StoneShop.stock(some), 5, "an item the game lacks is left out")
  T.eq(StoneShop.price(items(), "FIRE_STONE"), 3000, "FIRE STONE at ¥3,000")
  T.eq(StoneShop.price(items(), "MOON_STONE"), 3000, "MOON STONE (no price in Crystal) at ¥3,000")
  local dear = items()
  dear.FIRE_STONE.price = 5000
  T.eq(StoneShop.price(dear, "FIRE_STONE"), 5000, "never under the game's own price")
  T.eq(StoneShop.marts(items()).lists[1][1], "FIRE_STONE", "his mart is list 1 (mart 0)")
end

-- ------------------------------------------------------------- the floor

do
  local data = {
    gen2Sprites = { SPRITE_CLERK = {} },
    gen2Maps = { GOLDENROD_DEPT_STORE_4F = { objects = {
      { index = 1, x = 13, y = 5, sprite = "SPRITE_CLERK" }, { index = 4, x = 5, y = 1 } } } },
  }
  T.check(StoneShop.apply(data), "he is put on 4F")
  local objs = data.gen2Maps.GOLDENROD_DEPT_STORE_4F.objects
  T.eq(#objs, 3, "one more object")
  local o = objs[3]
  T.eq(("%d,%d %s %d"):format(o.x, o.y, o.sprite, o.movement), "15,5 SPRITE_CLERK 7",
    "Gleaming's cell, a clerk facing up")
  T.eq(o.index, 5, "after the floor's last index")
  T.eq(o.scriptKey, StoneShop.SCRIPT, "his script")
  T.eq(data.gen2Scripts[StoneShop.SCRIPT][3].verb, StoneShop.TALK, "the mart is the mod's command")
  StoneShop.apply(data)
  T.eq(#objs, 3, "a second run adds nothing")
  T.check(not StoneShop.apply({ gen2Maps = {} }), "no 4F: nothing")
end

-- ------------------------------------------------------ the engine's mart

do
  local MartMenu = require("src.ui.gen2.MartMenu")
  local menu = setmetatable({ martType = "STANDARD", martId = 0, marts = StoneShop.marts(items()), items = items() },
    { __index = MartMenu })
  menu:buildEntries()
  T.eq(#menu.entries, 6, "the engine's shelf: his six rows")
  T.eq(menu.entries[1].price, 2100, "before his prices: Crystal's")
  StoneShop.priced(menu)
  local all = true
  for _, e in ipairs(menu.entries) do all = all and e.price == 3000 end
  T.check(all, "with his prices: every row ¥3,000")
  T.eq(menu.entries[6].name, "MOON STONE", "the rows carry the names")
end

T.finish("gleaming_comforts stone shop")
