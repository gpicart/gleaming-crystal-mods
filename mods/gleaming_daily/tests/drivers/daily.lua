-- Gleaming Daily PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_daily/tests/drivers/daily.lua
--
-- Checks: the mod loaded; its eight rows are in the OPTIONS, all ON;
-- "today" is gleaming_clock's day when that mod is installed, else the
-- computer's date; the trainer ID is the save's; a later day is heard once,
-- at the next map entered, and the day the mod saw is kept in its save data.
local U = require("tests.drivers.util")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[daily] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[daily] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_daily
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the exports and a save are there") then return finish() end

  local schema = loader.optionSchemas and loader.optionSchemas.gleaming_daily or {}
  ok(#schema == 8, "eight OPTIONS rows (%d)", #schema)
  for _, row in ipairs(exports.ROWS) do ok(exports.on(row.key), "%s is ON", row.label) end

  local clock = loader.exports.gleaming_clock
  local Today = exports.Today
  if clock and clock.day and clock.day() then
    ok(exports.today() == clock.day(), "today is gleaming_clock's day %d (%d)", clock.day(), exports.today())
  else
    ok(exports.today() == Today.pcDay(), "today is the computer's date %d (%d)", Today.pcDay(), exports.today())
  end
  ok(exports.trainerId() == (game.save.player and game.save.player.id),
    "the trainer ID is the save's (%s)", tostring(exports.trainerId()))
  local seen = loader.modSave and loader.modSave.gleaming_daily and loader.modSave.gleaming_daily.day
  ok(seen == exports.today(), "the day seen is kept in the save data (%s)", tostring(seen))

  -- A later day, as the clock would give it: pretend the mod saw yesterday,
  -- then walk into another map.
  local heard = 0
  exports.onNewDay(function() heard = heard + 1 end)
  loader.modSave.gleaming_daily.day = exports.today() - 1
  local world = game.world
  local before = world.map and (world.map.id or world.map.name)
  local warped = pcall(function()
    if before == "ROUTE_29" then world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
    else world:warpToMapId("ROUTE_29", 50, 8, "left") end
   end)
  U.wait(60)
  if warped and world.map and (world.map.id or world.map.name) ~= before then
    ok(heard == 1, "a later day is heard once at the next map (%d)", heard)
  else
    exports.check("driver")
    ok(heard == 1, "a later day is heard once (checked by hand: no warp, %d)", heard)
  end
  exports.check("driver")
  ok(heard == 1, "and not twice (%d)", heard)
  finish()
end
