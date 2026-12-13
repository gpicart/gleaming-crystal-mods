-- Gleaming Records PR 2 in the real game: the RECORDS page of Crystal's
-- trainer card.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_records" \
--     tools/driver.sh mods/gleaming_records/tests/drivers/card.lua
--
-- Checks: the card has one page more than Crystal's; RIGHT from the badge
-- page reaches RECORDS and RIGHT again goes back to the status page; the
-- page shows the six counters (the play time is page 1's); with another
-- mod's row added, DOWN scrolls one row.  Shots in SHOT_DIR (records-*.png).
local U = require("tests.drivers.util")
local TrainerCard = require("src.ui.gen2.TrainerCard")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[records-card] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[records-card] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local ex = loader and loader.exports and loader.exports.gleaming_records
  if not ok(ex ~= nil and game.save, "the mod loaded and a game is up") then return finish() end
  local C = ex.Counters
  local store = { get = function(_, k) return loader.modSave.gleaming_records
    and loader.modSave.gleaming_records[k] end,
    set = function(_, k, v)
      loader.modSave.gleaming_records = loader.modSave.gleaming_records or {}
      loader.modSave.gleaming_records[k] = v
    end }
  for key, n in pairs({ trainerWins = 214, wildKOs = 1873, caught = 156, hatched = 23, shiniesMet = 2,
    steps = 48210 }) do C.set(store, key, n) end

  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(120)
  local card = TrainerCard.new(game, { onClose = function() end })
  game.stack:push(card)
  U.wait(30)
  local crystal = (game.save.player and next(game.save.player.kantoBadges or {}) ~= nil) and 3 or 2
  ok(card:pages() == crystal + 1, "one page more than Crystal's (%d)", card:pages())
  card.page = crystal
  U.wait(20)
  U.tap(game, "right")
  U.wait(30)
  ok(card.page == crystal + 1, "RIGHT from the last badge page: RECORDS (page %d)", card.page)
  U.wait(60)
  ok(U.still(game, out .. "/records-page.png"), "shot records-page.png")
  U.tap(game, "right")
  U.wait(20)
  ok(card.page == 1, "RIGHT again: the status page (%d)", card.page)

  ex.register({ key = "alphas", label = "Alphas", after = "shiniesMet", value = function() return "5" end })
  card.page = crystal + 1
  U.wait(40)
  ok(U.still(game, out .. "/records-more.png"), "shot records-more.png (seven rows: the arrow)")
  U.tap(game, "down")
  U.wait(40)
  ok(card.recordsTop == 2, "DOWN scrolls one row (%s)", tostring(card.recordsTop))
  ok(U.still(game, out .. "/records-scrolled.png"), "shot records-scrolled.png")
  finish()
end
