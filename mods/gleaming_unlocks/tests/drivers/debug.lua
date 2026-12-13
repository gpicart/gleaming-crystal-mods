-- Gleaming Unlocks PR 3 in the real game: the debug menu's Unlocks tab,
-- with gleaming_debug installed beside the mod.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_debug gleaming_ui gleaming_menus gleaming_unlocks" \
--     tools/driver.sh mods/gleaming_unlocks/tests/drivers/debug.lua
--
-- Checks: the Unlocks tab is on the Mods page with its rows; All keys puts
-- the eight in the bag, No keys takes them out and a past giver's grant
-- does not hand them back on the next map; one key's row turns it; Every
-- TM empties the radar's list, No TMs fills it; TM Radar opens it.  Shots
-- unlocks-debug-<n>.png in SHOT_DIR.
local U = require("tests.drivers.util")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[unlocks-debug] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    local verdict = fails == 0 and "PASS all claims" or (fails .. " claims failed")
    print("[unlocks-debug] " .. verdict .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local ex = game.mods.exports.gleaming_unlocks
  local debug = game.mods.exports.gleaming_debug
  if not ok(ex and debug and debug.Debug, "the mod and the debug menu are there") then return finish() end
  game.world:warpToMapId("NEW_BARK_TOWN", 6, 4, "down")
  U.wait(60)
  local page = debug.Debug.pages and debug.Debug.pages.gleaming_unlocks
  if not ok(page ~= nil, "the Unlocks tab is on the Mods page") then return finish() end
  local rows = type(page.rows) == "function" and page.rows({ game = game }) or page.rows
  local by = {}
  for _, r in ipairs(rows) do by[r.label] = r end
  ok(by["All keys"] and by["No keys"] and by["Every TM"] and by["No TMs"] and by["TM Radar"], "its rows")
  local said
  local ctx = { game = game, say = function(t) said = t end, touch = function() end }
  local save = game.save
  local function keys()
    local n = 0
    for _, row in ipairs(ex.ITEMS) do if ex.owned(row.id, save) then n = n + 1 end end
    return n
  end

  by["All keys"].action(ctx)
  ok(keys() == #ex.ITEMS, "All keys: %d in the bag (%s)", keys(), tostring(said))
  -- A save past Bugsy: the grant would hand the TM RADAR back.
  local ids = require("src.core.gen2.FlagIds").events(game.data.gen2Constants)
  game.world.events:set(ids.EVENT_GOT_TM49_FURY_CUTTER, true)
  by["No keys"].action(ctx)
  ok(keys() == 0, "No keys: none")
  game.world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(120)
  ok(not ex.owned("TM_RADAR", save), "the grant keeps the taken key out")
  local radar = by[ex.BY_ID.TM_RADAR.name]
  radar.action(ctx)
  ok(ex.owned("TM_RADAR", save), "its row puts it back (%s)", tostring(said))

  by["Every TM"].action(ctx)
  by["TM Radar"].action(ctx)
  U.wait(30)
  U.still(game, out .. "/unlocks-debug-1-all.png")
  local last = ex.radarLast()
  ok(last and #last.rows == 0, "Every TM: the radar's list is empty")
  U.tap(game, "b") U.wait(20)
  by["No TMs"].action(ctx)
  by["TM Radar"].action(ctx)
  U.wait(30)
  U.still(game, out .. "/unlocks-debug-2-none.png")
  last = ex.radarLast()
  ok(last and #last.rows >= 50, "No TMs: every TM on the list (%d)", last and #last.rows or 0)
  U.tap(game, "b") U.wait(20)
  finish()
end
