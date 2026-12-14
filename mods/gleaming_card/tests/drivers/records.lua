-- Gleaming Card PR 3 in the real game, with Gleaming Records installed:
-- the Records and Stats cards over its exports.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS="gleaming_ui gleaming_records gleaming_card" \
--     tools/driver.sh mods/gleaming_card/tests/drivers/records.lua
--
-- Checks: the licence has three buttons; the Records button counts the
-- marks met; A on Records opens its card with every mark, a check on the
-- ones met; A on Stats opens the counters (a tier on those that have one)
-- and COMPLETION's parts; down scrolls when there is more; B goes back;
-- COMPLETION at 100% gives the fourth star.  Shots in SHOT_DIR
-- (records-<n>-<what>.png).
local U = require("tests.drivers.util")
local Screens = require("src.ui.Screens")

return function(game)
  -- Gleaming Records is for Crystal only: on Gold and Silver there is nothing to
  -- check (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  if (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") ~= "crystal" then
    print("[records] SKIP Gleaming Records is for Crystal only")
    love.event.quit(0)
    return
  end
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[records] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[records] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local exports = game.mods.exports.gleaming_card
  local records = game.mods.exports.gleaming_records
  if not ok(exports ~= nil and exports.installed(), "the card is in place") then return finish() end
  if not ok(records ~= nil and records.marks ~= nil, "Gleaming Records is there") then return finish() end
  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(60)
  local save = game.save
  save.player.name = "GOLD"
  save.player.badges = { ZEPHYR = true, HIVE = true, PLAIN = true }
  save.pokedex = save.pokedex or {}
  save.pokedex.caught = {}
  for i = 1, 120 do save.pokedex.caught[i] = true end
  -- A few counters, through the records' own store.
  local C = records.Counters
  local mods = game.mods
  if C and C.set and mods.modSave and mods.modSave.gleaming_records then
    pcall(C.set, mods.modSave.gleaming_records, "trainerWins", 87)
  end

  local card
  card = Screens.push(game, "Gen2TrainerCard", {
    onClose = function() if game.stack:top() == card then game.stack:pop() end end })
  U.wait(20)
  local view = exports.last().view
  ok(#view.buttons == 3, "three buttons (%s)", table.concat(view.buttons, ","))
  ok(view.records and view.records.all == #records.marks(), "Records counts every mark (%d)",
    view.records and view.records.all or -1)
  ok(view.stats and view.stats.total == records.completion().total, "Stats shows COMPLETION's total (%s%%)",
    tostring(view.stats and view.stats.total))
  U.still(game, out .. "/records-1-licence.png")

  U.tap(game, "right")
  U.wait(20)
  ok(card.pick == "records", "right: Records")
  U.tap(game, "a")
  U.wait(20)
  ok(card.screen == "records", "A opens the Records card")
  U.still(game, out .. "/records-2-records.png")
  U.tap(game, "b")
  U.wait(20)
  U.tap(game, "right")
  U.wait(20)
  U.tap(game, "a")
  U.wait(20)
  ok(card.screen == "stats", "A on Stats opens the Stats card")
  local list = exports.last().list
  local labels = {}
  for _, d in ipairs(list) do if d.small then labels[#labels + 1] = d.small end end
  ok(table.concat(labels, "|"):find("Trainers", 1, true) ~= nil, "the counters")
  ok(table.concat(labels, "|"):find("Completion", 1, true) ~= nil, "COMPLETION's side")
  U.still(game, out .. "/records-3-stats.png")
  U.tap(game, "down")
  U.wait(20)
  U.still(game, out .. "/records-4-stats-down.png")
  U.tap(game, "b")
  U.wait(20)
  ok(card.screen == "hub", "B: the licence")

  -- The fourth star: COMPLETION at 100%, the export answering so.
  local real = records.completion
  records.completion = function() local c = real(); c.total = 100; return c end
  U.wait(20)
  ok(exports.last().view.rank.completion == true, "COMPLETION at 100%%: the fourth star")
  U.still(game, out .. "/records-5-star.png")
  records.completion = real
  U.tap(game, "b")
  U.wait(20)
  finish()
end
