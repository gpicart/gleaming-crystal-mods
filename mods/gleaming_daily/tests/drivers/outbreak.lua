-- Gleaming Daily PR 2 in the real game: the day's outbreak.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_daily \
--     tools/driver.sh mods/gleaming_daily/tests/drivers/outbreak.lua
--
-- Checks: today's outbreak is a Johto route with grass and a species that
-- does not live there and is met on land; on that route 2000 grass rolls through the engine's
-- World:rollEncounter meet it about one time in five (Crystal's third slot,
-- 20%), at Crystal's level for that slot; on another route never; a real
-- wild battle with it starts; with OUTBREAK OFF the route is Crystal's.
-- Then Oak's Pokemon Talk on Crystal's own Pokegear names it once, with
-- the route, and the next show is Crystal's.  Shots in SHOT_DIR
-- (outbreak-battle.png, outbreak-oak-1.png, outbreak-oak-2.png).
local U = require("tests.drivers.util")
local Encounter = require("src.battle.gen2.Encounter")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[outbreak] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[outbreak] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local exports = loader and loader.exports and loader.exports.gleaming_daily
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data = game.world, game.data
  local o = exports.outbreak()
  if not ok(o ~= nil, "an outbreak today") then return finish() end
  print(("[outbreak] today (day %d, trainer %d): %s on %s, slot level %d"):format(o.day, exports.trainerId(),
    o.species, o.map, o.level))
  local grass = data.gen2Encounters.grass
  local row = grass[o.map]
  ok(exports.Outbreak.region(o.map) == "johto", "a Johto route (%s)", o.map)
  local lives = false
  for _, list in pairs(row.slots) do
    for _, slot in ipairs(list) do if slot.species == o.species then lives = true end end
  end
  ok(not lives, "%s does not live on %s", o.species, o.map)

  local function rolls(mapId, n)
    local tables = { grass = grass }
    local met, levels = 0, {}
    world.map = world.map or {}
    for _ = 1, n do
      local saved = world.map.id
      world.map.id = mapId
      local enc = world:rollEncounter("wild", "grass", tables, function(t, ctx)
        return Encounter.grassSlot(t, ctx.mapId, ctx.daytime, nil)
      end)
      world.map.id = saved
      if enc and enc.species == o.species then
        met = met + 1
        levels[enc.level] = true
      end
    end
    return met, levels
  end
  local met, levels = rolls(o.map, 2000)
  ok(met > 300 and met < 500, "on %s: %d of 2000 rolls meet %s (about 400)", o.map, met, o.species)
  local tod = world.tod == "DARK" and "NITE" or (world.tod or "DAY")
  local want = row.slots[tod] and row.slots[tod][3] and row.slots[tod][3].level
  local only = true
  for l in pairs(levels) do if l ~= want then only = false end end
  ok(only, "at Crystal's third slot level for %s (%s)", tod, tostring(want))
  -- Another route where the species does not live either.
  local other
  for _, m in ipairs({ "ROUTE_29", "ROUTE_30", "ROUTE_31", "ROUTE_32", "ROUTE_33", "ROUTE_34" }) do
    local here = false
    for _, list in pairs(grass[m] and grass[m].slots or {}) do
      for _, slot in ipairs(list) do if slot.species == o.species then here = true end end
    end
    if m ~= o.map and grass[m] and not here then other = other or m end
  end
  ok((rolls(other, 500)) == 0, "on %s: never", other)
  loader.modOptions.gleaming_daily = { outbreak = false }
  ok((rolls(o.map, 500)) == 0, "OUTBREAK OFF: never")
  loader.modOptions.gleaming_daily = nil

  -- A real wild battle with it, on its route.
  local spot = { ROUTE_29 = { 50, 8 } }
  world:warpToMapId(o.map, (spot[o.map] or { 10, 10 })[1], (spot[o.map] or { 10, 10 })[2], "down")
  U.wait(60)
  local lead = Mon.new(data, "TYPHLOSION", 50, {})
  Mon.stampOT(game.save, lead)
  lead.hp = lead.maxHp
  game.save.party = { lead }
  local wild = Mon.new(data, o.species, want or 5, { wild = true })
  ok(wild ~= nil and world:startBattle({ wild = wild }), "a wild %s battle starts", o.species)
  local screen
  for _ = 1, 400 do
    local top = game.stack:top()
    if top and top.battle then screen = top break end
    U.wait(1)
  end
  for _ = 1, 600 do
    if not screen or screen.phase == "menu" then break end
    U.tap(game, "a")
    U.wait(2)
  end
  ok(screen ~= nil and screen.phase == "menu", "the battle reached its menu")
  U.still(game, out .. "/outbreak-battle.png")
  while game.stack:top() do
    game.stack:pop()
    U.wait(2)
  end
  U.wait(30)

  -- Oak's Pokemon Talk on Crystal's own Pokegear.
  for _, n in ipairs({ "ENGINE_POKEGEAR", "ENGINE_RADIO_CARD", "ENGINE_MAP_CARD", "ENGINE_PHONE_CARD" }) do
    world:setEngineFlag(EngineFlags.id(n), true)
  end
  ok(not exports.outbreakTold(), "not told yet")
  local function oak()
    for _ = 1, 600 do
      if not game.stack:top() and world:acceptsMenuInput() then break end
      U.wait(1)
    end
    game:openStartMenuItem("pokegear")
    local gear
    for _ = 1, 180 do
      local top = game.stack:top()
      if top and top.screenId == "Gen2Pokegear" then gear = top break end
      U.wait(1)
    end
    if not gear then return nil end
    U.wait(20)
    for _ = 1, 3 do U.tap(game, "right") U.wait(10) end
    for _, r in ipairs(gear:stations()) do
      if r.station == "OAKS_POKEMON_TALK" then gear.tuningKnob = r.knob end
    end
    gear:tuneRadio()
    local line
    for _ = 1, 2400 do
      U.wait(1)
      local R = gear.radio
      for _, l in ipairs(R and R.log or {}) do
        if l:match("^OAK: ") then line = line or l end
      end
      if line and R and R.bottom == "may be seen around" then break end
    end
    U.wait(20)
    return gear, line
  end
  local gear, line = oak()
  local name = data.pokemon[o.species].name or o.species
  ok(line ~= nil and line:find(name, 1, true) ~= nil, "Oak names the outbreak (%q)", tostring(line))
  ok(exports.outbreakTold(), "told today")
  local R = gear and gear.radio
  local mark = R and R.data and R.data.mapLandmark and R.data.mapLandmark[o.map]
  ok(R ~= nil and mark ~= nil and R.vars.landmark == mark, "the place line will be %s's (landmark %s, %s)", o.map,
    tostring(mark), tostring(R and R.vars.landmark))
  U.still(game, out .. "/outbreak-oak-1.png")
  while game.stack:top() do
    game.stack:pop()
    U.wait(2)
  end
  local _, line2 = oak()
  ok(line2 ~= nil, "the next show prints Oak's lines (%q)", tostring(line2))
  U.still(game, out .. "/outbreak-oak-2.png")
  finish()
end
