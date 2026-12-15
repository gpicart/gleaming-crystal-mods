-- Gleaming Wild PR 1 in the real game: Gold's and Silver's tables mixed in.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> DRIVER_MODS=gleaming_wild \
--     tools/driver.sh mods/gleaming_wild/tests/drivers/mix.lua
--
-- Checks: every map of Gold's and Silver's tables is a map of the player's
-- Crystal and every species one of its Pokemon (no slot left empty); 3000
-- grass rolls on Route 43 through the engine's World:rollEncounter roll all
-- three versions about a third each, meet Mareep, Flaaffy and Girafarig,
-- and every roll is a slot of the version that was picked, at its level;
-- with WILD on CRYSTAL never a Mareep; a real SWEET SCENT encounter in
-- Route 43's grass ends in a Gold or Silver Pokemon's battle (shot
-- wild-route43.png in SHOT_DIR).
local U = require("tests.drivers.util")
local Encounter = require("src.battle.gen2.Encounter")
local Mon = require("src.battle.gen2.Mon")
local FieldMoves = require("src.world.gen2.FieldMoves")
local Permissions = require("src.world.gen2.Permissions")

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
  local exports = loader and loader.exports and loader.exports.gleaming_wild
  if not ok(exports ~= nil and game.save ~= nil, "the mod and a save are there") then return finish() end
  local world, data = game.world, game.data
  local built = exports.tables()
  if not ok(built ~= nil, "the tables are built") then return finish() end

  -- Every map and species is the player's Crystal's.
  local badMaps, empty, slots = {}, 0, 0
  for _, version in ipairs({ "GOLD", "SILVER" }) do
    for _, terrain in ipairs({ "grass", "water" }) do
      for map, entry in pairs(built[version][terrain]) do
        if not (data.gen2Maps and data.gen2Maps[map]) then badMaps[#badMaps + 1] = map end
        local lists = terrain == "grass" and { entry.slots.MORN, entry.slots.DAY, entry.slots.NITE } or { entry.slots }
        for _, list in ipairs(lists) do
          for _, slot in ipairs(list) do
            slots = slots + 1
            if not slot.species then empty = empty + 1 end
          end
        end
      end
    end
  end
  ok(#badMaps == 0, "every map is Crystal's (%s)", table.concat(badMaps, ","))
  ok(empty == 0, "every one of %d slots is a Pokemon of this game (%d empty)", slots, empty)

  -- 3000 rolls on Route 43 through the real chain.
  local crystal = data.gen2Encounters
  local seen = {}
  local unhook = loader.hooks:wrap("encounter.roll", function(nextFn, t, ctx)
    local enc = nextFn(t, ctx)
    seen.version, seen.enc, seen.tables = ctx.version, enc, ctx.tables
    return enc
  end, 0)
  local function rolls(mapId, n)
    local versions, met, wrong = {}, {}, 0
    world.map = world.map or {}
    for _ = 1, n do
      local saved = world.map.id
      world.map.id = mapId
      seen.version, seen.enc = nil, nil
      local enc = world:rollEncounter("wild", "grass", crystal, function(t, ctx)
        return Encounter.grassSlot(t, ctx.mapId, ctx.daytime, nil)
      end)
      world.map.id = saved
      local v = seen.version or "CRYSTAL"
      versions[v] = (versions[v] or 0) + 1
      if enc then
        met[enc.species] = true
        local tod = world.tod == "DARK" and "NITE" or world.tod or "DAY"
        local row = seen.tables and seen.tables.grass[mapId]
        local slot = row and row.slots[tod] and row.slots[tod][enc.slot]
        local from = v == "CRYSTAL" and crystal.grass[mapId] or built[v].grass[mapId]
        if not (slot and row == from and slot.species == enc.species and slot.level == enc.level) then
          wrong = wrong + 1
        end
      end
    end
    return versions, met, wrong
  end
  local versions, met, wrong = rolls("ROUTE_43", 3000)
  for _, v in ipairs({ "CRYSTAL", "GOLD", "SILVER" }) do
    ok((versions[v] or 0) > 850 and (versions[v] or 0) < 1150, "Route 43: %s rolled %d of 3000", v, versions[v] or 0)
  end
  ok(met.MAREEP and met.FLAAFFY and met.GIRAFARIG, "Route 43 meets Mareep, Flaaffy and Girafarig")
  ok(wrong == 0, "every roll is a slot of the picked version, at its level (%d not)", wrong)
  loader.modOptions.gleaming_wild = { wild = "crystal" }
  local _, metC = rolls("ROUTE_43", 500)
  ok(not metC.MAREEP and not metC.GIRAFARIG, "WILD CRYSTAL: no Mareep, no Girafarig")
  loader.modOptions.gleaming_wild = nil
  unhook()

  -- A real SWEET SCENT encounter in Route 43's grass.
  world:warpToMapId("ROUTE_43", 10, 10, "down")
  U.wait(60)
  local cell
  local map = world.map
  for y = 0, map.heightCells - 1 do
    for x = 0, map.widthCells - 1 do
      local c = map:cellCollision(x, y)
      if not cell and Permissions.isEncounterCollision(c) and not Permissions.isWater(c)
        and FieldMoves.canEncounterWildMon(map.def.environment, c, false) then
        cell = { x, y }
      end
    end
  end
  if not ok(cell ~= nil, "a grass cell on Route 43") then return finish() end
  world:warpToMapId("ROUTE_43", cell[1], cell[2], "down")
  U.wait(60)
  local lead = Mon.new(data, "TYPHLOSION", 50, {})
  Mon.stampOT(game.save, lead)
  lead.hp = lead.maxHp
  game.save.party = { lead }
  local GS = { MAREEP = true, FLAAFFY = true, GIRAFARIG = true }
  local found
  for _ = 1, 80 do
    if not world:sweetScentEncounter() then U.wait(5) else
      local screen
      for _ = 1, 400 do
        local top = game.stack:top()
        if top and top.battle then screen = top break end
        U.wait(1)
      end
      local species = screen and screen.battle and screen.battle.enemy and screen.battle.enemy.species
      if species and GS[species] then
        for _ = 1, 600 do
          if screen.phase == "menu" then break end
          U.tap(game, "a")
          U.wait(2)
        end
        found = species
        U.still(game, out .. "/wild-route43.png")
      end
      while game.stack:top() do
        game.stack:pop()
        U.wait(2)
      end
      U.wait(20)
      if found then break end
    end
  end
  ok(found ~= nil, "a SWEET SCENT battle in Route 43's grass with a Gold or Silver Pokemon (%s)", tostring(found))
  finish()
end
