-- Gleaming Daily PR 8 in the real game: the Underground market and the
-- daily gift.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_daily/tests/drivers/market.lua
--
-- Checks: the seller stands in Goldenrod's Underground; before the Radio
-- Tower is free he waits; after it, Crystal's bargain shop opens with the
-- day's five rows at the market's prices and the market's lines; a row
-- bought is in the bag, paid, and sold out for the day (Crystal's own
-- bargain shop keeps its flags); the player's PC has MYSTERY GIFT after
-- MAIL BOX, a Pokemon Center's does not; the gift comes once a day.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  os.execute(("mkdir -p %q"):format(out))
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[market] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[market] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data, save = game.world, game.data, game.save
  local M = exports.Market

  local function settle()
    U.wait(60)
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.tap(game, "b")
      U.wait(2)
    end
    U.wait(40)
  end
  local function flat(v, acc, depth)
    if type(v) == "string" then acc[#acc + 1] = v
    elseif type(v) == "table" and depth < 3 then
      for _, x in ipairs(v) do flat(x, acc, depth + 1) end
    end
    return acc
  end
  local function textOf(top)
    local msg = type(top.message) == "table" and top.message.pages
    local acc = flat(msg or top.pages or top.lines or top.topLines or top.text or top.message, {}, 0)
    return #acc > 0 and table.concat(acc, "|") or nil
  end
  local function seller()
    for _, n in ipairs(world.npcs or {}) do
      if n.def and n.def.gleamingDaily == "market" then return n end
    end
    return nil
  end
  local order = data.gen2Constants.eventFlagOrder
  local towerId
  for i, name in ipairs(order) do if name == M.OPEN_EVENT then towerId = i - 1 end end
  world.events:set(towerId, false)

  local rec = exports.market()
  local names = {}
  for _, r in ipairs(rec.rows) do names[#names + 1] = ("%s %d"):format(r.item, r.price) end
  ok(#rec.rows == 5, "five rows today: %s", table.concat(names, ", "))

  world:warpToMapId(M.MAP, M.NPC.x + 1, M.NPC.y, "left")
  settle()
  local n = seller()
  ok(n ~= nil and n.cellX == M.NPC.x and n.cellY == M.NPC.y, "the seller stands in the Underground")
  U.still(game, out .. "/market-seller.png")

  local function talk()
    local pl = world.player
    pl.cellX, pl.cellY, pl.px, pl.py, pl.facing = M.NPC.x + 1, M.NPC.y, (M.NPC.x + 1) * 16, M.NPC.y * 16, "left"
    U.wait(4)
    U.tap(game, "a")
  end
  talk()
  local said = {}
  for _ = 1, 200 do
    U.wait(3)
    local top = game.stack:top()
    local t = top and textOf(top)
    if t and t ~= said[#said] then said[#said + 1] = t end
    if top and top.martType then break end
    if #said > 0 and not top and world:acceptsMenuInput() then break end
    U.tap(game, "a")
  end
  ok(table.concat(said, " "):find("ROCKETS", 1, true) ~= nil, "before the Radio Tower he waits: %s",
    table.concat(said, " / "))
  settle()

  world.events:set(towerId, true)
  local money0 = 99999
  save.player.money = money0
  talk()
  local mart
  for _ = 1, 300 do
    U.wait(2)
    local top = game.stack:top()
    if top and top.martType then mart = top break end
  end
  if not ok(mart ~= nil and mart.martType == "BARGAIN", "after it, the bargain shop opens") then return finish() end
  U.wait(40)
  U.still(game, out .. "/market-intro.png")
  for _ = 1, 200 do
    if mart.phase == "buy" or mart.phase == "list" then break end
    U.tap(game, "a")
    U.wait(4)
  end
  U.wait(30)
  U.still(game, out .. "/market-list.png")
  local shown = {}
  for _, e in ipairs(mart.entries or {}) do shown[#shown + 1] = ("%s %d"):format(e.id, e.price) end
  ok(table.concat(shown, ", ") == table.concat(names, ", "), "the list is today's rows (%s, phase %s)",
    table.concat(shown, ", "), tostring(mart.phase))
  local first = rec.rows[1]
  local had = save.inventory[first.item] or 0
  for _ = 1, 40 do
    U.tap(game, "a")
    U.wait(8)
    if (save.inventory[first.item] or 0) > had then break end
  end
  ok((save.inventory[first.item] or 0) == had + 1, "%s bought", first.item)
  ok(save.player.money == money0 - first.price, "paid %d (%d left)", first.price, save.player.money)
  ok(rec.sold[first.item] == true and not (save.bargainShop and save.bargainShop[first.item]),
    "sold out today in the market's own record, Crystal's bargain shop untouched")
  for _ = 1, 30 do U.tap(game, "b") U.wait(6) end
  settle()

  -- The gift.
  world:warpToMapId("PLAYERS_HOUSE_2F", 3, 3, "up")
  settle()
  world:openPc({ house = true })
  U.wait(30)
  local pc = game.stack:top()
  local ids = {}
  for _, e in ipairs(pc and pc.entries or {}) do ids[#ids + 1] = e.id end
  ok(table.concat(ids, ","):find("mailbox,gleaming_daily_gift", 1, true) ~= nil, "MYSTERY GIFT after MAIL BOX: %s",
    table.concat(ids, ","))
  -- PC_PlayBootSound and "<PLAYER> turned on the PC.": one A closes it.
  U.wait(90)
  U.tap(game, "a")
  U.wait(30)
  for i, e in ipairs(pc.entries) do if e.id == "gleaming_daily_gift" then pc.index = i end end
  U.wait(10)
  U.still(game, out .. "/gift-menu.png")
  ok(exports.giftWaiting(), "a gift waits today")
  local before = {}
  for k, v in pairs(save.inventory) do before[k] = v end
  pc:choose()
  U.wait(70)
  U.still(game, out .. "/gift-arrived.png")
  local said2 = textOf(pc) or "?"
  for _ = 1, 10 do U.tap(game, "a") U.wait(10) end
  ok(not exports.giftWaiting(), "taken for today (%s)", said2)
  local changed = false
  for k, v in pairs(save.inventory) do if (before[k] or 0) ~= v then changed = true end end
  print("[market] gift: " .. said2 .. (changed and " (an item)" or " (no item: a decoration?)"))
  pc.index = 1
  for i, e in ipairs(pc.entries) do if e.id == "gleaming_daily_gift" then pc.index = i end end
  pc:choose()
  U.wait(70)
  local again = textOf(pc) or "?"
  ok(again:find("No new gift", 1, true) ~= nil, "a second visit: %s", again)
  U.still(game, out .. "/gift-none.png")
  for _ = 1, 20 do U.tap(game, "b") U.wait(6) end
  settle()

  world:warpToMapId("CHERRYGROVE_POKECENTER_1F", 4, 4, "up")
  settle()
  world:openPc({ house = false })
  U.wait(20)
  local center = game.stack:top()
  local cids = {}
  for _, e in ipairs(center and center.entries or {}) do cids[#cids + 1] = e.id end
  ok(not table.concat(cids, ","):find("gleaming_daily_gift", 1, true), "no gift row in a Center's PC (%s)",
    table.concat(cids, ","))
  finish()
end
