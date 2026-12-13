-- Gleaming Comforts: the TREE MALLET (docs/dev/helpers-plan.md, section 3).
-- The item, the man's script and the tree, then the mod loaded by
-- gen1recomp's own loader (tests/modkit) with World's steps called on
-- stand-ins.  The real forest is the driver's (tests/drivers/tree_mallet.lua).
package.path = "./?.lua;" .. package.path
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path

local T = require("tests.modkit")
local TreeMallet = require("mods.gleaming_comforts.src.TreeMallet")

local MOD = "mods/gleaming_comforts"

-- ------------------------------------------------------------------ pure

do
  local item = TreeMallet.item({ pocket = "KEY_ITEM", index = 134, source = "ROM", canToss = false,
    fieldMenu = "ITEMMENU_NOUSE", name = "PASS", price = 0 })
  T.eq(item.id, "TREE_MALLET", "the id")
  T.eq(item.name, "TREE MALLET", "the name")
  T.eq(item.pocket, "KEY_ITEM", "in the KEY ITEMS pocket")
  T.eq(item.index, nil, "not the template's number")
  T.check(item.canToss == false and item.price == 0, "never tossed, no price")
  T.eq(item.fieldMenu .. "/" .. item.battleMenu, "ITEMMENU_NOUSE/ITEMMENU_NOUSE", "no use from the bag")

  T.check(TreeMallet.held({ inventory = { TREE_MALLET = 1 } }), "held")
  T.check(not TreeMallet.held({ inventory = { TREE_MALLET = 0 } }), "a count of 0 is none")
  T.check(not TreeMallet.held(nil), "no save: none")
  T.eq(TreeMallet.swungLine({ player = { name = "KRIS" } }), "KRIS swung the\nTREE MALLET!",
    "the line names the player")

  for key, text in pairs(TreeMallet.TEXT) do
    for line in (text:format("KRIS") .. "\n"):gmatch("([^\n\v\f]*)[\n\v\f]") do
      local width = #line:gsub("\195\169", "e")
      T.check(width <= 18, key .. ": every line fits Crystal's box (" .. line .. ")")
    end
  end

  local s = TreeMallet.scripts("1b:6dde", 200)
  local main = s[TreeMallet.SCRIPT]
  T.eq(main[2].op .. " " .. main[2].item, "checkitem 200", "the man first looks in the bag")
  T.eq(main[3].op .. " " .. main[3].script, "iftrue 1b:6dde", "a mallet in it: Crystal's own talk")
  T.eq(main[7].op .. " " .. main[7].item, "verbosegiveitem 200", "else the mallet is given")
  T.eq(main[#main].op .. " " .. main[#main].script, "sjump 1b:6dde", "then his own talk")
end

-- An Ilex Forest of three people, the ROCKER being the Headbutt man.
local function forest()
  return {
    items = { TREE_MALLET = { id = "TREE_MALLET", index = 200 } },
    gen2Maps = { ILEX_FOREST = { objects = {
      { sprite = "SPRITE_YOUNGSTER", scriptKey = "1b:6b7b" },
      { sprite = "SPRITE_ROCKER", scriptKey = "1b:6dde" },
      { sprite = "SPRITE_BLACK_BELT", scriptKey = "1b:6dae" },
    } } },
    gen2Scripts = { ["1b:6dde"] = { { op = "end" } } },
  }
end

do
  local data = forest()
  T.check(TreeMallet.apply(data), "the man is found")
  local man = data.gen2Maps.ILEX_FOREST.objects[2]
  T.eq(man.scriptKey, TreeMallet.SCRIPT, "and points at the mod's script")
  T.eq(data.gen2Maps.ILEX_FOREST.objects[1].scriptKey, "1b:6b7b", "nobody else changes")
  T.check(data.gen2Scripts[TreeMallet.SCRIPT] ~= nil and data.gen2Text[TreeMallet.TEXT_GIVE] ~= nil,
    "the script and its line are in the pools")
  T.check(TreeMallet.apply(data), "again")
  T.eq(data.gen2Scripts[TreeMallet.SCRIPT][3].script, "1b:6dde", "a second time never points it at itself")

  local noItem = forest()
  noItem.items = {}
  T.check(not TreeMallet.apply(noItem), "without the item registered, nothing changes")
end

-- ----------------------------------------------------------- the mod loaded

local data = T.fixtures.fresh()
data.items = data.items or {}
data.items.PASS = data.items.PASS or { id = "PASS", pocket = "KEY_ITEM", canToss = false, price = 0 }
local run = T.sdk.loadMods({ MOD }, { data = data, generation = 2 })
local entry = run.mods.gleaming_comforts
T.check(entry ~= nil and entry.state == "loaded", "the mod loaded (" .. tostring(entry and entry.error) .. ")")
local loader = run.loader
local exports = loader.exports.gleaming_comforts

local save = { inventory = {}, player = { name = "KRIS" }, party = {} }
loader.events:emit("game.ready", { game = { data = data, save = save } })

local World = require("src.world.gen2.World")

-- A world facing a Headbutt tree (or not), recording what it shows; its
-- yes/no answers `answer`.
local function world(tree, answer)
  local w = { map = {}, player = {}, game = { save = save, data = data }, shown = {}, ran = 0 }
  w.cellCollisionAcross = function() return tree and 0x15 or 0x01 end
  w.showText = function(self, text, after)
    self.shown[#self.shown + 1] = text
    if after then after() end
  end
  w.askYesNo = function(_, fn) fn(answer) end
  w.partyMoveUser = function() return nil end
  w.romLine = World.romLine
  w.earthquake = function() end
  w.playSfx = function() end
  w.runHeadbutt = function(self, _, _, mon)
    self.ran = self.ran + 1
    self.swingLine = self:romLine(TreeMallet.USE_LABEL)
    self.mon = mon
  end
  return w
end

do
  local w = world(true, true)
  T.check(not World.tryHeadbuttOW(w, 3, 4), "no mallet and nobody knows HEADBUTT: Crystal does nothing")
  T.eq(#w.shown, 0, "and shows nothing")

  save.inventory.TREE_MALLET = 1
  T.check(exports.treeMallet(save), "the export sees the mallet")
  w = world(true, true)
  T.check(World.tryHeadbuttOW(w, 3, 4), "with the mallet the A press is taken")
  T.eq(w.shown[1], TreeMallet.TEXT.ask, "the question")
  T.eq(w.ran, 1, "YES: Crystal's HeadbuttScript runs")
  T.eq(w.swingLine, "KRIS swung the\nTREE MALLET!", "with the mallet's line")
  T.check(w.gleamingMalletSwing == nil, "the line is the mallet's only for that swing")

  w = world(true, false)
  World.tryHeadbuttOW(w, 3, 4)
  T.eq(w.ran, 0, "NO: nothing")

  w = world(false, true)
  local ok = pcall(World.tryHeadbuttOW, w, 3, 4)
  T.check(ok and w.ran == 0 and #w.shown == 0, "not a tree: the mallet asks nothing")
  save.inventory.TREE_MALLET = nil
end

T.finish("gleaming_comforts TREE MALLET")
