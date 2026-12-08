-- Gleaming EVs PR 3 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_evs/tests/drivers/vitamins.lua
--
-- Checks: ZINC is an item at CALCIUM's price, sold right after CALCIUM in
-- Crystal's vitamin marts; Goldenrod Dept. Store 4F's clerk sells it (the
-- real mart screen, bought with the buttons); used from the pack (the real
-- party screen) it gives a Pokemon caught on Crystal's stat experience 10
-- Special Defense EVs; CALCIUM gives Special Attack; PROTEIN reaches 252
-- (the 26th gives the 2 left) and is then refused, not spent.  Screenshots in SHOT_DIR
-- (vitamins-1-mart.png, vitamins-2-used.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local ItemEffects = require("src.core.gen2.ItemEffects")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[vitamins] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[vitamins] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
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

  local zinc, calcium = data.items.ZINC, data.items.CALCIUM
  if not ok(zinc ~= nil, "ZINC is an item") then return finish() end
  ok(zinc.price == calcium.price, "at CALCIUM's price (%s)", tostring(zinc.price))
  ok(calcium.description:find("SPCL.ATK", 1, true) ~= nil, "CALCIUM's words: %s", calcium.description)

  -- Every mart selling CALCIUM sells ZINC right after it.
  local vitaminMarts, good = {}, 0
  for i, list in ipairs(data.gen2Marts.lists) do
    for j, id in ipairs(list) do
      if id == "CALCIUM" then
        vitaminMarts[#vitaminMarts + 1] = i - 1
        if list[j + 1] == "ZINC" then good = good + 1 end
      end
    end
  end
  ok(#vitaminMarts >= 2 and good == #vitaminMarts, "ZINC after CALCIUM in all %d vitamin marts (marts %s)",
    #vitaminMarts, table.concat(vitaminMarts, ","))

  -- The party: one Pokemon on Crystal's stat experience, as a fresh catch.
  local mon = Mon.new(data, "TYPHLOSION", 50, { dvs = { attack = 15, defense = 15, speed = 15, special = 15 } })
  Mon.stampOT(save, mon)
  mon.hp = mon.maxHp
  save.party = { mon }
  local spdBefore = mon.stats.specialDefense

  -- Goldenrod Dept. Store 4F: buy one ZINC with the buttons.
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
    if mart.phase ~= "buy" or (sel and sel.id == "ZINC") then break end
    U.tap(game, "down")
    U.wait(6)
  end
  local sel = mart:selected()
  ok(mart.phase == "buy" and sel and sel.id == "ZINC", "the clerk's list shows ZINC (%s)", tostring(sel and sel.id))
  U.wait(10)
  U.shot(game, out .. "/vitamins-1-mart.png")
  local money = mart:money()
  U.tap(game, "a")   -- the row
  U.wait(10)
  U.tap(game, "a")   -- quantity 1
  for _ = 1, 40 do
    if (save.inventory or {}).ZINC then break end
    U.wait(8)
    U.tap(game, "a")   -- YES, and the thanks
  end
  ok((save.inventory or {}).ZINC == 1, "one ZINC in the pack (%s)", tostring((save.inventory or {}).ZINC))
  ok(money - mart:money() == zinc.price, "for %d", money - mart:money())
  for _ = 1, 40 do
    if game.stack:top() ~= mart then break end
    U.tap(game, "b")
    U.wait(8)
  end

  -- Used from the pack on the party.
  game:usePartyItem("ZINC")
  U.wait(30)
  U.tap(game, "a")   -- the first Pokemon
  U.wait(60)
  U.shot(game, out .. "/vitamins-2-used.png")
  for _ = 1, 30 do
    local top = game.stack:top()
    if not (top and top.showItemResult) and not (top and top.prompt == "useItem") then break end
    U.tap(game, "a")
    U.wait(8)
  end
  ok(Evs.isEvs(mon.statExp), "the Pokemon was converted to EVs")
  ok(mon.statExp.specialDefense == 10 and mon.statExp.specialAttack == 0,
    "ZINC gave 10 Special Defense (SpA %s, SpD %s)", tostring(mon.statExp.specialAttack),
    tostring(mon.statExp.specialDefense))
  ok(mon.stats.specialDefense >= spdBefore, "Special Defense %d -> %d", spdBefore, mon.stats.specialDefense)
  ok((save.inventory or {}).ZINC == nil, "the ZINC was spent")

  local r = ItemEffects.useOnMon("CALCIUM", mon, data, { game = game })
  ok(r.used and mon.statExp.specialAttack == 10, "CALCIUM gave 10 Special Attack: %s", tostring(r.text))
  for _ = 1, 26 do ItemEffects.useOnMon("PROTEIN", mon, data, { game = game }) end
  ok(mon.statExp.attack == 252, "26 PROTEIN reach 252 Attack, the last giving 2 (%d)", mon.statExp.attack)
  r = ItemEffects.useOnMon("PROTEIN", mon, data, { game = game })
  ok(not r.used, "the 27th is refused: %s", tostring(r.text))
  finish()
end
