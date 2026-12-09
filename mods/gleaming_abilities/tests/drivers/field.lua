-- Gleaming Abilities PR 12 in the real game: the abilities outside battle,
-- on Crystal from the player's own ROM, the mod loaded by gen1recomp's
-- loader.
--
--   CRYSTAL_ROM=<Crystal 1.1 ROM> tools/driver.sh mods/gleaming_abilities/tests/drivers/field.lua
--
-- Checks, each on the engine's own path:
--   * Route 29's grass, the step's encounter check (World:tryWildEncounter,
--     the battle itself counted instead of started) 4000 times with a Run
--     Away lead, a Stench lead and an Illuminate lead: half and double;
--   * a grass table with an Electric species, World:rollEncounter through
--     the real hook chain: a Static lead meets it far more often; a Hustle
--     lead meets higher levels; an Intimidate lead far above turns half away;
--   * an Egg ticked by Breeding.step for one Egg cycle: two steps with a
--     Magma Armor Slugma in the party, one without;
--   * a real wild battle run away from, then battles ended: a Meowth with
--     Pickup finds an item;
--   * ABILITIES OFF: the Stench lead counts as Crystal's.
local U = require("tests.drivers.util")
local Mon = require("src.battle.gen2.Mon")
local Breeding = require("src.core.gen2.Breeding")
local Encounter = require("src.battle.gen2.Encounter")
local FieldMoves = require("src.world.gen2.FieldMoves")
local Runtime = require("src.mods.Runtime")

return function(game)
  local fails = 0
  local function ok(cond, fmt, ...)
    if not cond then fails = fails + 1 end
    print("[field] " .. (cond and "PASS " or "FAIL ") .. fmt:format(...))
    return cond
  end
  local function finish()
    print("[field] " .. (fails == 0 and "PASS all claims" or (fails .. " claims failed")))
    love.event.quit(fails == 0 and 0 or 1)
  end

  U.wait(60)
  local loader = game.mods
  local entry = loader and loader.mods and loader.mods.gleaming_abilities
  if not ok(entry and entry.state == "loaded", "the mod loaded") then return finish() end
  local ab = loader.exports.gleaming_abilities
  local data, save, world = game.data, game.save, game.world
  local function mk(sp, lv, slot)
    local m = Mon.new(data, sp, lv)
    Mon.stampOT(save, m)
    m.hp = m.maxHp
    m.abilitySlot = slot
    m.item = nil
    return m
  end
  local function lead(sp, lv, slot, want)
    local m = mk(sp, lv, slot)
    save.party = { m }
    ok(ab.of(m) == want, "%s's ability: %s (%s)", sp, want, tostring(ab.of(m)))
    return m
  end
  save.repelSteps = 0

  -- ------------------------------------------------ the encounter rate
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local map, player = world.map, world.player
  local env = map.def and map.def.environment
  local gx, gy
  for cy = 0, map.heightCells - 1 do
    for cx = 0, map.widthCells - 1 do
      local c = map:cellCollision(cx, cy)
      if not gx and FieldMoves.canEncounterWildMon(env, c, false) and FieldMoves.encounterTable(c) ~= "water" then
        gx, gy = cx, cy
      end
    end
  end
  if not ok(gx ~= nil, "a grass cell on Route 29 (%s,%s)", tostring(gx), tostring(gy)) then return finish() end
  local homeX, homeY = player.cellX, player.cellY
  player.cellX, player.cellY = gx, gy
  local TRIES = 4000
  local function count()
    local met = 0
    world.startBattle = function() met = met + 1 return true end
    for _ = 1, TRIES do
      world.wildCooldown = 0
      world:tryWildEncounter()
    end
    world.startBattle = nil
    return met
  end
  lead("RATTATA", 10, 1, "RUN_AWAY")
  local plain = count()
  lead("GRIMER", 10, 1, "STENCH")
  local stench = count()
  lead("STARYU", 10, 1, "ILLUMINATE")
  local bright = count()
  print(("[field] in %d steps: Run Away %d, Stench %d, Illuminate %d"):format(TRIES, plain, stench, bright))
  ok(plain > 100, "Route 29 has encounters (%d)", plain)
  ok(stench > plain * 0.35 and stench < plain * 0.65, "Stench: about half (%d of %d)", stench, plain)
  ok(bright > plain * 1.6 and bright < plain * 2.4, "Illuminate: about twice (%d of %d)", bright, plain)
  local function setOn(v)
    loader.modOptions.gleaming_abilities = loader.modOptions.gleaming_abilities or {}
    loader.modOptions.gleaming_abilities.abilities = v
  end
  setOn(false)
  lead("GRIMER", 10, 1, "STENCH")
  local off = count()
  setOn(true)
  ok(ab.on(), "ABILITIES back ON")
  ok(off > plain * 0.75 and off < plain * 1.25, "ABILITIES OFF: Stench counts as Crystal's (%d of %d)", off, plain)
  player.cellX, player.cellY = homeX, homeY

  -- ------------------------------------------------ the roll itself
  local tables = world.encounters
  local function electric(sp)
    local def = data.pokemon[sp]
    return def and def.types and (def.types[1] == "ELECTRIC" or def.types[2] == "ELECTRIC")
  end
  local mapId, share = nil, 1
  for id, e in pairs(tables.grass or {}) do
    local slots = e.slots and e.slots.DAY
    if slots then
      local n = 0
      for _, s in ipairs(slots) do if electric(s.species) then n = n + 1 end end
      if n > 0 and n / #slots < share then mapId, share = id, n / #slots end
    end
  end
  if not ok(mapId ~= nil, "a grass table with an Electric species: %s", tostring(mapId)) then return finish() end
  local fake = { map = { id = mapId }, tod = "DAY", game = game }
  local function vanilla(t, ctx) return Encounter.grassSlot(t, ctx.mapId, ctx.daytime, nil) end
  local function rollMany(n)
    local list = {}
    for i = 1, n do list[i] = world.rollEncounter(fake, "wild", "grass", tables, vanilla) or false end
    return list
  end
  local function electricShare(list)
    local n = 0
    for _, e in ipairs(list) do if e and electric(e.species) then n = n + 1 end end
    return n / #list
  end
  local function meanLevel(list)
    local sum, n = 0, 0
    for _, e in ipairs(list) do if e then sum, n = sum + e.level, n + 1 end end
    return n > 0 and sum / n or 0
  end
  lead("RATTATA", 10, 1, "RUN_AWAY")
  local base = rollMany(1000)
  lead("PIKACHU", 10, 1, "STATIC")
  local pulled = rollMany(1000)
  ok(electricShare(pulled) > electricShare(base) + 0.3, "Static on %s: Electric %.0f%% (else %.0f%%)", mapId,
    electricShare(pulled) * 100, electricShare(base) * 100)
  local hustle = lead("TOGEPI", 10, 1, "HUSTLE")
  ok(hustle ~= nil, "Togepi leads")
  local high = rollMany(1000)
  ok(meanLevel(high) > meanLevel(base) + 0.5, "Hustle: higher levels (%.1f, else %.1f)", meanLevel(high),
    meanLevel(base))
  lead("GROWLITHE", 90, 1, "INTIMIDATE")
  local away = 0
  for _, e in ipairs(rollMany(1000)) do if not e then away = away + 1 end end
  ok(away > 400 and away < 600, "Intimidate at level 90: about half turned away (%d of 1000)", away)

  -- ------------------------------------------------ Eggs
  local function eggAfterCycle(party)
    local egg = Mon.new(data, "TOGEPI", 5)
    egg.isEgg = true
    egg.eggSteps = 20
    save.party = party
    table.insert(save.party, egg)
    save.stepCount = 0
    for _ = 1, Breeding.STEP_CYCLE do Breeding.step(data, save) end
    return 20 - egg.eggSteps
  end
  local slugma = mk("SLUGMA", 20, 1)
  ok(ab.of(slugma) == "MAGMA_ARMOR", "Slugma: Magma Armor (%s)", tostring(ab.of(slugma)))
  local warm = eggAfterCycle({ mk("RATTATA", 10, 1), slugma })
  local cold = eggAfterCycle({ mk("RATTATA", 10, 1) })
  ok(warm == 2 and cold == 1, "an Egg cycle: %d steps with Magma Armor, %d without", warm, cold)

  -- ------------------------------------------------ Pickup
  local meowth = mk("MEOWTH", 30, 1)
  ok(ab.of(meowth) == "PICKUP", "Meowth: Pickup")
  save.party = { mk("RATTATA", 50, 1), meowth }
  world:warpToMapId("ROUTE_29", 50, 8, "left")
  U.wait(200)
  local wild = Mon.new(data, "SENTRET", 2, { wild = true })
  ok(world:startBattle({ wild = wild }), "a wild battle starts")
  local screen
  for _ = 1, 900 do
    local top = game.stack:top()
    if top and top.battle then screen = top break end
    U.wait(1)
  end
  if not ok(screen ~= nil, "the battle screen is up") then return finish() end
  for f = 1, 2000 do
    if screen.phase == "menu" then break end
    if f % 40 == 0 then U.tap(game, "a") end
    U.wait(1)
  end
  -- RUN: right, down, A; then B through the text.
  U.tap(game, "right") U.wait(6)
  U.tap(game, "down") U.wait(6)
  U.tap(game, "a")
  local ended = false
  for _ = 1, 3000 do
    local top = game.stack:top()
    if not (top and top.battle) then ended = true break end
    U.tap(game, "b")
    U.wait(3)
  end
  ok(ended, "ran away; the battle is over (%s)", tostring(screen.battle and screen.battle.outcome))
  local battles = 1
  while not meowth.item and battles < 200 do
    Runtime.emit("battle.ended", { battle = screen, result = "win" })
    battles = battles + 1
  end
  ok(meowth.item ~= nil and data.items[meowth.item] ~= nil, "Meowth picked up %s after %d battles",
    tostring(meowth.item), battles)
  ok(save.party[1].item == nil, "Rattata (Run Away) found nothing")
  local missing = {}
  local Field = require("mods.gleaming_abilities.src.Field")
  for _, list in ipairs({ Field.PICKUP_COMMON, Field.PICKUP_RARE }) do
    for _, id in ipairs(list) do if not data.items[id] then missing[#missing + 1] = id end end
  end
  ok(#missing == 0, "every Pickup item is one of Crystal's (%s)", table.concat(missing, ","))
  finish()
end
