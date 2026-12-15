-- The STONE SHOP in the real game: Crystal from the player's own ROM with
-- every mod of the repository.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/stone_shop.lua
--
-- Checks: Goldenrod Dept. Store 4F's clerk (mart 8) sells the six stones at
-- ¥3,000 after Crystal's vitamins, with no badge; 3F does not; a MOON STONE
-- bought through the real menu costs ¥3,000; selling it pays less.
-- Shots in SHOT_DIR (stone-shop-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[stones] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end

  U.wait(60)
  local loader = game.mods
  ok(loader.mods.gleaming_comforts and loader.mods.gleaming_comforts.state == "loaded", "gleaming_comforts loaded")
  local world, data, save = game.world, game.data, game.save
  local m = Mon.new(data, "EEVEE", 20)
  Mon.stampOT(save, m)
  save.party = { m }
  save.player.badges = {}
  world:warpToMapId("GOLDENROD_DEPT_STORE_4F", 13, 5, "up")
  U.wait(200)
  local overworld = game.stack:top()
  local function closeAll()
    for _ = 1, 30 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(15)
    end
    return false
  end
  local function shelf(martId)
    world:openMart(0, martId)
    U.wait(40)
    return game.stack:top()
  end

  local STONES = { "FIRE_STONE", "WATER_STONE", "THUNDERSTONE", "LEAF_STONE", "SUN_STONE", "MOON_STONE" }
  local mart = shelf(8)
  local at = {}
  for i, e in ipairs(mart.entries or {}) do at[e.id] = { i = i, price = e.price } end
  local all = true
  for _, id in ipairs(STONES) do
    all = all and at[id] ~= nil and at[id].price == 3000
  end
  ok(all, "4F, no badges: the six stones at 3000 (%d rows)", #(mart.entries or {}))
  ok(at.PROTEIN and at.FIRE_STONE and at.PROTEIN.i < at.FIRE_STONE.i, "Crystal's vitamins first")

  save.player.money = 10000
  U.tap(game, "a") U.wait(40)
  mart.index = at.FIRE_STONE.i mart:ensureVisible()
  U.wait(10)
  U.still(game, out .. "/stone-shop-4f.png")
  mart.index = at.MOON_STONE.i mart:ensureVisible()
  U.wait(10)
  U.still(game, out .. "/stone-shop-4f-moon.png")
  U.tap(game, "a") U.wait(20)
  U.tap(game, "a") U.wait(40)
  for _ = 1, 40 do
    if mart.confirm and mart:yesNoVisible() then break end
    U.wait(5)
  end
  U.tap(game, "a") U.wait(40)
  for _ = 1, 20 do
    if not mart.message then break end
    U.tap(game, "a") U.wait(15)
  end
  ok(save.player.money == 7000, "one MOON STONE bought for 3000 (money %d)", save.player.money)
  local sell = math.floor((tonumber(data.items.MOON_STONE.price) or 0) / 2)
  ok(sell < 3000, "selling a stone pays %d, under 3000", sell)
  closeAll()

  local three = shelf(7)
  local none = true
  for _, e in ipairs(three.entries or {}) do
    for _, id in ipairs(STONES) do if e.id == id then none = false end end
  end
  ok(none, "3F: no stones")
  closeAll()

  print("[stones] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
  love.event.quit(fails == 0 and 0 or 1)
end
