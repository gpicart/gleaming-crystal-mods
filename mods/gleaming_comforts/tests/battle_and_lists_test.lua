-- Gleaming Comforts PR 4 (docs/dev/options-plan.md): LAST ITEM, PAGE JUMP
-- and INSTANT TEXT.  The rules on their own, then the mod loaded by
-- gen1recomp's own loader (tests/modkit) with the engine functions it wraps
-- called on stand-ins, as the engine calls them.  The real screens are the
-- driver's (tests/drivers/battle_and_lists.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local LastItem = require("mods.gleaming_comforts.src.LastItem")
local PageJump = require("mods.gleaming_comforts.src.PageJump")

local MOD = "mods/gleaming_comforts"

-- ------------------------------------------------------------ PAGE JUMP rules

do
  -- Ten items and CANCEL, four on the screen.
  local i, s = PageJump.step(1, 0, 11, 1)
  T.eq(i .. "/" .. s, "5/4", "right from the top: the next four, the cursor on the same screen row")
  i, s = PageJump.step(6, 4, 11, 1)
  T.eq(i .. "/" .. s, "10/7", "the window stops at the last page; the cursor goes on four")
  i, s = PageJump.step(10, 7, 11, 1)
  T.eq(i .. "/" .. s, "11/7", "and stops on CANCEL")
  i, s = PageJump.step(11, 7, 11, 1)
  T.eq(i .. "/" .. s, "11/7", "right on CANCEL does nothing")
  i, s = PageJump.step(11, 7, 11, -1)
  T.eq(i .. "/" .. s, "7/3", "left: a page back")
  i, s = PageJump.step(3, 1, 11, -1)
  T.eq(i .. "/" .. s, "1/0", "and stops on the first item")
  i, s = PageJump.step(2, 0, 3, 1)
  T.eq(i .. "/" .. s, "3/0", "a list shorter than a page: to its end, nothing scrolls")
end

-- ------------------------------------------------------------ LAST ITEM rules

local items = {
  POTION = { pocket = "ITEM", battleMenu = "ITEMMENU_PARTY" },
  GREAT_BALL = { pocket = "BALL", battleMenu = "ITEMMENU_CLOSE" },
  X_ATTACK = { pocket = "ITEM", battleMenu = "ITEMMENU_CLOSE" },
  RARE_CANDY = { pocket = "ITEM", battleMenu = "ITEMMENU_NOUSE" },
  BICYCLE = { pocket = "KEY_ITEM", battleMenu = "ITEMMENU_NOUSE" },
  TM_THUNDER = { pocket = "TM_HM" },
}
do
  local data = { items = items }
  T.check(LastItem.remembers(data, "POTION"), "a POTION is remembered")
  T.check(LastItem.remembers(data, "GREAT_BALL"), "a ball too")
  T.check(LastItem.remembers(data, "X_ATTACK"), "and an X item")
  T.check(not LastItem.remembers(data, "RARE_CANDY"), "not what Oak refuses in a battle")
  T.check(not LastItem.remembers(data, "BICYCLE"), "nor a key item")
  T.check(not LastItem.remembers(data, "TM_THUNDER"), "nor a machine")
  T.check(not LastItem.remembers(data, "NOTHING"), "nor an unknown id")
  T.eq(LastItem.action({ inventory = { POTION = 2 } }, "POTION"), "use", "one in the bag: SELECT uses it")
  T.eq(LastItem.action({ inventory = {} }, "POTION"), "pack", "none left: the PACK opens")
  T.eq(LastItem.action({ inventory = { POTION = 2 } }, nil), "pack", "none used yet: the PACK opens")
end

-- ------------------------------------------------------------- the mod loaded

local data = T.fixtures.fresh()
data.items = data.items or {}
for id, def in pairs(items) do data.items[id] = def end

local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_comforts
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_comforts

local function setOption(key, value)
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_comforts = loader.modOptions.gleaming_comforts or {}
  loader.modOptions.gleaming_comforts[key] = value
end

do
  local rows = loader.optionSchemas and loader.optionSchemas.gleaming_comforts or {}
  local seen = {}
  for _, row in ipairs(rows) do seen[row.label] = row.default end
  T.eq(seen["LAST ITEM"], true, "LAST ITEM starts ON")
  T.eq(seen["PAGE JUMP"], true, "PAGE JUMP starts ON")
  T.eq(seen["INSTANT TEXT"], false, "INSTANT TEXT starts OFF (Crystal's own speeds)")
end

-- An input that reports `pressed` this frame and nothing else.
local function inputOf(pressed)
  return {
    wasPressed = function(_, key) return key == pressed end,
    isDown = function() return false end,
  }
end

local save = { inventory = { POTION = 3, GREAT_BALL = 1 }, options = { textSpeed = "MID" } }
local game = { data = data, save = save }
loader.events:emit("game.ready", { game = game })

-- ---------------------------------------------------------------- LAST ITEM

local BattleState = require("src.ui.gen2.BattleState")

-- A battle screen with what the two wraps use.
local function fakeBattle(pressed)
  local b = { game = { data = data, save = save, input = inputOf(pressed) }, save = save, battle = {},
    phase = "menu", used = {}, opened = 0, sfx = 0, safe = true, ran = 0 }
  b.menuAuxiliarySafe = function(self) return self.safe end
  b.playSfx = function(self) self.sfx = self.sfx + 1 end
  b.useItemBody = function(self, id) self.used[#self.used + 1] = id end
  b.useItem = BattleState.useItem
  b.chooseMenu = function(self, choice) if choice == "item" then self.opened = self.opened + 1 end end
  return b
end
local function update(b)
  -- The engine's own update fails on a stand-in: a frame the wrap lets
  -- through to it is counted in `ran`.
  local ok = pcall(BattleState.update, b, 0)
  if not ok then b.ran = b.ran + 1 end
  return b
end

do
  local b = fakeBattle("select")
  update(b)
  T.eq(b.opened, 1, "SELECT before any item: the PACK opens")
  T.eq(#b.used, 0, "and nothing is used")

  BattleState.useItem(fakeBattle(), "POTION")
  T.eq(exports.lastBattleItem(), "POTION", "a POTION from the PACK is remembered")
  BattleState.useItem(fakeBattle(), "RARE_CANDY")
  T.eq(exports.lastBattleItem(), "POTION", "an item Oak refuses leaves it as it was")
  local tutorial = fakeBattle()
  tutorial.tutorial = true
  BattleState.useItem(tutorial, "GREAT_BALL")
  T.eq(exports.lastBattleItem(), "POTION", "the catch tutorial's ball is not the player's")

  b = update(fakeBattle("select"))
  T.eq(table.concat(b.used, ","), "POTION", "SELECT: the POTION again")
  T.eq(b.sfx, 1, "with the menu's press sound")
  T.eq(b.opened, 0, "and no PACK")

  BattleState.useItem(fakeBattle(), "GREAT_BALL")
  save.inventory.GREAT_BALL = nil
  b = update(fakeBattle("select"))
  T.eq(#b.used .. "/" .. b.opened, "0/1", "none left: the PACK opens instead")

  BattleState.useItem(fakeBattle(), "POTION")
  b = fakeBattle("select")
  b.safe = false
  update(b)
  T.eq(#b.used .. "/" .. b.opened, "0/0", "not a safe moment (a line, an animation): SELECT does nothing")
  T.eq(b.ran, 1, "the frame goes on to the engine")

  setOption("lastItem", false)
  b = update(fakeBattle("select"))
  T.eq(#b.used .. "/" .. b.opened, "0/0", "LAST ITEM OFF: SELECT does nothing")
  setOption("lastItem", true)
end

-- ---------------------------------------------------------------- PAGE JUMP

do
  local MartMenu = require("src.ui.gen2.MartMenu")
  local function mart(pressed)
    local m = { index = 1, scroll = 0, entries = {}, left = 0 }
    for k = 1, 10 do m.entries[k] = { id = "ITEM" .. k } end
    m.total = MartMenu.total
    m.leaveBuy = function(self) self.left = self.left + 1 end
    MartMenu.updateBuy(m, inputOf(pressed))
    return m
  end
  local m = mart("right")
  T.eq(m.index .. "/" .. m.scroll, "5/4", "a mart's BUY list: right jumps a page")
  setOption("pageJump", false)
  m = mart("right")
  T.eq(m.index .. "/" .. m.scroll, "1/0", "PAGE JUMP OFF: right does nothing, as in Crystal")
  setOption("pageJump", true)
  m = mart("b")
  T.eq(m.left, 1, "any other button is the mart's own")

  local ItemPcMenu = require("src.ui.gen2.ItemPcMenu")
  local function pc(pressed, phase, extra)
    local p = { phase = phase, listIndex = 9, scroll = 6, rows = {}, game = { input = inputOf(pressed) } }
    for k = 1, 12 do p.rows[k] = { id = "ITEM" .. k } end
    for key, v in pairs(extra or {}) do p[key] = v end
    p.listTotal = ItemPcMenu.listTotal
    pcall(ItemPcMenu.update, p, 0)
    return p
  end
  local p = pc("left", "withdraw")
  T.eq(p.listIndex .. "/" .. p.scroll, "5/2", "the item PC's WITHDRAW list: left jumps a page")
  p = pc("right", "toss")
  T.eq(p.listIndex .. "/" .. p.scroll, "13/9", "TOSS too, down to CANCEL")
  p = pc("right", "withdraw", { qtyState = { qty = 1, max = 5 } })
  T.eq(p.listIndex .. "/" .. p.scroll, "9/6", "not under the quantity box (left and right count ten there)")
  p = pc("right", "menu")
  T.eq(p.listIndex .. "/" .. p.scroll, "9/6", "not on the PC's own menu")
end

-- ------------------------------------------------------------- INSTANT TEXT

do
  local Typer = require("src.ui.gen2.Typer")
  local typer = Typer.new(game)
  T.eq(typer:delay(), 3, "INSTANT TEXT OFF: Crystal's MID")
  setOption("instantText", true)
  T.eq(typer:delay(), 0, "ON: no delay")
  typer:start({ "A whole line", "and the next" })
  typer:tick()
  T.check(typer:done(), "so the page is printed whole on its first frame")
  local pinned = Typer.new(game, { speed = "MID" })
  T.eq(pinned:delay(), 3, "a speed the screen pins (the save's SAVING...) stays")
  setOption("instantText", false)
end

T.finish("gleaming_comforts PR 4")
