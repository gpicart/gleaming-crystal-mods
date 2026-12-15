-- The items plan's pull request 4 in the real game (docs/dev/items-plan.md):
-- Crystal from the player's own ROM with every mod of the repository.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_difficulty/tests/drivers/marts.lua
--
-- Checks: Olivine's mart (13) and Goldenrod 3F (7) at 0, 1, 3 and 6 badges
-- on NORMAL (Crystal's shelves) and HARD (the tiers); a LIFE ORB bought
-- through the real menu at its own price; selling pays less than buying for
-- every new row; Charcoal and Dragon Scale at 1000 like every booster,
-- selling for 500 on HARD and 4900 (Crystal's) on NORMAL; the Battle Tower clerk's TRAINING shelf has the twelve new
-- items at 24 BP; at six badges Laser phones about Goldenrod 3F, once.
-- Shots in SHOT_DIR (marts-*.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[marts] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[marts] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  for _, id in ipairs({ "gleaming_difficulty", "gleaming_items", "gleaming_frontier" }) do
    local entry = loader.mods[id]
    ok(entry ~= nil and entry.state == "loaded", "%s loaded", id)
  end
  local world, data, save = game.world, game.data, game.save
  local function setOption(mod, key, value)
    loader.modOptions = loader.modOptions or {}
    loader.modOptions[mod] = loader.modOptions[mod] or {}
    loader.modOptions[mod][key] = value
  end
  local m = Mon.new(data, "QUILAVA", 18)
  Mon.stampOT(save, m)
  save.party = { m }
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
  local JOHTO = { "ZEPHYRBADGE", "HIVEBADGE", "PLAINBADGE", "FOGBADGE", "STORMBADGE", "MINERALBADGE" }
  local function badges(n)
    save.player.badges = {}
    for i = 1, n do save.player.badges[JOHTO[i]] = true end
  end
  local function shelf(martId)
    world:openMart(0, martId)
    U.wait(40)
    local mart = game.stack:top()
    local list = {}
    for _, e in ipairs(mart.entries or {}) do list[#list + 1] = e end
    return mart, list
  end
  local function has(list, id)
    for _, e in ipairs(list) do if e.id == id then return e end end
    return nil
  end

  local crystal = {}
  setOption("gleaming_difficulty", "difficulty", "normal")
  badges(6)
  local _, olivine = shelf(13) closeAll()
  local _, g3 = shelf(7) closeAll()
  crystal[13], crystal[7] = #olivine, #g3
  ok(not has(olivine, "LEFTOVERS") and not has(g3, "LIFE_ORB"), "NORMAL, 6 badges: Crystal's shelves (%d, %d)",
    #olivine, #g3)

  setOption("gleaming_difficulty", "difficulty", "hard")
  local want = { [0] = { 0, 0 }, [1] = { 19, 0 }, [3] = { 26, 0 }, [6] = { 28, 8 } }
  for _, n in ipairs({ 0, 1, 3, 6 }) do
    badges(n)
    local _, o = shelf(13) closeAll()
    local _, g = shelf(7) closeAll()
    ok(#o - crystal[13] == want[n][1] and #g - crystal[7] == want[n][2],
      "HARD, %d badges: Olivine +%d, Goldenrod 3F +%d", n, #o - crystal[13], #g - crystal[7])
  end

  -- A LIFE ORB through the real menu at Goldenrod 3F, HARD, 6 badges.
  badges(6)
  save.player.money = 10000
  local mart, list = shelf(7)
  local orb
  for i, e in ipairs(list) do if e.id == "LIFE_ORB" then orb = i end end
  if ok(orb ~= nil and list[orb].price == 4000, "Goldenrod 3F sells the LIFE ORB at 4000") then
    U.tap(game, "a") U.wait(40)
    mart.index = orb mart:ensureVisible()
    U.wait(10)
    U.still(game, out .. "/marts-goldenrod-3f.png")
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
    ok(save.player.money == 6000, "one LIFE ORB bought (money %d)", save.player.money)
  end
  closeAll()

  -- No money from buying and selling back: the real sell step's price, halved.
  local MartMenu = require("src.ui.gen2.MartMenu")
  local function sellsFor(menu, id)
    local phase = menu.phase
    menu:offerToSell(id, 1)
    local pay = MartMenu.sellPrice(menu.qtyItem.price, 1)
    menu.phase, menu.qtyItem = phase, nil
    return pay
  end
  local im, indigo = shelf(32)
  local worst
  for _, e in ipairs(indigo) do
    if sellsFor(im, e.id) * 2 > e.price then worst = e.id end
  end
  closeAll()
  ok(worst == nil, "Indigo, %d rows: none sells back for more than it costs (%s)", #indigo, tostring(worst))

  -- Every booster at 1000, Charcoal and Dragon Scale too; they sell for 500.
  badges(1)
  local om, o1 = shelf(13)
  local dear = {}
  for _, id in ipairs({ "CHARCOAL", "DRAGON_SCALE", "MAGNET", "MYSTIC_WATER" }) do
    local e = has(o1, id)
    if not (e and e.price == 1000) then dear[#dear + 1] = id .. "=" .. tostring(e and e.price) end
  end
  ok(#dear == 0, "HARD, 1 badge, Olivine: boosters at 1000 (%s)", table.concat(dear, " "))
  ok(sellsFor(om, "CHARCOAL") == 500, "HARD: Charcoal sells for %d", sellsFor(om, "CHARCOAL"))
  U.tap(game, "a") U.wait(40)
  for i, e in ipairs(o1) do if e.id == "CHARCOAL" then om.index = i end end
  om:ensureVisible()
  U.wait(10)
  U.still(game, out .. "/marts-charcoal.png")
  closeAll()
  setOption("gleaming_difficulty", "difficulty", "normal")
  local nm = shelf(13)
  ok(sellsFor(nm, "CHARCOAL") == 4900, "NORMAL: Charcoal sells for %d, as in Crystal", sellsFor(nm, "CHARCOAL"))
  closeAll()
  setOption("gleaming_difficulty", "difficulty", "hard")
  badges(6)

  -- The Battle Tower's TRAINING shelf.
  local frontier = loader.exports.gleaming_frontier
  local installed = function(id) return loader.mods[id] ~= nil end
  local rows = frontier.Shop.shelf("TRAINING", data.items, data.gen2Marts, installed)
  local n = 0
  for _, r in ipairs(rows) do
    for _, id in ipairs(loader.exports.gleaming_items.ITEMS) do if r.id == id and r.bp == 24 then n = n + 1 end end
  end
  ok(n == 12, "the BP shop's TRAINING shelf: the twelve at 24 BP (%d)", n)

  -- Laser's call (HARD, six badges, his number held), outside.
  local Phone = require("src.core.gen2.Phone")
  local rivals = loader.exports.gleaming_rivals
  local ex = loader.exports.gleaming_difficulty
  Phone.addContact(save, 4)
  if rivals and rivals.CapLaserPhone then Phone.addContact(save, rivals.CapLaserPhone.INDEX.laser) end
  for i = 1, 900 do
    if not game.stack:top() and world:acceptsMenuInput() and not world:scriptRunning()
      and not world:busy() then break end
    if i % 60 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  local rang, why = ex.ringMartCall()
  U.wait(5)
  ok(world:scriptRunning() and why == "laser", "the phone rings: Laser (%s, %s)", tostring(rang), tostring(why))
  U.wait(200)
  for i = 1, 6 do
    U.tap(game, "a") U.wait(30)
    if i == 3 then U.still(game, out .. "/marts-laser-call.png") end
  end
  for _ = 1, 400 do
    if not world:scriptRunning() then break end
    U.tap(game, "a") U.wait(10)
  end
  local again = select(2, ex.ringMartCall())
  ok(again == "no call due", "said once (%s)", tostring(again))
  finish()
end
