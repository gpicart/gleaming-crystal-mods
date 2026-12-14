-- Gleaming Card with Gleaming Frontier: the licence's Battle Points line.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_frontier gleaming_card" \
--     tools/driver.sh mods/gleaming_card/tests/drivers/bp.lua
--
-- Checks: with Gleaming Frontier the licence has four lines, Battle Points
-- second, the count read as the card draws; every line inside the licence.
local U = require("tests.drivers.util")
local Screens = require("src.ui.Screens")

return function(game)
  -- Gleaming Frontier is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[cardbp] SKIP Gleaming Frontier is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[cardbp] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[cardbp] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local card = loader.exports.gleaming_card
  local frontier = loader.exports.gleaming_frontier
  if not ok(card ~= nil and frontier ~= nil and game.save ~= nil, "both mods and a save") then return finish() end
  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(60)
  local save, player = game.save, game.save.player
  player.name, player.id, player.money = "GOLD", 31337, 48350
  save.playTime = save.playTime or {}
  save.playTime.hours, save.playTime.minutes = 31, 7
  frontier.set(1234)

  local screen
  screen = Screens.push(game, "Gen2TrainerCard", {
    onClose = function() if game.stack:top() == screen then game.stack:pop() end end })
  U.wait(30)
  local last = card.last()
  local view = last and last.view or {}
  ok(view.bp == 1234, "the view has the points (%s)", tostring(view.bp))
  local CV = card.CardView
  local lines = CV.lines(view)
  ok(#lines == 4 and lines[2][1] == "Battle Points" and lines[2][2] == "1,234", "Battle Points second: %s",
    lines[2] and lines[2][2] or "?")
  local lowest = 0
  for _, d in ipairs(last.list or {}) do
    if d.small and d.y and d.y > lowest and d.y < CV.LICENCE_END then lowest = d.y end
  end
  ok(lowest + 7 <= CV.LICENCE_END, "the last line ends inside the licence (y %d)", lowest)
  U.still(game, out .. "/card-bp.png")
  frontier.set(56)
  U.wait(30)
  ok(card.last().view.bp == 56, "a change shows at once")
  finish()
end
