-- Gleaming Frontier PR 1 (docs/dev/frontier-plan.md): the points, the
-- shelves, the shop's lines and the Battle Tower's pay.  The clerk and the
-- buy list in the game are the driver's (tests/drivers/shop.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local Points = require("mods.gleaming_frontier.src.Points")
local Shop = require("mods.gleaming_frontier.src.Shop")
local ShopMenu = require("mods.gleaming_frontier.src.ShopMenu")
local Clerk = require("mods.gleaming_frontier.src.Clerk")
local Tower = require("mods.gleaming_frontier.src.Tower")

-- ------------------------------------------------------------- points
local function store()
  local t = {}
  return { get = function(_, k) return t[k] end, set = function(_, k, v) t[k] = v end, raw = t }
end
local s = store()
T.eq(Points.count(s), 0, "a new save has 0 BP")
T.eq(Points.count(nil), 0, "no save, 0 BP")
T.eq(Points.give(s, 20), 20, "give 20")
T.eq(Points.count(s), 20, "20 BP")
T.eq(Points.give(s, -5), 0, "a negative give adds nothing")
T.eq(Points.take(s, 25), false, "cannot take 25 of 20")
T.eq(Points.count(s), 20, "a refused take leaves the count")
T.eq(Points.take(s, 16), true, "take 16")
T.eq(Points.count(s), 4, "4 BP left")
T.eq(Points.give(s, 20000), Points.MAX - 4, "a give stops at MAX")
T.eq(Points.count(s), Points.MAX, "MAX BP")
Points.set(s, -3)
T.eq(Points.count(s), 0, "set clamps at 0")
s.raw.bp = "junk"
T.eq(Points.count(s), 0, "a broken value reads 0")
T.eq(Points.text(34), "34 BP", "points are written \"34 BP\"")

-- ------------------------------------------------------------- shelves
local items = {
  RARE_CANDY = { id = "RARE_CANDY", name = "RARE CANDY" },
  PP_UP = { id = "PP_UP", name = "PP UP" },
  ABILITY_CAP = { id = "ABILITY_CAP", name = "ABILITY CAP" },
  POWER_WEIGHT = { id = "POWER_WEIGHT", name = "POWER WEIGHT" },
  FIRE_STONE = { id = "FIRE_STONE", name = "FIRE STONE" },
  KINGS_ROCK = { id = "KINGS_ROCK", name = "KING'S ROCK" },
  TM_DYNAMICPUNCH = { id = "TM_DYNAMICPUNCH", pocket = "TM_HM", tmNumber = 1 },
  TM_HEADBUTT = { id = "TM_HEADBUTT", pocket = "TM_HM", tmNumber = 2 },
  TM_CURSE = { id = "TM_CURSE", pocket = "TM_HM", tmNumber = 3 },
  TM_THUNDER = { id = "TM_THUNDER", pocket = "TM_HM", tmNumber = 25 },
  TM_EARTHQUAKE = { id = "TM_EARTHQUAKE", pocket = "TM_HM", tmNumber = 26 },
  TM_FLAMETHROWER = { id = "TM_FLAMETHROWER", pocket = "TM_HM", tmNumber = 51 },
  HM_CUT = { id = "HM_CUT", pocket = "TM_HM", hmNumber = 1 },
  [217] = 217,
}
local marts = { lists = { { "TM_HEADBUTT", "PP_UP" } } }
local function ids(rows)
  local out = {}
  for i, r in ipairs(rows) do out[i] = r.id .. ":" .. r.bp end
  return table.concat(out, " ")
end
local none = function() return false end
local all = function() return true end
T.eq(ids(Shop.shelf("TRAINING", items, marts, none)), "RARE_CANDY:16 PP_UP:24",
  "TRAINING alone: RARE CANDY and PP UP (no item the game lacks)")
T.eq(ids(Shop.shelf("TRAINING", items, marts, all)),
  "RARE_CANDY:16 PP_UP:24 POWER_WEIGHT:24 ABILITY_CAP:32",
  "TRAINING with Gleaming EVs and Gleaming Abilities")
T.eq(ids(Shop.shelf("TRAINING", items, marts, function(id) return id == "gleaming_abilities" end)),
  "RARE_CANDY:16 PP_UP:24 ABILITY_CAP:32", "a row waits for its own mod")
items.LIFE_ORB = { id = "LIFE_ORB", name = "LIFE ORB" }
items.SHELL_BELL = { id = "SHELL_BELL", name = "SHELL BELL" }
T.eq(ids(Shop.shelf("TRAINING", items, marts, function(id) return id == "gleaming_items" end)),
  "RARE_CANDY:16 PP_UP:24 LIFE_ORB:24 SHELL_BELL:24", "Gleaming Items' battle items at 24 BP")
T.eq(ids(Shop.shelf("TRAINING", items, marts, none)), "RARE_CANDY:16 PP_UP:24",
  "...only with Gleaming Items")
items.LIFE_ORB, items.SHELL_BELL = nil, nil
T.eq(ids(Shop.shelf("EVOLUTION", items, marts, none)), "FIRE_STONE:16 KINGS_ROCK:24", "EVOLUTION")
T.eq(ids(Shop.shelf("TMS", items, marts, none)), "TM_DYNAMICPUNCH:32 TM_CURSE:32 TM_EARTHQUAKE:32",
  "TMs: one-copy TM01-50 in order, no mart's, no prize, no TM51+, no HM")
T.eq(#Shop.shelf("NOPE", items, marts, none), 0, "an unknown shelf is empty")

T.eq(Shop.addRow({ shelf = "TRAINING", item = "KINGS_ROCK", bp = 40 }), true, "another mod adds a row")
T.eq(Shop.addRow({ item = 5 }), false, "a row needs an item")
T.eq(ids(Shop.shelf("TRAINING", items, marts, none)), "RARE_CANDY:16 PP_UP:24 KINGS_ROCK:40",
  "the added row is last")
Shop.addRow({ shelf = "TRAINING", item = "KINGS_ROCK", bp = 44 })
T.eq(ids(Shop.shelf("TRAINING", items, marts, none)), "RARE_CANDY:16 PP_UP:24 KINGS_ROCK:44",
  "adding it again changes its price")
Shop.addRow({ shelf = "EVOLUTION", item = "PP_UP", bp = 2, needs = "other_mod" })
T.eq(ids(Shop.shelf("EVOLUTION", items, marts, none)), "FIRE_STONE:16 KINGS_ROCK:24",
  "an added row waits for its mod too")
Shop.extra = {}

-- ----------------------------------------------------------- the lines
local function fits(pages, what)
  for _, p in ipairs(pages) do
    for _, line in ipairs(p) do T.check(#line <= 18, what .. ": \"" .. line .. "\" fits 18") end
  end
end
fits(ShopMenu.finalPrice(99, "DRAGON SCALE", 9999), "the price question")
T.eq(ShopMenu.finalPrice(3, "RARE CANDY", 48)[1][1], "3 RARE CANDY", "three named with the count")
T.eq(ShopMenu.finalPrice(1, "PP UP", 24)[1][1], "PP UP", "one named alone")
T.eq(ShopMenu.finalPrice(3, "RARE CANDY", 48)[1][2], "for 48 BP. OK?", "the price in BP")
for _, k in ipairs({ "thanks", "noMoney", "packFull" }) do fits(ShopMenu.TEXT[k], k) end
T.eq(ShopMenu.moneyText(120), " 120 BP", "the money box's seven tiles")
T.eq(#ShopMenu.moneyText(9999), 7, "9999 BP fills them")
local e = ShopMenu.entries({ { id = "PP_UP", bp = 24 }, { id = "ODD", bp = 1 } }, items)
T.eq(e[1].name .. "/" .. e[1].price, "PP UP/24", "an entry: the item's name, its points")
T.eq(e[2].name, "ODD", "an item with no name shows its id")

for _, body in pairs(Clerk.TEXT) do
  for line in Clerk.say(body, "9999 BP"):gsub("\f", "\n"):gmatch("[^\n]+") do
    T.check(#line <= 18, "clerk: \"" .. line .. "\" fits 18")
  end
end
T.eq(Clerk.say("You have {BP}.", "34 BP"), "You have 34 BP.", "the count in the clerk's line")
local h = Clerk.header({ "TRAINING", "EVOLUTION", "TMs" })
T.eq(#h.items, 4, "the menu: three shelves and CANCEL")
T.eq(h.items[4], "CANCEL", "CANCEL last")
T.eq(h.right, 12, "the box fits EVOLUTION and the cursor")
T.eq(h.bottom, 9, "four rows, two tiles apart")

-- ---------------------------------------------------------- the Tower
T.eq(Tower.pay(0), 0, "no battle, no pay")
T.eq(Tower.pay(1), 2, "a win pays 2")
T.eq(Tower.pay(6), 2, "the sixth pays 2")
T.eq(Tower.pay(7), 8, "the seventh pays 8")
local run = 0
for i = 1, 7 do run = run + Tower.pay(i) end
T.eq(run, 20, "a whole run pays 20")

T.finish("gleaming_frontier shop")
