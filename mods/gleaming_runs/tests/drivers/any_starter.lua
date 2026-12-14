-- Gleaming Runs PR 5 in the real game: ANY STARTER.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_runs/tests/drivers/any_starter.lua
--   VERSION=gold GOLD_ROM=<Gold ROM> tools/driver.sh mods/gleaming_runs/tests/drivers/any_starter.lua
--
-- NEW GAME: STARTER ANY shows the POKeMON row; A opens the list, which picks
-- STARTER_PICK (default PIKACHU); START GAME.  In Elm's lab, after his
-- introduction, the ball at LAB_BALL (1..3, default 1) shows the pick, Elm
-- asks about it, and the player gets it at level 5 with the ROM's Berry; the
-- story's "got a starter" event is the one the rival's counter implies, the
-- same whichever ball.  Then a save without the rule (another new game, the
-- rule off) finds the ROM's Cyndaquil, Totodile and Chikorita again.
-- Shots in SHOT_DIR (starter-<n>-<name>.png).
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[starter] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[starter] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(12)
    U.shot(game, ("%s/starter-%d-%s.png"):format(out, n, name))
  end

  local pick = os.getenv("STARTER_PICK") or "PIKACHU"
  local ballIndex = tonumber(os.getenv("LAB_BALL") or "1") or 1
  local BALLS = { { species = "CYNDAQUIL", x = 6 }, { species = "TOTODILE", x = 7 }, { species = "CHIKORITA", x = 8 } }
  local ball = BALLS[ballIndex]

  U.wait(60)
  local runs = game.mods.exports.gleaming_runs
  if not ok(runs ~= nil and runs.Starter ~= nil, "Gleaming Runs is loaded, with ANY STARTER") then return finish() end
  local Starter = runs.Starter
  local data = game.data
  local list = Starter.list(data.pokemon)
  ok(#list > 80 and #list < 100, "the list offers %d Pokemon", #list)
  ok(Starter.offered(data.pokemon, "PIKACHU") and not Starter.offered(data.pokemon, "PICHU"), "Pikachu, not Pichu")
  ok(not Starter.offered(data.pokemon, "MEWTWO") and not Starter.offered(data.pokemon, "RAIKOU"), "no legendaries")
  ok(Starter.offered(data.pokemon, "HITMONLEE") and Starter.offered(data.pokemon, "CHIKORITA"),
    "Hitmonlee (Tyrogue's line) and the Johto starters")
  ok(not Starter.offered(data.pokemon, "IVYSAUR") and not Starter.offered(data.pokemon, "DITTO"),
    "no middle stages, no Pokemon that never evolve")
  if not ok(Starter.offered(data.pokemon, pick), "%s is on the list", pick) then return finish() end

  -- The Run rules screen: STARTER ANY, then the list.
  game:showMainMenu()
  U.wait(30)
  game:newGame()
  U.wait(20)
  local screen = game.stack:top()
  if not ok(screen and screen.screenId == "GleamingRunsRules", "NEW GAME opens the Run rules screen") then
    return finish()
  end
  local function go(page, id)
    for i, row in ipairs(page:visible()) do
      if row.id == id then page.index = i page:ensureVisible() return true end
    end
    return false
  end
  ok(not go(screen, "gleaming_runs.species"), "no POKeMON row under CLASSIC")
  go(screen, "gleaming_runs.starter") U.tap(game, "right") U.wait(6)
  ok(screen.rules().starter == "any", "STARTER steps to ANY")
  ok(go(screen, "gleaming_runs.species"), "the POKeMON row shows under ANY")
  ok(screen.rules().species == list[1], "it starts on the list's first (%s)", tostring(screen.rules().species))
  U.tap(game, "right") U.wait(4)
  ok(screen.rules().species == list[2], "right steps to the next (%s)", tostring(screen.rules().species))
  U.tap(game, "a") U.wait(20)
  local page = game.stack:top()
  if not ok(page and page.screenId == "GleamingRunsStarters", "A opens the list") then return finish() end
  ok(#page:visible() == #list + 1, "one row per Pokemon and BACK (%d)", #page:visible())
  U.tap(game, "b") U.wait(10)
  ok(game.stack:top() == screen and screen.rules().species == list[2], "B goes back without a change")
  U.tap(game, "a") U.wait(20)
  page = game.stack:top()
  go(page, "gleaming_runs.pick." .. pick)
  shot("list")
  U.tap(game, "a") U.wait(10)
  ok(game.stack:top() == screen and screen.rules().species == pick, "A picks %s (%s)", pick,
    tostring(screen.rules().species))
  shot("rules")
  go(screen, "cancel") U.tap(game, "a") U.wait(10)
  local r = runs.rules()
  ok(r and r.starter == "any" and r.species == pick, "the new save keeps ANY %s", pick)
  ok(runs.on("anyStarter"), "on(\"anyStarter\")")

  -- Through Oak's speech into the overworld.
  local reached = false
  for _ = 1, 2000 do
    U.tap(game, "a")
    U.wait(2)
    if game.world and game.stack:top() == game.overworld then reached = true break end
  end
  if not ok(reached, "the game starts") then return finish() end
  U.wait(30)

  -- Elm's lab: his introduction, then the ball.
  local world = game.world
  local events = world.events
  world:warpToMapId("ELMS_LAB", 4, 11, "up")
  U.wait(30)
  for _ = 1, 600 do
    U.tap(game, "a")
    U.wait(6)
    if (world.mapScenes.ELMS_LAB or 0) == 1 and not world:scriptRunning() then break end
  end
  U.wait(20)
  ok((world.mapScenes.ELMS_LAB or 0) == 1, "Elm asks to choose a Pokemon")
  -- In front of the ball (Gold and Silver leave Elm standing in the way after
  -- his introduction, so the player is put there; the scene stays).
  local row = 4
  world:warpToMapId("ELMS_LAB", ball.x, row, "up")
  U.wait(40)
  U.tap(game, "up")
  U.wait(10)
  ok(world.player.cellX == ball.x and world.player.cellY == row, "in front of the %s ball (%d,%d)", ball.species,
    world.player.cellX, world.player.cellY)
  local FlagIds = require("src.core.gen2.FlagIds")
  local ids = FlagIds.events(data.gen2Constants)
  local taken = Starter.taken(data.pokemon, pick)
  local event = ids["EVENT_GOT_" .. taken .. "_FROM_ELM"]
  local sawPic = false
  for _ = 1, 160 do
    U.tap(game, "a")
    U.wait(8)
    if not sawPic and world.pokePic then
      sawPic = true
      shot("ball")
    end
    if events:get(event) then break end
  end
  ok(sawPic, "the ball shows a picture")
  ok(events:get(event), "the story marks %s taken (the rival takes %s)", taken, Starter.rival(data.pokemon, pick))
  for _, other in ipairs(Starter.CLASSIC) do
    if other ~= taken then
      ok(not events:get(ids["EVENT_GOT_" .. other .. "_FROM_ELM"]), "and not %s", other)
    end
  end
  for _ = 1, 300 do
    U.tap(game, "b")
    U.wait(6)
    if not world:scriptRunning() and #(game.save.party or {}) > 0 then break end
  end
  local mon = game.save.party and game.save.party[1]
  ok(mon and mon.species == pick, "the player's Pokemon is %s (%s)", pick, tostring(mon and mon.species))
  ok(mon and mon.level == 5, "at level 5 (%s)", tostring(mon and mon.level))
  ok(mon and mon.item ~= nil and mon.item ~= 0 and mon.item ~= "NO_ITEM", "holding the ROM's Berry (%s)",
    tostring(mon and mon.item))
  shot("got")

  -- Another save without the rule: the ROM's three again.
  local Save = require("src.core.gen2.Save")
  game.save = Save.newGame({ data = data })
  game:adoptSave(game.save)
  world:warpToMapId("NEW_BARK_TOWN", 6, 4, "up")
  U.wait(30)
  local lab = runs.Lab.collect(data)
  local back = lab and lab.balls.CYNDAQUIL
  local giveRow
  for _, h in ipairs(back and back.holders or {}) do
    if h.row.op == "givepoke" then giveRow = h.row end
  end
  ok(giveRow and giveRow.species == data.pokemon.CYNDAQUIL.index, "without the rule the ball gives Cyndaquil again")
  ok(back and back.event and back.event.row.event == back.event.value, "and marks Cyndaquil taken")
  finish()
end
