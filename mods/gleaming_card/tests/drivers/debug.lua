-- Gleaming Card PR 4 in the real game: the debug menu's Card tab, with
-- gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_debug gleaming_ui gleaming_card" \
--     tools/driver.sh mods/gleaming_card/tests/drivers/debug.lua
--
-- Checks: the Card tab is on the Mods page with its four rows; Rank turns
-- the licence's stars (0 to 4, then the save's again); All badges puts the
-- sixteen into the save; Sample cards gives Records and Stats sample rows
-- without Gleaming Records; Open card opens the card.  Shots in SHOT_DIR
-- (card-debug-<n>-<what>.png).
local U = require("tests.drivers.util")

return function(game)
  -- Gleaming Debug is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[card-debug] SKIP Gleaming Debug is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[card-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[card-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local exports = game.mods.exports.gleaming_card
  local debug = game.mods.exports.gleaming_debug
  if not ok(exports and debug and debug.Debug, "the card and the debug menu are there") then return finish() end
  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(60)
  local page = debug.Debug.pages and debug.Debug.pages.gleaming_card
  if not ok(page ~= nil, "the Card tab is on the Mods page") then return finish() end
  local rows = type(page.rows) == "function" and page.rows({ game = game }) or page.rows
  local by = {}
  for _, r in ipairs(rows) do by[r.label] = r end
  ok(by["Rank"] and by["All badges"] and by["Sample cards"] and by["Open card"], "its four rows")
  local said
  local ctx = { game = game, say = function(t) said = t end, touch = function() end }

  by["Open card"].action(ctx)
  U.wait(20)
  local card = game.stack:top()
  ok(card and card.screenId == "GleamingCard", "Open card: the card")
  by["Rank"].action(ctx)
  U.wait(20)
  ok(exports.last().view.rank.hof == false, "Rank: no star")
  for n = 1, 4 do
    by["Rank"].action(ctx)
    U.wait(20)
    local r = exports.last().view.rank
    local count = 0
    for _, v in pairs(r) do if v then count = count + 1 end end
    ok(count == n, "Rank: %d star(s) (%s)", n, tostring(said))
    U.still(game, ("%s/card-debug-1-rank%d.png"):format(out, n))
  end
  by["Rank"].action(ctx)
  by["All badges"].action(ctx)
  U.wait(20)
  ok(exports.last().view.badges.won == 16, "All badges: sixteen")
  by["Sample cards"].action(ctx)
  U.wait(20)
  local view = exports.last().view
  ok(#view.buttons == 3 and #view.records.list == 20, "Sample cards: Records and Stats with samples")
  U.still(game, out .. "/card-debug-2-samples.png")
  card.screen, card.scroll = "stats", 0
  U.wait(20)
  U.still(game, out .. "/card-debug-3-stats.png")
  by["Sample cards"].action(ctx)
  U.tap(game, "b")
  U.wait(20)
  U.tap(game, "b")
  U.wait(20)
  finish()
end
