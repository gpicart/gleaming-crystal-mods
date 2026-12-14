-- Gleaming DexNav PR 2 in the real game: Crystal from the player's own ROM,
-- gleaming_ui and gleaming_dexnav loaded by gen1recomp's loader (and
-- gleaming_menus, when installed for the run, for the phone).
--
--   DRIVER_MODS="gleaming_ui gleaming_dexnav" \
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_dexnav/tests/drivers/area.lua
--   DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_menus" ... (the phone)
--
-- Checks: no DEXNAV row before the Pokedex; START has DEXNAV right after
-- POKeDEX once it is there; A on it opens the area screen over START, which
-- draws; the arrows move; SELECT shows the next time of day; B goes back to
-- START.  Route 32 (water, the bag's rods, scrolling), Union Cave (a
-- cave), Ilex Forest (nine tree species on two lines) and a house (no wild
-- Pokemon) drawn.  Shots in SHOT_DIR (dexnav-<n>-<name>.png).
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[dexnav] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[dexnav] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end
  local n = 0
  local function shot(name)
    n = n + 1
    U.wait(20)
    U.shot(game, ("%s/dexnav-%d-%s.png"):format(out, n, name))
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_dexnav
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local ex = loader.exports.gleaming_dexnav
  local world, data, save = game.world, game.data, game.save
  if not ok(ex and ex.open and world and world.map and data, "the Crystal world booted") then return finish() end
  local phone = loader.exports.gleaming_menus and loader.exports.gleaming_menus.phoneOn
    and loader.exports.gleaming_menus.phoneOn()

  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18), mk("PIDGEOTTO", 17) }
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[EngineFlags.id("ENGINE_POKEGEAR")] = true
  save.engineFlags[EngineFlags.id("ENGINE_POKEDEX")] = nil
  save.pokedexReceived = nil
  save.pokedex = { seen = { PIDGEY = true, SENTRET = true, RATTATA = true, HOOTHOOT = true, SPINARAK = true,
    TENTACOOL = true, MAGIKARP = true, ZUBAT = true, GEODUDE = true, CATERPIE = true },
    caught = { PIDGEY = true, SENTRET = true, HOOTHOOT = true, MAGIKARP = true, GEODUDE = true } }
  save.inventory = save.inventory or {}
  save.inventory.OLD_ROD, save.inventory.GOOD_ROD = 1, 1
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local overworld = game.stack:top()

  local function openStart()
    for _ = 1, 5 do
      U.tap(game, "start")
      U.wait(30)
      local top = game.stack:top()
      if top and top.screenId == "Gen2StartMenu" or (top and top.items and top.list) then return top end
    end
    return game.stack:top()
  end
  local function closeTo(screen)
    for _ = 1, 20 do
      if game.stack:top() == screen then return true end
      U.tap(game, "b")
      U.wait(15)
    end
    return game.stack:top() == screen
  end
  local function rowIndex(menu)
    for i, it in ipairs(menu.items or {}) do if it.gleamingDexNav then return i, it end end
    return nil
  end

  -- START before the Pokedex: no row.
  local start = openStart()
  ok(start and start.items and rowIndex(start) == nil, "before the Pokedex: no DEXNAV in START")
  closeTo(overworld)

  save.engineFlags[EngineFlags.id("ENGINE_POKEDEX")] = true
  start = openStart()
  local index = start and rowIndex(start)
  ok(index ~= nil and start.items[index - 1] and start.items[index - 1].value == "pokedex",
    "DEXNAV right after POKeDEX (%s)", phone and "the phone" or "Crystal's list")
  if not index then shot("start-no-row"); return finish() end
  start.list.index = index
  U.wait(10)
  shot(phone and "start-phone" or "start")
  local drawn = ex.drawn()
  U.tap(game, "a")
  U.wait(40)
  local area = game.stack:top()
  if not ok(area and area.screenId == "GleamingDexNav", "A opens the DexNav (%s)",
    tostring(area and area.screenId)) then shot("not-open"); return finish() end
  ok(ex.drawn() > drawn, "it draws (%d frames)", ex.drawn() - drawn)
  ok(area.mapId == "ROUTE_29" and #area.ways >= 2, "Route 29: %d ways", #area.ways)
  -- Route 29 has eight species in Crystal, seven in Gold and Silver
  -- (GLEAMING_DRIVER_VERSION: tools/driver.sh).
  local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
  ok(area.total >= (crystal and 8 or 7) and area.caught >= 2, "the count %d/%d", area.caught, area.total)
  shot("route29")
  local first = area:picked()
  U.tap(game, "right")
  U.wait(10)
  ok(area:picked() ~= first, "right moves to the next species")
  shot("route29-right")
  local time = area.daytime
  U.tap(game, "select")
  U.wait(20)
  ok(area.daytime ~= time and not area:state().now, "SELECT: the next time of day (%s -> %s)", time, area.daytime)
  shot("route29-time")
  U.tap(game, "b")
  U.wait(30)
  ok(game.stack:top() == start, "B goes back to START")
  closeTo(overworld)

  -- Other places, opened through the export.
  local function place(mapId, name, moves)
    local screen = ex.open(game, mapId)
    U.wait(20)
    for _, key in ipairs(moves or {}) do U.tap(game, key); U.wait(8) end
    shot(name)
    return screen
  end
  local r32 = place("ROUTE_32", "route32", { "down", "down", "down", "down" })
  local ways = {}
  for _, w in ipairs(r32.ways) do ways[#ways + 1] = w.way end
  ok(table.concat(ways, " "):find("surf old good", 1, true) and not table.concat(ways, " "):find("super"),
    "Route 32: the water and the bag's two rods (%s)", table.concat(ways, " "))
  ok(r32.cursor.scroll > 0, "more lines than four scroll (%d)", r32.cursor.scroll)
  r32:close()
  local cave = place("UNION_CAVE_1F", "union-cave")
  ok(cave.ways[1] and cave.ways[1].cave == true, "Union Cave: a cave's floor")
  cave:close()
  local ilex = place("ILEX_FOREST", "ilex", { "down", "down" })
  ok(#ilex.lines >= 4 and ilex.ways[1].land == "grass", "Ilex Forest: grass, %d lines (nine tree species on two)",
    #ilex.lines)
  ilex:close()
  local tower = place("SPROUT_TOWER_2F", "sprout-tower")
  ok(tower.ways[1] and tower.ways[1].land == "floor", "Sprout Tower: a building's floor")
  tower:close()
  local house = place("PLAYERS_HOUSE_1F", "house")
  ok(#house.ways == 0, "a house: no wild Pokemon")
  house:close()
  finish()
end
