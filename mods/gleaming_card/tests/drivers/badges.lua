-- Gleaming Card PR 2 in the real game: the Badges card.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_card" \
--     tools/driver.sh mods/gleaming_card/tests/drivers/badges.lua
--
-- Checks: A on the licence's Badges opens the Badges card; Johto's row
-- alone before a Kanto badge, both rows after; the cursor moves and wraps;
-- the footer shows the leader of the badge under it (a badge not won shows
-- "???" and the town); B goes back to the licence.  Shots in SHOT_DIR
-- (badges-<n>-<what>.png), every badge under the cursor with all sixteen.
local U = require("tests.drivers.util")
local Screens = require("src.ui.Screens")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[badges] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[badges] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local exports = game.mods.exports.gleaming_card
  if not ok(exports ~= nil and exports.installed(), "the mod is in place") then return finish() end
  local save = game.save
  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(60)
  local player = save.player
  player.name = "GOLD"
  player.badges = { ZEPHYR = true, HIVE = true, PLAIN = true, FOG = true, STORM = true }
  player.kantoBadges = {}

  local card
  card = Screens.push(game, "Gen2TrainerCard", {
    onClose = function() if game.stack:top() == card then game.stack:pop() end end })
  U.wait(20)
  U.tap(game, "a")
  U.wait(20)
  local last = exports.last()
  ok(card.screen == "badges" and last.view.screen == "badges", "A on Badges opens the Badges card")
  ok(#last.view.badges.rows == 1, "before Kanto: Johto's row alone")
  U.still(game, out .. "/badges-1-johto.png")

  -- A badge not won: "???" and the town.
  U.tap(game, "left")
  U.wait(20)
  last = exports.last()
  ok(card.cursor.col == 8, "left from the first wraps to the last")
  local unknown = false
  for _, d in ipairs(last.list) do if d.call == "text" and d.text == "???" then unknown = true end end
  ok(unknown, "a badge not won: ??? in the footer")
  U.still(game, out .. "/badges-2-not-won.png")

  -- All sixteen.
  for _, k in ipairs({ "MINERAL", "GLACIER", "RISING" }) do player.badges[k] = true end
  for _, k in ipairs({ "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }) do
    player.kantoBadges[k] = true
  end
  U.wait(20)
  ok(#exports.last().view.badges.rows == 2, "a Kanto badge: both rows")
  U.tap(game, "right")
  U.wait(20)
  for col = 1, 8 do
    card.cursor = { row = 1, col = col }
    U.wait(20)
    U.still(game, ("%s/badges-j%d.png"):format(out, col))
  end
  U.tap(game, "down")
  U.wait(20)
  ok(card.cursor.row == 2, "down: Kanto's row")
  for col = 1, 8 do
    card.cursor = { row = 2, col = col }
    U.wait(20)
    U.still(game, ("%s/badges-k%d.png"):format(out, col))
  end
  U.tap(game, "down")
  U.wait(20)
  ok(card.cursor.row == 1, "down from Kanto wraps to Johto")
  U.tap(game, "b")
  U.wait(20)
  ok(card.screen == "hub", "B: back on the licence")
  U.tap(game, "b")
  U.wait(20)
  ok(game.stack:top() ~= card, "B closes the card")
  finish()
end
