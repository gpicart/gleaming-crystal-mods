-- Gleaming IVs: the BOTTLE CAP at Goldenrod Game Corner's prize counter in
-- the real game (docs/dev/gold-silver-plan.md, pull request 3).
--
--   VERSION=gold GOLD_ROM=<Gold ROM> DRIVER_MODS="gleaming_ivs" \
--     tools/driver.sh mods/gleaming_ivs/tests/drivers/prize.lua
--   CRYSTAL_ROM=<Crystal ROM> DRIVER_MODS="gleaming_ivs" tools/driver.sh ...
--   CRYSTAL_ROM=<Crystal ROM> DRIVER_MODS="gleaming_ivs gleaming_frontier" ...
--
-- Without Gleaming Frontier: the TM counter's menu has a fifth row,
-- BOTTLE CAP with its price, before CANCEL; picking it and saying YES with
-- enough coins gives one cap and takes the coins; with too few coins it
-- gives nothing.  With Gleaming Frontier (Crystal only): the menu is the
-- game's own four rows.  Screenshots in SHOT_DIR: prize-1-menu-<version>.png,
-- prize-2-sure-<version>.png.
local U = require("tests.drivers.util")
local Bag = require("src.inventory.Bag")
local GameVersion = require("src.core.GameVersion")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local version = GameVersion.get()
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[prize] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[prize] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local function shot(name) U.still(game, ("%s/%s-%s.png"):format(out, name, version)) end

  U.wait(60)
  if not game.save then U.newGame(game) U.wait(60) end
  local loader = game.mods
  local ex = loader and loader.exports and loader.exports.gleaming_ivs
  local data, save, world = game.data, game.save, game.world
  if not ok(ex ~= nil and save ~= nil, "the mod and a save are there (%s)", version) then return finish() end
  local frontier = loader.mods.gleaming_frontier
  frontier = frontier and frontier.enabled and not frontier.failed and loader.exports.gleaming_frontier ~= nil
  print("[prize] Gleaming Frontier " .. (frontier and "installed" or "not installed"))
  local CAP = ex.BOTTLE_CAP
  local function caps() return (save.inventory and save.inventory[CAP]) or 0 end
  local function coins() return (save.player and save.player.coins) or 0 end
  Bag.add(save, "COIN_CASE", 1, data)
  Bag.remove(save, CAP, caps(), data)
  save.player.coins = 9000

  -- The TM counter's clerk is the map's second person, behind the counter;
  -- the player talks to him from the cell below.
  local def = data.gen2Maps.GOLDENROD_GAME_CORNER
  local clerk = def and def.objects and def.objects[2]
  if not ok(clerk ~= nil, "Goldenrod Game Corner has its TM clerk") then return finish() end
  world:warpToMapId("GOLDENROD_GAME_CORNER", clerk.x, clerk.y + 1, "up")
  U.wait(60)
  for _ = 1, 600 do
    if not game.stack:top() and world:acceptsMenuInput() then break end
    U.tap(game, "b") U.wait(2)
  end
  U.wait(120)

  local function isMenu(top) return top and not top.pages and (top.header or top.items or top.menu) end
  local function rows(top)
    local h = top and (top.header or top.menu)
    return (h and h.items) or (top and top.items) or {}
  end
  local function talk()
    world.player.facing = "up"
    U.wait(4)
    U.tap(game, "a")
    for _ = 1, 300 do
      U.wait(3)
      local top = game.stack:top()
      if isMenu(top) then U.wait(30) return top end
      U.tap(game, "a")
    end
    return nil
  end
  local function ended()
    for _ = 1, 600 do
      U.wait(3)
      if not game.stack:top() and world:acceptsMenuInput() then return true end
      U.tap(game, "b")
    end
    return false
  end

  local top = talk()
  local labels = rows(top)
  print("[prize] rows: " .. table.concat(labels, " | "))
  if frontier then
    ok(#labels == 4 and labels[4] == "CANCEL", "with Gleaming Frontier the counter keeps its four rows")
    shot("prize-1-menu")
    U.tap(game, "b")
    ended()
    return finish()
  end
  ok(#labels == 5 and tostring(labels[4]):match("^BOTTLE CAP%s+%d+$") ~= nil and labels[5] == "CANCEL",
    "without Gleaming Frontier the fifth row is BOTTLE CAP (%s)", tostring(labels[4]))
  local price = tonumber(tostring(labels[4]):match("(%d+)$")) or 0
  ok(price > 0, "it has a price in coins (%d)", price)
  for _ = 1, 3 do U.tap(game, "down") U.wait(8) end
  U.wait(20)
  shot("prize-1-menu")
  U.tap(game, "a")
  U.wait(120)
  shot("prize-2-sure")
  U.tap(game, "a") -- YES
  ended()
  ok(caps() == 1 and coins() == 9000 - price, "YES: one BOTTLE CAP, %d coins taken (%d caps, %d coins)",
    price, caps(), coins())

  -- Too few coins: nothing.
  save.player.coins = price - 1
  talk()
  for _ = 1, 3 do U.tap(game, "down") U.wait(8) end
  U.tap(game, "a")
  U.wait(120)
  U.tap(game, "a")
  ended()
  ok(caps() == 1 and coins() == price - 1, "too few coins: no cap, no coins taken (%d caps, %d coins)",
    caps(), coins())

  -- The TMs still sell as before.
  save.player.coins = 9000
  local tm = "TM_THUNDER"
  local before = (save.inventory and save.inventory[tm]) or 0
  talk()
  U.tap(game, "a")
  U.wait(120)
  U.tap(game, "a")
  ended()
  ok(((save.inventory and save.inventory[tm]) or 0) == before + 1, "the first row still gives TM25")
  finish()
end
