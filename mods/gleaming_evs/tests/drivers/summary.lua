-- Gleaming EVs PR 4 in the real game: the stats screen.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_evs \
--     tools/driver.sh mods/gleaming_evs/tests/drivers/summary.lua
--
-- Checks: the blue page shows the EV total under OT; SELECT swaps the five
-- stats for the six EVs and back; the view stays on the next Pokemon; an
-- egg shows nothing; the green page's SELECT still opens the move detail.
-- Screenshots in SHOT_DIR: summary-blue.png, summary-evs.png,
-- summary-evs-next.png, summary-blue-again.png.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local SummaryMenu = require("src.ui.gen2.SummaryMenu")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[summary] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[summary] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  -- Gleaming Unlocks, installed beside it on the three games, keeps
  -- the EVs (the STAT SCOPE) back until its key: INFO ALL opens it.
  loader.modOptions = loader.modOptions or {}
  loader.modOptions.gleaming_unlocks = loader.modOptions.gleaming_unlocks or {}
  loader.modOptions.gleaming_unlocks.info = "all"
  local entry = loader and loader.mods and loader.mods.gleaming_evs
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local data, save = game.data, game.save
  local exports = loader.exports and loader.exports.gleaming_evs
  if not ok(data and save and exports, "the game and the exports are there") then return finish() end

  local function mon(species, level, evs)
    local m = Mon.new(data, species, level, { dvs = { attack = 15, defense = 13, speed = 14, special = 12 } })
    Mon.stampOT(save, m)
    exports.set(m, evs)
    m.hp = m.maxHp
    return m
  end
  local typhlosion = mon("TYPHLOSION", 46, { hp = 6, specialAttack = 252, speed = 252 })
  local ampharos = mon("AMPHAROS", 38, { hp = 74, defense = 4, specialAttack = 120, specialDefense = 32 })
  local egg = Mon.new(data, "TOGEPI", 5, {})
  egg.isEgg = true
  save.party = { typhlosion, ampharos, egg }

  local menu = SummaryMenu.new(game, { party = save.party, index = 1, save = save, page = SummaryMenu.BLUE_PAGE })
  game.stack:push(menu)
  U.wait(30)
  local function at(x, y) return SummaryMenu.at(menu:bluePlacements(), x, y) end
  ok(at(0, 15) == "EVs" and at(2, 16) == "510/510", "blue page: EVs %s / %s", tostring(at(0, 15)), tostring(at(2, 16)))
  ok(at(11, 8) ~= nil and at(11, 9) == nil, "the five stats still there (%s)", tostring(at(11, 8)))
  U.shot(game, out .. "/summary-blue.png")

  U.tap(game, "select")
  U.wait(10)
  ok(menu.page == SummaryMenu.BLUE_PAGE and game.stack:top() == menu, "SELECT stays on the blue page")
  ok(at(11, 9) == "HP" and at(17, 9) == "  6" and at(11, 12) == "SPATK" and at(17, 12) == "252"
    and at(11, 14) == "SPEED" and at(17, 14) == "252", "SELECT shows the six EVs")
  U.shot(game, out .. "/summary-evs.png")

  U.tap(game, "down")
  U.wait(30)
  ok(menu.mon == ampharos and at(2, 16) == "230/510" and at(17, 9) == " 74",
    "the next Pokemon keeps the EV view (%s, HP %s)", tostring(at(2, 16)), tostring(at(17, 9)))
  U.shot(game, out .. "/summary-evs-next.png")

  U.tap(game, "down")
  U.wait(30)
  ok(menu.mon == egg and at(0, 15) == nil, "an egg shows no EVs")
  U.tap(game, "up")
  U.wait(30)

  U.tap(game, "select")
  U.wait(10)
  -- With Gleaming IVs SELECT goes stats, EVs, IVs: one more to come back.
  if game.mods.exports.gleaming_ivs then
    U.tap(game, "select")
    U.wait(10)
  end
  ok(at(11, 9) == nil and at(11, 8) ~= nil, "SELECT again: the stats are back")
  U.shot(game, out .. "/summary-blue-again.png")

  -- Right wraps round to the green page: two steps on Crystal's three pages,
  -- three with Gleaming Abilities' orange ABILITY page after the blue one.
  for _ = 1, 4 do
    if menu.page == SummaryMenu.GREEN_PAGE then break end
    U.tap(game, "right")
    U.wait(10)
  end
  ok(menu.page == SummaryMenu.GREEN_PAGE, "on the green page (%s)", tostring(menu.page))
  U.tap(game, "select")
  U.wait(10)
  ok(menu.moveDetail == true, "the green page's SELECT still opens the move detail")
  finish()
end
