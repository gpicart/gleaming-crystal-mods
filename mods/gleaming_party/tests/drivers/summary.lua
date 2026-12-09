-- Gleaming Party PRs 2 and 3 in the real game: the summary's Info, Stats
-- and Moves.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_party/tests/drivers/summary.lua
--
-- Opens the summary on a party (a caught Quilava with an item, a poisoned
-- Pikachu, a shiny Gyarados, an Egg) and checks: the screen is drawn by this
-- mod on every page, right goes Info, Stats, Moves and round; on Moves A
-- opens the cursor, A twice swaps two moves, B leaves the cursor; the party
-- menu's MOVE screen opens on the cursor; with gleaming_split each move has
-- its category; down goes to the next Pokemon; the
-- egg's page; with Gleaming EVs the EVs and their total, without it the
-- stat experience; SUMMARY CRYSTAL gives Crystal's pages and order back.
-- Shots in SHOT_DIR (summary-<n>-<what>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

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
  local exports = loader.exports.gleaming_party
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  ok(exports.summaryOn() == true, "SUMMARY is GLEAMING by default")
  local withEvs = loader.mods.gleaming_evs ~= nil and loader.mods.gleaming_evs.state == "loaded"
  local world, data, save = game.world, game.data, game.save
  local function setSummary(value)
    loader.modOptions.gleaming_party = loader.modOptions.gleaming_party or {}
    loader.modOptions.gleaming_party.summary = value
  end
  local function mk(sp, lv, opts)
    local m = Mon.new(data, sp, lv, opts)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  local lead = mk("QUILAVA", 18)
  lead.item = "LEFTOVERS"
  lead.caughtTime, lead.caughtLevel, lead.caughtLocation = 1, 5, 4
  lead.experience = lead.experience + 200
  local pika = mk("PIKACHU", 15)
  pika.status = "psn"
  pika.pokerus = 0x13
  local gyarados = mk("GYARADOS", 30, { shiny = true })
  gyarados.shiny = true
  gyarados.caughtTime, gyarados.caughtLevel, gyarados.caughtLocation = 3, 30, 20
  local egg = mk("TOGEPI", 5)
  egg.isEgg = true
  egg.eggSteps = 20
  save.party = { lead, pika, gyarados, egg }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local n = 0
  local function shoot(name)
    n = n + 1
    U.wait(3)
    local before = exports.summaryDrawn()
    U.wait(20)
    local drawn = exports.summaryDrawn() - before
    U.shot(game, ("%s/summary-%d-%s.png"):format(out, n, name))
    return drawn
  end

  local menu = Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 1 })
  U.wait(60)
  ok(menu and menu.page == 1, "it opens on Info")
  ok(shoot("info") > 0, "Info is drawn by this mod")
  local view = exports.summaryLast()
  ok(view and view.met and view.met.time == "morning" and view.met.level == 5 and view.met.place ~= nil,
    "met in the morning at Lv5 at a place (%s)", tostring(view and view.met and view.met.place))
  U.tap(game, "right")
  U.wait(10)
  ok(menu.page == 3, "right: Stats (Crystal's blue page) (%d)", menu.page)
  ok(shoot("stats") > 0, "Stats is drawn by this mod")
  view = exports.summaryLast()
  ok(view.extraMode == (withEvs and "evs" or "statExp"), "the last column: %s", tostring(view.extraMode))
  ok(view.itemName == "Leftovers" and view.itemDesc ~= nil, "the item and its description (%s)",
    tostring(view.itemName))
  ok(view.hiddenPower ~= nil, "Hidden Power's type (%s)", tostring(view.hiddenPower))
  U.tap(game, "right")
  U.wait(10)
  ok(menu.page == 2, "right: Moves (%d)", menu.page)
  ok(shoot("moves") > 0, "Moves is drawn by this mod")
  view = exports.summaryLast()
  local first = view.moves and view.moves[1]
  ok(first and first.name and first.type and first.maxPp > 0, "a move's name, type and PP (%s)",
    tostring(first and first.name))
  local withSplit = loader.mods.gleaming_split ~= nil and loader.mods.gleaming_split.state == "loaded"
  ok((first and first.category ~= nil) == withSplit, "the category only with Gleaming Split (%s)",
    tostring(first and first.category))
  U.tap(game, "a")
  U.wait(10)
  ok(menu.moveDetail == true and menu.page == 2, "A on Moves: the cursor")
  U.tap(game, "down")
  U.wait(10)
  ok(menu.moveIndex == 2, "down: the second move")
  shoot("moves-cursor")
  local second, third = view.moves[2] and view.moves[2].id, view.moves[3] and view.moves[3].id
  U.tap(game, "a")
  U.wait(10)
  ok(menu.swapFrom == 2, "A: the move is picked up")
  U.tap(game, "down")
  U.wait(10)
  shoot("moves-swap")
  ok(exports.summaryLast().swap == 2, "the held move is outlined")
  U.tap(game, "a")
  U.wait(40)
  local moves = lead.moves or {}
  ok(moves[2] and moves[3] and moves[2].id == third and moves[3].id == second, "A again: swapped")
  U.tap(game, "b")
  U.wait(10)
  ok(menu.moveDetail == false and menu.page == 2, "B: the cursor goes, still on Moves")
  U.tap(game, "right")
  U.wait(10)
  ok(menu.page == 1, "right: back to Info (%d)", menu.page)
  U.tap(game, "down")
  U.wait(30)
  ok(menu.index == 2, "down: the next Pokemon")
  shoot("info-psn")
  U.tap(game, "left")
  U.wait(10)
  ok(menu.page == 2, "left from Info: Moves (%d)", menu.page)
  U.tap(game, "left")
  U.wait(10)
  shoot("stats-pikachu")
  U.tap(game, "down")
  U.wait(30)
  shoot("stats-shiny")
  U.tap(game, "left")
  U.wait(10)
  shoot("info-shiny")
  U.tap(game, "down")
  U.wait(30)
  ok(shoot("egg") > 0 and exports.summaryLast().egg, "the Egg's page")
  U.tap(game, "up")
  U.wait(30)
  setSummary("crystal")
  ok(shoot("crystal") == 0, "CRYSTAL: Crystal's screen")
  local before = menu.page
  U.tap(game, "right")
  U.wait(10)
  ok(menu.page == (before % 3) + 1, "CRYSTAL: Crystal's page order (%d -> %d)", before, menu.page)
  setSummary("gleaming")
  game.stack:pop()
  U.wait(10)
  -- The party menu's MOVE row: the move screen on its own.
  local screen = Screens.push(game, "Gen2SummaryMenu", { party = save.party, index = 2, moveScreen = true,
    onClose = function() game.stack:pop() end })
  U.wait(30)
  ok(shoot("move-screen") > 0 and exports.summaryLast().picking == true, "MOVE: the Moves page with its cursor")
  U.tap(game, "b")
  U.wait(20)
  ok(game.stack:top() ~= screen, "MOVE: B closes it")
  finish()
end
