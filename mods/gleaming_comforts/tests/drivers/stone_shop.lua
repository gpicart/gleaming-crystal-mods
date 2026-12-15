-- The STONE SHOP in the real game: Crystal from the player's own ROM with
-- every mod of the repository.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_comforts/tests/drivers/stone_shop.lua
--
-- Checks: the stone clerk stands on Goldenrod Dept. Store 4F (15, 5) with no
-- badge; talking to him opens a mart of the six stones at ¥3,000; a MOON
-- STONE bought through the real menu costs ¥3,000; Crystal's clerk (13, 5)
-- still sells Crystal's vitamins.  With VOXEL=1 (Gmarc's voxel mod passed to
-- tools/driver.sh) the floor is shot in 3D too.  Shots in SHOT_DIR
-- (stone-shop-*.png).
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
  save.player.money = 10000
  world:warpToMapId("GOLDENROD_DEPT_STORE_4F", 15, 4, "down")
  U.wait(200)
  local overworld = game.stack:top()

  local def4 = data.gen2Maps.GOLDENROD_DEPT_STORE_4F
  local placed = false
  for _, o in ipairs(def4.objects or {}) do
    if o.gleamingComforts == "stones" and o.x == 15 and o.y == 5 then placed = true end
  end
  ok(placed, "the stone clerk is on 4F (15, 5), no badges")
  U.still(game, out .. "/stone-shop-floor.png")
  if os.getenv("VOXEL") == "1" then
    require("src.render.Pipelines").setLevel("voxel", 1)
    U.wait(120)
    U.still(game, out .. "/stone-shop-floor-3d.png")
    require("src.render.Pipelines").setLevel("voxel", 0)
    U.wait(30)
  end

  -- Talk: A, then wait for the mart.
  U.tap(game, "a")
  local mart
  for _ = 1, 60 do
    U.wait(10)
    local top = game.stack:top()
    if top ~= overworld and top.entries then mart = top break end
  end
  if ok(mart ~= nil, "talking to him opens a mart") then
    local ids, all = {}, true
    for i, e in ipairs(mart.entries) do ids[i] = e.id all = all and e.price == 3000 end
    ok(table.concat(ids, " ") == "FIRE_STONE WATER_STONE THUNDERSTONE LEAF_STONE SUN_STONE MOON_STONE" and all,
      "his shelf: the six stones at 3000 (%s)", table.concat(ids, " "))
    U.still(game, out .. "/stone-shop-hello.png")
    U.tap(game, "a") U.wait(40)
    mart.index = 6 mart:ensureVisible()
    U.wait(10)
    U.still(game, out .. "/stone-shop-buy.png")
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
  end
  for _ = 1, 40 do
    if game.stack:top() == overworld and not (world.textbox or world.vm) then break end
    U.tap(game, "b") U.wait(15)
  end

  -- Crystal's clerk: his mart 8 as in Crystal (no stones).
  world:openMart(0, 8)
  U.wait(40)
  local crystal = game.stack:top()
  local none = true
  for _, e in ipairs(crystal.entries or {}) do if e.id:find("STONE") then none = false end end
  ok(none and #(crystal.entries or {}) > 0, "Crystal's 4F mart: no stones (%d rows)", #(crystal.entries or {}))

  print("[stones] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
  love.event.quit(fails == 0 and 0 or 1)
end
