-- Gleaming Menus in the real game: the new game's clock, Mom's weekday and
-- the boy-or-girl question (docs/dev/screens-rest-plan.md, PR 6).
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/newgame.lua
--   VERSION=gold GOLD_ROM=<Gold ROM> tools/driver.sh mods/gleaming_menus/tests/drivers/newgame.lua
--
-- The clock: the hour lit, up moves it, A asks Elm's yes / no (kept, as two
-- buttons; right moves to No, No goes back to the hour), the minutes, the
-- yes / no again, Elm's answer, and the time written.  Mom's weekday: the
-- card over the room, A asks, Yes writes it.  Boy or girl (Crystal only):
-- the two cards, down picks the girl.  NEW GAME CRYSTAL gives Crystal's
-- screens back.  Shots in SHOT_DIR (newgame-<n>-<name>.png).
local U = require("tests.drivers.util")
local Screens = require("src.ui.Screens")
local Clock = require("src.core.gen2.Clock")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local version = os.getenv("GLEAMING_DRIVER_VERSION") or "crystal"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[newgame] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[newgame] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(4)
    U.shot(game, ("%s/newgame-%d-%s.png"):format(out, n, name))
  end
  -- A press once the text has finished typing.
  local function press(screen, btn)
    for _ = 1, 200 do
      if not screen.fade and not (screen.typer and not screen.typer:done()) then break end
      U.wait(2)
    end
    U.wait(2)
    U.tap(game, btn)
    U.wait(4)
  end
  local function settle(screen)
    for _ = 1, 300 do
      if not screen.fade and not (screen.typer and not screen.typer:done()) then return end
      U.wait(2)
    end
  end

  U.wait(60)
  local loader = game.mods
  local menus = loader.exports.gleaming_menus
  if not ok(menus and menus.newGameOn and menus.newGameOn() == true, "NEW GAME is GLEAMING by default") then
    return finish()
  end
  local save = game.save
  game.world:warpToMapId(version == "crystal" and "PLAYERS_HOUSE_1F" or "PLAYERS_HOUSE_1F", 5, 4, "down")
  U.wait(120)
  local overworld = game.stack:top()

  -- The clock.
  local setHour, setMinute
  Screens.push(game, "Gen2InitClock", { save = save, fades = true,
    onDone = function(h, m) setHour, setMinute = h, m game.stack:pop() end })
  local clock = game.stack:top()
  settle(clock)
  local drawn = menus.newGameDrawn().clock
  U.wait(6)
  ok(menus.newGameDrawn().clock > drawn, "the clock drawn as a card")
  shot("woke-up")
  while clock.phase == "intro" do press(clock, "a") end
  ok(clock.phase == "hour", "the hour is set first (%s)", tostring(clock.phase))
  settle(clock)
  U.tap(game, "up") U.wait(4)
  U.tap(game, "up") U.wait(4)
  ok(clock.hour == 12, "up twice: 12 (%s)", tostring(clock.hour))
  shot("hour")
  press(clock, "a")
  ok(clock.phase == "confirm-hour", "A: Elm asks about the hour (%s)", tostring(clock.phase))
  settle(clock)
  shot("hour-yes-no")
  U.tap(game, "right") U.wait(4)
  ok(clock.yesNo == 2, "right: No")
  shot("hour-no")
  U.tap(game, "a") U.wait(4)
  ok(clock.phase == "hour", "No: back to the hour (%s)", tostring(clock.phase))
  press(clock, "a")
  settle(clock)
  press(clock, "a")
  ok(clock.phase == "minute", "Yes: the minutes (%s)", tostring(clock.phase))
  settle(clock)
  for _ = 1, 5 do U.tap(game, "down") U.wait(3) end
  ok(clock.minute == 55, "down five times: 55 (%s)", tostring(clock.minute))
  shot("minutes")
  press(clock, "a")
  settle(clock)
  shot("minutes-yes-no")
  press(clock, "a")
  ok(clock.phase == "response", "Yes: Elm answers (%s)", tostring(clock.phase))
  settle(clock)
  shot("response")
  for _ = 1, 10 do
    if setHour then break end
    press(clock, "a")
    U.wait(40)
  end
  ok(setHour == 12 and setMinute == 55, "the time written: %s:%s", tostring(setHour), tostring(setMinute))
  U.wait(20)
  ok(game.stack:top() == overworld, "back on the map")

  -- Mom's weekday.
  local setDay
  Screens.push(game, "Gen2InitClock", { mode = "day", save = save,
    onDone = function(d) setDay = d game.stack:pop() end })
  local wheel = game.stack:top()
  settle(wheel)
  drawn = menus.newGameDrawn().day
  U.tap(game, "up") U.wait(4)
  U.tap(game, "up") U.wait(4)
  shot("weekday")
  ok(menus.newGameDrawn().day > drawn, "the weekday drawn as a card")
  press(wheel, "a")
  settle(wheel)
  shot("weekday-yes-no")
  press(wheel, "a")
  ok(setDay == 2, "Tuesday written (%s)", tostring(setDay))
  U.wait(10)

  -- Boy or girl: Crystal's only.
  if version == "crystal" then
    local gender = save.player.gender
    local chosen
    Screens.push(game, "Gen2GenderSelect", { save = save,
      onDone = function(g) chosen = g game.stack:pop() end })
    local pick = game.stack:top()
    for _ = 1, 200 do
      if pick:menuOpen() then break end
      U.wait(2)
    end
    drawn = menus.newGameDrawn().gender
    U.wait(6)
    ok(menus.newGameDrawn().gender > drawn, "boy or girl drawn as two cards")
    shot("boy")
    U.tap(game, "down") U.wait(6)
    ok(pick.cursor == 2, "down: the girl")
    shot("girl")
    -- NEW GAME CRYSTAL: Crystal's screen, at once.
    loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
    loader.modOptions.gleaming_menus.newGame = "crystal"
    drawn = menus.newGameDrawn().gender
    U.wait(6)
    ok(menus.newGameDrawn().gender == drawn, "NEW GAME CRYSTAL: Crystal's question")
    shot("girl-crystal")
    loader.modOptions.gleaming_menus.newGame = "gleaming"
    U.tap(game, "a")
    for _ = 1, 60 do
      if chosen then break end
      U.wait(2)
    end
    ok(chosen == "female", "the girl chosen (%s)", tostring(chosen))
    save.player.gender = gender
  end

  -- NEW GAME CRYSTAL on the clock too.
  loader.modOptions.gleaming_menus = loader.modOptions.gleaming_menus or {}
  loader.modOptions.gleaming_menus.newGame = "crystal"
  Screens.push(game, "Gen2InitClock", { save = save, onDone = function() game.stack:pop() end })
  local plain = game.stack:top()
  settle(plain)
  drawn = menus.newGameDrawn().clock
  U.wait(6)
  ok(menus.newGameDrawn().clock == drawn, "NEW GAME CRYSTAL: Crystal's clock")
  shot("clock-crystal")
  loader.modOptions.gleaming_menus.newGame = "gleaming"
  game.stack:pop()
  Clock.setTime(save, 10, 0)
  finish()
end
