-- Gleaming Unlocks PR 1 in the real game: the gifts and the grant.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_unlocks \
--     tools/driver.sh mods/gleaming_unlocks/tests/drivers/gifts.lua
--
-- Checks: the eight gifts are placed in Crystal's scripts; Bugsy, beaten,
-- gives TM49 and then the TM RADAR with its lines (shots gifts-NN.png in
-- SHOT_DIR); a save past Whitney's TM gets the STAT SCOPE on the next map;
-- INFO ALL opens what the bag does not hold.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[unlocks] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[unlocks] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(30)
  local loader = game.mods
  local ex = loader.exports.gleaming_unlocks
  if not ok(ex ~= nil and ex.installed(), "the mod is in place") then return finish() end
  local data, world, save = game.data, game.world, game.save
  for _, row in ipairs(ex.ITEMS) do
    ok((ex.placed()[row.id] or 0) > 0, "%s's gift is placed (%d)", row.id, ex.placed()[row.id] or 0)
    ok(data.items[row.id] and data.items[row.id].pocket == "KEY_ITEM", "%s is a key item", row.id)
  end
  local ids = require("src.core.gen2.FlagIds").events(data.gen2Constants)
  local m = Mon.new(data, "QUILAVA", 20)
  Mon.stampOT(save, m)
  save.party = { m }
  save.inventory = save.inventory or {}

  -- Bugsy, beaten: TM49, then the TM RADAR.
  world.events:set(ids.EVENT_BEAT_BUGSY, true)
  local bugsy = data.gen2Maps.AZALEA_GYM.objects[1]
  world:warpToMapId("AZALEA_GYM", bugsy.x, bugsy.y + 1, "up")
  U.wait(150)
  ok(not ex.owned("TM_RADAR"), "no TM RADAR before the talk")
  U.tap(game, "a")
  for i = 1, 200 do
    U.wait(30)
    if i % 4 == 0 then U.still(game, ("%s/gifts-%03d.png"):format(out, i)) end
    if not world:scriptRunning() and i > 2 then break end
    U.tap(game, "a")
  end
  ok((save.inventory.TM_FURY_CUTTER or 0) > 0, "TM49 given")
  ok(ex.owned("TM_RADAR"), "then the TM RADAR")
  ok(ex.has("TM_RADAR") and not ex.has("STAT_SCOPE"), "the TM RADAR opens its screen, the STAT SCOPE's is shut")

  -- The grant: Whitney's TM already got, the STAT SCOPE comes on the next map.
  world.events:set(ids.EVENT_GOT_TM45_ATTRACT, true)
  world:warpToMapId("AZALEA_TOWN", 10, 10, "down")
  U.wait(150)
  ok(ex.owned("STAT_SCOPE"), "the STAT SCOPE granted on entering a map")
  ok(not ex.owned("EVO_CHIP"), "nothing owed: no EVO CHIP")

  -- INFO ALL.
  loader.modOptions.gleaming_unlocks = loader.modOptions.gleaming_unlocks or {}
  loader.modOptions.gleaming_unlocks.info = "all"
  ok(ex.has("EVO_CHIP") and not ex.owned("EVO_CHIP"), "INFO ALL opens what the bag does not hold")
  loader.modOptions.gleaming_unlocks.info = "story"
  finish()
end
