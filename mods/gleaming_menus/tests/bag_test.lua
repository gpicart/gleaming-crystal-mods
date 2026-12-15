-- Gleaming Menus PR 2 (docs/dev/ui-plan.md): the bag's kinds of item, its
-- pure parts (the bar, the descriptions, the cards in view), and the
-- engine's PackMenu patched: no CANCEL row with BAG GLEAMING, Crystal's
-- with BAG CRYSTAL, the cards drawn in place of Crystal's panel and
-- Crystal's back after a draw error.  gleaming_ui's small font is a small
-- fake (four pixels a character); the real one is the driver's
-- (tests/drivers/bag.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

-- love.graphics, counting what is drawn; the game's font, counting what it
-- prints.
local G = { n = 0 }
function G.setColor() end
function G.rectangle() G.n = G.n + 1 end
function G.polygon() end
function G.draw() end
function G.setLineWidth() end
function G.push() end
function G.pop() end
function G.translate() end
function G.newImage() return { setFilter = function() end } end
_G.love = rawget(_G, "love") or {}
love.graphics = G
love.image = { newImageData = function() return { setPixel = function() end } end }

local T = require("tests.modkit")
local ItemIcons = require("mods.gleaming_menus.src.ItemIcons")
local BagIcons = require("mods.gleaming_menus.src.BagIcons")
local BagView = require("mods.gleaming_menus.src.BagView")
local Pack = require("mods.gleaming_menus.src.Pack")
local Patch = require("mods.gleaming_menus.src.Patch")

local printed = {}
local kit = { SmallFont = {
  width = function(t) return #tostring(t) * 4 end,
  fit = function(t, max) return tostring(t):sub(1, math.floor(max / 4)) end,
  print = function(t) printed[#printed + 1] = t end,
} }
BagView.use(kit)

-- ---------------------------------------------------------- the kinds

do
  local cases = {
    { "POKE_BALL", { pocket = "BALL" }, "ball" },
    { "BICYCLE", { pocket = "KEY_ITEM" }, "key" },
    { "TM_01", { pocket = "TM_HM" }, "tm" },
    { "HM_CUT", { pocket = "TM_HM" }, "hm" },
    { "POTION", { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_NONE" }, "medicine" },
    { "RARE_CANDY", { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_NONE" }, "medicine" },
    { "MINT_BERRY", { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_HEAL_SLEEP" }, "berry" },
    { "FIRE_STONE", { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_NONE" }, "stone" },
    { "EVERSTONE", { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_NONE" }, "held" },
    { "LEFTOVERS", { pocket = "ITEM", fieldMenu = "ITEMMENU_NOUSE", heldEffect = "HELD_LEFTOVERS" }, "held" },
    { "FLOWER_MAIL", { pocket = "ITEM" }, "mail" },
    { "RED_APRICORN", { pocket = "ITEM" }, "apricorn" },
    { "SUPER_REPEL", { pocket = "ITEM", fieldMenu = "ITEMMENU_CURRENT" }, "repel" },
    { "X_ATTACK", { pocket = "ITEM" }, "battle" },
    { "NUGGET", { pocket = "ITEM" }, "treasure" },
    { "ESCAPE_ROPE", { pocket = "ITEM", fieldMenu = "ITEMMENU_CLOSE" }, "item" },
    { "MODS_OWN", { pocket = "ITEM", iconKind = "berry" }, "berry" },
  }
  for _, c in ipairs(cases) do
    T.eq(ItemIcons.kind(c[1], c[2]), c[3], c[1] .. " is drawn as " .. c[3])
  end
  T.eq(ItemIcons.kind("SOMETHING", nil), "item", "an item with no record: the plain box")
  for _, k in ipairs(ItemIcons.ORDER) do
    T.check(ItemIcons.valid(ItemIcons.KINDS[k].rows), k .. "'s drawing is 16 rows of 16")
  end
  local balls = { "POKE_BALL", "GREAT_BALL", "ULTRA_BALL", "MASTER_BALL", "LEVEL_BALL", "LURE_BALL",
    "MOON_BALL", "FRIEND_BALL", "LOVE_BALL", "FAST_BALL", "HEAVY_BALL", "PARK_BALL" }
  for _, id in ipairs(balls) do
    local icon = ItemIcons.lookup(id, { pocket = "BALL" })
    T.eq(icon.key, id, id .. " has its own drawing")
    local whole = ItemIcons.valid(icon.rows)
    for _, row in ipairs(icon.rows) do
      for ch in row:gmatch("[^.]") do
        if not ItemIcons.pixel(ch, icon.palette) then whole = false end
      end
    end
    T.check(whole, id .. "'s drawing is 16x16 with a colour for every pixel")
  end
  for _, id in ipairs({ "POTION", "SUPER_POTION", "HYPER_POTION", "MAX_POTION", "FULL_RESTORE", "ANTIDOTE",
    "BURN_HEAL", "ICE_HEAL", "AWAKENING", "PARLYZ_HEAL", "FULL_HEAL" }) do
    local icon = ItemIcons.lookup(id, { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY", heldEffect = "HELD_NONE" })
    T.eq(icon.key, id, id .. " has its own bottle")
    local whole = ItemIcons.valid(icon.rows)
    for _, row in ipairs(icon.rows) do
      for ch in row:gmatch("[^.]") do
        if not ItemIcons.pixel(ch, icon.palette) then whole = false end
      end
    end
    T.check(whole, id .. "'s bottle has a colour for every pixel")
  end
  for _, c in ipairs({ { "RED_APRICORN", "apricorn" }, { "BLK_APRICORN", "apricorn" }, { "MINT_BERRY", "berry" },
    { "GOLD_BERRY", "berry" } }) do
    local icon = ItemIcons.lookup(c[1], { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY" })
    T.eq(icon.key .. " " .. icon.kind, c[1] .. " " .. c[2], c[1] .. " has its own colours")
  end
  local drawn = 0
  for id, entry in pairs(ItemIcons.ART) do
    drawn = drawn + 1
    local whole = ItemIcons.valid(entry.rows)
    for _, row in ipairs(entry.rows) do
      for ch in row:gmatch("[^.]") do
        if not ItemIcons.pixel(ch, entry.palette) then whole = false end
      end
    end
    T.check(whole, id .. "'s drawing is 16x16 with a colour for every pixel")
  end
  T.eq(drawn, 205, "205 items have a drawing of their own (the five Exp. Candies for the candy man's mart)")
  for _, id in ipairs({ "FLOWER_MAIL", "X_ATTACK", "ZINC", "BOTTLE_CAP", "POWER_WEIGHT", "TREE_MALLET",
    "TM_RADAR", "CANDY_JAR", "ABILITYPATCH", "LIFE_ORB", "CHOICE_SCARF", "ROCKY_HELMET" }) do
    T.eq(ItemIcons.lookup(id, { pocket = "ITEM" }).key, id, id .. " is no longer a shared drawing")
  end
  for _, c in ipairs({ { "LEFTOVERS", { pocket = "ITEM", heldEffect = "HELD_LEFTOVERS" } },
    { "ESCAPE_ROPE", { pocket = "ITEM", fieldMenu = "ITEMMENU_CLOSE" } }, { "POKE_DOLL", { pocket = "ITEM" } },
    { "KINGS_ROCK", { pocket = "ITEM" } }, { "BICYCLE", { pocket = "KEY_ITEM" } },
    { "GS_BALL", { pocket = "KEY_ITEM" } } }) do
    T.eq(ItemIcons.lookup(c[1], c[2]).key, c[1], c[1] .. " has its own drawing")
  end
  T.eq(ItemIcons.lookup("BERRY_JUICE", { pocket = "ITEM" }).key, "BERRY_JUICE", "Berry Juice is a bottle of its own")
  T.eq(ItemIcons.lookup("MODS_TONIC", { pocket = "ITEM", fieldMenu = "ITEMMENU_PARTY" }).key, "medicine",
    "another mod's medicine: the medicine drawing")
  T.eq(ItemIcons.lookup("MODS_BALL", { pocket = "BALL" }).key, "ball", "another mod's ball: the plain ball")
  local fire = ItemIcons.lookup("TM_11", { pocket = "TM_HM" }, { 240, 128, 48 })
  T.eq(fire.palette.d[1] .. "," .. fire.palette.d[2], "240,128", "a machine's disc shaded in its move type")
  T.check(fire.key ~= ItemIcons.lookup("TM_01", { pocket = "TM_HM" }).key, "and drawn apart from the plain disc")
  local disc = ItemIcons.lookup("TM_01", { pocket = "TM_HM" })
  T.check(disc.palette ~= nil and disc.palette.D ~= nil, "the TM disc is drawn in colour")
  for _, id in ipairs({ "ITEM", "BALL", "KEY_ITEM", "TM_HM" }) do
    T.check(BagIcons.valid(BagIcons.lookup(id).rows), "Crystal's pocket " .. id .. " has a tile")
  end
end

-- ---------------------------------------------------------- the grid

do
  T.eq(BagView.gridScroll(1, 20, 0), 0, "the first cell: no scroll")
  T.eq(BagView.gridScroll(19, 20, 0), 6, "the fourth row: a row down")
  T.eq(BagView.gridScroll(2, 20, 12), 0, "back on the first row: up again")
  T.eq(BagView.gridScroll(20, 20, 0), 6, "never past the last row")
  T.eq(BagView.gridStep(3, 20, 1), 9, "down: a row")
  T.eq(BagView.gridStep(3, 20, -1), 3, "up on the top row stays")
  T.eq(BagView.gridStep(17, 20, 1), 20, "down onto a short row: its last cell")
  T.eq(BagView.gridStep(20, 20, 1), 20, "down on the last row stays")
  T.eq(BagView.gridSide(1, 20, -1), nil, "left on a row's first cell: the pocket changes")
  T.eq(BagView.gridSide(2, 20, -1), 1, "left: a cell")
  T.eq(BagView.gridSide(6, 20, 1), nil, "right on a row's last cell: the pocket changes")
  T.eq(BagView.gridSide(20, 20, 1), nil, "right on the last item: the pocket changes")
  local rows = {}
  for i = 1, 20 do rows[i] = { id = "POTION" } end
  local cells = BagView.cells({ rows = rows, scroll = 6, index = 8 })
  T.eq(#cells, 18, "eighteen cells")
  T.eq(cells[1].index .. "," .. cells[1].x .. "," .. cells[1].y, "7,2,22", "from the scroll, under the bar")
  T.eq(cells[2].picked, true, "the cursor's cell is picked")
  T.eq(cells[15].row, nil, "past the last item: an empty cell")
  local view = "grid"
  local viewOf = BagView.viewOf
  BagView.viewOf = function() return view end
  T.eq(BagView.isGrid(), true, "the save says grid")
  view = "odd"
  T.eq(BagView.view(), "cards", "anything else: cards")
  BagView.viewOf = viewOf
  local tags = { function() error("boom") end, function(id) return id == "ULTRA_BALL" and "12%" or nil end }
  T.eq(BagView.tagFor(tags, "ULTRA_BALL", {}), "12%", "a tag from another mod (one that fails is skipped)")
  T.eq(BagView.tagFor(tags, "POTION", {}), nil, "no tag for the rest")
end

-- ---------------------------------------------------------- the pure parts

do
  local bar = BagView.barLayout({ { id = "ITEM" }, { id = "BALL" }, { id = "KEY_ITEM" }, { id = "TM_HM" } }, 2)
  T.eq(bar[1].x .. "," .. bar[1].w, "3,14", "a closed pocket's tile, 14 wide")
  T.eq(bar[2].x .. "," .. bar[2].w, "19,58", "the open one, 58 wide with its name")
  T.eq(bar[4].x + bar[4].w <= BagView.W, true, "the four fit the bar")

  T.eq(BagView.plain("Powers up fire-<NEXT>type moves. (HOLD)"), "Powers up fire-type moves. (HOLD)",
    "a real hyphen at the break stays")
  T.eq(BagView.plain("A BALL for catch-<NEXT>ing fast POKéMON."), "A BALL for catching fast POKéMON.",
    "a word cut at the break is one word")
  T.eq(BagView.plain("Repels weak POK\195\169-<NEXT>MON."), "Repels weak POK\195\169MON.", "POKéMON cut at the break")
  T.eq(BagView.plain("A BALL for lower-<NEXT>level"), "A BALL for lower-level", "lower-level keeps its hyphen")
  T.eq(BagView.plain("Restores HP<NEXT>by 20."), "Restores HP by 20.", "<NEXT> is a space")
  local lines = BagView.describe("one two three four five six seven eight nine ten eleven", 2, 40)
  T.eq(#lines, 2, "a long description is cut to two lines")
  T.check(lines[2]:sub(-3) == "..." or #lines[2] <= 10, "the last line says it is cut")
end

do
  local items = {
    POTION = { name = "POTION", description = "Restores HP<NEXT>by 20.", pocket = "ITEM" },
    TM_01 = { name = "TM01", teaches = "DYNAMICPUNCH", pocket = "TM_HM" },
  }
  local menu = { items = items, game = { data = { moves = { DYNAMICPUNCH = { description = "Hits hard." } } } } }
  local card = BagView.card(menu, { id = "POTION", name = "POTION", count = 3, showCount = true }, "ITEM")
  T.eq(card.name .. " " .. card.right, "Potion \xc3\x973", "an item's card: its name and quantity")
  T.eq(card.lines[1], "Restores HP by 20.", "and its description")
  card = BagView.card(menu, { id = "TM_01", name = "TM01", teaches = "DYNAMICPUNCH", tmhmLabel = "01", count = 1 },
    "TM_HM")
  T.eq(card.name .. " " .. card.right, "Dynamicpunch TM01", "a TM's card: the move and the machine")
  T.eq(card.lines[1], "Hits hard.", "and the move's description")
  card = BagView.card(menu, { id = "BICYCLE", name = "BICYCLE", count = 1, showCount = false }, "KEY_ITEM")
  T.eq(card.right, nil, "no quantity on a key item")
  local Text = require("mods.gleaming_menus.src.Text")
  for _, c in ipairs({ { "SUPER POTION", "Super Potion" }, { "KING'S ROCK", "King's Rock" }, { "HP UP", "HP Up" },
    { "POK\195\169 BALL", "Pok\195\169 Ball" }, { "EXP.SHARE", "EXP.Share" }, { "TM01", "TM01" },
    { "Chris", "Chris" }, { "S.S.TICKET", "S.S.Ticket" }, { "GS BALL", "GS Ball" },
    { "<PO><KE>GEAR", "Pok\195\169gear" } }) do
    T.eq(Text.mixedCase(c[1]), c[2], c[1] .. " in mixed case")
  end

  local rows = {}
  for i = 1, 8 do rows[i] = { id = "POTION", name = "R" .. i } end
  local cards = BagView.cards({ rows = rows, scroll = 2, index = 4 })
  T.eq(#cards, 5, "five cards in view")
  T.eq(cards[1].index .. "," .. cards[1].y, "3,21", "from the scroll, under the bar")
  T.eq(cards[2].picked, true, "the cursor's card is picked")
end

-- ---------------------------------------------------------- the engine's pack

local PackMenu = require("src.ui.gen2.PackMenu")
local Chrome = require("src.ui.gen2.Chrome")
local state = { on = true, broken = nil }
local origDraw = PackMenu.drawPanel
local crystalDrawn = 0
-- Crystal's own panel needs the ROM's tiles; counted instead.
PackMenu.drawPanel = function() crystalDrawn = crystalDrawn + 1 end
local texts = {}
local Font = require("src.render.Font")
local fontWidth = Font.width
Font.width = function(t) return #tostring(t) * 8 end
Chrome.printThrough = function(t) texts[#texts + 1] = t end
local boxes = 0
local chromeBox = Chrome.box
Chrome.box = function() boxes = boxes + 1 end
Pack.install(Patch, PackMenu, Chrome, kit, function() return state.on and not state.broken end,
  function() end, function(why) state.broken = why end)

local items = {
  POTION = { name = "POTION", description = "Restores HP<NEXT>by 20.", pocket = "ITEM" },
  ANTIDOTE = { name = "ANTIDOTE", description = "Cures poisoned<NEXT>POKéMON.", pocket = "ITEM" },
}
local save = { inventory = { POTION = 3, ANTIDOTE = 1 }, bagOrder = { "POTION", "ANTIDOTE" }, party = {} }
local game = { save = save, data = { items = items, text = {} } }
local ok, menu = pcall(PackMenu.new, game, { save = save, items = items })
T.check(ok, "the engine's PACK opens (" .. tostring(not ok and menu) .. ")")
if ok then
  T.eq(#menu.rows, 2, "two items in the ITEM pocket")
  T.eq(menu:total(), 2, "GLEAMING: no CANCEL row")
  menu.index = 2
  T.eq(menu:isCancel(), false, "the last row is an item")
  G.n = 0
  menu:drawPanel()
  T.check(G.n > 0 and crystalDrawn == 0, "GLEAMING: the cards are drawn, not Crystal's panel")
  T.eq(Pack.drawn, 1, "one bag drawn")
  local seen = table.concat(texts, "|")
  T.check(seen:find("Potion", 1, true) and seen:find("Antidote", 1, true) and true or false,
    "each item's name on its card")
  T.check(boxes == 0, "no message box while none is up")
  menu.message = { "Hi" }
  menu:drawPanel()
  T.check(boxes > 0, "a message brings the engine's box")
  menu.message = nil

  state.on = false
  T.eq(menu:total(), 3, "CRYSTAL: Crystal's CANCEL row")
  menu:drawPanel()
  T.eq(crystalDrawn, 1, "CRYSTAL: Crystal's panel")
  state.on = true

  -- A draw error: logged, Crystal's pack for the rest.
  local plain = BagView.drawCards
  BagView.drawCards = function() error("boom") end
  menu:drawPanel()
  BagView.drawCards = plain
  T.check(state.broken ~= nil and tostring(state.broken):match("boom") ~= nil, "a draw error is reported")
  T.eq(crystalDrawn, 2, "and Crystal's panel stands in")
  T.eq(menu:total(), 3, "with Crystal's CANCEL row back")
end
PackMenu.drawPanel = origDraw
Chrome.box = chromeBox
Font.width = fontWidth

-- ---------------------------------------------------------- the mart (PR 4)

do
  local MartView = require("mods.gleaming_menus.src.MartView")
  local shelf = {
    POTION = { name = "POTION", description = "Restores HP<NEXT>by 20.", pocket = "ITEM", price = 300 },
    NUGGET = { name = "NUGGET", description = "Made of pure gold.", pocket = "ITEM", price = 10000 },
    TM_41 = { name = "TM41", teaches = "THUNDERPUNCH", pocket = "TM_HM", price = 3000 },
    BICYCLE = { name = "BICYCLE", pocket = "KEY_ITEM", price = 0, canToss = false },
  }
  local cash = 1000
  local mart = { items = shelf, martType = "STANDARD", phase = "buy", index = 1, scroll = 0,
    save = { inventory = { POTION = 2, TM_41 = 1 } },
    game = { data = { moves = { THUNDERPUNCH = { name = "THUNDERPUNCH", description = "An electric punch." } } } },
    money = function() return cash end,
    entries = { { id = "POTION", name = "POTION", price = 300 }, { id = "NUGGET", name = "NUGGET", price = 10000 } } }
  T.eq(MartView.pill(mart).name, "Pok\xc3\xa9 Mart", "a standard mart's pill")
  local card = MartView.card(mart, mart.entries[1])
  T.eq(card.name .. " " .. tostring(card.held) .. " " .. card.price, "Potion 2 \xc2\xa5300",
    "a card: the name, how many held, the price")
  T.eq(card.poor, false, "a price the money pays: not red")
  T.eq(MartView.card(mart, mart.entries[2]).poor, true, "a price the money does not pay: red")
  local tm = MartView.card(mart, { id = "TM_41", name = "TM41", price = 3000 })
  T.eq(tm.name .. " " .. tm.corner .. " " .. tm.tag.label, "Thunderpunch TM41 Owned",
    "a TM: the move, its number, Owned when held")
  T.eq(tm.lines[1], "An electric punch.", "and the move's description")
  T.eq(MartView.card(mart, { id = "NUGGET", price = 1, soldOut = true }).tag.label, "Sold out", "sold out")
  T.eq(MartView.total(mart), 2, "no CANCEL row")
  mart.entries = {}
  for i = 1, 8 do mart.entries[i] = { id = "POTION", name = "P" .. i, price = 300 } end
  mart.index = 8 MartView.ensureVisible(mart)
  T.eq(mart.scroll, 3, "five in view: the last at the bottom")
  mart.index = 2 MartView.ensureVisible(mart)
  T.eq(mart.scroll, 1, "up again: the cursor's row at the top")
  T.eq(#MartView.cards(mart), 5, "five cards")
  T.eq(MartView.maxQuantity(1000, 300), 3, "the ceiling: what the money pays for")
  T.eq(MartView.maxQuantity(100, 300), 1, "one at least")
  T.eq(MartView.maxQuantity(999999, 1), 99, "99 at most")
  mart.qtyItem, mart.qty, mart.phase = { id = "POTION", name = "POTION", price = 300 }, 3, "buyQuantity"
  local q = MartView.quantity(mart)
  T.eq(q.totalText .. " " .. q.afterText, "\xc2\xa5900 After \xc2\xa5100", "the panel: total and money after")
  mart.qty = 4
  T.eq(MartView.quantity(mart).afterText, "Short \xc2\xa5200", "more than the money: short")
  mart.phase, mart.qty = "sellQuantity", 2
  T.eq(MartView.quantity(mart).totalText, "\xc2\xa5300", "selling: half the price each")
  T.eq(MartView.sellTag(mart, "NUGGET"), "\xc2\xa55000", "the sell tag: what the clerk pays for one")
  T.eq(MartView.sellTag(mart, "BICYCLE"), nil, "nothing for what cannot be sold")
  mart.entries = { { id = "TM_41" } }
  local Text = require("mods.gleaming_menus.src.Text")
  T.eq(Text.namedLine("3 POTION(S)", "POTION", 3), "3 Potions", "a clerk's line: the plural our way")
  T.eq(Text.namedLine("1 POTION(S)", "POTION", 1), "1 Potion", "one: no s")
  T.eq(Text.namedLine("2 BERRY(S) will be", "BERRY", 2), "2 Berries will be", "a Berry: Berries")
  T.eq(Text.namedLine("2 CARBOS(S)", "CARBOS", 2), "2 Carbos", "a name ending in s keeps it")
  T.eq(Text.namedLine("Got POK\195\169 BALL.", "POK\195\169 BALL", 1), "Got Pok\195\169 Ball.",
    "the name alone in mixed case")
  T.eq(MartView.pill(mart).name, "TM Corner", "a counter of machines: the TM Corner")
end

T.finish("gleaming_menus bag")
