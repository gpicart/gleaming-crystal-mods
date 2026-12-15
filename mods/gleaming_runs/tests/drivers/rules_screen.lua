-- Gleaming Runs PR 1 in the real game: the Run rules screen at NEW GAME.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_runs/tests/drivers/rules_screen.lua
--
-- NEW GAME opens the screen; the rows step (TYPE under Monotype, SEED with
-- the randomizer, NUZLOCKE held on under Hardcore, STARTER held Classic
-- under All); B goes back to the title menu; START GAME begins Crystal's
-- new game with the rules in the save's bucket, they survive a save and a
-- load, and OPTIONS shows them read-only.  With Gleaming Menus the screen
-- is drawn both ways (OPTIONS GLEAMING and CRYSTAL).  Shots in SHOT_DIR
-- (runs-<n>-<name>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[runs] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[runs] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(12)
    U.shot(game, ("%s/runs-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local runs = loader.exports.gleaming_runs
  if not ok(runs ~= nil, "Gleaming Runs is loaded") then return finish() end
  local menus = loader.exports.gleaming_menus
  local function look(which)
    if not menus then return end
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.options = which
  end

  game:showMainMenu()
  U.wait(30)
  local title = game.stack:top()
  game:newGame()
  U.wait(20)
  local screen = game.stack:top()
  ok(screen and screen.screenId == "GleamingRunsRules", "NEW GAME opens the Run rules screen")
  if not screen or screen.screenId ~= "GleamingRunsRules" then return finish() end

  local function labels()
    local t = {}
    for _, row in ipairs(screen:visible()) do t[#t + 1] = row.label end
    return table.concat(t, ",")
  end
  local function go(id)
    for i, row in ipairs(screen:visible()) do
      if row.id == id then screen.index = i screen:ensureVisible() return true end
    end
    return false
  end
  ok(labels() == "NUZLOCKE,CHALLENGE,RANDOMIZER,STARTER,START GAME", "four rows and START GAME (%s)", labels())
  local both = menus and { "gleaming", "crystal" } or { "crystal" }
  for _, which in ipairs(both) do look(which) shot(which .. "-default") end
  look("gleaming")

  -- Nuzlocke on, Monotype, its type, the randomizer.
  go("gleaming_runs.nuzlocke") U.tap(game, "a") U.wait(4)
  go("gleaming_runs.challenge") U.tap(game, "right") U.wait(4)
  ok(screen.rules().challenge == "monotype", "CHALLENGE steps to MONOTYPE")
  ok(labels():find("TYPE") ~= nil, "TYPE shows under Monotype")
  go("gleaming_runs.type") for _ = 1, 9 do U.tap(game, "right") U.wait(3) end
  ok(screen.rules().type == "FIRE", "TYPE steps to FIRE (%s)", tostring(screen.rules().type))
  go("gleaming_runs.randomizer") U.tap(game, "right") U.wait(4)
  ok(screen.rules().randomizer == "wild" and screen.rules().seed ~= nil, "RANDOMIZER WILD rolls a seed (%s)",
    tostring(screen.rules().seed))
  go("gleaming_runs.seed")
  for _, which in ipairs(both) do look(which) shot(which .. "-chosen") end
  look("gleaming")
  -- The seed's digits.
  U.tap(game, "a") U.wait(4)
  ok(screen.editing == 1, "A on SEED edits the first digit")
  U.tap(game, "right") U.wait(3) U.tap(game, "up") U.wait(3)
  for _, which in ipairs(both) do
    look(which)
    screen.frames = 20  -- the blank half of the blink
    game.update, screen.update = game.update, screen.update
    shot(which .. "-seed")
  end
  look("gleaming")
  U.tap(game, "a") U.wait(4)
  ok(screen.editing == nil, "A ends the seed's editing")

  -- Hardcore holds the Nuzlocke; All holds the starter.
  go("gleaming_runs.nuzlocke") U.tap(game, "a") U.wait(4)
  ok(screen.rules().nuzlocke == false, "NUZLOCKE steps back off")
  go("gleaming_runs.challenge") for _ = 1, 3 do U.tap(game, "right") U.wait(3) end
  ok(screen.rules().challenge == "hardcore" and screen.rules().nuzlocke == true, "HARDCORE holds NUZLOCKE on")
  go("gleaming_runs.nuzlocke") U.tap(game, "a") U.wait(4)
  ok(screen.rules().nuzlocke == true, "NUZLOCKE does not step under HARDCORE")
  go("gleaming_runs.starter") U.tap(game, "right") U.wait(4)
  ok(screen.rules().starter == "any", "STARTER steps to ANY")
  go("gleaming_runs.randomizer") U.tap(game, "right") U.wait(4)
  ok(screen.rules().randomizer == "all" and screen.rules().starter == "classic", "ALL holds STARTER at CLASSIC")
  go("gleaming_runs.nuzlocke")
  for _, which in ipairs(both) do look(which) shot(which .. "-hardcore") end
  look("gleaming")

  -- B: back to the title menu, nothing kept.
  U.tap(game, "b") U.wait(20)
  ok(game.stack:top() == title, "B goes back to the title menu")

  -- Again, Nuzlocke only, START GAME.
  game:newGame()
  U.wait(20)
  screen = game.stack:top()
  ok(screen and screen.rules and screen.rules().challenge == "off", "the screen opens fresh")
  go("gleaming_runs.nuzlocke") U.tap(game, "a") U.wait(4)
  go("cancel") U.tap(game, "a") U.wait(30)
  ok(game.stack:top() ~= screen, "START GAME leaves the screen (%s)", tostring(game.stack:top() and
    game.stack:top().screenId))
  local r = runs.rules()
  ok(r and r.nuzlocke == true and r.challenge == "off", "the new save's rules: Nuzlocke on")
  ok(runs.on("nuzlocke") == true and runs.on("solo") == false, "on() answers")
  shot("oak")

  -- Saved and loaded: CONTINUE brings the rules back, and no screen.
  local Save = require("src.core.gen2.Save")
  ok(game:writeSave() ~= false, "the game saved")
  local back = Save.load(game.save.version, game.data)
  if ok(back ~= nil, "the save reads back from disk") then
    game.save = require("src.core.gen2.Save").newGame({ data = game.data })
    game:adoptSave(game.save)
    ok(runs.rules() == nil, "another save has no rules")
    game:continueGame(back)
    U.wait(120)
    local top = game.stack:top()
    ok(not (top and top.screenId == "GleamingRunsRules"), "CONTINUE shows no Run rules screen")
    local again = runs.rules()
    ok(again and again.nuzlocke == true, "the loaded save's rules: Nuzlocke on")
  end

  -- OPTIONS shows them, read-only, on Gleaming Menus' Challenge page.
  if menus then
    game:showOptions()
    U.wait(30)
    local menu = game.stack:top()
    local page
    for i, row in ipairs(menu:visible()) do
      if row.id == "gleaming.rules" then
        menu.index = i
        menu:ensureVisible()
        U.tap(game, "a") U.wait(30)
        page = game.stack:top()
      end
    end
    if ok(page and page ~= menu, "the Challenge page opens") then
      local row
      for i, r2 in ipairs(page:visible()) do
        if r2.gleamingMod == "gleaming_runs" and r2.id == "nuzlocke" then row = r2 page.index = i end
      end
      ok(row and row.gleamingLocked == "On", "NUZLOCKE reads On, locked (%s)", tostring(row and row.gleamingLocked))
      ok(row and row.desc and row.desc:find("Set at New Game") ~= nil, "... set at New Game (%s)",
        tostring(row and row.desc))
      page:ensureVisible()
      shot("options-rules")
      U.tap(game, "right") U.wait(5)
      ok(runs.rules().nuzlocke == true, "a step changes nothing")
    end
  end
  finish()
end
