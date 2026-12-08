-- Gleaming EVs PR 5 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_evs/tests/drivers/clear.lua
--
-- Checks: FRESH MOCHI is an item at its own price, sold after the vitamins
-- in Crystal's vitamin marts; Goldenrod Dept. Store 4F's clerk sells it (the
-- real mart screen, bought with the buttons); used from the pack (the real
-- party screen) it puts a trained Pokemon's six EVs back to 0 and its stats
-- down; a second one is refused, not spent.  Screenshots in SHOT_DIR
-- (clear-1-mart.png, clear-2-used.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local ItemEffects = require("src.core.gen2.ItemEffects")
return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[clear] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[clear] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_evs
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and data.items, "the Crystal world booted") then return finish() end
  local Evs = loader.exports.gleaming_evs.Evs

  local ID = "FRESH_MOCHI"
  local item = data.items[ID]
  if not ok(item ~= nil, "FRESH_MOCHI is an item") then return finish() end
  ok(item.name == "FRESH MOCHI" and item.price == 5000, "named %s at %s", tostring(item.name), tostring(item.price))

  -- Every mart selling CALCIUM sells it after the vitamins (after ZINC).
  local vitaminMarts, good = {}, 0
  for i, list in ipairs(data.gen2Marts.lists) do
    for j, id in ipairs(list) do
      if id == "CALCIUM" then
        vitaminMarts[#vitaminMarts + 1] = i - 1
        if list[j + 1] == "ZINC" and list[j + 2] == ID then good = good + 1 end
      end
    end
  end
  ok(#vitaminMarts >= 2 and good == #vitaminMarts, "FRESH MOCHI after ZINC in all %d vitamin marts (marts %s)",
    #vitaminMarts, table.concat(vitaminMarts, ","))

  -- The party: one trained Pokemon.
  local mon = Mon.new(data, "TYPHLOSION", 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  Mon.stampOT(save, mon)
  mon.statExp = { hp = 6, attack = 0, defense = 0, speed = 252, specialAttack = 252, specialDefense = 0 }
  Mon.refreshStats(mon, data)
  mon.hp = mon.maxHp
  save.party = { mon }
  local spaBefore, hpBefore = mon.stats.specialAttack, mon.maxHp

  -- Goldenrod Dept. Store 4F: buy one FRESH MOCHI with the buttons.
  local MartMenu = require("src.ui.gen2.MartMenu")
  world:warpToMapId("GOLDENROD_DEPT_STORE_4F", 7, 7, "up")
  U.wait(200)
  local martId = vitaminMarts[1]
  local mart = MartMenu.new(game, { martId = martId })
  mart:setMoney(50000)
  game.stack:push(mart)
  U.wait(20)
  U.tap(game, "a")   -- BUY
  U.wait(20)
  for _ = 1, 12 do
    local sel = mart:selected()
    if mart.phase ~= "buy" or (sel and sel.id == ID) then break end
    U.tap(game, "down")
    U.wait(6)
  end
  local sel = mart:selected()
  ok(mart.phase == "buy" and sel and sel.id == ID, "the clerk's list shows FRESH MOCHI (%s)", tostring(sel and sel.id))
  U.wait(10)
  U.shot(game, out .. "/clear-1-mart.png")
  local money = mart:money()
  U.tap(game, "a")   -- the row
  U.wait(10)
  U.tap(game, "a")   -- quantity 1
  for _ = 1, 40 do
    if (save.inventory or {})[ID] then break end
    U.wait(8)
    U.tap(game, "a")   -- YES, and the thanks
  end
  ok((save.inventory or {})[ID] == 1, "one FRESH MOCHI in the pack (%s)", tostring((save.inventory or {})[ID]))
  ok(money - mart:money() == item.price, "for %d", money - mart:money())
  for _ = 1, 40 do
    if game.stack:top() ~= mart then break end
    U.tap(game, "b")
    U.wait(8)
  end

  -- Used from the pack on the party.
  game:usePartyItem(ID)
  U.wait(30)
  U.tap(game, "a")   -- the first Pokemon
  U.wait(60)
  U.shot(game, out .. "/clear-2-used.png")
  for _ = 1, 30 do
    local top = game.stack:top()
    if not (top and top.showItemResult) and not (top and top.prompt == "useItem") then break end
    U.tap(game, "a")
    U.wait(8)
  end
  ok(Evs.total(mon.statExp) == 0, "all six EVs are 0 (total %d)", Evs.total(mon.statExp))
  ok(mon.stats.specialAttack < spaBefore, "Special Attack %d -> %d", spaBefore, mon.stats.specialAttack)
  ok(mon.maxHp <= hpBefore and mon.hp == mon.maxHp, "HP %d/%d (was %d)", mon.hp, mon.maxHp, hpBefore)
  ok((save.inventory or {})[ID] == nil, "the FRESH MOCHI was spent")

  local r = ItemEffects.useOnMon(ID, mon, data, { game = game })
  ok(not r.used, "a second one is refused: %s", tostring(r.text))
  mon.isEgg = true
  r = ItemEffects.useOnMon(ID, mon, data, { game = game })
  ok(not r.used, "an egg refuses it: %s", tostring(r.text))
  mon.isEgg = nil
  finish()
end
