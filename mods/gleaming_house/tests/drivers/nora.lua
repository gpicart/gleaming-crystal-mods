-- Gleaming House PR 3 (docs/dev/house-plan.md) in the real game: Nora's
-- desk in Goldenrod's Dept. Store 1F, buying the house, an upgrade, the
-- advisor's explanations, and the store as Crystal made it when she is not
-- there.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_house \
--     tools/driver.sh mods/gleaming_house/tests/drivers/nora.lua
--
-- Shots in SHOT_DIR (nora-<k>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[nora] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[nora] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local shots = 0
  local function shot(what)
    shots = shots + 1
    U.still(game, ("%s/nora-%d-%s.png"):format(out, shots, what))
  end

  U.wait(60)
  local ex = game.mods and game.mods.exports and game.mods.exports.gleaming_house
  if not ok(ex and ex.Desk and ex.Upgrades and ex.nora, "the mod is loaded") then return finish() end
  local Desk, Upgrades = ex.Desk, ex.Upgrades
  local Nora = require("mods.gleaming_house.src.Nora")
  if not game.save then U.newGame(game) U.wait(60) end
  local world = game.world
  local data = game.data
  local def = data.gen2Maps[Desk.MAP]
  -- A YES/NO is up while `asking`.
  local asking = false
  local yesorno = world.vm.yesornoFn
  world.vm.yesornoFn = function(onChoose)
    asking = true
    return yesorno(function(...) asking = false return onChoose(...) end)
  end

  local function idle()
    return not world:scriptRunning() and game.stack:top() == game.overworld
  end
  local function closeText()
    for _ = 1, 300 do
      if idle() then break end
      U.tap(game, "a") U.wait(6)
    end
    U.wait(20)
  end
  -- Press A until a ListBox or a YES/NO is up (or the script ends).
  local function advanceTo(want, limit)
    for _ = 1, limit or 60 do
      if idle() then return false end
      local top = game.stack:top()
      if want == "list" and top and top.list and top.box and top.labels then return true end
      if want == "yesno" and asking then return true end
      U.tap(game, "a") U.wait(8)
    end
    return false
  end
  local function setBadges(n)
    local names = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "MINERAL", "STORM", "GLACIER", "RISING" }
    game.save.player = game.save.player or {}
    game.save.player.badges = {}
    for i = 1, math.min(n, 8) do game.save.player.badges[names[i]] = true end
  end
  local function setMoney(n) world:setMoney(0, n) end
  local function enterStore(x, y, facing)
    world:warpToMapId("GOLDENROD_CITY", 24, 27, "down")
    U.wait(60)
    world:warpToMapId(Desk.MAP, x, y, facing)
    U.wait(90)
  end
  local function blockAt(bx, by) return def.blocks[by * def.width + bx + 1] end
  local function people()
    local n = 0
    for _, o in ipairs(def.objects or {}) do if o.gleamingHouse then n = n + 1 end end
    return n
  end
  local function face(dir) world.player.facing = dir U.wait(4) end

  -- ---------------------------------------------------------- 3 badges
  ex.setOwned(false)
  for _, key in ipairs(Upgrades.ORDER) do ex.markUpgrade(key, false) end
  setBadges(3)
  enterStore(13, 5, "right")
  ok(blockAt(7, 1) == Desk.FLOOR and blockAt(7, 2) == Desk.FLOOR and blockAt(7, 3) == Desk.FLOOR,
    "three badges: the store's own floor")
  ok(people() == 0, "three badges: nobody at the desk's place")
  shot("three-badges")

  -- ---------------------------------------------------------- 4 badges
  setBadges(4)
  enterStore(13, 5, "right")
  local ids = data.gen2Tilesets[Desk.TILESET].gleamingHouseDesk
  ok(ids and blockAt(7, 1) == ids[1] and blockAt(7, 2) == ids[2] and blockAt(7, 3) == ids[3],
    "four badges: the desk is on the store")
  ok(people() == 2, "Nora and the advisor are there")
  -- In Gleaming's Lady, purple and teal (src/LadySprite.lua), and the
  -- desk's top arm drawn (src/DeskArt.lua).
  local dressed = {}
  for _, o in ipairs(def.objects or {}) do
    if o.gleamingHouse then dressed[o.gleamingHouse] = o.sprite end
  end
  local spr = data.gen2Sprites
  ok(dressed.nora == "SPRITE_GLEAMING_NORA" and spr.SPRITE_GLEAMING_NORA and spr.SPRITE_GLEAMING_NORA.paletteId == 15
    and dressed.advisor == "SPRITE_GLEAMING_ADVISOR", "Nora and the advisor in the Lady's purple and teal")
  local mart = data.gen2Tilesets[Desk.TILESET]
  ok(mart.gleamingHouseDeskArt == true and mart.blocks[ids[1] + 1][10] == 0x60, "the desk's top arm drawn")
  -- The bar stops the player.
  U.hold(game, "right", 20)
  U.wait(30)
  ok(world.player.cellX == 13, "the bar stops the player (x %d)", world.player.cellX)
  face("right")
  shot("desk")

  -- Poor.
  setMoney(9000)
  U.tap(game, "a") U.wait(30)
  ok(world:scriptRunning(), "Nora talks across the bar")
  ok(advanceTo("yesno"), "she asks to buy")
  shot("ask")
  U.tap(game, "a") U.wait(30)
  closeText()
  ok(Nora.state.nora == "poor", "¥9,000: come back with ¥10,000 (%s)", tostring(Nora.state.nora))
  ok(not ex.owned(), "not bought")

  -- Bought.
  setMoney(25000)
  face("right")
  U.tap(game, "a") U.wait(30)
  ok(advanceTo("yesno"), "she asks again")
  U.tap(game, "a") U.wait(60)
  shot("sold")
  closeText()
  ok(Nora.state.nora == "sold", "sold (%s)", tostring(Nora.state.nora))
  ok(ex.owned(), "the house is the player's")
  ok(world:money(0) == 15000, "¥10,000 paid (¥%d left)", world:money(0))

  -- An upgrade.
  face("right")
  U.tap(game, "a") U.wait(30)
  ok(advanceTo("list"), "the upgrades' list")
  shot("upgrades")
  U.tap(game, "a") U.wait(30) -- RECORD PLAYER
  ok(advanceTo("yesno"), "she asks for the record player")
  shot("confirm")
  U.tap(game, "a") U.wait(60)
  closeText()
  ok(Nora.state.nora == "bought:record", "the record player bought (%s)", tostring(Nora.state.nora))
  ok(ex.has("record"), "in the save")
  ok(world:money(0) == 13000, "¥2,000 paid (¥%d left)", world:money(0))

  -- The list scrolls.
  setBadges(8)
  game.save.hallOfFame = { count = 1 }
  face("right")
  U.tap(game, "a") U.wait(30)
  ok(advanceTo("list"), "the upgrades' list at eight badges")
  for _ = 1, 6 do U.tap(game, "down") U.wait(6) end
  shot("upgrades-scrolled")
  U.tap(game, "b") U.wait(30)
  closeText()
  ok(Nora.state.nora == "cancel", "B: no rush (%s)", tostring(Nora.state.nora))

  -- FURNITURE: Crystal's own decorations too (the pink bed), on the
  -- bedroom's flag.
  local D = require("src.core.gen2.Decorations")
  local function choose(label)
    local top = game.stack:top()
    local labels = top and top.labels or {}
    for i, l in ipairs(labels) do
      if l == label then
        for _ = 2, i do U.tap(game, "down") U.wait(6) end
        U.tap(game, "a") U.wait(30)
        return true
      end
    end
    print("[nora] no " .. label .. " in " .. table.concat(labels, "|"))
    return false
  end
  setMoney(20000)
  face("right")
  U.tap(game, "a") U.wait(30)
  ok(advanceTo("list") and choose("FURNITURE"), "FURNITURE")
  ok(advanceTo("list") and choose("PINK BED"), "Crystal's pink bed among her pieces")
  shot("furniture")
  ok(advanceTo("yesno"), "she asks")
  U.tap(game, "a") U.wait(30)
  closeText()
  ok(D.owns(world.events, 3) and world:money(0) == 17000, "the pink bed is the player's, for ¥3,000 (¥%d left)",
    world:money(0))

  -- The advisor.
  world:warpToMapId(Desk.MAP, 13, 4, "right")
  U.wait(60)
  face("right")
  U.tap(game, "a") U.wait(30)
  ok(advanceTo("list"), "the advisor's list")
  U.wait(20)
  shot("advisor")
  U.tap(game, "down") U.wait(10)
  U.tap(game, "a") U.wait(30)
  shot("advisor-about")
  ok(advanceTo("list", 40), "her list comes back after the explanation")
  U.wait(20)
  U.tap(game, "b") U.wait(30)
  closeText()
  ok(Nora.state.advisor == "bye" and Nora.state.seen and Nora.state.seen[1] == "dummy",
    "she explained DUMMY (%s)", tostring(Nora.state.seen and Nora.state.seen[1]))

  -- Owned keeps her there even with fewer badges.
  setBadges(0)
  game.save.hallOfFame = nil
  enterStore(13, 5, "right")
  ok(people() == 2 and blockAt(7, 2) == ids[2], "a house bought keeps Nora there")

  -- HOUSE off: the store as Crystal made it.
  game.mods.modOptions = game.mods.modOptions or {}
  game.mods.modOptions.gleaming_house = game.mods.modOptions.gleaming_house or {}
  game.mods.modOptions.gleaming_house.house = false
  enterStore(13, 5, "right")
  ok(people() == 0 and blockAt(7, 1) == Desk.FLOOR, "HOUSE off: the floor, nobody")
  U.hold(game, "right", 20)
  U.wait(30)
  ok(world.player.cellX > 13, "the floor is walked (x %d)", world.player.cellX)
  shot("house-off")
  game.mods.modOptions.gleaming_house.house = true
  finish()
end
