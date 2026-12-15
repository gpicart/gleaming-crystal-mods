-- Gleaming Comforts: the STONE SHOP (the six evolution stones on Goldenrod
-- Dept. Store 4F's shelf at ¥3,000).  The rows, then the engine's own
-- MartMenu:buildEntries with the mod's wrap on it.  The real floor is the
-- driver's (tests/drivers/stone_shop.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local StoneShop = require("mods.gleaming_comforts.src.StoneShop")
local Patch = require("mods.gleaming_comforts.src.Patch")

-- Crystal's prices (data/items/attributes.asm): MOON_STONE has none.
local function items()
  local t = {
    PROTEIN = { name = "PROTEIN", price = 9800 }, IRON = { name = "IRON", price = 9800 },
    FIRE_STONE = { name = "FIRE STONE", price = 2100 }, WATER_STONE = { name = "WATER STONE", price = 2100 },
    THUNDERSTONE = { name = "THUNDERSTONE", price = 2100 }, LEAF_STONE = { name = "LEAF STONE", price = 2100 },
    SUN_STONE = { name = "SUN STONE", price = 2100 }, MOON_STONE = { name = "MOON STONE", price = 0 },
  }
  return t
end

-- ------------------------------------------------------------------ pure

do
  local rows = StoneShop.rows(8, items())
  T.eq(#rows, 6, "4F: the six stones Crystal has")
  T.eq(rows[1][1] .. " " .. rows[1][2], "FIRE_STONE 3000", "FIRE STONE first, at ¥3,000")
  T.eq(rows[6][1] .. " " .. rows[6][2], "MOON_STONE 3000", "MOON STONE (no price in Crystal) at ¥3,000")
  T.eq(#StoneShop.rows(7, items()), 0, "3F: nothing")
  T.eq(#StoneShop.rows(9, items()), 0, "5F: nothing")
  local dear = items()
  dear.FIRE_STONE.price = 5000
  T.eq(StoneShop.rows(8, dear)[1][2], 5000, "never under the game's own price")
  local some = items()
  some.SUN_STONE = nil
  T.eq(#StoneShop.rows(8, some), 5, "an item the game lacks is left out")

  local bargain = { martType = "BARGAIN", martId = 8, entries = {}, items = items() }
  T.eq(StoneShop.extend(bargain), 0, "not the bargain shop")
  T.eq(StoneShop.extend(nil), 0, "no menu: nothing")
end

-- ------------------------------------------------------ the engine's mart

do
  local MartMenu = require("src.ui.gen2.MartMenu")
  local lists = {}
  for i = 1, 34 do lists[i] = { "PROTEIN" } end
  lists[9] = { "PROTEIN", "IRON", "SUN_STONE" }
  local marts = { lists = lists, default = { "PROTEIN" } }
  Patch.wrap(MartMenu, "buildEntries", "stone_shop_test", function(original, self, ...)
    local a, b, c = original(self, ...)
    StoneShop.extend(self)
    return a, b, c
  end)
  local function open(martId, martType)
    local menu = setmetatable({ martType = martType or "STANDARD", martId = martId, marts = marts, items = items() },
      { __index = MartMenu })
    menu:buildEntries()
    return menu.entries
  end
  local e = open(8)
  local names = {}
  for i, row in ipairs(e) do names[i] = row.id end
  T.eq(table.concat(names, " "),
    "PROTEIN IRON SUN_STONE FIRE_STONE WATER_STONE THUNDERSTONE LEAF_STONE MOON_STONE",
    "4F: Crystal's shelf first, then the stones, none twice")
  T.eq(e[3].price, 2100, "a stone already on the shelf keeps its row")
  T.eq(e[4].price .. " " .. e[4].name, "3000 FIRE STONE", "the stones' rows carry ¥3,000 and the name")
  T.eq(#open(7), 1, "3F: Crystal's shelf alone")
  T.eq(#open(8), 8, "opened again: the same eight rows")
end

T.finish("gleaming_comforts stone shop")
