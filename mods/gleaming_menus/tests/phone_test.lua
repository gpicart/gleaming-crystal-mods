-- Gleaming Menus PR 1 (docs/dev/ui-plan.md): the phone START menu's grid
-- moves, the kept order, the icons, and the mod loaded by gen1recomp's own
-- loader with gleaming_ui: the START screen registered, PHONE or LIST by the
-- option.  The real game is the driver's (tests/drivers/phone.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local PhoneGrid = require("mods.gleaming_menus.src.PhoneGrid")
local PhoneIcons = require("mods.gleaming_menus.src.PhoneIcons")
local PhoneMenu = require("mods.gleaming_menus.src.PhoneMenu")

local function items(n)
  local out = {}
  for i = 1, n do out[i] = { label = "ROW" .. i, value = "r" .. i } end
  return out
end
local function values(list)
  local out = {}
  for i, item in ipairs(list) do out[i] = type(item) == "table" and item.value or item end
  return table.concat(out, " ")
end

-- ---------------------------------------------------------- the grid's moves

do
  -- Crystal's eight rows with MODS: three rows of three, the last short.
  local g = PhoneGrid.new({ items = items(8) })
  T.eq(g.index, 1, "the cursor starts on the first icon")
  g:move("right") T.eq(g.index, 2, "right: the next icon")
  g:move("left") g:move("left") T.eq(g.index, 8, "left from the first wraps to the last")
  g.index = 6 g:move("down") T.eq(g.index, 8, "down with no icon under: the last icon")
  g.index = 8 g:move("down") T.eq(g.index, 2, "down on the last row wraps to the first row's column")
  g.index = 3 g:move("up") T.eq(g.index, 8, "up on the first row, column empty below: the last icon")
  g.index = 2 g:move("up") T.eq(g.index, 8, "up on the first row: the last row's same column")
  T.eq(#g:visible(), 8, "three rows show eight icons")
  T.eq(g:moreBelow(), false, "nothing more below")

  local c = PhoneGrid.new({ items = items(8), rows = 2 })
  T.eq(#c:visible(), 6, "in the Bug Contest two rows show")
  c.index = 8 c:ensureVisible()
  T.eq(c.scroll, 1, "the view scrolls a row to keep the cursor")
  T.eq(c:moreAbove(), true, "with an arrow above")
end

do
  local chosen, cancelled
  local g = PhoneGrid.new({ items = items(3),
    onChoose = function(value) chosen = value end, onCancel = function() cancelled = true end })
  local function input(key) return { wasPressed = function(_, k) return k == key end } end
  g:update(input("right"))
  g:update(input("a"))
  T.eq(chosen, "r2", "A chooses the icon under the cursor")
  g:update(input("b"))
  T.eq(cancelled, true, "B closes")
end

-- ---------------------------------------------------------- the kept order

do
  local list = items(5)
  T.eq(values(PhoneMenu.applyOrder(list, { "r3", "r1" })), "r3 r1 r2 r4 r5",
    "the saved order first, the others after in the hook's order")
  T.eq(values(PhoneMenu.applyOrder(list, { "gone", "r2" })), "r2 r1 r3 r4 r5",
    "a key no row has any more is skipped")
  T.eq(values(PhoneMenu.applyOrder(list, nil)), "r1 r2 r3 r4 r5", "no order: the hook's")

  -- The Bug Contest hides r2: moving the shown ones keeps r2's place.
  local shown = { list[3], list[1], list[4], list[5] }
  T.eq(values(PhoneMenu.mergeOrder({ "r1", "r2", "r3", "r4", "r5" }, shown)), "r3 r2 r1 r4 r5",
    "a hidden row keeps its place in the saved order")
  T.eq(values(PhoneMenu.mergeOrder(nil, shown)), "r3 r1 r4 r5", "first save: the shown order")

  local m = items(4)
  PhoneMenu.moveItem(m, 1, 3)
  T.eq(values(m), "r2 r3 r1 r4", "moving an icon shifts the others")
end

-- ---------------------------------------------------------- the icons

do
  for _, id in ipairs({ "pokedex", "pokemon", "pack", "pokegear", "status", "save", "option", "mods", "quit" }) do
    local icon = PhoneIcons.lookup({ value = id, label = id })
    T.check(icon.rows ~= nil, "Crystal's row " .. id .. " has a drawing")
    T.check(PhoneIcons.valid(icon.rows), id .. "'s drawing is 16 rows of 16")
  end
  T.eq(PhoneIcons.lookup({ value = "quitContest" }).key, "quit", "the Bug Contest's QUIT wears quit's drawing")
  local other = PhoneIcons.lookup({ label = "DEBUG" })
  T.eq(other.rows, nil, "a mod's row with no icon: the default tile")
  T.eq(PhoneMenu.initial("DEBUG"), "D", "with its first letter")
  local own = {}
  for i = 1, 16 do own[i] = ("#"):rep(16) end
  T.check(PhoneIcons.lookup({ label = "X", icon = { rows = own, colour = { 1, 2, 3 } } }).rows == own,
    "a mod's row can bring its own drawing")
  T.eq(PhoneIcons.lookup({ value = "pack", icon = "save" }).key, "save", "or name one of these")
  local day, clock = PhoneMenu.clockText(3, 13, 7)
  T.eq(day .. " " .. clock, "Tue 13:07", "the bar: the day and a 24-hour clock")
end

-- ---------------------------------------------------------- the mod loaded

local run = T.sdk.loadMods({ "mods/gleaming_ui", "mods/gleaming_menus" }, { generation = 2 })
local entry = run.mods.gleaming_menus
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local screen = run.data.screens and run.data.screens.Gen2StartMenu
T.check(type(screen) == "table" and type(screen.new) == "function", "START's screen is registered")
local menus = run.loader.exports.gleaming_menus
T.eq(menus and menus.phoneOn(), true, "START MENU is PHONE by default")

-- A stand-in game: the engine's StartMenu builds its rows from the save and
-- Crystal's text (a few labels stand in for the imported ROM's).
run.data.text = run.data.text or {}
for _, rom in ipairs({ "Pokedex", "Party", "Pack", "Pokegear", "Status", "Save", "Option" }) do
  run.data.text["StartMenu." .. rom .. "String"] = rom:upper()
  run.data.text["StartMenu." .. rom .. "Desc"] = "a\nb"
end
local save = { party = { {} }, player = { name = "GOLD" }, inventory = {}, engineFlags = {}, options = {} }
local game = { save = save, data = run.data, input = { wasPressed = function() return false end } }
local ok, menu = pcall(screen.new, game, { save = save, unlocked = { party = true, pack = true } })
T.check(ok and menu and menu.isPhoneMenu == true, "PHONE: START builds the phone (" .. tostring(not ok and menu) .. ")")
T.check(ok and getmetatable(menu.list) == PhoneGrid, "its list is the grid")

-- The order goes into the mod's save data.
if ok and menu.isPhoneMenu then
  local first = menu.items[1].value
  menu:startMove()
  menu.list.index = 2
  PhoneMenu.moveItem(menu.items, 1, 2)
  menu:dropMove()
  local order = run.loader.modSave.gleaming_menus and run.loader.modSave.gleaming_menus.order
  T.eq(order and order[2], first, "the moved order is kept in the mod's save data")
  local again = screen.new(game, { save = save, unlocked = { party = true, pack = true } })
  T.eq(again.items[2].value, first, "and the next START opens in that order")
end

run.loader.modOptions = run.loader.modOptions or {}
run.loader.modOptions.gleaming_menus = run.loader.modOptions.gleaming_menus or {}
run.loader.modOptions.gleaming_menus.startMenu = "list"
T.eq(menus.phoneOn(), false, "START MENU LIST")
local list = screen.new(game, { save = save, unlocked = { party = true, pack = true } })
T.check(list.isPhoneMenu == nil and list.list ~= nil and getmetatable(list.list) ~= PhoneGrid,
  "LIST: Crystal's own menu")

T.finish("gleaming_menus phone")
