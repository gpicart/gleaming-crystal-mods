-- Gleaming Menus, the bag's pockets (docs/dev/helpers-plan.md, gleaming_menus
-- PR 1) in the real game: Crystal from the player's own ROM, gleaming_ui and
-- gleaming_menus loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_menus" \
--     tools/driver.sh mods/gleaming_menus/tests/drivers/pockets.lua
--
-- No pocket is full: thirty kinds of item go into Items (Crystal holds
-- 20).  The Held items
-- pocket is second, with the held items in it and not in Items; SELECT
-- moves a Held item among the Held rows only; BAG CRYSTAL has the Held page
-- too; GIVE from the party opens on it.  Shots in SHOT_DIR
-- (pockets-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Bag = require("src.inventory.Bag")
local PackMenu = require("src.ui.gen2.PackMenu")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[pockets] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[pockets] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/pockets-%d-%s.png"):format(out, n, name))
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

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18), mk("PIDGEOTTO", 17) }
  save.inventory, save.bagOrder, save.bagStacks = {}, {}, nil

  -- Thirty kinds of the ITEM pocket (Crystal holds 20), then held items.
  local items = {
    "POTION", "SUPER_POTION", "HYPER_POTION", "MAX_POTION", "FULL_RESTORE", "ANTIDOTE", "BURN_HEAL",
    "ICE_HEAL", "AWAKENING", "PARLYZ_HEAL", "FULL_HEAL", "REVIVE", "MAX_REVIVE", "ETHER", "MAX_ETHER",
    "ELIXER", "MAX_ELIXER", "RARE_CANDY", "HP_UP", "PROTEIN", "IRON", "CARBOS", "CALCIUM", "LEMONADE",
    "FIRE_STONE", "WATER_STONE", "MINT_BERRY", "BERRY", "GOLD_BERRY", "SUPER_REPEL",
  }
  local added = 0
  for _, id in ipairs(items) do
    if data.items[id] and Bag.add(save, id, 3, data) then added = added + 1 end
  end
  ok(added == #items, "thirty kinds go into Items (%d of %d; Crystal stops at 20)", added, #items)
  local held = { "LEFTOVERS", "QUICK_CLAW", "KINGS_ROCK", "EVERSTONE", "LUCKY_EGG", "AMULET_COIN",
    "CHARCOAL", "MYSTIC_WATER", "BRIGHTPOWDER", "SCOPE_LENS" }
  for _, id in ipairs(held) do
    ok(data.items[id] and Bag.add(save, id, 1, data), "%s goes into the bag", id)
  end
  Bag.add(save, "POKE_BALL", 10, data)
  Bag.add(save, "BICYCLE", 1, data)
  Bag.add(save, "TM_CURSE", 1, data)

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

  local pockets = {}
  for i, p in ipairs(PackMenu.POCKETS) do pockets[i] = p.id end
  ok(table.concat(pockets, " ") == "ITEM HELD BALL KEY_ITEM TM_HM", "the pockets: %s", table.concat(pockets, " "))

  local pack = openPack()
  if not ok(pack and pack.screenId == "Gen2PackMenu", "START > PACK opens the bag") then return finish() end
  pack.pocketIndex = 1 pack:restoreCursor() pack:rebuild()
  pack.index, pack.scroll = 1, 0
  local inItems = {}
  for _, row in ipairs(pack.rows) do inItems[row.id] = true end
  ok(#pack.rows == #items, "Items has the thirty, no held item (%d rows)", #pack.rows)
  ok(not inItems.LEFTOVERS and inItems.MINT_BERRY, "Leftovers is not in Items, a Berry is")
  shot("items")
  pack.index = #pack.rows pack:ensureVisible()
  shot("items-end")
  pack.index = 1 pack:ensureVisible()
  U.tap(game, "right") U.wait(20)
  ok(pack:pocket().id == "HELD", "right: the Held pocket")
  ok(#pack.rows == #held, "Held has the %d held items (%d rows)", #held, #pack.rows)
  ok(pack.rows[1] and pack.rows[1].showCount == true, "a Held row shows its quantity")
  shot("held")

  -- SELECT moves among the Held rows only.
  local first, second = pack.rows[1].id, pack.rows[2].id
  pack.index = 1
  U.tap(game, "select") U.wait(10)
  U.tap(game, "down") U.wait(8)
  U.tap(game, "select") U.wait(15)
  ok(pack.rows[1].id == second and pack.rows[2].id == first, "SELECT moves a Held item a row lower")

  pickView(pack)
  shot("held-grid")
  pickView(pack)

  setOption("bag", "crystal")
  pack.index, pack.scroll = 1, 0
  U.wait(10)
  shot("crystal-held")
  U.tap(game, "left") U.wait(20)
  shot("crystal-items")
  setOption("bag", "gleaming")
  closeAll()

  -- GIVE from the party opens on the Held pocket.
  local HeldItemMenu = require("src.ui.gen2.HeldItemMenu")
  local opened
  local wasNew = PackMenu.new
  local probe = function(g, opts, ...)
    local menu = wasNew(g, opts, ...)
    opened = menu
    return menu
  end
  PackMenu.new = probe
  local ok2, menu = pcall(HeldItemMenu.new, game, { save = save, slot = 1 })
  if ok2 and menu and menu.openPack then
    game.stack:push(menu)
    menu:openPack()
    U.wait(30)
  end
  PackMenu.new = wasNew
  ok(opened and opened:pocket().id == "HELD", "GIVE opens the bag on Held (%s)",
    tostring(opened and opened:pocket().id))
  if opened then shot("give") end
  closeAll()
  finish()
end
