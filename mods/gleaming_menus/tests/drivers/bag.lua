-- Gleaming Menus PR 2 in the real game: Crystal from the player's own ROM,
-- gleaming_ui and gleaming_menus loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/bag.lua
--
-- The PACK from START, with a full bag: every pocket as cards (BAG
-- GLEAMING), no CANCEL row, left and right change the pocket, A opens
-- Crystal's submenu, TOSS asks how many and the message box comes up, SELECT
-- moves an item; BAG CRYSTAL gives Crystal's pack back at once.  The bag in
-- a battle and a mart's SELL.  Shots in SHOT_DIR (bag-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")
local Bag = require("src.inventory.Bag")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[bag] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[bag] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/bag-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.bagOn() == true, "BAG is GLEAMING by default") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local function setBag(value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.bag = value
  end
  local function setStart(value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.startMenu = value
  end

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18), mk("PIDGEOTTO", 17) }
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[EngineFlags.id("ENGINE_POKEGEAR")] = true
  local give = {
    POTION = 5, SUPER_POTION = 2, HYPER_POTION = 1, MAX_POTION = 1, FULL_RESTORE = 1, ANTIDOTE = 1,
    BURN_HEAL = 1, ICE_HEAL = 1, AWAKENING = 1, PARLYZ_HEAL = 1, FULL_HEAL = 1,
    RARE_CANDY = 1, MINT_BERRY = 3, FIRE_STONE = 1, BERRY = 2, GOLD_BERRY = 1, ICE_BERRY = 1,
    BLU_APRICORN = 1, YLW_APRICORN = 1, PNK_APRICORN = 1, BLK_APRICORN = 1,
    LEFTOVERS = 1, FLOWER_MAIL = 1, RED_APRICORN = 2, SUPER_REPEL = 4, X_ATTACK = 2, NUGGET = 1,
    ESCAPE_ROPE = 1, POKE_BALL = 10, GREAT_BALL = 3, ULTRA_BALL = 1, MASTER_BALL = 1, LEVEL_BALL = 1,
    LURE_BALL = 1, MOON_BALL = 1, FRIEND_BALL = 1, LOVE_BALL = 1, FAST_BALL = 1, HEAVY_BALL = 1, PARK_BALL = 1,
    BICYCLE = 1, OLD_ROD = 1, KINGS_ROCK = 1, QUICK_CLAW = 1,
    TM_DYNAMICPUNCH = 1, TM_CURSE = 1, HM_CUT = 1, HM_FLY = 1,
  }
  for id, count in pairs(give) do
    if data.items[id] then Bag.add(save, id, count, data) else ok(false, "no item %s in Crystal's data", id) end
  end
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()

  -- START > PACK.
  setStart("list")
  local function openPack()
    U.tap(game, "start") U.wait(30)
    local start = game.stack:top()
    for i, item in ipairs(start.items or {}) do
      if item.value == "pack" then start.list.index = i end
    end
    U.tap(game, "a") U.wait(60)
    return game.stack:top()
  end
  -- START opens the sort menu (PR 2 of the helpers plan); its VIEW row
  -- switches cards and grid.
  local function pickView(menu)
    U.tap(game, "start") U.wait(15)
    local sub = menu.submenu
    if not (sub and sub.gleamingSort) then return false end
    for i, id in ipairs(sub.rows) do
      if id == "VIEW" then sub.index = i end
    end
    U.tap(game, "a") U.wait(15)
    return true
  end
  local function closeAll()
    for _ = 1, 20 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(15)
    end
    return false
  end
  local pack = openPack()
  if not ok(pack and pack.screenId == "Gen2PackMenu", "START > PACK opens the bag (%s)",
    tostring(pack and pack.screenId)) then return finish() end
  pack.pocketIndex = 1 pack:restoreCursor() pack:rebuild()
  pack.index, pack.scroll = 1, 0
  local before = menus.bagsDrawn()
  U.wait(10)
  ok(menus.bagsDrawn() > before, "the cards are drawn (%d)", menus.bagsDrawn() - before)
  ok(pack:total() == #pack.rows, "no CANCEL row (%d rows)", #pack.rows)
  shot("items")
  for _ = 1, 6 do U.tap(game, "down") U.wait(6) end
  shot("items-scrolled")
  local names = { "items", "held", "balls", "key", "tmhm" }
  for p = 2, 5 do
    U.tap(game, "right") U.wait(20)
    ok(pack.pocketIndex == p, "right: pocket %d", p)
    shot(names[p])
  end
  U.tap(game, "right") U.wait(20)
  ok(pack.pocketIndex == 1, "right on the last pocket wraps to the first")

  -- START > VIEW: the grid (PR 3), kept in the mod's save.
  pack.index, pack.scroll = 1, 0
  pickView(pack)
  ok(menus.bagView() == "grid", "START > VIEW: the grid (%s)", tostring(menus.bagView()))
  shot("grid")
  U.tap(game, "right") U.wait(8)
  ok(pack.index == 2 and pack.pocketIndex == 1, "right in the grid: a cell (%d)", pack.index)
  U.tap(game, "down") U.wait(8)
  ok(pack.index == 8, "down: a row of six (%d)", pack.index)
  for _ = 1, 3 do U.tap(game, "down") U.wait(8) end
  ok(pack.scroll % 6 == 0 and pack.scroll > 0, "the scroll goes by rows of six (%d)", pack.scroll)
  shot("grid-scrolled")
  pack.index = 6 pack:ensureVisible()
  U.tap(game, "right") U.wait(20)
  ok(pack.pocketIndex == 2, "right at a row's end: the next pocket")
  shot("grid-balls")
  U.tap(game, "left") U.wait(20)
  ok(pack.pocketIndex == 1, "left on a row's first cell: back")
  pickView(pack)
  ok(menus.bagView() == "cards", "VIEW again: the cards")
  pack.index, pack.scroll = 1, 0

  -- A: Crystal's submenu; TOSS asks how many.
  pack.index, pack.scroll = 1, 0
  U.tap(game, "a") U.wait(20)
  ok(pack.submenu ~= nil, "A opens Crystal's submenu")
  shot("submenu")
  for i, id in ipairs(pack.submenu.rows) do
    if id == "toss" then pack.submenu.index = i end
  end
  U.tap(game, "a") U.wait(40)
  ok(pack.qtyState ~= nil or pack.message ~= nil, "TOSS asks how many")
  shot("toss")
  for _ = 1, 6 do
    if not (pack.qtyState or pack.message or pack.confirm or pack.submenu) then break end
    U.tap(game, "b") U.wait(15)
  end

  -- SELECT moves an item.
  local first, second = pack.rows[1].id, pack.rows[2].id
  pack.index = 1
  U.tap(game, "select") U.wait(10)
  ok(pack.switching ~= nil, "SELECT picks the item up")
  U.tap(game, "down") U.wait(8)
  shot("moving")
  U.tap(game, "select") U.wait(15)
  ok(pack.rows[1].id == second and pack.rows[2].id == first, "and puts it down a row lower")

  -- BAG CRYSTAL: Crystal's pack at once.
  setBag("crystal")
  U.wait(10)
  ok(pack:total() == #pack.rows + 1, "CRYSTAL: the CANCEL row is back")
  local drawn = menus.bagsDrawn()
  U.wait(10)
  ok(menus.bagsDrawn() == drawn, "CRYSTAL: no cards drawn")
  shot("crystal")
  setBag("gleaming")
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
    local bagged = top and top.screenId == "Gen2PackMenu"
    drawn = menus.bagsDrawn()
    U.wait(10)
    ok(bagged and menus.bagsDrawn() > drawn, "the bag in a battle is cards (%s)", tostring(top and top.screenId))
    if bagged then
      top.pocketIndex = 3 top:restoreCursor() top:rebuild()
      U.wait(10)
      shot("battle-balls")
    end
    for _ = 1, 10 do
      if game.stack:top() == battle then break end
      U.tap(game, "b") U.wait(15)
    end
    U.tap(game, "down") U.wait(5) U.tap(game, "right") U.wait(5) U.tap(game, "a")
    U.wait(200)
    for _ = 1, 60 do
      if game.stack:top() == overworld then break end
      U.tap(game, "a") U.wait(10)
    end
    U.wait(60)
  end

  -- A mart's SELL.
  world:openMart(0, 0)
  U.wait(60)
  local mart = game.stack:top()
  U.tap(game, "down") U.wait(10)
  U.tap(game, "a") U.wait(60)
  drawn = menus.bagsDrawn()
  U.wait(10)
  ok(menus.bagsDrawn() > drawn, "a mart's SELL shows the bag as cards (%s)", tostring(mart and mart.phase))
  shot("sell")
  closeAll()
  setStart("phone")
  finish()
end
