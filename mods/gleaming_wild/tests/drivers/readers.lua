-- Gleaming Wild PR 2 in the real game: what reads the wild tables sees the mix.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> \
--   DRIVER_MODS="gleaming_wild gleaming_ui gleaming_dexnav gleaming_daily" \
--     tools/driver.sh mods/gleaming_wild/tests/drivers/readers.lua
--
-- Checks: the Pokedex's AREA (the engine's Nests.find, Crystal's own
-- Pokedex and Gleaming Dex alike) puts Mareep on routes 32, 42 and 43,
-- Vulpix on routes 36, 37, 7 and 8, Girafarig on Route 43, and none of them
-- with WILD on CRYSTAL; the DexNav's land rows on Route 43 list Mareep,
-- Flaaffy and Girafarig, the shares adding up to one, and not with CRYSTAL;
-- today's outbreak is no species its route has in any version.  Shot of the
-- DexNav's Route 43 (wild-dexnav-route43.png) in SHOT_DIR.
local U = require("tests.drivers.util")
local Nests = require("src.core.gen2.Nests")
local Mon = require("src.battle.gen2.Mon")
local EngineFlags = require("src.core.gen2.EngineFlags")

return function(game)
  local out = os.getenv("POKEPORT_SHOT_DIR") or "/tmp/gleaming-mods-shots"
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[wild] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[wild] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")) .. " -- shots in " .. out)
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local wild = loader.exports.gleaming_wild
  local dexnav = loader.exports.gleaming_dexnav
  local daily = loader.exports.gleaming_daily
  local world, data, save = game.world, game.data, game.save
  if not ok(wild and dexnav and daily and data and save, "the mods and a save are there") then return finish() end

  -- The Pokedex's AREA.
  local function landmarksOf(maps)
    local out2 = {}
    for _, m in ipairs(maps) do out2[#out2 + 1] = data.gen2Maps[m].landmark end
    table.sort(out2)
    return table.concat(out2, ",")
  end
  local function nests(species, region)
    local all = Nests.find(data, species, region, save)
    return table.concat(all, ",")
  end
  ok(nests("MAREEP", "johto") == landmarksOf({ "ROUTE_32", "ROUTE_42", "ROUTE_43" }),
    "Mareep's nests: routes 32, 42, 43 (%s)", nests("MAREEP", "johto"))
  ok(nests("GIRAFARIG", "johto") == landmarksOf({ "ROUTE_43" }), "Girafarig's: Route 43")
  local vulpix = nests("VULPIX", "johto") .. "|" .. nests("VULPIX", "kanto")
  ok(vulpix == landmarksOf({ "ROUTE_36", "ROUTE_37" }) .. "|" .. landmarksOf({ "ROUTE_7", "ROUTE_8" }),
    "Vulpix's: routes 36, 37 and 7, 8 (%s)", vulpix)
  loader.modOptions.gleaming_wild = { wild = "crystal" }
  ok(nests("MAREEP", "johto") == "" and nests("VULPIX", "kanto") == "", "WILD CRYSTAL: no Mareep, no Vulpix nest")
  loader.modOptions.gleaming_wild = nil

  -- The DexNav.
  local function landRows(mapId, daytime)
    for _, w in ipairs(dexnav.rows(mapId, { daytime = daytime })) do
      if w.way == "land" then return w.rows end
    end
    return {}
  end
  local rows = landRows("ROUTE_43", "DAY")
  local by, total = {}, 0
  for _, r in ipairs(rows) do by[r.species] = r; total = total + r.share end
  ok(by.MAREEP and by.FLAAFFY and by.GIRAFARIG and by.SENTRET,
    "DexNav Route 43 by day: Mareep, Flaaffy, Girafarig, Sentret")
  ok(math.abs(total - 1) < 1e-6, "the shares add up to one (%.4f)", total)
  ok(by.MAREEP and by.MAREEP.min == 15, "Mareep at Gold's and Silver's level 15")
  loader.modOptions.gleaming_wild = { wild = "crystal" }
  local crystalRows = landRows("ROUTE_43", "DAY")
  local noMareep = true
  for _, r in ipairs(crystalRows) do if r.species == "MAREEP" then noMareep = false end end
  ok(noMareep, "WILD CRYSTAL: the DexNav has no Mareep on Route 43")
  loader.modOptions.gleaming_wild = nil

  -- Gleaming Daily: today's outbreak is no species its route has anywhere.
  local o = daily.outbreak()
  if ok(o ~= nil, "an outbreak today") then
    local union = wild.union(data.gen2Encounters, data)
    local lives = false
    for _, list in pairs(union.grass[o.map].slots) do
      for _, slot in ipairs(list) do if slot.species == o.species then lives = true end end
    end
    ok(not lives, "%s on %s lives there in no version", o.species, o.map)
  end

  -- The DexNav's area on Route 43, drawn.
  local function mk(sp, lv)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    return m
  end
  save.party = { mk("QUILAVA", 18) }
  save.engineFlags = save.engineFlags or {}
  save.engineFlags[EngineFlags.id("ENGINE_POKEGEAR")] = true
  save.engineFlags[EngineFlags.id("ENGINE_POKEDEX")] = true
  save.pokedex = { seen = { MAREEP = true, SENTRET = true }, caught = { SENTRET = true } }
  world:warpToMapId("ROUTE_43", 10, 10, "down")
  U.wait(200)
  local screen = dexnav.open(game, "ROUTE_43")
  U.wait(40)
  ok(screen ~= nil, "the DexNav's area opens on Route 43")
  U.shot(game, out .. "/wild-dexnav-route43.png")
  finish()
end
