-- Gleaming IVs PR 6 in the real game: the stats screen.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ivs" \
--     tools/driver.sh mods/gleaming_ivs/tests/drivers/summary.lua
--   ... DRIVER_MODS="gleaming_ivs gleaming_evs"            (SELECT: stats, EVs, IVs)
--   ... DRIVER_MODS="gleaming_ivs gleaming_evs gleaming_ui gleaming_party"
--                                                           (GleamingUI's Stats page)
--
-- Checks, on Crystal's page: SELECT goes to the six IVs under "IVs" with
-- Hidden Power under OT (through Gleaming EVs' view first when it is
-- installed) and back to the stats; the view stays on the next Pokemon; an
-- egg shows nothing; the green page's SELECT still opens the move detail.
-- With GleamingUI's summary: the Stats page's column is IV with the six
-- IVs and the modern Hidden Power.  Screenshots in SHOT_DIR: ivs-blue.png,
-- ivs-evs.png (with Gleaming EVs), ivs-ivs.png, ivs-next.png, and
-- ivs-party.png (with GleamingUI).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local SummaryMenu = require("src.ui.gen2.SummaryMenu")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[ivs-summary] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[ivs-summary] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local function loaded(id)
    local e = loader and loader.mods and loader.mods[id]
    return e ~= nil and e.state == "loaded", e
  end
  local mine, entry = loaded("gleaming_ivs")
  ok(mine, "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local data, save = game.data, game.save
  local exports = loader.exports and loader.exports.gleaming_ivs
  if not ok(data and save and exports, "the game and the exports are there") then return finish() end
  local withEvs = loaded("gleaming_evs")
  local party = loader.exports and loader.exports.gleaming_party
  local withParty = loaded("gleaming_party") and party ~= nil

  local function mon(species, level, ivs)
    local m = Mon.new(data, species, level, {})
    Mon.stampOT(save, m)
    exports.set(m, ivs)
    m.hp = m.maxHp
    return m
  end
  -- The mock-up's Pokemon: Hidden Power Poison.
  local typhlosion = mon("TYPHLOSION", 46, { hp = 25, attack = 31, defense = 10, speed = 31,
    specialAttack = 30, specialDefense = 18 })
  local ampharos = mon("AMPHAROS", 38, exports.perfect())
  local egg = Mon.new(data, "TOGEPI", 5, {})
  egg.isEgg = true
  save.party = { typhlosion, ampharos, egg }

  local menu = SummaryMenu.new(game, { party = save.party, index = 1, save = save, page = SummaryMenu.BLUE_PAGE })
  game.stack:push(menu)
  U.wait(30)

  if withParty then
    local view = party.summaryLast and party.summaryLast()
    ok(view and view.dvMode == "ivs" and view.dvs.attack == 31 and view.dvs.hp == 25,
      "GleamingUI's Stats: the IV column (%s, Atk %s)", tostring(view and view.dvMode),
      tostring(view and view.dvs and view.dvs.attack))
    ok(view and view.hiddenPower == "POISON", "GleamingUI's Stats: Hidden Power %s",
      tostring(view and view.hiddenPower))
    U.shot(game, out .. "/ivs-party.png")
    U.tap(game, "down")
    U.wait(30)
    view = party.summaryLast and party.summaryLast()
    ok(view and view.hiddenPower == "DARK" and view.dvs.speed == 31, "six 31s: Dark (%s)",
      tostring(view and view.hiddenPower))
    return finish()
  end

  local function at(x, y) return SummaryMenu.at(menu:bluePlacements(), x, y) end
  ok(at(11, 8) ~= nil and at(11, 8) ~= "IVs" and at(11, 9) == nil, "blue page: the five stats (%s)",
    tostring(at(11, 8)))
  U.shot(game, out .. "/ivs-blue.png")

  if withEvs then
    U.tap(game, "select")
    U.wait(10)
    ok(menu.gleamingEvsView == true and at(11, 8) == "EVs" and at(11, 9) == "HP",
      "with Gleaming EVs: SELECT shows the EVs first, titled (%s)", tostring(at(11, 8)))
    U.shot(game, out .. "/ivs-evs.png")
  end

  U.tap(game, "select")
  U.wait(10)
  ok(menu.page == SummaryMenu.BLUE_PAGE and game.stack:top() == menu, "SELECT stays on the blue page")
  ok(at(11, 8) == "IVs" and at(11, 9) == "HP" and at(17, 9) == " 25" and at(17, 10) == " 31"
    and at(17, 11) == " 10" and at(11, 14) == "SPEED" and at(17, 14) == " 31", "the six IVs")
  ok(at(0, 15) == "H.POWER" and at(2, 16) == "POISON", "Hidden Power under OT: %s", tostring(at(2, 16)))
  U.shot(game, out .. "/ivs-ivs.png")

  U.tap(game, "down")
  U.wait(30)
  ok(menu.mon == ampharos and at(17, 9) == " 31" and at(2, 16) == "DARK",
    "the next Pokemon keeps the IV view (HP %s, %s)", tostring(at(17, 9)), tostring(at(2, 16)))
  U.shot(game, out .. "/ivs-next.png")

  U.tap(game, "down")
  U.wait(30)
  ok(menu.mon == egg and at(11, 8) ~= "IVs", "an egg shows no IVs")
  U.tap(game, "up")
  U.wait(30)

  U.tap(game, "select")
  U.wait(10)
  ok(not menu.gleamingIvsView and not menu.gleamingEvsView and at(11, 9) == nil,
    "SELECT again: the stats are back")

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
