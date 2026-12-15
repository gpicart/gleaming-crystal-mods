-- Gleaming Wild, PRs 3 and 4: the five legends in the real game, from the
-- player's own ROM.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_wild \
--     tools/driver.sh mods/gleaming_wild/tests/drivers/legends.lua
--
--   * each spot stands on its map's floor, and the player gets next to it
--     from the map's warps or by Surf from its connected water (the same
--     flood as Gleaming Daily's src/Spots.lua, but a land cell on the map's
--     edge is not taken as a way in: Cerulean's and Cinnabar's plateaus
--     look open and are not);
--   * fifteen badges: no Zapdos on Route 10; sixteen: Zapdos there
--     (legend-zapdos.png), talked to: its cry and line, a wild ZAPDOS Lv 50
--     (legend-battle.png); fled: still there; caught: gone, and not back
--     after leaving and coming again;
--   * Articuno and Moltres on their maps; Mewtwo and Mew only after RED
--     (legend-*.png), Mew's battle Lv 65.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[legends] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[legends] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_wild
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s)", tostring(entry and (entry.error or entry.state)))
  local world, data, save = game.world, game.data, game.save
  if not ok(world and world.map and data and save, "the Crystal world booted") then return finish() end
  local exports = loader.exports.gleaming_wild
  local Legends, api = exports.Legends, exports.legends

  -- ------------------------------------------------------------ the spots
  local here = debug.getinfo(1, "S").source:gsub("^@", "")
  local spotsPath = here:gsub("gleaming_wild[/\\]tests[/\\]drivers[/\\]legends%.lua$", "gleaming_daily/src/Spots.lua")
  local f = io.open(spotsPath, "rb")
  local Spots
  if f then
    local text = f:read("*a")
    f:close()
    -- Only water (Surf from the next map) and warps let the flood in.
    local sides = { { "north", "x, 0" }, { "south", "x, h %- 1" }, { "west", "0, y" }, { "east", "w %- 1, y" } }
    for _, side in ipairs(sides) do
      text = text:gsub('edge%("' .. side[1] .. '"%) and open%(' .. side[2] .. '%)',
        'edge("' .. side[1] .. '") and water(' .. side[2]:gsub("%%", "") .. ')')
    end
    Spots = assert(load(text, "Spots"))()
  end
  ok(Spots ~= nil, "Gleaming Daily's flood read (%s)", spotsPath)
  for _, e in ipairs(Legends.LIST) do
    local map = Spots and Spots.mapOf(world, e.map)
    local reach = map and Spots.reachable(map, true) or {}
    local next = false
    for _, d in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
      local x, y = e.x + d[1], e.y + d[2]
      if reach[y * 1024 + x] then next = true end
    end
    ok(map ~= nil and map:isWalkableCell(e.x, e.y) and next,
      "%s: (%d, %d) on %s is floor, and the player gets next to it", e.species, e.x, e.y, e.map)
  end

  -- ------------------------------------------------------------ the birds
  local JOHTO = { "ZEPHYR", "HIVE", "PLAIN", "FOG", "STORM", "MINERAL", "GLACIER", "RISING" }
  local KANTO = { "BOULDER", "CASCADE", "THUNDER", "RAINBOW", "SOUL", "MARSH", "VOLCANO", "EARTH" }
  local function badges(n)
    local i = 0
    for _, list in ipairs({ JOHTO, KANTO }) do
      for _, b in ipairs(list) do
        i = i + 1
        world:setEngineFlag(EngineFlags.id("ENGINE_" .. b .. "BADGE"), i <= n)
      end
    end
  end
  local lead = Mon.new(data, "TYRANITAR", 80)
  Mon.stampOT(save, lead)
  save.party = { lead }

  local function legendOn()
    for i, obj in ipairs(world.map.def.objects or {}) do
      if obj[Legends.TAG] then return obj, i end
    end
    return nil
  end
  local function go(mapId, x, y, facing)
    world:warpToMapId(mapId, x, y, facing)
    U.wait(240)
    ok(world.map.id == mapId, "on %s", mapId)
  end

  badges(15)
  go("ROUTE_10_NORTH", 7, 11, "left")
  ok(legendOn() == nil, "fifteen badges: no Zapdos on Route 10")
  badges(16)
  go("ROUTE_10_NORTH", 7, 11, "left")
  local obj = legendOn()
  ok(obj ~= nil and obj[Legends.TAG] == "zapdos", "sixteen badges: Zapdos on Route 10")
  U.shot(game, out .. "/legend-zapdos.png")

  -- Talk, then the battle; `how` "run" or "caught".
  local function battle(how, facing, name)
    if world.player.facing ~= facing then U.tap(game, facing) U.wait(20) end
    local seen
    for _ = 1, 1500 do
      local top = game.stack:top()
      local b = top and (top.battle or top.core)
      if type(b) == "table" and b.enemy and not seen then
        seen = { species = b.enemy.species, level = b.enemy.level }
        U.wait(150)
        if name then U.shot(game, out .. "/" .. name) end
        b:endBattle(how)
      end
      if seen and top == game.overworld and not (world.vm and world.vm:running()) and not world:busy() then break end
      U.tap(game, "a")
      U.wait(8)
    end
    U.wait(60)
    return seen
  end

  local seen = battle("run", "left", "legend-battle.png")
  ok(seen ~= nil and seen.species == "ZAPDOS" and seen.level == 50, "a wild ZAPDOS Lv 50 (%s %s)",
    tostring(seen and seen.species), tostring(seen and seen.level))
  ok(legendOn() ~= nil and not api.caught("zapdos"), "fled: Zapdos still there")
  seen = battle("caught", "left")
  ok(seen ~= nil and api.caught("zapdos"), "caught: kept in the mod's save")
  local o = legendOn()
  local _, oi = legendOn()
  ok(o == nil or (world.objectMasks or {})[world:objectMaskKey(o, oi)] == true, "caught: gone from the map")
  go("ROUTE_10_SOUTH", 7, 1, "down")
  go("ROUTE_10_NORTH", 7, 11, "left")
  ok(legendOn() == nil, "caught: not back after leaving")

  go("ROUTE_20", 38, 3, "right")
  ok((legendOn() or {})[Legends.TAG] == "articuno", "Articuno on the Seafoam islet")
  U.shot(game, out .. "/legend-articuno.png")
  go("VICTORY_ROAD", 2, 27, "left")
  ok((legendOn() or {})[Legends.TAG] == "moltres", "Moltres in Victory Road")
  U.shot(game, out .. "/legend-moltres.png")

  -- ------------------------------------------------------------ after RED
  api.setRedBeaten(false)
  go("ROUTE_24", 3, 2, "left")
  ok(legendOn() == nil, "RED not beaten: no Mewtwo")
  api.setRedBeaten(true)
  go("ROUTE_24", 3, 2, "left")
  ok((legendOn() or {})[Legends.TAG] == "mewtwo", "RED beaten: Mewtwo by the Nugget Bridge")
  U.shot(game, out .. "/legend-mewtwo.png")
  go("ROUTE_21", 6, 14, "right")
  ok((legendOn() or {})[Legends.TAG] == "mew", "RED beaten: Mew on Route 21's platform")
  U.shot(game, out .. "/legend-mew.png")
  seen = battle("run", "right")
  ok(seen ~= nil and seen.species == "MEW" and seen.level == 65, "a wild MEW Lv 65")

  finish()
end
