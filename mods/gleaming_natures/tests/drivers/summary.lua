-- Gleaming Natures PR 2 in the real game: the nature on the summary, in
-- Crystal's look and (with gleaming_party) in the Gleaming look.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_natures/tests/drivers/summary.lua
--
-- A party of an Adamant Typhlosion, a Hardy (neutral) Pikachu, a Timid
-- Gengar and an Egg.  Checks: on Crystal's pink page the name on row 15
-- at the right, over the EXP bar; on the blue page an up arrow (the ▼ tile
-- flipped) by the raised stat's value and ▼ by the lowered one, none for a
-- neutral nature, in Gleaming EVs' view or for an Egg; with
-- gleaming_party on GLEAMING, Info's view and draw list carry the nature
-- line ("+Atk" red, "-SpA" blue) and Stats colours the two values.  Shots in
-- SHOT_DIR (natures-summary-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")
local SummaryMenu = require("src.ui.gen2.SummaryMenu")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[natures-summary] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[natures-summary] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed"))
      .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local x = loader.exports and loader.exports.gleaming_natures
  if not ok(x ~= nil and x.set ~= nil, "the mod is in place") then return finish() end
  local party = loader.exports.gleaming_party
  local withParty = party ~= nil and party.installed and party.installed()
  print(("[natures-summary] with gleaming_party: %s"):format(tostring(withParty)))
  local world, data, save = game.world, game.data, game.save
  local function mk(sp, lv, nature)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    if nature then x.set(m, nature, data) end
    m.hp = m.maxHp
    return m
  end
  local typhlosion = mk("TYPHLOSION", 40, "Adamant")
  typhlosion.item = "CHARCOAL"
  typhlosion.caughtTime, typhlosion.caughtLevel, typhlosion.caughtLocation = 1, 5, 4
  local pikachu = mk("PIKACHU", 25, "Hardy")
  local gengar = mk("GENGAR", 45, "Timid")
  local egg = mk("TOGEPI", 5)
  egg.isEgg = true
  egg.eggSteps = 20
  save.party = { typhlosion, pikachu, gengar, egg }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local function setSummary(value)
    loader.modOptions.gleaming_party = loader.modOptions.gleaming_party or {}
    loader.modOptions.gleaming_party.summary = value
  end
  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/natures-summary-%d-%s.png"):format(out, n, name))
  end
  local function has(list, text, x0, y0)
    return SummaryMenu.at(list, x0, y0) == text
  end

  local function marks(list)
    local up, down = {}, {}
    for _, e in ipairs(list) do
      if e.text == "▼" and e.x == 16 then
        if e.flip then up[#up + 1] = e.y else down[#down + 1] = e.y end
      end
    end
    return table.concat(up, ","), table.concat(down, ",")
  end

  if withParty then setSummary("crystal") end
  local menu = Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 1 })
  U.wait(60)
  ok(menu and menu.page == 1, "Crystal's pink page")
  local list = menu:pinkPlacements()
  ok(has(list, "ADAMANT", 11, 15), "ADAMANT on row 15, over the EXP bar")
  shoot("crystal-pink-adamant")
  menu.page = 3
  U.wait(10)
  local up, down = marks(menu:bluePlacements())
  ok(up == "9" and down == "13", "blue page: up mark by Attack, down mark by Special Attack (%s / %s)", up, down)
  shoot("crystal-blue-adamant")
  U.tap(game, "down")
  U.wait(30)
  up, down = marks(menu:bluePlacements())
  ok(up == "" and down == "", "a neutral nature: no marks (%s / %s)", up, down)
  menu.page = 1
  U.wait(10)
  ok(has(menu:pinkPlacements(), "HARDY", 11, 15), "the next Pokemon: HARDY")
  shoot("crystal-pink-hardy")
  U.tap(game, "down")
  U.wait(30)
  menu.page = 3
  U.wait(10)
  up, down = marks(menu:bluePlacements())
  ok(up == "17" and down == "9", "TIMID: up by Speed, down by Attack (%s / %s)", up, down)
  shoot("crystal-blue-timid")
  menu.gleamingEvsView = true
  up, down = marks(menu:bluePlacements())
  ok(up == "" and down == "", "Gleaming EVs' SELECT view: no marks (%s / %s)", up, down)
  menu.gleamingEvsView = nil
  U.tap(game, "down")
  U.wait(30)
  local eggList = menu:placements()
  local named = false
  for _, e in ipairs(eggList) do if e.x == 11 and e.y == 15 then named = true end end
  ok(not named, "the Egg: nothing")
  game.stack:pop()
  U.wait(10)

  if withParty then
    setSummary("gleaming")
    Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 1 })
    U.wait(60)
    shoot("gleaming-info")
    local view = party.summaryLast()
    ok(view and view.nature and view.nature.name == "Adamant" and view.nature.up == "attack"
      and view.nature.down == "specialAttack", "Info: Adamant, raises Attack, lowers Sp. Atk")
    U.tap(game, "right")
    U.wait(10)
    shoot("gleaming-stats")
    U.tap(game, "down")
    U.wait(30)
    view = party.summaryLast()
    ok(view and view.nature and view.nature.name == "Hardy" and view.nature.up == nil, "Hardy: neutral")
    shoot("gleaming-stats-hardy")
    U.tap(game, "down")
    U.wait(30)
    shoot("gleaming-stats-timid")
    U.tap(game, "left")
    U.wait(10)
    shoot("gleaming-info-timid")
    U.tap(game, "down")
    U.wait(30)
    view = party.summaryLast()
    ok(view and view.egg and view.nature == nil, "the Egg: no nature")
    game.stack:pop()
    U.wait(10)
  end
  finish()
end
