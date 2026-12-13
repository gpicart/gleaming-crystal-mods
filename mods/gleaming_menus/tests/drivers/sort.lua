-- Gleaming Menus, sorting the bag (docs/dev/helpers-plan.md, gleaming_menus
-- PR 2) in the real game: Crystal from the player's own ROM, gleaming_ui and
-- gleaming_menus loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_menus" \
--     tools/driver.sh mods/gleaming_menus/tests/drivers/sort.lua
--
-- START in the bag opens the sort menu: NAME, QTY and TYPE sort Items (the
-- evolution stones first with TYPE), the other pockets keep their places;
-- each pocket has its own rows; VIEW switches cards and grid; BAG CRYSTAL
-- has the menu without VIEW and none on the TM/HM pocket; in a battle START
-- sorts too.  Shots in SHOT_DIR (sort-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Bag = require("src.inventory.Bag")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[sort] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[sort] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/sort-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus ~= nil, "gleaming_menus is loaded") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local function setOption(key, value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus[key] = value
  end
  setOption("startMenu", "list")
  setOption("bag", "gleaming")
  loader.modSave = loader.modSave or {}

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18), mk("PIDGEOTTO", 17) }
  save.inventory, save.bagOrder, save.bagStacks = {}, {}, nil
  local give = {
    { "SUPER_POTION", 2 }, { "REVIVE", 1 }, { "POTION", 9 }, { "FIRE_STONE", 1 }, { "ANTIDOTE", 4 },
    { "ESCAPE_ROPE", 1 }, { "MOON_STONE", 2 }, { "RARE_CANDY", 3 }, { "LEAF_STONE", 1 }, { "FULL_HEAL", 6 },
    { "LEFTOVERS", 1 }, { "CHARCOAL", 1 }, { "BRIGHTPOWDER", 1 },
    { "ULTRA_BALL", 2 }, { "POKE_BALL", 12 }, { "GREAT_BALL", 5 },
    { "SQUIRTBOTTLE", 1 }, { "BICYCLE", 1 }, { "OLD_ROD", 1 }, { "TM_CURSE", 1 }, { "HM_CUT", 1 },
  }
  for _, g in ipairs(give) do
    ok(data.items[g[1]] and Bag.add(save, g[1], g[2], data), "%s goes into the bag", g[1])
  end

  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()
  local function openPack()
    U.tap(game, "start") U.wait(30)
    local start = game.stack:top()
    for i, item in ipairs(start.items or {}) do
      if item.value == "pack" then start.list.index = i end
    end
    U.tap(game, "a") U.wait(60)
    return game.stack:top()
  end
  local function closeAll()
    for _ = 1, 20 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(15)
    end
    return false
  end
  local function ids(pack)
    local t = {}
    for i, r in ipairs(pack.rows) do t[i] = r.id end
    return table.concat(t, " ")
  end
  local function pick(pack, label)
    U.tap(game, "start") U.wait(15)
    local sub = pack.submenu
    if not (sub and sub.gleamingSort) then return false end
    for i, id in ipairs(sub.rows) do
      if id == label then sub.index = i end
    end
    U.tap(game, "a") U.wait(15)
    return true
  end
  local function rowsOf(pack)
    U.tap(game, "start") U.wait(15)
    local sub = pack.submenu
    local t = sub and sub.gleamingSort and table.concat(sub.rows, " ") or "none"
    return t
  end
  local function shut(pack)
    if pack.submenu then U.tap(game, "b") U.wait(15) end
  end

  local pack = openPack()
  if not ok(pack and pack.screenId == "Gen2PackMenu", "START > PACK opens the bag") then return finish() end
  pack.pocketIndex = 1 pack:restoreCursor() pack:rebuild()
  pack.index, pack.scroll = 1, 0
  U.wait(10)
  local before = ids(pack)
  ok(rowsOf(pack) == "NAME QTY TYPE VIEW quit", "Items: NAME QTY TYPE VIEW QUIT")
  shot("menu-items")
  shut(pack)

  local ballsBefore
  do
    local order = save.bagOrder
    local t = {}
    for _, id in ipairs(order) do if Bag.pocketOf(id, data) == "BALL" then t[#t + 1] = id end end
    ballsBefore = table.concat(t, " ")
  end
  pick(pack, "NAME")
  ok(ids(pack) == "ANTIDOTE ESCAPE_ROPE FIRE_STONE FULL_HEAL LEAF_STONE MOON_STONE POTION RARE_CANDY REVIVE "
    .. "SUPER_POTION",
    "NAME: Items by name (%s)", ids(pack))
  ok(ids(pack) ~= before, "and they moved")
  shot("by-name")
  pick(pack, "QTY")
  ok(ids(pack):match("^POTION FULL_HEAL ANTIDOTE RARE_CANDY") ~= nil, "QTY: most first (%s)", ids(pack))
  shot("by-qty")
  pick(pack, "TYPE")
  ok(ids(pack):match("^FIRE_STONE LEAF_STONE MOON_STONE ANTIDOTE") ~= nil, "TYPE: the stones first (%s)", ids(pack))
  shot("by-type")
  do
    local t = {}
    for _, id in ipairs(save.bagOrder) do if Bag.pocketOf(id, data) == "BALL" then t[#t + 1] = id end end
    ok(table.concat(t, " ") == ballsBefore, "the Balls kept their places")
  end

  U.tap(game, "right") U.wait(20)
  ok(pack:pocket().id == "HELD" and rowsOf(pack) == "NAME QTY VIEW quit", "Held: NAME QTY VIEW QUIT")
  shut(pack)
  pick(pack, "NAME")
  ok(ids(pack) == "BRIGHTPOWDER CHARCOAL LEFTOVERS", "Held by name (%s)", ids(pack))
  U.tap(game, "right") U.wait(20)
  ok(pack:pocket().id == "BALL" and rowsOf(pack) == "NAME QTY VIEW quit", "Balls: NAME QTY VIEW QUIT")
  shut(pack)
  pick(pack, "QTY")
  ok(ids(pack) == "POKE_BALL GREAT_BALL ULTRA_BALL", "Balls by quantity (%s)", ids(pack))
  U.tap(game, "right") U.wait(20)
  ok(pack:pocket().id == "KEY_ITEM" and rowsOf(pack) == "NAME VIEW quit", "Key items: NAME VIEW QUIT")
  shot("menu-key")
  shut(pack)
  U.tap(game, "right") U.wait(20)
  ok(pack:pocket().id == "TM_HM" and rowsOf(pack) == "VIEW quit", "TM/HM: VIEW QUIT")
  shot("menu-tm")
  shut(pack)
  U.tap(game, "right") U.wait(20)

  pick(pack, "VIEW")
  ok(menus.bagView() == "grid", "VIEW: the grid")
  pack.index = 1
  U.tap(game, "start") U.wait(15)
  shot("menu-grid")
  shut(pack)
  pick(pack, "VIEW")
  ok(menus.bagView() == "cards", "VIEW again: the cards")

  setOption("bag", "crystal")
  U.wait(10)
  ok(rowsOf(pack) == "NAME QTY TYPE quit", "BAG CRYSTAL: no VIEW")
  shot("crystal-menu")
  shut(pack)
  for _ = 1, 4 do U.tap(game, "right") U.wait(20) end
  ok(pack:pocket().id == "TM_HM" and rowsOf(pack) == "none", "BAG CRYSTAL: no menu on TM/HM")
  shut(pack)
  setOption("bag", "gleaming")
  closeAll()

  -- In a battle.
  world:startBattle({ wild = Mon.new(data, "SENTRET", 6, { wild = true }) })
  local battle
  for _ = 1, 600 do
    U.wait(1)
    local top = game.stack:top()
    if top and top.battle then battle = top break end
  end
  if ok(battle ~= nil, "a wild battle started") then
    for _ = 1, 600 do
      if battle.phase == "menu" then break end
      U.tap(game, "a") U.wait(2)
    end
    U.wait(60)
    U.tap(game, "down") U.wait(5)
    U.tap(game, "a") U.wait(60)
    local top = game.stack:top()
    if ok(top and top.screenId == "Gen2PackMenu", "the bag in a battle") then
      top.pocketIndex = 3 top:restoreCursor() top:rebuild()
      U.wait(10)
      pick(top, "NAME")
      ok(ids(top) == "GREAT_BALL POKE_BALL ULTRA_BALL", "START sorts in a battle (%s)", ids(top))
      shot("battle")
    end
    for _ = 1, 10 do
      if game.stack:top() == battle then break end
      U.tap(game, "b") U.wait(15)
    end
  end
  finish()
end
