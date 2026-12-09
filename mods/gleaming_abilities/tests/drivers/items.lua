-- Gleaming Abilities PR 8 in the real game: Crystal from the player's own
-- ROM, the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/items.lua
--
-- Checks: ABILITY CAP and ABILITYPATCH are items at their prices, sold after
-- the vitamins in Crystal's vitamin marts; Goldenrod Dept. Store 4F's clerk
-- sells them (the real mart screen, bought with the buttons); used from the
-- pack (the real party screen) the cap swaps a Staryu's ability and the
-- patch gives it the hidden one; a cap on a hidden ability is refused, not
-- spent.  Screenshots in SHOT_DIR (items-1-mart.png, items-2-cap.png,
-- items-3-patch.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local ItemEffects = require("src.core.gen2.ItemEffects")
return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[items] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[items] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_abilities
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.items, "the Crystal world booted") then return finish() end
  local ab = loader.exports.gleaming_abilities

  local CAP, PATCH = "ABILITY_CAP", "ABILITYPATCH"
  ok(data.items[CAP] and data.items[CAP].price == 6000, "ABILITY CAP at 6000")
  ok(data.items[PATCH] and data.items[PATCH].price == 14000, "ABILITYPATCH at 14000")

  local vitaminMarts, good = {}, 0
  for i, list in ipairs(data.gen2Marts.lists) do
    for j, id in ipairs(list) do
      if id == "CALCIUM" then
        vitaminMarts[#vitaminMarts + 1] = i - 1
        local k = j
        while list[k + 1] == "ZINC" or list[k + 1] == "FRESH_MOCHI" do k = k + 1 end
        if list[k + 1] == CAP and list[k + 2] == PATCH then good = good + 1 end
      end
    end
  end
  for _, m in ipairs(vitaminMarts) do
    print("[items] mart " .. m .. ": " .. table.concat(data.gen2Marts.lists[m + 1], ","))
  end
  ok(#vitaminMarts >= 2 and good == #vitaminMarts,
    "both after the vitamins (and Gleaming EVs' two) in all %d vitamin marts (marts %s)",
    #vitaminMarts, table.concat(vitaminMarts, ","))

  local mon = Mon.new(data, "STARYU", 30, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  Mon.stampOT(save, mon)
  mon.hp = mon.maxHp
  mon.abilitySlot = 1
  save.party = { mon }

  -- Goldenrod Dept. Store 4F: buy one of each with the buttons.
  local MartMenu = require("src.ui.gen2.MartMenu")
  world:warpToMapId("GOLDENROD_DEPT_STORE_4F", 7, 7, "up")
  U.wait(200)
  local mart = MartMenu.new(game, { martId = vitaminMarts[1] })
  mart:setMoney(50000)
  game.stack:push(mart)
  U.wait(20)
  U.tap(game, "a")   -- BUY
  U.wait(20)
  local function buy(id, shot)
    for _ = 1, 40 do
      if mart.phase == "buy" and not mart.message then break end
      U.tap(game, "b")
      U.wait(8)
    end
    for _ = 1, 14 do
      local sel = mart:selected()
      if mart.phase ~= "buy" or (sel and sel.id == id) then break end
      U.tap(game, "down")
      U.wait(6)
    end
    local sel = mart:selected()
    ok(mart.phase == "buy" and sel and sel.id == id, "the clerk's list shows %s (%s)", id, tostring(sel and sel.id))
    U.wait(10)
    if shot then U.shot(game, out .. "/" .. shot) end
    local money = mart:money()
    U.tap(game, "a")
    U.wait(10)
    U.tap(game, "a")
    for _ = 1, 40 do
      if (save.inventory or {})[id] then break end
      U.wait(8)
      U.tap(game, "a")
    end
    ok((save.inventory or {})[id] == 1, "one %s in the pack", id)
    ok(money - mart:money() == data.items[id].price, "for %d", money - mart:money())
    U.wait(20)
  end
  buy(CAP, "items-1-mart.png")
  buy(PATCH)
  for _ = 1, 40 do
    if game.stack:top() ~= mart then break end
    U.tap(game, "b")
    U.wait(8)
  end

  local function use(id, shot)
    game:usePartyItem(id)
    U.wait(30)
    U.tap(game, "a")
    U.wait(60)
    U.shot(game, out .. "/" .. shot)
    for _ = 1, 30 do
      local top = game.stack:top()
      if not (top and top.showItemResult) and not (top and top.prompt == "useItem") then break end
      U.tap(game, "a")
      U.wait(8)
    end
  end
  use(CAP, "items-2-cap.png")
  ok(mon.abilitySlot == 2 and ab.of(mon) == "NATURAL_CURE", "the cap: Natural Cure (slot %s)",
    tostring(mon.abilitySlot))
  ok((save.inventory or {})[CAP] == nil, "the cap was spent")
  use(PATCH, "items-3-patch.png")
  ok(mon.abilitySlot == 3 and ab.of(mon) == "ANALYTIC", "the patch: Analytic (slot %s)", tostring(mon.abilitySlot))
  ok((save.inventory or {})[PATCH] == nil, "the patch was spent")

  local r = ItemEffects.useOnMon(CAP, mon, data, { game = game })
  ok(not r.used and mon.abilitySlot == 3, "a cap on a hidden ability is refused: %s", tostring(r.text))
  finish()
end
