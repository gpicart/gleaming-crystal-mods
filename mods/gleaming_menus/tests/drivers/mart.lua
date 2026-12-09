-- Gleaming Menus PR 4 in the real game: Crystal from the player's own ROM,
-- gleaming_ui and gleaming_menus loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/mart.lua
--
-- Cherrygrove's mart: BUY as cards with the money on the bar, no CANCEL
-- row, the "how many" panel with a ceiling of what the money pays for, a
-- purchase; SELL with the price on the bag's cards and the panel; Goldenrod
-- 5F's TM counter (a TM held says Owned); MART CRYSTAL gives Crystal's
-- list back at once.  Shots in SHOT_DIR (mart-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Bag = require("src.inventory.Bag")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[mart] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[mart] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/mart-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.martOn and menus.martOn() == true, "MART is GLEAMING by default") then
    return finish()
  end
  local world, data, save = game.world, game.data, game.save
  local function setMart(value)
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.mart = value
  end
  local m = Mon.new(data, "QUILAVA", 18)
  Mon.stampOT(save, m)
  save.party = { m }
  save.player.money = 3000
  for id, count in pairs({ POTION = 3, NUGGET = 1, ANTIDOTE = 2, TM_SUNNY_DAY = 1 }) do
    if data.items[id] then Bag.add(save, id, count, data) else ok(false, "no item %s in Crystal's data", id) end
  end
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()
  local function closeAll()
    for _ = 1, 30 do
      if game.stack:top() == overworld then return true end
      U.tap(game, "b") U.wait(15)
    end
    return false
  end

  -- Cherrygrove's mart after the Pokedex (mart 1): BUY.
  world:openMart(0, 1)
  U.wait(60)
  local mart = game.stack:top()
  if not ok(mart and mart.phase == "top", "the mart opens on BUY / SELL / QUIT (%s)",
    tostring(mart and mart.phase)) then return finish() end
  U.tap(game, "a") U.wait(40)
  ok(mart.phase == "buy", "A: the buy list")
  local before = menus.martsDrawn()
  U.wait(10)
  ok(menus.martsDrawn() > before, "the cards are drawn")
  ok(mart:total() == #mart.entries, "no CANCEL row (%d rows)", #mart.entries)
  shot("buy")
  for _ = 1, #mart.entries + 2 do U.tap(game, "down") U.wait(6) end
  ok(mart.index == #mart.entries and mart.scroll == math.max(0, #mart.entries - 5),
    "down to the last item, five in view (index %d, scroll %d)", mart.index, mart.scroll)
  shot("buy-scrolled")
  for _ = 1, #mart.entries do U.tap(game, "up") U.wait(4) end
  local potion
  for i, e in ipairs(mart.entries) do if e.id == "POTION" then potion = i end end
  if not ok(potion ~= nil, "the mart sells Potions") then return finish() end
  mart.index = potion mart:ensureVisible()
  U.tap(game, "a") U.wait(20)
  ok(mart.phase == "buyQuantity", "A: how many")
  ok(mart.qtyMax == math.floor(3000 / mart.entries[potion].price),
    "the ceiling is what the money pays for (%d)", mart.qtyMax or -1)
  U.tap(game, "up") U.wait(6) U.tap(game, "up") U.wait(6)
  ok(mart.qty == 3, "up twice: three (%d)", mart.qty)
  shot("buy-panel")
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
  ok(save.player.money == 3000 - 3 * mart.entries[potion].price, "three Potions bought (money %d)",
    save.player.money)
  shot("bought")

  -- SELL: the bag with the clerk's price on each card.
  U.tap(game, "b") U.wait(40)
  for _ = 1, 10 do
    if mart.phase == "top" and not mart.message then break end
    U.tap(game, "a") U.wait(15)
  end
  mart.topIndex = 2
  U.tap(game, "a") U.wait(60)
  ok(mart.phase == "sell" and mart.pack ~= nil, "SELL opens the bag (%s)", tostring(mart.phase))
  local pack = mart.pack
  local nuggetTag = menus.tagFor("NUGGET", pack)
  ok(nuggetTag ~= nil and nuggetTag:find("5000", 1, true) ~= nil, "a Nugget's card says what the clerk pays (%s)",
    tostring(nuggetTag))
  shot("sell")
  for i, r in ipairs(pack.rows) do if r.id == "NUGGET" then pack.index = i end end
  pack:ensureVisible()
  U.tap(game, "a") U.wait(30)
  ok(mart.phase == "sellQuantity", "A on the Nugget: how many (%s)", tostring(mart.phase))
  shot("sell-panel")
  U.tap(game, "b") U.wait(20)
  closeAll()

  -- Goldenrod 5F's TM counter (mart 9): the TM held says Owned.
  world:openMart(0, 9)
  U.wait(60)
  mart = game.stack:top()
  U.tap(game, "a") U.wait(40)
  ok(mart.phase == "buy", "the TM counter's list")
  shot("tm")
  closeAll()

  -- MART CRYSTAL: Crystal's list, with CANCEL.
  setMart("crystal")
  world:openMart(0, 1)
  U.wait(60)
  mart = game.stack:top()
  U.tap(game, "a") U.wait(40)
  before = menus.martsDrawn()
  U.wait(10)
  ok(menus.martsDrawn() == before, "CRYSTAL: no cards drawn")
  ok(mart:total() == #mart.entries + 1, "CRYSTAL: the CANCEL row is back")
  shot("crystal")
  closeAll()
  setMart("gleaming")
  finish()
end
