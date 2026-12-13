-- Gleaming Menus, sorting the bag (docs/dev/helpers-plan.md, gleaming_menus
-- PR 2): the menu's rows for each pocket, the three orders, the sort of
-- one pocket in the bag's order, and the engine's PackMenu patched (START
-- opens the menu, its rows act).  The real bag is the driver's
-- (tests/drivers/sort.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Sort = require("mods.gleaming_menus.src.Sort")
local Pockets = require("mods.gleaming_menus.src.Pockets")
local Patch = require("mods.gleaming_menus.src.Patch")

local function rows(pocket, gleaming)
  local r = Sort.rowsFor(pocket, gleaming)
  return r and table.concat(r, " ") or "none"
end

do
  T.eq(rows("ITEM", true), "NAME QTY TYPE VIEW quit", "Items: every row")
  T.eq(rows("HELD", true), "NAME QTY VIEW quit", "Held: no TYPE")
  T.eq(rows("BALL", true), "NAME QTY VIEW quit", "Balls: no TYPE")
  T.eq(rows("KEY_ITEM", true), "NAME VIEW quit", "Key items: no quantity")
  T.eq(rows("TM_HM", true), "VIEW quit", "TM/HM: the view alone")
  T.eq(rows("ITEM", false), "NAME QTY TYPE quit", "BAG CRYSTAL: no VIEW")
  T.eq(rows("TM_HM", false), "none", "BAG CRYSTAL on TM/HM: no menu")
end

do
  -- Another mod's row (exports.addStartRow): before VIEW, only in its
  -- pocket, only while show() says so; a show() that fails hides it.
  local on = false
  Sort.extra[#Sort.extra + 1] = { pocket = "TM_HM", label = "NEED",
    show = function() return on end, choose = function() end }
  T.eq(rows("TM_HM", true), "VIEW quit", "a hidden extra row adds nothing")
  on = true
  T.eq(rows("TM_HM", true), "NEED VIEW quit", "the extra row before VIEW")
  T.eq(rows("TM_HM", false), "NEED quit", "BAG CRYSTAL on TM/HM: the extra row opens a menu")
  T.eq(rows("ITEM", true), "NAME QTY TYPE VIEW quit", "other pockets untouched")
  Sort.extra[1].show = function() error("boom") end
  T.eq(rows("TM_HM", true), "VIEW quit", "a failing show() hides the row")
  Sort.extra = {}
end

do
  local info = {
    name = function(id) return ({ A = "Potion", B = "antidote", C = "Fire Stone", D = "Moon Stone" })[id] end,
    count = function(id) return ({ A = 5, B = 9, C = 1, D = 5 })[id] end,
    group = function(id) return (id == "C" or id == "D") and 1 or 2 end,
  }
  local ids = { "A", "B", "C", "D" }
  T.eq(table.concat(Sort.sorted(ids, "name", info), ""), "BCDA", "by name, case aside")
  T.eq(table.concat(Sort.sorted(ids, "amount", info), ""), "BDAC", "by quantity, most first, then name")
  T.eq(table.concat(Sort.sorted(ids, "type", info), ""), "CDBA", "by type: the evolution items first")
  T.eq(table.concat(ids, ""), "ABCD", "the list given is not changed")

  local order = { "A", "X", "B", "Y", "C", "D" }
  local moved = Sort.sortOrder(order, function(id) return id ~= "X" and id ~= "Y" end, "name", info)
  T.eq(table.concat(order, ""), "BXCYDA", "one pocket sorted at its own places, the others kept")
  T.eq(moved, 4, "four places changed")
  T.eq(Sort.sortOrder(order, function(id) return id ~= "X" and id ~= "Y" end, "name", info), 0,
    "sorted again: nothing moves")

  local evo = Sort.evolutionItems({
    CLEFAIRY = { evolutions = { { method = "EVOLVE_ITEM", item = "MOON_STONE" } } },
    ONIX = { evolutions = { { method = "EVOLVE_TRADE", item = "METAL_COAT" } } },
    PIDGEY = { evolutions = { { method = "EVOLVE_LEVEL", level = 18 } } },
  })
  T.check(evo.MOON_STONE and evo.METAL_COAT and not next({}), "the stones and trade items are evolution items")
end

-- ---------------------------------------------------------- the engine

do
  local Bag = require("src.inventory.Bag")
  local PackMenu = require("src.ui.gen2.PackMenu")
  Pockets.install(Patch, { PackMenu = PackMenu, Bag = Bag })
  local gleaming, toggled = true, 0
  Sort.install(Patch, PackMenu, { gleaming = function() return gleaming end,
    toggle = function() toggled = toggled + 1 end, Bag = Bag })

  local items = {
    POTION = { pocket = "ITEM", name = "POTION", fieldMenu = "ITEMMENU_PARTY" },
    ANTIDOTE = { pocket = "ITEM", name = "ANTIDOTE", fieldMenu = "ITEMMENU_PARTY" },
    FIRE_STONE = { pocket = "ITEM", name = "FIRE STONE", fieldMenu = "ITEMMENU_PARTY" },
    POKE_BALL = { pocket = "BALL", name = "POKE BALL" },
  }
  local data = { items = items, constants = {} }
  local save = { inventory = {} }
  for _, g in ipairs({ { "POTION", 2 }, { "POKE_BALL", 3 }, { "ANTIDOTE", 7 }, { "FIRE_STONE", 1 } }) do
    Bag.add(save, g[1], g[2], data)
  end
  local pressed = {}
  local input = { wasPressed = function(_, k) return pressed[k] == true end, isDown = function() return false end }
  local game = { save = save, input = input, data = { items = items, moves = {}, pokemon = {
    VULPIX = { evolutions = { { method = "EVOLVE_ITEM", item = "FIRE_STONE" } } } } } }
  local pack = PackMenu.new(game, { save = save, items = items, world = {}, pocket = "ITEM" })
  pack.playSfx = function() end
  local function press(k)
    pressed = { [k] = true }
    pack:update(0)
    pressed = {}
  end
  local function ids()
    local t = {}
    for i, r in ipairs(pack.rows) do t[i] = r.id end
    return table.concat(t, " ")
  end
  local function choose(label)
    press("start")
    for i, id in ipairs(pack.submenu.rows) do
      if id == label then pack.submenu.index = i end
    end
    press("a")
  end

  press("start")
  T.check(pack.submenu and pack.submenu.gleamingSort, "START opens the sort menu")
  T.eq(pack:submenuLabel("NAME"), "NAME", "its rows say their own words")
  press("b")
  T.check(pack.submenu == nil, "B closes it")

  choose("NAME")
  T.eq(ids(), "ANTIDOTE FIRE_STONE POTION", "NAME sorts Items")
  T.eq(pack.index, 1, "the cursor on the first row")
  T.eq(save.bagOrder[2], "POKE_BALL", "the Ball keeps its place")
  choose("QTY")
  T.eq(ids(), "ANTIDOTE POTION FIRE_STONE", "QTY: most first")
  choose("TYPE")
  T.eq(ids(), "FIRE_STONE ANTIDOTE POTION", "TYPE: the stone first")
  choose("VIEW")
  T.eq(toggled, 1, "VIEW switches the view")
  choose("quit")
  T.eq(ids(), "FIRE_STONE ANTIDOTE POTION", "QUIT changes nothing")

  gleaming = false
  pack.pocketIndex = #PackMenu.POCKETS pack:rebuild()
  T.eq(pack:pocket().id, "TM_HM", "the TM/HM pocket")
  press("start")
  T.check(pack.submenu == nil, "BAG CRYSTAL: START does nothing on TM/HM")
end

T.finish("gleaming_menus sort")
