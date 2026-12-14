-- Gleaming UI MENUS (docs/dev/screens-rest-plan.md, PR 1): the rows in
-- mixed case, the highlight's place, what a box's held-back prints become,
-- the patches on a stand-in Chrome and Font, kit.ListBox, and the mod's
-- MENUS row with the mod loaded by gen1recomp's own loader.  love.graphics
-- is stood in for and records what is drawn.  The real game is the
-- driver's (tests/drivers/menus.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local G = { rects = {}, color = { 1, 1, 1, 1 }, shader = nil }
function G.getColor() return G.color[1], G.color[2], G.color[3], G.color[4] end
function G.setColor(r, g, b, a) G.color = { r, g, b, a or 1 } end
function G.rectangle(mode, x, y, w, h)
  G.rects[#G.rects + 1] = { mode = mode, x = x, y = y, w = w, h = h,
    c = { math.floor(G.color[1] * 255 + 0.5), math.floor(G.color[2] * 255 + 0.5), math.floor(G.color[3] * 255 + 0.5) } }
end
function G.getShader() return G.shader end
function G.setShader(s) G.shader = s end
function G.draw() end
_G.love = rawget(_G, "love") or {}
love.graphics = G

local T = require("tests.modkit")
local MOD = "mods/gleaming_ui"
local Menus = require("mods.gleaming_ui.src.Menus")
local Patch = require("mods.gleaming_ui.src.Patch")
local Palette = require("mods.gleaming_ui.src.Palette")

-- ---------------------------------------------------------- the labels

T.eq(Menus.label("WITHDRAW ITEM"), "Withdraw Item", "every word in mixed case")
T.eq(Menus.label("BILL's PC"), "Bill's PC", "'s stays small, PC in capitals")
T.eq(Menus.label("PROF.OAK's PC"), "Prof.Oak's PC", "a word after a dot")
T.eq(Menus.label("TM/HM HP PP"), "TM/HM HP PP", "TM, HM, HP, PP stay")
T.eq(Menus.label("B1F"), "B1F", "a floor keeps its digit's word")
T.eq(Menus.label("Kris's PC"), "Kris's PC", "a word with lower case is left alone")
T.eq(Menus.label("FRESH WATER  ¥200"), "Fresh Water  ¥200", "the price and the spaces kept")
T.eq(Menus.label("POK\195\169MON"), "Pok\195\169mon", "POKéMON")
T.eq(Menus.label("WITHDRAW <PK><MN>", 17), "Withdraw Pok\195\169mon", "<PK><MN> is Pokémon where it fits")
T.eq(Menus.label("MOVE <PK><MN> W/O MAIL", 17), "Move <PK><MN> W/O Mail", "and stays the ligature where not")
T.eq(Menus.label("PKMN PEN", 12), "Pok\195\169mon Pen", "PKMN too")
T.eq(Menus.label("<PLAYER>'s PC"), "<PLAYER>'s PC", "a token is not touched")
T.eq(Menus.label(""), "", "an empty row")

-- ---------------------------------------------------------- the highlight

do
  local x, y, w, h = Menus.highlightRect({ x = 0, y = 0, w = 16, h = 8 }, 1, 2)
  local _
  T.eq(x .. "," .. y .. "," .. w .. "," .. h, "5,14,116,12", "across the box, as YES/NO's")
  x, _, w = Menus.highlightRect({ x = 0, y = 0, w = 20, h = 8 }, 9, 2, 17)
  T.eq(x .. "," .. w, "69,65", "a second column: from the arrow to before the next")
  T.check(Menus.inside({ x = 1, y = 1, w = 3, h = 3 }, 3, 3) and not Menus.inside({ x = 1, y = 1, w = 3, h = 3 }, 4, 1),
    "inside the box's tiles")
end

-- ---------------------------------------------------------- a box's plan

do
  local box = { x = 0, y = 0, w = 16, h = 8 }
  local prints = {
    { text = "WITHDRAW ITEM", tx = 2, ty = 2 },
    { text = "TOSS ITEM", tx = 2, ty = 4 },
    { text = "x99", tx = 12, ty = 4 },
  }
  local plan = Menus.plan(box, prints, { tx = 1, ty = 4 })
  T.check(plan.rect ~= nil and plan.rect[2] == 30, "the highlight on the arrow's row")
  T.eq(plan.rows[1].label, "Withdraw Item", "the arrow's column in mixed case")
  T.eq(plan.rows[3].label, nil, "another column as it came")
  T.check(plan.rows[2].plain and plan.rows[3].plain and not plan.rows[1].plain, "the highlighted row in plain ink")
  local none = Menus.plan(box, prints, nil)
  T.check(none.rect == nil and none.rows[1].label == nil, "no arrow: the box as it came (the game's lines)")
  local outside = Menus.plan(box, prints, { tx = 18, ty = 4 })
  T.check(outside.rect == nil and outside.cursor == nil, "an arrow outside the box is not its own")
  local two = Menus.plan({ x = 0, y = 0, w = 20, h = 6 }, {
    { text = "A", tx = 2, ty = 2 }, { text = "B", tx = 10, ty = 2 } }, { tx = 1, ty = 2 }, { columns = true })
  T.check(two.rect[3] < 70, "two columns: the highlight stops before the second")
end

-- ---------------------------------------------------------- the patches

-- A stand-in Chrome and Font: what they print, in order.
local log = {}
local Chrome = { CURSOR = 0xED, CURSOR_HOLLOW = 0xEC }
function Chrome.paletteBox(tx, ty, tw, th) log[#log + 1] = ("box %d,%d,%d,%d"):format(tx, ty, tw, th) end
function Chrome.box(tx, ty, tw, th) Chrome.paletteBox(tx, ty, tw, th) end
function Chrome.textbox(tx, ty, iw, ih) Chrome.box(tx, ty, iw + 2, ih + 2) end
function Chrome.printThrough(text, tx, ty) log[#log + 1] = ("print %s@%d,%d"):format(text, tx, ty) end
function Chrome.print(text, tx, ty) Chrome.printThrough(text, tx, ty) end
function Chrome.printRightThrough(text, tx, ty) log[#log + 1] = ("right %s@%d,%d"):format(text, tx, ty) end
function Chrome.printRight(text, tx, ty) Chrome.printRightThrough(text, tx, ty) end
function Chrome.cursorThrough(tx, ty, _, _, hollow)
  log[#log + 1] = ("cursor%s %d,%d"):format(hollow and " hollow" or "", tx, ty)
end
function Chrome.cursor(tx, ty, hollow) Chrome.cursorThrough(tx, ty, nil, nil, hollow) end
local Font = {}
function Font.draw(text, x, y) log[#log + 1] = ("ink %s@%d,%d"):format(text, x, y) end
function Font.drawCode(code, x, y) log[#log + 1] = ("code %x@%d,%d"):format(code, x, y) end
function Font.width(text) return #text * 8 end

local Screen = {}
function Screen.drawPanel(self)
  Chrome.box(0, 12, 20, 6)
  Chrome.print("What do you want", 1, 14)
  Chrome.box(0, 0, 16, 8)
  for i, label in ipairs(self.labels) do
    local ty = i * 2
    if i == self.index then Chrome.cursor(1, ty) end
    Chrome.print(label, 2, ty)
  end
end
package.loaded["tests.fake_screen"] = Screen
local menusOn = true
local n = Menus.install(Patch, { Chrome = Chrome, Font = Font }, function() return menusOn end,
  { { "tests.fake_screen", "drawPanel" }, { "tests.missing_screen", "drawPanel" } })
T.eq(n, 1, "the screens there are wrapped, a missing one skipped")

local function joined() return table.concat(log, " | ") end
do
  log, G.rects = {}, {}
  Menus.highlights = 0
  Screen.drawPanel({ labels = { "WITHDRAW ITEM", "TOSS ITEM" }, index = 2 })
  local s = joined()
  T.eq(Menus.highlights, 1, "one highlight")
  T.check(s:find("print What do you want@1,14", 1, true) ~= nil, "the text box's line as it came")
  T.check(s:find("print Withdraw Item@2,2", 1, true) ~= nil, "a row in mixed case, through Chrome")
  T.check(s:find("ink Toss Item@16,32", 1, true) ~= nil, "the picked row in plain ink, over the highlight")
  T.check(s:find("code ed@8,32", 1, true) ~= nil and s:find("cursor", 1, true) == nil, "the arrow in plain ink")
  local hl = false
  for _, r in ipairs(G.rects) do
    if r.c[1] == Palette.COL.picked[1] and r.c[2] == Palette.COL.picked[2] and r.y >= 30 and r.y < 42 then hl = true end
  end
  T.check(hl, "the highlight is yellow, on the row")
  T.check(s:find("box 0,0,16,8", 1, true) < s:find("Withdraw", 1, true), "the box before its rows")
end
do
  log = {}
  menusOn = false
  Screen.drawPanel({ labels = { "WITHDRAW ITEM", "TOSS ITEM" }, index = 1 })
  local s = joined()
  T.check(s:find("print WITHDRAW ITEM@2,2", 1, true) ~= nil and s:find("cursor 1,2", 1, true) ~= nil,
    "MENUS CRYSTAL: as Crystal draws it")
  menusOn = true
end
do
  log = {}
  Chrome.print("OUTSIDE", 1, 1)
  T.eq(joined(), "print OUTSIDE@1,1", "outside the screens nothing is held")
end

-- ---------------------------------------------------------- kit.ListBox

do
  local ListBox = require("mods.gleaming_ui.src.ListBox")
  local labels = { "A", "B", "C", "D", "E", "F" }
  T.eq(ListBox.layout(labels).rows, 4, "four rows by default")
  T.eq(ListBox.layout(labels, 5).rows, 5, "`visible` five")
  T.eq(ListBox.layout(labels, 9).rows, 5, "five at most")
  T.eq(ListBox.layout({ "CANCEL" }).w, 10, "as wide as its longest row and the arrow")
end

-- ---------------------------------------------------------- the mod

local run = T.sdk.loadMods({ MOD }, { generation = 2 })
local entry = run.mods.gleaming_ui
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local kit = run.loader.exports.gleaming_ui
T.check(kit and kit.ListBox and kit.Menus and kit.menusOn and true or false, "kit.ListBox, kit.Menus and kit.menusOn")
T.eq(kit.menusOn(), true, "MENUS is GLEAMING by default")
run.loader.modOptions = run.loader.modOptions or {}
run.loader.modOptions.gleaming_ui = run.loader.modOptions.gleaming_ui or {}
run.loader.modOptions.gleaming_ui.menus = "crystal"
T.eq(kit.menusOn(), false, "MENUS CRYSTAL")

run.release()
T.finish("gleaming_ui menus")
