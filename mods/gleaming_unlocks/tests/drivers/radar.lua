-- Gleaming Unlocks PR 2 in the real game: the TM Radar.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_ui gleaming_menus gleaming_unlocks" \
--     tools/driver.sh mods/gleaming_unlocks/tests/drivers/radar.lua
--
-- Checks: the sources read off Crystal's data (Bugsy's TM49 a leader's,
-- TM08 a gift on Route 36, the Goldenrod store's punches with a price);
-- no NEED row without the key; with it, START in the TM/HM pocket offers
-- NEED, which opens the list of the TMs the bag lacks (held ones left out,
-- Kanto told as "In Kanto" before the Hall of Fame); A shows every place;
-- B goes back; USE on the key in the KEY pocket opens it too.  Shots
-- radar-NN.png in SHOT_DIR.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[radar] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[radar] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local ex = game.mods.exports.gleaming_unlocks
  if not ok(ex ~= nil and ex.openRadar ~= nil, "the radar is exported") then return finish() end
  local data, world, save = game.data, game.world, game.save
  local PackMenu = require("src.ui.gen2.PackMenu")

  -- Sources.
  local Sources = require("mods.gleaming_unlocks.src.Sources")
  local all = Sources.build(data)
  local function has(id, kind, map)
    for _, s in ipairs(all[id] or {}) do
      if s.kind == kind and (map == nil or s.map == map) then return s end
    end
    return nil
  end
  ok(has("TM_FURY_CUTTER", "Leader", "AZALEA_GYM") ~= nil, "TM49 is Bugsy's")
  ok(has("TM_ROCK_SMASH", "Gift") ~= nil, "TM08 is a gift")
  local punch = has("TM_FIRE_PUNCH", "Shop")
  ok(punch ~= nil and tonumber(punch.price) == 3000, "TM48 is sold for 3000 (%s)",
    punch and tostring(punch.price) or "none")
  ok(all.TM_PSYCH_UP == nil, "TM09 has no place in Crystal, Gold or Silver")
  -- Victory Road is the road to the League, Pallet Town is Kanto: the
  -- landmark ranges differ between Crystal and Gold/Silver.
  local bounds = Sources.bounds(data.gen2Maps)
  ok(Sources.region(data.gen2Maps.VICTORY_ROAD.landmark, bounds) == "johto"
    and Sources.region(data.gen2Maps.PALLET_TOWN.landmark, bounds) == "kanto"
    and Sources.region(data.gen2Maps.ROUTE_22.landmark, bounds) == "kanto",
    "Victory Road is the road, Pallet Town and Route 22 Kanto (%d-%d)", bounds.kanto.first, bounds.kanto.last)
  local quake = has("TM_EARTHQUAKE", "Ball", "VICTORY_ROAD")
  ok(quake ~= nil and quake.region == "johto", "TM26's Victory Road ball is not hidden as Kanto")
  ok(all.HM_CUT == nil, "HMs are left out")

  local m = Mon.new(data, "QUILAVA", 20)
  Mon.stampOT(save, m)
  save.party = { m }
  save.inventory = save.inventory or {}
  for _, id in ipairs({ "TM_DYNAMICPUNCH", "TM_HEADBUTT", "TM_CURSE", "TM_ROAR", "TM_ROCK_SMASH" }) do
    save.inventory[id] = 1
  end
  save.inventory.TM_RADAR = nil
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)

  local function openPack(pocket)
    U.tap(game, "start") U.wait(30)
    local start = game.stack:top()
    for i, item in ipairs(start.items or {}) do if item.value == "pack" then start.list.index = i end end
    U.tap(game, "a") U.wait(60)
    local pack = game.stack:top()
    for i, p in ipairs(pack.pockets or PackMenu.POCKETS) do if p.id == pocket then pack.pocketIndex = i end end
    pack:restoreCursor() pack:rebuild() U.wait(20)
    return pack
  end
  local function closeAll()
    for _ = 1, 6 do U.tap(game, "b") U.wait(15) end
    U.wait(30)
  end

  -- Without the key.
  local pack = openPack("TM_HM")
  U.tap(game, "start") U.wait(20)
  local rows = pack.submenu and table.concat(pack.submenu.rows, ",") or ""
  ok(not rows:find("NEED"), "no NEED without the key (%s)", rows)
  closeAll()

  -- With it.
  save.inventory.TM_RADAR = 1
  pack = openPack("TM_HM")
  U.tap(game, "start") U.wait(20)
  rows = pack.submenu and table.concat(pack.submenu.rows, ",") or ""
  ok(rows:find("NEED") ~= nil, "NEED with the key (%s)", rows)
  for i, r in ipairs(pack.submenu and pack.submenu.rows or {}) do if r == "NEED" then pack.submenu.index = i end end
  U.wait(5)
  U.still(game, out .. "/radar-01-start.png")
  U.tap(game, "a") U.wait(40)
  U.still(game, out .. "/radar-02-list.png")
  local last = ex.radarLast()
  ok(last ~= nil and (ex.radarDrawn() or 0) > 0, "the radar is drawn")
  local by = {}
  for _, r in ipairs(last and last.rows or {}) do by[r.id] = r end
  ok(by.TM_ROCK_SMASH == nil and by.TM_CURSE == nil, "held TMs are left out")
  local function line(id) return by[id] and by[id].line or "none" end
  ok(line("TM_FURY_CUTTER") == "Azalea Town - Leader", "TM49 row (%s)", line("TM_FURY_CUTTER"))
  ok(line("TM_TOXIC") == "In Kanto - Leader", "Kanto is hidden (%s)", line("TM_TOXIC"))
  ok(by.TM_PSYCH_UP ~= nil and by.TM_PSYCH_UP.line == "Nowhere known", "TM09 nowhere known")
  for _ = 1, 4 do U.tap(game, "down") U.wait(6) end
  U.tap(game, "a") U.wait(20)
  U.still(game, out .. "/radar-03-box.png")
  last = ex.radarLast()
  ok(last and last.box == true, "A opens the box")
  U.tap(game, "b") U.wait(10)
  U.tap(game, "b") U.wait(20)
  ok(game.stack:top() == pack, "B goes back to the pack")
  closeAll()

  -- USE on the key.
  pack = openPack("KEY_ITEM")
  local radarAt
  for i, r in ipairs(pack.rows or {}) do if r.id == "TM_RADAR" then radarAt = i end end
  if ok(radarAt ~= nil, "the key is in the KEY pocket") then
    pack.index = radarAt
    local before = ex.radarDrawn()
    PackMenu.useFieldRow(game, nil, "TM_RADAR", nil, pack)
    U.wait(30)
    U.still(game, out .. "/radar-04-use.png")
    ok(ex.radarDrawn() > before, "USE opens the radar")
  end
  closeAll()
  finish()
end
