-- Gleaming Menus, the bag's pockets (docs/dev/helpers-plan.md,
-- gleaming_menus PR 1): which items go in the Held items pocket, no pocket
-- full, SELECT's move over the pocket on the screen, and the engine's
-- PackMenu and Bag patched.  The real PACK is the driver's
-- (tests/drivers/pockets.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local G = {}
function G.setColor() end
function G.rectangle() end
_G.love = rawget(_G, "love") or {}
love.graphics = love.graphics or G

local T = require("tests.modkit")
local Pockets = require("mods.gleaming_menus.src.Pockets")
local BagIcons = require("mods.gleaming_menus.src.BagIcons")
local Patch = require("mods.gleaming_menus.src.Patch")

local ITEMS = {
  POTION = { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_NONE" },
  MINT_BERRY = { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_HEAL_SLEEP" },
  LEFTOVERS = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_LEFTOVERS" },
  EVERSTONE = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_NONE" },
  LUCKY_EGG = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_NONE" },
  KINGS_ROCK = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_FLINCH" },
  METAL_COAT = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_STEEL_BOOST" },
  NUGGET = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_NONE" },
  FLOWER_MAIL = { pocket = "ITEM", heldEffect = "HELD_NONE" },
  X_ATTACK = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_NONE" },
  FIRE_STONE = { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_NONE" },
  POKE_BALL = { pocket = "BALL" },
  BICYCLE = { pocket = "KEY_ITEM" },
  TM_CURSE = { pocket = "TM_HM" },
  MODS_CHARM = { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_MODS_CHARM" },
  MODS_TOKEN = { pocket = "ITEM", bagPocket = "HELD" },
  MODS_SCARF = { pocket = "ITEM", heldEffect = "HELD_LEFTOVERS", bagPocket = "ITEM" },
}

-- ---------------------------------------------------------- which pocket

do
  local held = { "LEFTOVERS", "EVERSTONE", "LUCKY_EGG", "KINGS_ROCK", "METAL_COAT", "MODS_CHARM", "MODS_TOKEN" }
  for _, id in ipairs(held) do
    T.eq(Pockets.pocketOf(id, ITEMS), "HELD", id .. " is a Held item")
  end
  local stays = { POTION = "ITEM", MINT_BERRY = "ITEM", NUGGET = "ITEM", FLOWER_MAIL = "ITEM", X_ATTACK = "ITEM",
    FIRE_STONE = "ITEM", POKE_BALL = "BALL", BICYCLE = "KEY_ITEM", TM_CURSE = "TM_HM", MODS_SCARF = "ITEM" }
  for id, pocket in pairs(stays) do
    T.eq(Pockets.pocketOf(id, ITEMS), pocket, id .. " stays in " .. pocket)
  end
  T.eq(Pockets.pocketOf("UNKNOWN", ITEMS), "ITEM", "an item with no record: Items")
  T.check(BagIcons.valid(BagIcons.lookup("HELD").rows), "the Held pocket has a tile")
  T.eq(BagIcons.lookup("HELD").name, "Held items", "named Held items")

  local list = { { id = "ITEM" }, { id = "BALL" }, { id = "KEY_ITEM" }, { id = "TM_HM" } }
  T.check(Pockets.addTo(list), "the Held pocket goes in")
  T.check(not Pockets.addTo(list), "once")
  local ids = {}
  for i, p in ipairs(list) do ids[i] = p.id end
  T.eq(table.concat(ids, " "), "ITEM HELD BALL KEY_ITEM TM_HM", "second, after Items")
end

-- ---------------------------------------------------------- SELECT's move

do
  local order = { "POTION", "LEFTOVERS", "MINT_BERRY", "EVERSTONE", "POKE_BALL", "LUCKY_EGG", "NUGGET" }
  T.check(Pockets.move(order, "LEFTOVERS", "HELD", 3, ITEMS), "a Held item moves among the Held rows")
  T.eq(table.concat(order, " "), "POTION EVERSTONE MINT_BERRY LUCKY_EGG POKE_BALL LEFTOVERS NUGGET",
    "to the third Held place, the other pockets' places untouched")
  T.check(Pockets.move(order, "NUGGET", "ITEM", 1, ITEMS), "an Item moves among the Items")
  T.eq(table.concat(order, " "), "NUGGET EVERSTONE POTION LUCKY_EGG POKE_BALL LEFTOVERS MINT_BERRY",
    "to the first Items place, the Held ones untouched")
  T.check(not Pockets.move(order, "NUGGET", "ITEM", 1, ITEMS), "the same place: no move")
  T.check(not Pockets.move(order, "POTION", "HELD", 1, ITEMS), "an item not in the pocket: no move")
end

-- ---------------------------------------------------------- the engine

do
  local Bag = require("src.inventory.Bag")
  local PackMenu = require("src.ui.gen2.PackMenu")
  local wasPockets = #PackMenu.POCKETS
  Pockets.install(Patch, { PackMenu = PackMenu, Bag = Bag })
  T.eq(#PackMenu.POCKETS, wasPockets + 1, "the PACK has one more pocket")
  T.eq(PackMenu.POCKETS[2].id, "HELD", "the Held pocket, second")
  Pockets.install(Patch, { PackMenu = PackMenu, Bag = Bag })
  T.eq(#PackMenu.POCKETS, wasPockets + 1, "installed twice: still one")

  local data = { items = ITEMS, constants = {} }
  for _, pocket in ipairs({ "ITEM", "BALL", "KEY_ITEM", "TM_HM" }) do
    T.check(Bag.capacity(data, pocket) >= Pockets.ROOM, pocket .. " has room for every item")
  end
  data.constants.bagSize = 2000
  T.eq(Bag.capacity(data, "ITEM"), 2000, "a bigger bagSize of another mod is kept")
  data.constants.bagSize = nil

  -- Thirty kinds in Items (Crystal holds 20).
  local save = { inventory = {} }
  local many = {}
  for i = 1, 30 do
    local id = "MODS_THING_" .. i
    ITEMS[id] = { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY" }
    many[#many + 1] = id
  end
  local added = 0
  for _, id in ipairs(many) do
    if Bag.add(save, id, 1, data) then added = added + 1 end
  end
  T.eq(added, 30, "thirty kinds go into Items")

  -- The PACK's view: pocketOf, the Held rows with their quantity, SELECT.
  save = { inventory = {} }
  for _, id in ipairs({ "POTION", "LEFTOVERS", "EVERSTONE", "MINT_BERRY", "POKE_BALL" }) do
    Bag.add(save, id, 2, data)
  end
  local game = { save = save, data = { items = ITEMS, moves = {} } }
  local pack = PackMenu.new(game, { save = save, items = ITEMS, world = {}, pocket = "HELD" })
  T.eq(pack:pocket().id, "HELD", "the PACK opens on the Held pocket when it is named")
  local rows = {}
  for _, r in ipairs(pack.rows) do rows[#rows + 1] = r.id .. (r.showCount and "x" or "") end
  T.eq(table.concat(rows, " "), "LEFTOVERSx EVERSTONEx", "its rows: the held items, with their quantity")
  T.eq(pack:pocketOf("LEFTOVERS"), "HELD", "PackMenu.pocketOf: HELD for a held item")
  T.eq(pack:pocketOf("POTION"), "ITEM", "and ITEM for the others")
  pack.pocketIndex = 1 pack:rebuild()
  rows = {}
  for _, r in ipairs(pack.rows) do rows[#rows + 1] = r.id end
  T.eq(table.concat(rows, " "), "POTION MINT_BERRY", "Items without the held items")
  T.check(Bag.move(save, "MINT_BERRY", "ITEM", 1, { items = ITEMS }), "Bag.move counts the Items on the screen")
  T.eq(table.concat(save.bagOrder, " "), "MINT_BERRY LEFTOVERS EVERSTONE POTION POKE_BALL",
    "the Berry first of the Items, the held ones in their places")

  local give = PackMenu.new(game, { save = save, items = ITEMS, world = {}, give = true })
  T.eq(give:pocket().id, "HELD", "GIVE from the party opens on Held")
  local sell = PackMenu.new(game, { save = save, items = ITEMS, world = {}, give = true, pocket = "ITEM" })
  T.eq(sell:pocket().id, "ITEM", "a chooser that names a pocket keeps it")
end

T.finish("gleaming_menus pockets")
