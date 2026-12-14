-- Gleaming DexNav PR 1 in the real game: Crystal from the player's own ROM,
-- the mod loaded by gen1recomp's loader, its rows read from Crystal's own
-- wild tables and checked against the engine's own rolls.
--
--   DRIVER_MODS="gleaming_ui gleaming_dexnav gleaming_scaling" \
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_dexnav/tests/drivers/rows.lua
--
-- Checks: the mod loaded; every map with wild Pokemon, at each time of day,
-- gives ways whose shares add up to 100% with real species and levels; the
-- grass's and water's shares are the engine's preview's
-- (`effectiveEncounters`); every rod's shares are what Encounter.fish
-- rolls over all 256 values; the trees' are what Encounter.treeSlot rolls
-- over every kind of tree; Route 29, Route 32's night, Union Cave, Route 41
-- and Ilex Forest's trees as Crystal has them; a swarm (Route 35's Yanma)
-- in place; the bag's rods only; with Gleaming Scaling's WILD SCALING on
-- at reference 50, the rows are what the real `encounter.roll` gives.
-- Prints a few maps' rows.  No screen yet, so no screenshots.
local U = require("tests.drivers.util")
local Encounter = require("src.battle.gen2.Encounter")
local Roamers = require("src.core.gen2.Roamers")
local Runtime = require("src.mods.Runtime")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local fails, checks = 0, 0
  local function ok(cond, fmt, ...)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print("[dexnav] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local quiet = 0
  -- A check that only prints when it fails (the sweeps).
  local function check(cond, fmt, ...)
    checks = checks + 1
    if not cond then
      fails = fails + 1
      quiet = quiet + 1
      if quiet <= 30 then print("[dexnav] FAIL " .. fmt:format(...)) end
    end
    return cond
  end
  local function finish()
    print(("[dexnav] %s (%d checks)"):format(fails == 0 and "PASS all claims" or (fails .. " claims failed"), checks))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_dexnav
  ok(entry ~= nil and entry.state == "loaded", "the mod loaded (%s%s)", tostring(entry and entry.state),
    entry and entry.error and (": " .. tostring(entry.error)) or "")
  local ex = loader and loader.exports and loader.exports.gleaming_dexnav
  local data, save = game.data, game.save
  local enc = data and data.gen2Encounters
  if not ok(ex and ex.rows and enc and save, "the exports and Crystal's wild tables are there") then return finish() end
  local Rows = ex.Rows
  local mons = data.pokemon
  save.inventory = save.inventory or {}
  save.pokedex = save.pokedex or { seen = {}, caught = {} }
  for _, rod in ipairs(Rows.RODS) do save.inventory[rod.item] = 1 end

  local function byWay(ways)
    local out = {}
    for _, w in ipairs(ways) do out[w.way] = w end
    return out
  end
  local function shareOf(way, species)
    for _, r in ipairs(way and way.rows or {}) do if r.species == species then return r.share, r end end
    return 0
  end
  local function near(a, b) return math.abs(a - b) < 1e-6 end
  local function show(mapId, daytime)
    for _, w in ipairs(ex.rows(mapId, { daytime = daytime })) do
      local parts = {}
      for _, r in ipairs(w.rows) do
        parts[#parts + 1] = ("%s %.1f%% L%s-%s"):format(r.species, r.share * 100, tostring(r.min), tostring(r.max))
      end
      print(("[dexnav]   %s %s %s (%.1f%%): %s"):format(mapId, daytime, w.way, (w.chance or 0) * 100,
        table.concat(parts, ", ")))
    end
  end

  -- ------------------------------------------------- every map, every time
  local mapIds, seenMap = {}, {}
  local function addMap(id) if not seenMap[id] then seenMap[id] = true; mapIds[#mapIds + 1] = id end end
  for id in pairs(enc.grass or {}) do addMap(id) end
  for id in pairs(enc.water or {}) do addMap(id) end
  for id in pairs(enc.trees or {}) do addMap(id) end
  for id in pairs(enc.rocks or {}) do addMap(id) end
  table.sort(mapIds)
  local wayCount = 0
  for _, mapId in ipairs(mapIds) do
    for _, time in ipairs(Rows.TIMES) do
      for _, w in ipairs(ex.rows(mapId, { daytime = time })) do
        wayCount = wayCount + 1
        local total = 0
        for _, r in ipairs(w.rows) do
          total = total + r.share
          check(mons[r.species] ~= nil, "%s %s %s: %s is a species", mapId, time, w.way, tostring(r.species))
          check(r.min and r.max and r.min >= 1 and r.max <= 100 and r.min <= r.max,
            "%s %s %s: %s has levels", mapId, time, w.way, tostring(r.species))
        end
        check(near(total, 1), "%s %s %s: shares add up to 100%% (%.4f)", mapId, time, w.way, total)
      end
    end
  end
  ok(quiet == 0, "%d maps x 3 times of day: %d ways, every share adds up, real species and levels", #mapIds, wayCount)

  -- ---------------------------------- the engine's preview: grass and water
  local api = require("src.world.gen2.WorldAPI").new(game, "gleaming_dexnav_driver")
  local before = quiet
  local compared = 0
  for _, mapId in ipairs(mapIds) do
    for _, time in ipairs(Rows.TIMES) do
      local ways = byWay(ex.rows(mapId, { daytime = time }))
      for terrain, way in pairs({ grass = "land", water = "surf" }) do
        local info = api:effectiveEncounters(mapId, terrain, { daytime = time })
        if info and info.dist and next(info.dist) then
          compared = compared + 1
          local total = 0
          for _, w in pairs(info.dist) do total = total + w end
          for species, w in pairs(info.dist) do
            local got = 0
            for _, r in ipairs(ways[way] and ways[way].rows or {}) do
              for _, b in ipairs(r.bases) do if b == species and r.species == species then got = got + r.share end end
            end
            check(near(got, w / total), "%s %s %s: %s %.4f, the engine %.4f", mapId, time, terrain, species,
              got, w / total)
          end
        end
      end
    end
  end
  ok(quiet == before and compared > 100, "grass and water: the engine's preview's shares, %d tables", compared)

  -- -------------------------------------------- the rods, all 256 values
  before = quiet
  local rodsChecked = 0
  for groupId, group in pairs(enc.fishGroups or {}) do
    for _, rod in ipairs(Rows.RODS) do
      if type(group[rod.way]) == "table" and #group[rod.way] > 0 then
        for _, time in ipairs({ "DAY", "NITE" }) do
          local count, bites = {}, 0
          for v = 0, 255 do
            local roll = Encounter.fish(enc, groupId, rod.way, time, function() return v end)
            if roll then
              count[roll.species] = (count[roll.species] or 0) + 1
              bites = bites + 1
            end
          end
          local e = Rows.fishEntries(enc, groupId, rod.way, time)
          local mine = {}
          for _, x in ipairs(e or {}) do mine[x.species] = (mine[x.species] or 0) + x.share end
          for species, n in pairs(count) do
            check(near(mine[species] or 0, n / bites), "%s %s %s: %s %.4f, rolled %.4f", groupId, rod.way, time,
              species, mine[species] or 0, n / bites)
          end
          rodsChecked = rodsChecked + 1
        end
      end
    end
  end
  ok(quiet == before and rodsChecked > 20, "the rods: every group's shares are Encounter.fish's (%d lists)",
    rodsChecked)

  -- --------------------------------- the trees, every kind of tree
  before = quiet
  local treesChecked = 0
  local SCORE_WEIGHT = { [Encounter.TREEMON_SCORE_BAD] = 5, [Encounter.TREEMON_SCORE_GOOD] = 4,
    [Encounter.TREEMON_SCORE_RARE] = 1 }
  -- A tree of each score: the coordinates whose score is it, with OT 0.
  local spot = {}
  for x = 0, 40 do
    for y = 0, 40 do
      local s = Encounter.treeScore(x, y, 0)
      spot[s] = spot[s] or { x, y }
    end
  end
  for mapId in pairs(enc.trees or {}) do
    local e, chance = Rows.treeEntries(enc, mapId)
    if e then
      local count, battles, tries = {}, 0, 0
      for score, weight in pairs(SCORE_WEIGHT) do
        local xy = spot[score]
        for gate = 0, 9 do
          for v = 0, 99 do
            local n = 0
            local roll = Encounter.treeSlot(enc, mapId, xy[1], xy[2], function()
              n = n + 1
              return n == 1 and gate or v
            end, { otId = 0, engine = "crystal" })
            tries = tries + weight
            if roll then
              count[roll.species] = (count[roll.species] or 0) + weight
              battles = battles + weight
            end
          end
        end
      end
      local mine = {}
      for _, x in ipairs(e) do mine[x.species] = (mine[x.species] or 0) + x.share end
      for species, n in pairs(count) do
        check(near(mine[species] or 0, n / battles), "%s trees: %s %.4f, rolled %.4f", mapId, species,
          mine[species] or 0, n / battles)
      end
      check(near(chance, battles / tries), "%s trees: a battle %.4f, rolled %.4f", mapId, chance, battles / tries)
      treesChecked = treesChecked + 1
    end
  end
  ok(quiet == before and treesChecked > 10, "the trees: every map's shares are Encounter.treeSlot's (%d maps)",
    treesChecked)

  -- -------------------------------------------------- Crystal's own maps
  -- Gold and Silver's tables are their own: where the shares or counts
  -- differ, those claims are the game's (GLEAMING_DRIVER_VERSION:
  -- tools/driver.sh).
  local crystal = (os.getenv("GLEAMING_DRIVER_VERSION") or "crystal") == "crystal"
  do
    local day = byWay(ex.rows("ROUTE_29", { daytime = "DAY" }))
    if crystal then
      ok(day.land and day.land.rows[1].species == "PIDGEY" and near(day.land.rows[1].share, 0.5)
        and near(shareOf(day.land, "SENTRET"), 0.4), "Route 29 by day: Pidgey 50%%, Sentret 40%%")
    else
      ok(day.land and shareOf(day.land, "PIDGEY") > 0 and shareOf(day.land, "SENTRET") > 0,
        "Route 29 by day: Pidgey %.0f%%, Sentret %.0f%%", shareOf(day.land, "PIDGEY") * 100,
        shareOf(day.land, "SENTRET") * 100)
    end
    local night = byWay(ex.rows("ROUTE_29", { daytime = "NITE" }))
    ok(night.land and shareOf(night.land, "HOOTHOOT") > 0 and shareOf(night.land, "PIDGEY") == 0,
      "Route 29 by night: Hoothoot, no Pidgey")
    ok(day.headbutt ~= nil and not day.surf and not day.old, "Route 29: trees, no water, no rods")
    local r32 = byWay(ex.rows("ROUTE_32", { daytime = "NITE" }))
    ok(r32.land and shareOf(r32.land, "WOOPER") > 0, "Route 32 by night: Wooper")
    ok(r32.super and shareOf(r32.super, "QWILFISH") > 0 and shareOf(r32.good, "QWILFISH") == 0,
      "Route 32: Qwilfish on the super rod only")
    local cave = byWay(ex.rows("UNION_CAVE_1F", { daytime = "DAY" }))
    ok(cave.land and cave.land.cave == true and shareOf(cave.land, "ONIX") > 0, "Union Cave 1F: a cave floor, Onix")
    local r41 = byWay(ex.rows("ROUTE_41", { daytime = "DAY" }))
    -- Mantine is Gold's and Crystal's; Silver's Route 41 has none.
    local silver = os.getenv("GLEAMING_DRIVER_VERSION") == "silver"
    local sea = silver and "TENTACRUEL" or "MANTINE"
    ok(r41.surf and shareOf(r41.surf, sea) > 0, "Route 41's water: %s", sea)
    ok(r41.old and r41.good and r41.super, "Route 41: the three rods")
    local ilex = byWay(ex.rows("ILEX_FOREST", { daytime = "DAY" }))
    ok(ilex.headbutt and shareOf(ilex.headbutt, "PINECO") > 0, "Ilex Forest's trees: Pineco")
    local r40 = byWay(ex.rows("ROUTE_40", { daytime = "DAY" }))
    ok(r40.rocksmash and near(shareOf(r40.rocksmash, "SHUCKLE"), 0.1), "Route 40's rocks: Shuckle 10%%")
    local _, n = ex.area("ROUTE_29")
    ok(n >= (crystal and 8 or 7), "Route 29's area: %d species", n)
    show("ROUTE_29", "DAY"); show("ROUTE_32", "NITE"); show("ROUTE_41", "DAY"); show("ILEX_FOREST", "DAY")
  end

  -- ------------------------------------------------------- a swarm, the bag
  if not crystal then
    -- Gold and Silver keep one swarm flag for the day (no engine flags).
    local before35 = shareOf(byWay(ex.rows("ROUTE_35", { daytime = "DAY" })).land, "YANMA")
    Roamers.Swarm.set(save, "ROUTE_35", "YANMA")
    local yanma = shareOf(byWay(ex.rows("ROUTE_35", { daytime = "DAY" })).land, "YANMA")
    ok(yanma > before35, "Route 35's swarm: Yanma %.0f%% (%.0f%% without)", yanma * 100, before35 * 100)
    save.dailyFlags.swarm = nil
    for _, rod in ipairs(Rows.RODS) do save.inventory[rod.item] = nil end
    save.inventory.GOOD_ROD = 1
    local w = byWay(ex.rows("ROUTE_41", { daytime = "DAY" }))
    ok(w.good and not w.old and not w.super, "only the rods in the bag")
    w = byWay(ex.rows("ROUTE_41", { daytime = "DAY", allRods = true }))
    ok(w.old and w.good and w.super, "allRods: all three")
  else
    local flag = EngineFlags.id("ENGINE_YANMA_SWARM")
    save.engineFlags = save.engineFlags or {}
    Roamers.Swarm.set(save, "ROUTE_35", "YANMA")
    save.engineFlags[flag] = true
    local w = byWay(ex.rows("ROUTE_35", { daytime = "DAY" }))
    local yanma = shareOf(w.land, "YANMA")
    ok(near(yanma, 0.3), "Route 35's swarm: Yanma %.0f%%", yanma * 100)
    save.engineFlags[flag] = nil
    w = byWay(ex.rows("ROUTE_35", { daytime = "DAY" }))
    ok(near(shareOf(w.land, "YANMA"), 0.01), "no swarm: Crystal's own 1%% of Yanma")
    local fishFlag = EngineFlags.id("ENGINE_QWILFISH_SWARM")
    Roamers.Swarm.setFishing(save, Roamers.Swarm.FISH_QWILFISH)
    save.engineFlags[fishFlag] = true
    w = byWay(ex.rows("ROUTE_32", { daytime = "DAY" }))
    ok(shareOf(w.good, "QWILFISH") > 0, "Route 32's Qwilfish swarm: on the good rod too (%.0f%%)",
      shareOf(w.good, "QWILFISH") * 100)
    save.engineFlags[fishFlag] = nil
    for _, rod in ipairs(Rows.RODS) do save.inventory[rod.item] = nil end
    save.inventory.GOOD_ROD = 1
    w = byWay(ex.rows("ROUTE_41", { daytime = "DAY" }))
    ok(w.good and not w.old and not w.super, "only the rods in the bag")
    w = byWay(ex.rows("ROUTE_41", { daytime = "DAY", allRods = true }))
    ok(w.old and w.good and w.super, "allRods: all three")
  end

  -- ------------------------------------------------ WILD SCALING at 50
  local scaling = loader.exports and loader.exports.gleaming_scaling
  if scaling and scaling.Scaling then
    -- The game's own top level on Route 29 (3 in Crystal, 4 in Gold/Silver).
    local ownMax = byWay(ex.rows("ROUTE_29", { daytime = "DAY" })).land.rows[1].max
    loader.modOptions = loader.modOptions or {}
    loader.modOptions.gleaming_scaling = loader.modOptions.gleaming_scaling or {}
    loader.modOptions.gleaming_scaling.wildScaling = true
    local party = save.party
    save.party = { Mon.new(data, "PIDGEOT", 50), Mon.new(data, "PIDGEOT", 50), Mon.new(data, "PIDGEOT", 50) }
    ok(scaling.reference() == 50, "reference 50 (%s)", tostring(scaling.reference()))
    local w = byWay(ex.rows("ROUTE_29", { daytime = "DAY" }))
    local agree = true
    for slot = 1, 7 do
      local ctx = { mapId = "ROUTE_29", terrain = "grass", kind = "wild", daytime = "DAY", tables = enc, data = data }
      local roll = Runtime.call("encounter.roll", function(tables, c)
        local s = tables.grass[c.mapId].slots.DAY[slot]
        return { species = s.species, level = s.level, slot = slot }
      end, enc, ctx)
      local _, r = shareOf(w.land, roll.species)
      if not (r and r.min <= roll.level and roll.level <= r.max) then
        agree = false
        print(("[dexnav]   slot %d rolled %s L%d, not in the rows"):format(slot, roll.species, roll.level))
      end
    end
    ok(agree, "WILD SCALING: Route 29's seven slots, as rolled, are in the rows")
    show("ROUTE_29", "DAY")
    loader.modOptions.gleaming_scaling.wildScaling = false
    save.party = party
    w = byWay(ex.rows("ROUTE_29", { daytime = "DAY" }))
    ok(w.land.rows[1].max == ownMax, "WILD SCALING off: the game's own levels again (%s)", tostring(w.land.rows[1].max))
  else
    ok(true, "gleaming_scaling not installed: WILD SCALING skipped")
  end

  finish()
end
