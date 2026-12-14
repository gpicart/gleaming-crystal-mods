-- Gleaming Menus, the screens-rest plan's PR 5: the PC and the screens
-- beside it.  The pure parts of each view (the item PC's cards, the bank's
-- limit and model, the elevator's rows and scroll, DECORATION's kinds, rows
-- and footer, the Day-Care's model), the bar tiles, and the patches: PC
-- GLEAMING draws the views and PC CRYSTAL gives the engine's back, a draw
-- error turns the PC Crystal's.  The real drawing is the driver's
-- (tests/drivers/pc.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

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
local BagIcons = require("mods.gleaming_menus.src.BagIcons")
local BagView = require("mods.gleaming_menus.src.BagView")
local PcItemsView = require("mods.gleaming_menus.src.PcItemsView")
local BankView = require("mods.gleaming_menus.src.BankView")
local ElevatorView = require("mods.gleaming_menus.src.ElevatorView")
local DecorView = require("mods.gleaming_menus.src.DecorView")
local DayCareCard = require("mods.gleaming_menus.src.DayCareCard")
local Pc = require("mods.gleaming_menus.src.Pc")
local Patch = require("mods.gleaming_menus.src.Patch")
local Decorations = require("src.core.gen2.Decorations")
local Breeding = require("src.core.gen2.Breeding")

local printed = {}
BagView.use({ SmallFont = {
  width = function(t) return #tostring(t) * 4 end,
  fit = function(t, max) return tostring(t):sub(1, math.floor(max / 4)) end,
  print = function(t) printed[#printed + 1] = t end,
} })
-- The game's font, without the engine's ROM data.
BagView.paint.text = function(str) printed[#printed + 1] = str end
BagView.paint.textWidth = function(str) return #tostring(str) * 8 end

-- ---------------------------------------------------------- the tiles

for _, id in ipairs({ "ITEM_PC", "LIFT", "LAMP", "EGG", "BANK" }) do
  T.check(BagIcons.valid(BagIcons.POCKETS[id] and BagIcons.POCKETS[id].rows), id .. " has a 10x10 tile")
end

-- ---------------------------------------------------------- the item PC

do
  local rows = {}
  for i = 1, 6 do rows[i] = { id = "POTION", name = "POTION", count = i } end
  rows[3] = { id = "HM_CUT", name = "HM01", count = 1 }
  local menu = { rows = rows, scroll = 3, listIndex = 7, phase = "toss",
    cantToss = function(_, id) return id == "HM_CUT" end }
  local cards = PcItemsView.cards(menu)
  T.eq(#cards, 4, "four cards in view")
  T.eq(cards[1].index, 4, "from the engine's scroll")
  T.check(cards[4].cancel and cards[4].picked, "the CANCEL row last, picked")
  menu.scroll = 0
  cards = PcItemsView.cards(menu)
  T.eq(cards[3].row.showCount, false, "a stack that cannot be tossed shows no count")
  T.eq(PcItemsView.bar(menu).tag.label, "Toss", "the bar says Toss")
  T.eq(PcItemsView.bar(menu).count, "6/50", "and the stacks in use")
  T.eq(PcItemsView.bar({ rows = {}, phase = "withdraw" }).tag.label, "Withdraw", "or Withdraw")
  T.check(PcItemsView.hollow({ qtyState = {} }), "hollow under the quantity box")
  T.check(not PcItemsView.hollow({ qtyState = {}, switching = 2 }), "not while moving a stack")
end

-- ---------------------------------------------------------- the bank

do
  T.eq(BankView.limit("deposit", 1000, 300), 300, "a deposit: at most what you hold")
  T.eq(BankView.limit("deposit", 999900, 3000), 99, "and what the account still takes")
  T.eq(BankView.limit("withdraw", 500, 0), 500, "a withdrawal: at most what is saved")
  T.eq(BankView.limit("withdraw", 5000, 999000), 999, "and what you can still carry")
  local m = BankView.model({ kind = "deposit", saved = 1250, held = 3000, amount = 200, position = 3 })
  T.eq(m.digits, "000200", "six digits")
  T.eq(m.afterSaved, 1450, "after: saved")
  T.eq(m.afterHeld, 2800, "after: held")
  T.check(m.possible, "possible")
  m = BankView.model({ kind = "withdraw", saved = 1250, held = 3000, amount = 5000 })
  T.check(not m.possible, "more than is saved: not possible (drawn red)")
  T.eq(m.label, "Withdraw", "the kind's word")
  BankView.draw({ kind = "deposit", saved = 1, held = 2, amount = 0, position = 5 })
end

-- ---------------------------------------------------------- the elevator

do
  local names = { "B4F", "B3F", "B2F", "B1F", "1F", "2F", "3F", "4F", "5F", "6F" }
  local floors = {}
  for i, map in ipairs({ "GOLDENROD_DEPT_STORE_B1F", "GOLDENROD_DEPT_STORE_1F", "GOLDENROD_DEPT_STORE_5F",
    "ROCKET_HIDEOUT_B1F" }) do
    floors[i] = { floorId = ({ 3, 4, 8, 3 })[i], destMap = map }
  end
  local menu = { floors = floors, floorNames = names, origin = 2, index = 3 }
  local rows = ElevatorView.rows(menu)
  T.eq(rows[1].floor, "B1F", "the floor's name from the ROM's list")
  T.eq(rows[3].label, "TMs", "what is on 5F")
  T.check(rows[2].here and rows[3].picked, "the current floor, the picked one")
  T.eq(rows[4].label, nil, "a floor with no entry: its name alone")
  T.eq(ElevatorView.nowOn(menu), "Now on 1F", "the bar says where you are")
  T.eq(ElevatorView.scroll(1, 7, 0), 0, "seven floors fit")
  T.eq(ElevatorView.scroll(10, 10, 0), 10 * 17 - (144 - 22), "the last of ten kept in view")
  for map in pairs(ElevatorView.LABELS) do
    T.check(map:match("^GOLDENROD_DEPT_STORE_") or map:match("^CELADON_DEPT_STORE_"), map .. " is a store's floor")
  end
  ElevatorView.draw(menu)
end

-- ---------------------------------------------------------- DECORATION

do
  local flags = {}
  local events = { get = function(_, f) return flags[f] end, set = function(_, f, v) flags[f] = v end }
  for _, id in ipairs({ 2, 3, 7, 30, 31 }) do Decorations.give(events, id) end
  local labels = { [1] = "BED", [6] = "CARPET", [29] = "ORNAMENT" }
  -- The names without the ROM's text.
  local Named = setmetatable({ name = function(id) return id == 2 and "FEATHERY BED" or ("DECO " .. id) end },
    { __index = Decorations })
  local K = { Decorations = Named, label = function(c) return labels[c.id] or "?" end }
  local state = {}
  local bed = Decorations.CATEGORIES[1]
  local menu = { categories = Decorations.ownedCategories(events), events = events, state = state,
    index = 1, mode = "category" }
  local kinds = DecorView.kinds(menu, K)
  T.eq(kinds[1].label, "Bed", "a kind in mixed case")
  T.eq(kinds[1].owned, 2, "two beds owned")
  T.eq(kinds[#kinds].label, "Exit", "Exit last")
  T.check(kinds[#kinds].exit, "and marked")
  T.eq(kinds[1].placed, nil, "nothing set up")
  state.bed = 2
  kinds = DecorView.kinds(menu, K)
  T.eq(kinds[1].placed, "Feathery Bed", "a bed set up: its name")
  menu.mode, menu.category, menu.rows, menu.index = "items", bed, Decorations.rows(events, bed), 1
  local items = DecorView.items(menu, K)
  T.eq(#items, 4, "two beds, Put It Away, Cancel")
  T.check(items[1].inRoom, "the bed in the room")
  T.check(items[3].putAway and items[4].cancel, "Put It Away and Cancel last")
  T.eq(items[4].label, "Cancel", "Cancel's word")
  T.eq(DecorView.footer(menu, K, items[1]), DecorView.ALREADY, "the one set up: already")
  T.eq(DecorView.footer(menu, K, items[2]), DecorView.REPLACES:format(kinds[1].placed), "the other replaces it")
  T.eq(DecorView.footer(menu, K, items[4]), DecorView.BACK, "Cancel goes back")
  T.eq(DecorView.scroll(9, 10, 0), 2, "seven rows in view")
  DecorView.draw(menu, K)
end

-- ---------------------------------------------------------- the Day-Care

do
  local save = { dayCare = { man = { mon = { species = "PIKACHU", level = 21, experience = 0 } }, lady = {} } }
  local K = { Breeding = { side = Breeding.side, levelGrowth = function() return 21, 23, 2 end,
    retrievePrice = Breeding.retrievePrice }, name = function() return "Pikachu" end,
    gender = function() return "female" end, bond = function() return "friendly" end }
  local m = DayCareCard.model(save, {}, K)
  T.eq(m.man.level, 21, "the level it came in at")
  T.eq(m.man.grown, 2, "and the levels it gained")
  T.eq(m.man.fee, Breeding.retrievePrice(2), "the fee to take it back")
  T.eq(m.lady, nil, "nobody with the lady")
  T.eq(m.bond, nil, "no bond with one")
  save.dayCare.lady.mon = { species = "DITTO", level = 30 }
  m = DayCareCard.model(save, {}, K)
  T.eq(m.bond, "They get along", "two: Crystal's answer in words")
  T.eq(DayCareCard.model({ dayCare = { man = {}, lady = {} } }, {}, K), nil, "nobody in: no card")
  T.check(not DayCareCard.shown({ side = "outside" }), "no card outside")
  T.eq(DayCareCard.name({ pokemon = { PIKACHU = { name = "PIKACHU" } } }, { species = "PIKACHU" }), "Pikachu",
    "the species' name in mixed case")
  DayCareCard.draw(m, {})
end

-- ---------------------------------------------------------- the patches

do
  local calls = {}
  local function class(name)
    local C = {}
    C.drawPanel = function(self) calls[#calls + 1] = name .. ":" .. tostring(self and self.mode) end
    C.drawList = function() calls[#calls + 1] = name .. ".list" end
    return C
  end
  local Items, Bank, Lift, Deco, Care = class("items"), class("bank"), class("lift"), class("deco"), class("care")
  Items.PC_ITEM_CAPACITY = 50
  Deco.CATEGORY_LABELS = { [1] = "x" }
  local gleaming, why = true, nil
  local function on() return gleaming and not why end
  local Named = setmetatable({ name = function() return "X" end }, { __index = Decorations })
  Pc.install(Patch, { ItemPcMenu = Items, BankOfMom = Bank, ElevatorMenu = Lift, DecorationMenu = Deco,
    DayCareMenu = Care, Decorations = Named, Breeding = Breeding, RomText = function() return "BED" end },
    on, function(w) why = w end)
  local before = Pc.drawn.bank
  Bank.drawPanel({ kind = "deposit", saved = 0, held = 0, amount = 0 })
  T.eq(Pc.drawn.bank, before + 1, "PC GLEAMING: the bank's panel")
  T.eq(#calls, 0, "not the engine's box")
  local lift = { floors = {}, index = 1 }
  Lift.drawPanel(lift)
  T.check(lift.isOpaque, "the elevator fills the screen")
  local deco = { mode = "side", categories = {}, rows = { 0 }, category = Decorations.CATEGORIES[1],
    state = {}, index = 1 }
  Deco.drawPanel(deco)
  T.eq(calls[#calls], "deco:side", "the side question is the engine's box, over the list")
  deco.mode, deco.pages = "items", { "x" }
  Deco.drawPanel(deco)
  T.eq(calls[#calls], "deco:gleaming", "a line: the engine draws only its box")
  T.eq(deco.mode, "items", "and the mode is back")
  Items.drawList({ rows = {}, listIndex = 1, scroll = 0, phase = "withdraw" })
  T.check(calls[#calls] ~= "items.list", "the item PC's list as cards")
  Care.drawPanel({ side = "man", save = { dayCare = { man = {}, lady = {} } } })
  T.eq(calls[#calls], "care:nil", "the Day-Care's lines are the engine's")
  gleaming = false
  Lift.drawPanel(lift)
  T.check(not lift.isOpaque, "PC CRYSTAL: the elevator over the map again")
  T.eq(calls[#calls], "lift:nil", "and Crystal's")
  Bank.drawPanel({})
  T.eq(calls[#calls], "bank:nil", "Crystal's bank box")
  gleaming = true
  T.eq(why, nil, "no draw error so far")
  -- A draw error: Crystal's for the session.
  Bank.drawPanel(nil)
  T.check(why ~= nil, "a draw error turns the PC off")
  T.eq(calls[#calls], "bank:nil", "and Crystal's box is drawn instead")
end

T.finish("gleaming_menus pc")
