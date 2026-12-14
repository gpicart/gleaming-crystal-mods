-- Gleaming Menus PR 6 in the real game: saving and the title menu with the
-- file card.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/saving.lua
--
-- The save screen asks once with two buttons, writes (a stand-in writer:
-- the player's file is not touched) and shows "Saved"; the title menu
-- shows the card as CONTINUE and the rows as buttons, left and right move
-- along the buttons, CONTINUE goes in on one press; FILE CARD CRYSTAL
-- gives Crystal's screens back.  Shots in SHOT_DIR (saving-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[saving] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[saving] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/saving-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.fileCardOn and menus.fileCardOn() == true, "FILE CARD is GLEAMING by default") then
    return finish()
  end
  local save, data = game.save, game.data
  local party = {}
  for _, s in ipairs({ { "TYPHLOSION", 36 }, { "PIDGEOT", 34 }, { "AMPHAROS", 33 }, { "GYARADOS", 32 } }) do
    local m = Mon.new(data, s[1], s[2])
    Mon.stampOT(save, m)
    party[#party + 1] = m
  end
  save.party = party
  game.world:warpToMapId("ECRUTEAK_CITY", 18, 22, "down")
  U.wait(200)
  local overworld = game.stack:top()

  -- The save screen.
  local wrote = 0
  local done = false
  Screens.push(game, "Gen2SaveMenu", {
    save = game:snapshotSave(),
    writer = function() wrote = wrote + 1 return true end,
    onDone = function() done = true game.stack:pop() end,
  })
  U.wait(80)
  local menu = game.stack:top()
  ok(menu and menu.phase == "confirm", "the save screen asks (%s)", tostring(menu and menu.phase))
  local drawn = menus.fileCardsDrawn().save
  U.wait(10)
  ok(menus.fileCardsDrawn().save > drawn, "drawn with the file card")
  shot("question")
  U.tap(game, "right") U.wait(10)
  ok(menu.choice == 2, "right: B Cancel lit")
  shot("cancel-lit")
  U.tap(game, "left") U.wait(10)
  U.tap(game, "a")
  for _ = 1, 40 do
    U.wait(10)
    if menu.phase == "done" and menu.saved then break end
  end
  ok(wrote == 1 and menu.phase == "done", "A: one question, then written (%d writes, %s)", wrote,
    tostring(menu.phase))
  shot("saved")
  for _ = 1, 60 do
    if done then break end
    U.wait(10)
  end
  ok(done and game.stack:top() == overworld, "back on the map")

  -- The title menu.
  local continued
  Screens.push(game, "Gen2MainMenu", {
    save = game:snapshotSave(), hasSave = true,
    onContinue = function(s) continued = s end,
    onNewGame = function() end, onOption = function() end, onExit = function() end,
  })
  U.wait(40)
  local title = game.stack:top()
  drawn = menus.fileCardsDrawn().title
  U.wait(10)
  ok(menus.fileCardsDrawn().title > drawn, "the title menu drawn with the card")
  -- The bar names the game; the player's picture is the game's own
  -- (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  local version = os.getenv("GLEAMING_DRIVER_VERSION") or "crystal"
  local facts = menus.fileCardFacts()
  local wantTitle = ({ crystal = "Crystal", gold = "Gold", silver = "Silver" })[version]
  ok(facts.title == wantTitle, "the bar reads %s (%s)", wantTitle, tostring(facts.title))
  local wantPic = version == "crystal" and "intro/chris.png" or "intro/cal.png"
  ok(facts.picture ~= nil and facts.picture:find(wantPic, 1, true) ~= nil, "the player's picture: %s (%s)",
    wantPic, tostring(facts.picture))
  shot("title")
  U.tap(game, "down") U.wait(10)
  ok(title.list.index == 2, "down: NEW GAME")
  U.tap(game, "right") U.wait(10)
  ok(title.list.index == 3, "right: the next button")
  shot("title-buttons")
  U.tap(game, "up") U.wait(6)
  U.tap(game, "up") U.wait(6)
  ok(title.list.index == 1, "back on CONTINUE (%d)", title.list.index)
  U.tap(game, "a") U.wait(10)
  ok(continued ~= nil, "CONTINUE on one press")

  loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
  loader.modOptions.gleaming_menus.fileCard = "crystal"
  title.phase = "menu"
  drawn = menus.fileCardsDrawn().title
  U.wait(10)
  ok(menus.fileCardsDrawn().title == drawn, "FILE CARD CRYSTAL: Crystal's menu")
  shot("title-crystal")
  loader.modOptions.gleaming_menus.fileCard = "gleaming"
  game.stack:pop()
  finish()
end
